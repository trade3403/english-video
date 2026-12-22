package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"strconv"
	"testing"
)

func TestFavorites(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "favorites@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	v := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "favorites-other@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", v)
	word := insert("INSERT INTO words(lemma,normalized_lemma,ipa,part_of_speech,meaning) VALUES (?,?,?,?,?)", "practice", "practice", "", "verb", "练习")
	defer db.Exec("DELETE FROM words WHERE id=?", word)
	defer db.Exec("DELETE FROM user_words WHERE word_id=?", word)
	secret := []byte("test-only-secret-0123456789abcdef")
	tokenFor := func(id int64) string {
		t.Helper()
		refreshToken, err := newSession(context.Background(), db, uint64(id))
		if err != nil {
			t.Fatal(err)
		}
		token, err := sessionAccess(context.Background(), db, secret, uint64(id), refreshToken)
		if err != nil {
			t.Fatal(err)
		}
		return token
	}
	a, b := tokenFor(u), tokenFor(v)
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/v1/me/words", favorites(db, secret))
	mux.HandleFunc("PUT /api/v1/me/words/{id}", favorites(db, secret))
	mux.HandleFunc("DELETE /api/v1/me/words/{id}", favorites(db, secret))
	call := func(method, path, bearer string, code int) []byte {
		t.Helper()
		r := httptest.NewRequest(method, path, nil)
		r.Header.Set("Authorization", "Bearer "+bearer)
		out := httptest.NewRecorder()
		mux.ServeHTTP(out, r)
		if out.Code != code {
			t.Fatalf("expected %d got %d: %s", code, out.Code, out.Body.String())
		}
		return out.Body.Bytes()
	}
	path := "/api/v1/me/words/" + strconv.FormatInt(word, 10)
	call("PUT", path, "", 401)
	call("PUT", "/api/v1/me/words/0", a, 400)
	call("PUT", "/api/v1/me/words/18446744073709551615", a, 404)
	call("PUT", path, a, 204)
	if _, err := db.Exec("UPDATE review_cards SET version=3 WHERE user_id=? AND word_id=?", u, word); err != nil {
		t.Fatal(err)
	}
	call("PUT", path, a, 204)
	var version int
	if err := db.QueryRow("SELECT version FROM review_cards WHERE user_id=? AND word_id=?", u, word).Scan(&version); err != nil || version != 3 {
		t.Fatal("repeat save reset review card")
	}
	var page struct {
		Items []wordEntry `json:"items"`
	}
	if err := json.Unmarshal(call("GET", "/api/v1/me/words", a, 200), &page); err != nil || len(page.Items) != 1 || !page.Items[0].Saved {
		t.Fatal("missing favorite")
	}
	if err := json.Unmarshal(call("GET", "/api/v1/me/words", b, 200), &page); err != nil || len(page.Items) != 0 {
		t.Fatal("cross-user favorite leak")
	}
	call("DELETE", path, b, 204)
	if err := db.QueryRow("SELECT version FROM review_cards WHERE user_id=? AND word_id=?", u, word).Scan(&version); err != nil {
		t.Fatal("cross-user delete")
	}
	call("DELETE", path, a, 204)
	call("DELETE", path, a, 204)
	var count int
	if err := db.QueryRow("SELECT COUNT(*) FROM review_cards WHERE user_id=? AND word_id=?", u, word).Scan(&count); err != nil || count != 0 {
		t.Fatal("review card not removed")
	}
}
