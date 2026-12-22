package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http/httptest"
	"os"
	"testing"
)

func TestDueReviews(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "due@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	v := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "due-other@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", v)
	for i, name := range []string{"first", "second", "future", "private"} {
		word := insert("INSERT INTO words(lemma,normalized_lemma,ipa,part_of_speech,meaning) VALUES (?,?,?,?,?)", name, name, "", "noun", "测试")
		defer db.Exec("DELETE FROM words WHERE id=?", word)
		defer db.Exec("DELETE FROM user_words WHERE word_id=?", word)
		owner := u
		if i == 3 {
			owner = v
		}
		insert("INSERT INTO user_words(user_id,word_id) VALUES (?,?)", owner, word)
		due := "2000-01-01 00:00:00.123456"
		if i == 2 {
			due = "2099-01-01 00:00:00.000000"
		}
		insert("INSERT INTO review_cards(user_id,word_id,due_at,version) VALUES (?,?,?,?)", owner, word, due, 3)
	}
	secret := []byte("test-only-secret-0123456789abcdef")
	refreshToken, err := newSession(context.Background(), db, uint64(u))
	if err != nil {
		t.Fatal(err)
	}
	token, err := sessionAccess(context.Background(), db, secret, uint64(u), refreshToken)
	if err != nil {
		t.Fatal(err)
	}
	type page struct {
		Items []dueCard `json:"items"`
		Next  string    `json:"next_cursor"`
	}
	call := func(path, bearer string, code int) page {
		t.Helper()
		w := httptest.NewRecorder()
		r := httptest.NewRequest("GET", path, nil)
		r.Header.Set("Authorization", "Bearer "+bearer)
		dueReviews(db, secret).ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		var result page
		if err := json.Unmarshal(w.Body.Bytes(), &result); err != nil {
			t.Fatal(err)
		}
		return result
	}
	path := "/api/v1/reviews/due"
	call(path, "", 401)
	call(path+"?limit=0", token, 400)
	call(path+"?cursor=!", token, 400)
	first := call(path+"?limit=1", token, 200)
	if len(first.Items) != 1 || first.Items[0].Word.Lemma != "first" || first.Items[0].Version != 3 || first.Next == "" {
		t.Fatal("invalid first due page")
	}
	second := call(path+"?limit=1&cursor="+first.Next, token, 200)
	if len(second.Items) != 1 || second.Items[0].Word.Lemma != "second" || second.Next != "" {
		t.Fatal("invalid second due page or future/private card leaked")
	}
}
