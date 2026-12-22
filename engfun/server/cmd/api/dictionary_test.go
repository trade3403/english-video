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

func TestDictionary(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "dictionary@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	v := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "dictionary-other@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", v)
	w := insert("INSERT INTO words(lemma,normalized_lemma,ipa,part_of_speech,meaning) VALUES (?,?,?,?,?)", "learn", "learn", "lɜːn", "verb", "学习")
	defer db.Exec("DELETE FROM words WHERE id=?", w)
	x := insert("INSERT INTO words(lemma,normalized_lemma,ipa,part_of_speech,meaning) VALUES (?,?,?,?,?)", "learner", "learner", "", "noun", "学习者")
	defer db.Exec("DELETE FROM words WHERE id=?", x)
	insert("INSERT INTO word_examples(word_id,en_text,zh_text) VALUES (?,?,?)", w, "I learn.", "我学习。")
	defer db.Exec("DELETE FROM word_examples WHERE word_id=?", w)
	insert("INSERT INTO user_words(user_id,word_id) VALUES (?,?)", u, w)
	defer db.Exec("DELETE FROM user_words WHERE user_id=?", u)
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
	token := tokenFor(u)
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/v1/words", dictionary(db, secret))
	mux.HandleFunc("GET /api/v1/words/{id}", dictionary(db, secret))
	call := func(path, bearer string, code int) []byte {
		t.Helper()
		r := httptest.NewRequest("GET", path, nil)
		r.Header.Set("Authorization", "Bearer "+bearer)
		out := httptest.NewRecorder()
		mux.ServeHTTP(out, r)
		if out.Code != code {
			t.Fatalf("expected %d got %d: %s", code, out.Code, out.Body.String())
		}
		return out.Body.Bytes()
	}
	call("/api/v1/words", "", 401)
	call("/api/v1/words?limit=101", token, 400)
	call("/api/v1/words?cursor=!", token, 400)
	var page struct {
		Items []wordEntry `json:"items"`
		Next  string      `json:"next_cursor"`
	}
	path := "/api/v1/words?q=LEARN&limit=1"
	if err := json.Unmarshal(call(path, token, 200), &page); err != nil || len(page.Items) != 1 || page.Items[0].Lemma != "learn" || !page.Items[0].Saved || page.Next == "" {
		t.Fatal("invalid search page")
	}
	if err := json.Unmarshal(call(path+"&cursor="+page.Next, token, 200), &page); err != nil || len(page.Items) != 1 || page.Items[0].Lemma != "learner" || page.Next != "" {
		t.Fatal("invalid next page")
	}
	if err := json.Unmarshal(call("/api/v1/words?q=%25", token, 200), &page); err != nil || len(page.Items) != 0 {
		t.Fatal("wildcard must be literal")
	}
	var detail struct {
		Word     wordEntry           `json:"word"`
		Examples []map[string]string `json:"examples"`
	}
	path = "/api/v1/words/" + strconv.FormatInt(w, 10)
	if err := json.Unmarshal(call(path, tokenFor(v), 200), &detail); err != nil || detail.Word.Saved || len(detail.Examples) != 1 || detail.Examples[0]["zh_text"] != "我学习。" {
		t.Fatal("invalid detail or favorite isolation")
	}
	call("/api/v1/words/0", token, 400)
}
