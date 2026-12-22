package main

import (
	"database/sql"
	"encoding/json"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"
)

func TestAccessToken(t *testing.T) {
	secret := []byte("test-only-secret-0123456789abcdef")
	now := time.Now()
	token, err := accessToken(secret, 42, now)
	if err != nil {
		t.Fatal(err)
	}
	id, err := parseAccess(secret, token, now)
	if err != nil || id != 42 {
		t.Fatalf("token: %d %v", id, err)
	}
	if _, err := parseAccess(secret, token, now.Add(16*time.Minute)); err == nil {
		t.Fatal("expired token accepted")
	}
	if _, err := parseAccess([]byte("different-secret-0123456789abcdef"), token, now); err == nil {
		t.Fatal("wrong signature accepted")
	}
}

func TestLogin(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	defer db.Exec("DELETE FROM users WHERE email_normalized=?", "login@example.invalid")
	hash, err := passwordHash("test-password-123")
	if err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "login@example.invalid", hash); err != nil {
		t.Fatal(err)
	}
	secret := []byte("test-only-secret-0123456789abcdef")
	h := login(db, secret)
	for _, tc := range []struct {
		body string
		code int
	}{
		{`{"email":"login@example.invalid","password":"wrong"}`, 401},
		{`{"email":"missing@example.invalid","password":"wrong"}`, 401},
		{`{"email":" LOGIN@example.invalid ","password":"test-password-123"}`, 200},
	} {
		w := httptest.NewRecorder()
		h.ServeHTTP(w, httptest.NewRequest("POST", "/api/v1/auth/login", strings.NewReader(tc.body)))
		if w.Code != tc.code {
			t.Fatalf("login status: %d", w.Code)
		}
		if tc.code == 200 {
			var result struct {
				Token string `json:"access_token"`
			}
			if err := json.Unmarshal(w.Body.Bytes(), &result); err != nil {
				t.Fatal(err)
			}
			if _, err := parseAccess(secret, result.Token, time.Now()); err != nil {
				t.Fatal(err)
			}
		}
	}
	if _, err := db.Exec("UPDATE users SET status='disabled' WHERE email_normalized=?", "login@example.invalid"); err != nil {
		t.Fatal(err)
	}
	w := httptest.NewRecorder()
	h.ServeHTTP(w, httptest.NewRequest("POST", "/api/v1/auth/login", strings.NewReader(`{"email":"login@example.invalid","password":"test-password-123"}`)))
	if w.Code != 401 {
		t.Fatal("disabled user logged in")
	}
}
