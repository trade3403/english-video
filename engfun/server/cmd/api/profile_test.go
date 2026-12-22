package main

import (
	"context"
	"database/sql"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
)

func TestProtectedProfile(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	defer db.Exec("DELETE FROM users WHERE email_normalized IN ('profile-a@example.invalid','profile-b@example.invalid')")
	create := func(email, name string) uint64 {
		t.Helper()
		r, err := db.Exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", email, "fixture")
		if err != nil {
			t.Fatal(err)
		}
		id, err := r.LastInsertId()
		if err != nil {
			t.Fatal(err)
		}
		if _, err := db.Exec("INSERT INTO user_profiles(user_id,nickname) VALUES (?,?)", id, name); err != nil {
			t.Fatal(err)
		}
		return uint64(id)
	}
	a := create("profile-a@example.invalid", "Alice")
	b := create("profile-b@example.invalid", "Bob")
	secret := []byte("test-only-secret-0123456789abcdef")
	refreshToken, err := newSession(context.Background(), db, a)
	if err != nil {
		t.Fatal(err)
	}
	token, err := sessionAccess(context.Background(), db, secret, a, refreshToken)
	if err != nil {
		t.Fatal(err)
	}
	h := protectedProfile(db, secret)
	call := func(method, bearer, body string, code int) string {
		t.Helper()
		w := httptest.NewRecorder()
		r := httptest.NewRequest(method, "/api/v1/users/me", strings.NewReader(body))
		r.Header.Set("Authorization", "Bearer "+bearer)
		h.ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d", code, w.Code)
		}
		return w.Body.String()
	}
	call("GET", "", "", 401)
	if body := call("GET", token, "", 200); !strings.Contains(body, "Alice") || strings.Contains(body, "Bob") {
		t.Fatal("wrong profile")
	}
	call("PATCH", token, `{"user_id":2,"nickname":"bad","level":"B1","timezone":"UTC"}`, 400)
	call("PATCH", token, `{"nickname":"Updated","level":"B1","timezone":"UTC"}`, 200)
	var name string
	if err := db.QueryRow("SELECT nickname FROM user_profiles WHERE user_id=?", b).Scan(&name); err != nil || name != "Bob" {
		t.Fatal("cross-user update")
	}
	w := httptest.NewRecorder()
	logout(db).ServeHTTP(w, httptest.NewRequest("POST", "/", strings.NewReader(`{"refresh_token":"`+refreshToken+`"}`)))
	if w.Code != 204 {
		t.Fatal("logout failed")
	}
	call("GET", token, "", 401)
}
