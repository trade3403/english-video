package main

import (
	"context"
	"database/sql"
	"fmt"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
)

func TestSubmitReview(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	insert := func(q string, args ...any) int64 {
		t.Helper()
		r, err := db.Exec(q, args...)
		if err != nil {
			t.Fatal(err)
		}
		id, err := r.LastInsertId()
		if err != nil {
			t.Fatal(err)
		}
		return id
	}
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "submit-review@example.invalid", "fixture")
	v := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "submit-other@example.invalid", "fixture")
	word := insert("INSERT INTO words(lemma,normalized_lemma,ipa,part_of_speech,meaning) VALUES (?,?,?,?,?)", "recall", "recall", "", "verb", "回忆")
	defer db.Exec("DELETE FROM words WHERE id=?", word)
	defer db.Exec("DELETE FROM users WHERE id IN (?,?)", u, v)
	insert("INSERT INTO user_words(user_id,word_id) VALUES (?,?)", u, word)
	insert("INSERT INTO review_cards(user_id,word_id,due_at) VALUES (?,?,UTC_TIMESTAMP(6))", u, word)
	secret := []byte("test-only-secret-0123456789abcdef")
	tokenFor := func(id int64) string {
		t.Helper()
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
	token := tokenFor(u)
	call := func(bearer, key string, grade, version, code int) string {
		t.Helper()
		body := fmt.Sprintf(`{"request_id":%q,"word_id":"%d","grade":%d,"version":%d}`, key, word, grade, version)
		r := httptest.NewRequest("POST", "/api/v1/reviews/submit", strings.NewReader(body))
		r.Header.Set("Authorization", "Bearer "+bearer)
		w := httptest.NewRecorder()
		submitReview(db, secret).ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.String()
	}
	call("", "a", 2, 1, 401)
	call(tokenFor(v), "a", 2, 1, 404)
	call(token, "a", 4, 1, 400)
	first := call(token, "a", 2, 1, 200)
	call(token, "a", 3, 1, 409)
	call(token, "b", 2, 1, 409)
	call(token, "b", 3, 2, 200)
	if got := call(token, "a", 2, 1, 200); got != first {
		t.Fatal("receipt changed after later review")
	}
	var count, version int
	if err := db.QueryRow("SELECT COUNT(*) FROM review_logs WHERE user_id=?", u).Scan(&count); err != nil || count != 2 {
		t.Fatal("duplicate history")
	}
	if err := db.QueryRow("SELECT version FROM review_cards WHERE user_id=? AND word_id=?", u, word).Scan(&version); err != nil || version != 3 {
		t.Fatal("incorrect card version")
	}
}
