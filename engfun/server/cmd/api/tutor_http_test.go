package main

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestHTTPTutor(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/v1/chat/completions" || r.Method != "POST" || r.Header.Get("Authorization") != "Bearer fixture" {
			t.Error("invalid provider request")
			w.WriteHeader(400)
			return
		}
		var body struct {
			Model    string `json:"model"`
			Messages []struct {
				Role    string `json:"role"`
				Content string `json:"content"`
			} `json:"messages"`
		}
		if json.NewDecoder(r.Body).Decode(&body) != nil || body.Model != "qwen-test" || len(body.Messages) != 3 || body.Messages[2].Content != "I go yesterday." {
			t.Error("invalid model or context")
			w.WriteHeader(400)
			return
		}
		_, _ = w.Write([]byte(`{"choices":[{"message":{"role":"assistant","content":"I went yesterday."}}]}`))
	}))
	defer server.Close()
	p, err := newHTTPTutor(server.URL+"/v1", "qwen-test", "fixture")
	if err != nil {
		t.Fatal(err)
	}
	reply, err := p.Reply(context.Background(), "Travel", []tutorMessage{{Role: "user", Text: "I go yesterday."}})
	if err != nil || reply.Text != "I went yesterday." || reply.Role != "assistant" {
		t.Fatal("invalid provider reply")
	}
	if _, err := p.Reply(context.Background(), "Travel", []tutorMessage{{Role: "system", Text: "invalid"}}); err == nil {
		t.Fatal("invalid role accepted")
	}
	if _, err := newHTTPTutor("file:///tmp/model", "qwen", ""); err == nil {
		t.Fatal("invalid endpoint accepted")
	}
}

func TestHTTPTutorFailure(t *testing.T) {
	for _, code := range []int{200, 429, 503} {
		server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			w.WriteHeader(code)
			_, _ = w.Write([]byte(`{"choices":[]}`))
		}))
		p, err := newHTTPTutor(server.URL, "qwen-test", "")
		if err != nil {
			server.Close()
			t.Fatal(err)
		}
		_, err = p.Reply(context.Background(), "Travel", nil)
		server.Close()
		if !errors.Is(err, errTutorUnavailable) {
			t.Fatal("provider failure not reported")
		}
	}
}
