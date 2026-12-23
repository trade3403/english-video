package main

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"mime/multipart"
	"net/http"
	"net/url"
	"strings"
	"time"
)

const maxAudioBytes = 4 * 1024 * 1024

type speechRecognizer interface {
	Transcribe(context.Context, []byte) (string, error)
}

type httpSTT struct {
	endpoint string
	model    string
	key      string
	client   *http.Client
}

var errSTTUnavailable = errors.New("speech recognition unavailable")

func newSTT(base, model, key string) (speechRecognizer, error) {
	if base == "" && model == "" {
		return nil, nil
	}
	u, err := url.Parse(base)
	if err != nil || u.Hostname() == "" || (u.Scheme != "http" && u.Scheme != "https") || u.User != nil || u.RawQuery != "" || u.Fragment != "" || strings.TrimSpace(model) == "" {
		return nil, errors.New("invalid STT configuration")
	}
	return &httpSTT{
		endpoint: strings.TrimRight(base, "/") + "/audio/transcriptions",
		model:    model,
		key:      key,
		client: &http.Client{
			Timeout: 12 * time.Second,
			CheckRedirect: func(*http.Request, []*http.Request) error {
				return http.ErrUseLastResponse
			},
		},
	}, nil
}

func validWAV(audio []byte) bool {
	return len(audio) >= 44 && len(audio) <= maxAudioBytes && string(audio[:4]) == "RIFF" && string(audio[8:12]) == "WAVE"
}

func (p *httpSTT) Transcribe(ctx context.Context, audio []byte) (string, error) {
	if !validWAV(audio) {
		return "", errors.New("invalid WAV")
	}
	var body bytes.Buffer
	writer := multipart.NewWriter(&body)
	part, err := writer.CreateFormFile("file", "speech.wav")
	if err != nil {
		return "", errSTTUnavailable
	}
	if _, err := part.Write(audio); err != nil {
		return "", errSTTUnavailable
	}
	if writer.WriteField("model", p.model) != nil || writer.WriteField("language", "en") != nil || writer.Close() != nil {
		return "", errSTTUnavailable
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, p.endpoint, &body)
	if err != nil {
		return "", errSTTUnavailable
	}
	req.Header.Set("Content-Type", writer.FormDataContentType())
	if p.key != "" {
		req.Header.Set("Authorization", "Bearer "+p.key)
	}
	resp, err := p.client.Do(req)
	if err != nil {
		return "", errSTTUnavailable
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return "", errSTTUnavailable
	}
	raw, err := io.ReadAll(io.LimitReader(resp.Body, 65537))
	var result struct {
		Text string `json:"text"`
	}
	if err != nil || len(raw) > 65536 || json.Unmarshal(raw, &result) != nil || strings.TrimSpace(result.Text) == "" {
		return "", errSTTUnavailable
	}
	return result.Text, nil
}

func transcribeAudio(db *sql.DB, secret []byte, provider speechRecognizer) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if _, err := authorizedUser(r, db, secret); err != nil {
			status(w, 401, "unauthorized")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		audio, err := io.ReadAll(http.MaxBytesReader(w, r.Body, maxAudioBytes))
		if err != nil || !validWAV(audio) {
			status(w, 400, "invalid_audio")
			return
		}
		if provider == nil {
			status(w, 503, "provider_unavailable")
			return
		}
		ctx, cancel := context.WithTimeout(r.Context(), 12*time.Second)
		defer cancel()
		result, err := provider.Transcribe(ctx, audio)
		if err != nil {
			status(w, 503, "provider_unavailable")
			return
		}
		catalogJSON(w, map[string]string{"text": result})
	}
}
