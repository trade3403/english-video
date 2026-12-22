package main

import (
	"database/sql"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
)

func TestRegistration(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	defer db.Exec("DELETE FROM users WHERE email_normalized=?", "register@example.invalid")
	h := register(db)
	for _, tc := range []struct {
		body string
		code int
	}{
		{`{"email":"bad","password":"short","nickname":"x"}`, 400},
		{`{"email":" Register@example.invalid ","password":"test-password-123","nickname":"学习者"}`, 201},
		{`{"email":"register@example.invalid","password":"test-password-123","nickname":"duplicate"}`, 409},
	} {
		w := httptest.NewRecorder()
		h.ServeHTTP(w, httptest.NewRequest("POST", "/api/v1/auth/register", strings.NewReader(tc.body)))
		if w.Code != tc.code || strings.Contains(w.Body.String(), "test-password-123") || strings.Contains(w.Body.String(), "argon2id") {
			t.Fatalf("registration: %d %s", w.Code, w.Body.String())
		}
	}
	var hash, nickname string
	if err := db.QueryRow("SELECT u.password_hash,p.nickname FROM users u JOIN user_profiles p ON p.user_id=u.id WHERE u.email_normalized=?", "register@example.invalid").Scan(&hash, &nickname); err != nil || !strings.HasPrefix(hash, "$argon2id$") || nickname != "学习者" {
		t.Fatalf("stored registration invalid: %v", err)
	}
}

func TestPasswordSalt(t *testing.T) {
	a, err := passwordHash("test-password-123")
	if err != nil {
		t.Fatal(err)
	}
	b, err := passwordHash("test-password-123")
	if err != nil || a == b {
		t.Fatal("password salts must differ")
	}
}
