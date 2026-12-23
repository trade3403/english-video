package main

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestTTSAdapter(t *testing.T) {
	audio := make([]byte, 44)
	copy(audio, "RIFF")
	copy(audio[8:], "WAVE")
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var body struct {
			Model  string  `json:"model"`
			Input  string  `json:"input"`
			Voice  string  `json:"voice"`
			Speed  float64 `json:"speed"`
			Format string  `json:"response_format"`
		}
		if r.URL.Path != "/v1/audio/speech" || r.Method != "POST" || r.Header.Get("Authorization") != "Bearer fixture" || json.NewDecoder(r.Body).Decode(&body) != nil || body.Model != "kokoro-test" || body.Input != "Hello" || body.Voice != "af_heart" || body.Speed != 1 || body.Format != "wav" {
			t.Error("invalid synthesis request")
			w.WriteHeader(400)
			return
		}
		w.Header().Set("Content-Type", "audio/wav")
		_, _ = w.Write(audio)
	}))
	defer server.Close()
	p, err := newTTS(server.URL+"/v1", "kokoro-test", "fixture")
	if err != nil {
		t.Fatal(err)
	}
	in := speechInput{Text: "Hello", Voice: "af_heart", Speed: 1}
	if got, err := p.Synthesize(context.Background(), in); err != nil || !validWAV(got) {
		t.Fatal("invalid synthesized audio", err)
	}
	in.Speed = 3
	if _, err := p.Synthesize(context.Background(), in); err == nil {
		t.Fatal("invalid speed accepted")
	}
	if p, err := newTTS("", "", ""); err != nil || p != nil {
		t.Fatal("unconfigured TTS")
	}
}

func TestTTSFailure(t *testing.T) {
	for _, code := range []int{200, 503} {
		server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			w.WriteHeader(code)
			_, _ = w.Write([]byte("invalid audio"))
		}))
		p, err := newTTS(server.URL, "kokoro-test", "")
		if err != nil {
			server.Close()
			t.Fatal(err)
		}
		_, err = p.Synthesize(context.Background(), speechInput{Text: "Hello", Voice: "af_heart", Speed: 1})
		server.Close()
		if !errors.Is(err, errTTSUnavailable) {
			t.Fatal("provider failure not reported")
		}
	}
}
