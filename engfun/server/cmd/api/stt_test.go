package main

import (
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestSTTAdapter(t *testing.T) {
	audio := make([]byte, 44)
	copy(audio, "RIFF")
	copy(audio[8:], "WAVE")
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/v1/audio/transcriptions" || r.Method != "POST" || r.Header.Get("Authorization") != "Bearer fixture" {
			t.Error("invalid request")
			w.WriteHeader(400)
			return
		}
		if err := r.ParseMultipartForm(1024); err != nil {
			t.Error(err)
			w.WriteHeader(400)
			return
		}
		defer r.MultipartForm.RemoveAll()
		f, _, err := r.FormFile("file")
		if err != nil {
			t.Error(err)
			w.WriteHeader(400)
			return
		}
		defer f.Close()
		data, err := io.ReadAll(f)
		if err != nil || !validWAV(data) || r.FormValue("language") != "en" || r.FormValue("model") != "whisper-test" {
			t.Error("invalid audio or fields")
			w.WriteHeader(400)
			return
		}
		_, _ = w.Write([]byte(`{"text":"Hello world."}`))
	}))
	defer server.Close()
	p, err := newSTT(server.URL+"/v1", "whisper-test", "fixture")
	if err != nil {
		t.Fatal(err)
	}
	if got, err := p.Transcribe(context.Background(), audio); err != nil || got != "Hello world." {
		t.Fatal("invalid transcript", err)
	}
	if _, err := p.Transcribe(context.Background(), []byte("bad")); err == nil {
		t.Fatal("invalid audio accepted")
	}
	if p, err := newSTT("", "", ""); err != nil || p != nil {
		t.Fatal("unconfigured STT")
	}
}

func TestSTTFailure(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(503)
	}))
	defer server.Close()
	p, err := newSTT(server.URL, "whisper-test", "")
	if err != nil {
		t.Fatal(err)
	}
	audio := make([]byte, 44)
	copy(audio, "RIFF")
	copy(audio[8:], "WAVE")
	if _, err := p.Transcribe(context.Background(), audio); !errors.Is(err, errSTTUnavailable) {
		t.Fatal("provider failure not reported")
	}
}
