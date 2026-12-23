package main

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/url"
	"strings"
	"time"
)

type speechInput struct {
	Text  string  `json:"text"`
	Voice string  `json:"voice"`
	Speed float64 `json:"speed"`
}

type speechSynthesizer interface {
	Synthesize(context.Context, speechInput) ([]byte, error)
}

type httpTTS struct {
	endpoint string
	model    string
	key      string
	client   *http.Client
}

var errTTSUnavailable = errors.New("speech synthesis unavailable")

func newTTS(base, model, key string) (speechSynthesizer, error) {
	if base == "" && model == "" {
		return nil, nil
	}
	u, err := url.Parse(base)
	if err != nil || u.Hostname() == "" || (u.Scheme != "http" && u.Scheme != "https") || u.User != nil || u.RawQuery != "" || u.Fragment != "" || strings.TrimSpace(model) == "" {
		return nil, errors.New("invalid TTS configuration")
	}
	return &httpTTS{
		endpoint: strings.TrimRight(base, "/") + "/audio/speech",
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

func validSpeechInput(in speechInput) bool {
	if strings.TrimSpace(in.Text) == "" || len(in.Text) > 2000 || in.Speed < 0.5 || in.Speed > 2 || len(in.Voice) == 0 || len(in.Voice) > 64 {
		return false
	}
	for _, c := range in.Voice {
		if !(c >= 'a' && c <= 'z' || c >= 'A' && c <= 'Z' || c >= '0' && c <= '9' || c == '_' || c == '-') {
			return false
		}
	}
	return true
}

func (p *httpTTS) Synthesize(ctx context.Context, in speechInput) ([]byte, error) {
	if !validSpeechInput(in) {
		return nil, errors.New("invalid speech input")
	}
	body, err := json.Marshal(map[string]any{"model": p.model, "input": in.Text, "voice": in.Voice, "speed": in.Speed, "response_format": "wav"})
	if err != nil {
		return nil, errTTSUnavailable
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, p.endpoint, bytes.NewReader(body))
	if err != nil {
		return nil, errTTSUnavailable
	}
	req.Header.Set("Content-Type", "application/json")
	if p.key != "" {
		req.Header.Set("Authorization", "Bearer "+p.key)
	}
	resp, err := p.client.Do(req)
	if err != nil {
		return nil, errTTSUnavailable
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return nil, errTTSUnavailable
	}
	audio, err := io.ReadAll(io.LimitReader(resp.Body, maxAudioBytes+1))
	if err != nil || !validWAV(audio) {
		return nil, errTTSUnavailable
	}
	return audio, nil
}

func synthesizeSpeech(db *sql.DB, secret []byte, provider speechSynthesizer) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if _, err := authorizedUser(r, db, secret); err != nil {
			status(w, 401, "unauthorized")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		in := speechInput{Voice: "af_heart", Speed: 1}
		dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8192))
		dec.DisallowUnknownFields()
		if dec.Decode(&in) != nil || dec.Decode(new(any)) != io.EOF || !validSpeechInput(in) {
			status(w, 400, "invalid_speech_input")
			return
		}
		if provider == nil {
			status(w, 503, "provider_unavailable")
			return
		}
		ctx, cancel := context.WithTimeout(r.Context(), 12*time.Second)
		defer cancel()
		audio, err := provider.Synthesize(ctx, in)
		if err != nil || !validWAV(audio) {
			status(w, 503, "provider_unavailable")
			return
		}
		w.Header().Set("Content-Type", "audio/wav")
		w.Header().Set("X-Content-Type-Options", "nosniff")
		_, _ = w.Write(audio)
	}
}
