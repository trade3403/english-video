package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
)

func TestSessionLifecycle(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	defer db.Exec("DELETE FROM users WHERE email_normalized=?", "session@example.invalid")
	r, err := db.Exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "session@example.invalid", "fixture")
	if err != nil {
		t.Fatal(err)
	}
	id, err := r.LastInsertId()
	if err != nil {
		t.Fatal(err)
	}
	secret := []byte("test-only-secret-0123456789abcdef")
	call := func(h http.HandlerFunc, token string, code int) string {
		t.Helper()
		w := httptest.NewRecorder()
		h.ServeHTTP(w, httptest.NewRequest("POST", "/", strings.NewReader(`{"refresh_token":"`+token+`"}`)))
		if w.Code != code {
			t.Fatalf("expected %d got %d", code, w.Code)
		}
		if code == 200 {
			var result struct {
				Token string `json:"refresh_token"`
			}
			if err := json.Unmarshal(w.Body.Bytes(), &result); err != nil || result.Token == "" {
				t.Fatal("missing refresh token")
			}
			return result.Token
		}
		return ""
	}
	first, err := newSession(context.Background(), db, uint64(id))
	if err != nil {
		t.Fatal(err)
	}
	next := call(refresh(db, secret), first, 200)
	if next == first {
		t.Fatal("token not rotated")
	}
	call(refresh(db, secret), first, 401)
	call(refresh(db, secret), next, 401)
	other, err := newSession(context.Background(), db, uint64(id))
	if err != nil {
		t.Fatal(err)
	}
	call(logout(db), other, 204)
	call(logout(db), other, 204)
	call(refresh(db, secret), other, 401)
}
