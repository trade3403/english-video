package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
)

func TestSpeakingSession(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = db.Close() })
	secret := []byte("test-only-secret-0123456789abcdef")
	tokenFor := func(email string) string {
		t.Helper()
		res, err := db.Exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", email, "fixture")
		if err != nil {
			t.Fatal(err)
		}
		id, err := res.LastInsertId()
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() { _, _ = db.Exec("DELETE FROM users WHERE id=?", id) })
		refresh, err := newSession(context.Background(), db, uint64(id))
		if err != nil {
			t.Fatal(err)
		}
		token, err := sessionAccess(context.Background(), db, secret, uint64(id), refresh)
		if err != nil {
			t.Fatal(err)
		}
		return token
	}
	a, b := tokenFor("speaking@example.invalid"), tokenFor("speaking-other@example.invalid")
	mux := http.NewServeMux()
	mux.HandleFunc("POST /api/v1/speaking/sessions", speakingSession(db, secret))
	mux.HandleFunc("GET /api/v1/speaking/sessions/{id}", speakingSession(db, secret))
	mux.HandleFunc("PUT /api/v1/speaking/sessions/{id}/close", speakingSession(db, secret))
	path := "/api/v1/speaking/sessions"
	call := func(method, path, token, body string, code int) []byte {
		t.Helper()
		r := httptest.NewRequest(method, path, strings.NewReader(body))
		r.Header.Set("Authorization", "Bearer "+token)
		w := httptest.NewRecorder()
		mux.ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.Bytes()
	}
	call("POST", path, "", `{"topic":"Travel"}`, 401)
	call("POST", path, a, `{"topic":" "}`, 400)
	var session struct {
		ID     string `json:"session_id"`
		Topic  string `json:"topic"`
		Status string `json:"status"`
	}
	if err := json.Unmarshal(call("POST", path, a, `{"topic":"Travel"}`, 200), &session); err != nil || session.ID == "" || session.Topic != "Travel" || session.Status != "active" {
		t.Fatal("invalid session")
	}
	detail := path + "/" + session.ID
	call("GET", detail, b, "", 404)
	call("PUT", detail+"/close", b, "", 404)
	call("GET", detail, a, "", 200)
	first := string(call("PUT", detail+"/close", a, "", 200))
	if !strings.Contains(first, `"status":"closed"`) || string(call("PUT", detail+"/close", a, "", 200)) != first {
		t.Fatal("close not idempotent")
	}
}

func TestUnavailableTutor(t *testing.T) {
	var provider tutorProvider = unavailableTutor{}
	if _, err := provider.Reply(context.Background(), "Travel", nil); !errors.Is(err, errTutorUnavailable) {
		t.Fatal("unconfigured provider must fail explicitly")
	}
}
