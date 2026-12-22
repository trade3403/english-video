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

func TestArticle(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "article@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	c := insert("INSERT INTO categories(slug,name) VALUES (?,?)", "article-fixture", "阅读")
	defer db.Exec("DELETE FROM categories WHERE id=?", c)
	course := insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Reading", "A2", "published")
	defer db.Exec("DELETE FROM courses WHERE id=?", course)
	lesson := insert("INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", course, "reading", 1, "Article")
	defer db.Exec("DELETE FROM lessons WHERE id=?", lesson)
	insert("INSERT INTO articles(lesson_id,title,source_url,license) VALUES (?,?,?,?)", lesson, "Bilingual", "https://example.invalid", "fixture")
	defer db.Exec("DELETE FROM articles WHERE lesson_id=?", lesson)
	defer db.Exec("DELETE FROM article_paragraphs WHERE lesson_id=?", lesson)
	insert("INSERT INTO article_paragraphs(lesson_id,position,en_text,zh_text) VALUES (?,?,?,?)", lesson, 2, "Second", "第二段")
	insert("INSERT INTO article_paragraphs(lesson_id,position,en_text,zh_text) VALUES (?,?,?,?)", lesson, 1, "First", "第一段")
	secret := []byte("test-only-secret-0123456789abcdef")
	refreshToken, err := newSession(context.Background(), db, uint64(u))
	if err != nil {
		t.Fatal(err)
	}
	token, err := sessionAccess(context.Background(), db, secret, uint64(u), refreshToken)
	if err != nil {
		t.Fatal(err)
	}
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/v1/articles/{id}", article(db, secret))
	call := func(id, bearer string, code int) []byte {
		t.Helper()
		w := httptest.NewRecorder()
		r := httptest.NewRequest("GET", "/api/v1/articles/"+id, nil)
		r.Header.Set("Authorization", "Bearer "+bearer)
		mux.ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.Bytes()
	}
	id := strconv.FormatInt(lesson, 10)
	call(id, "", 401)
	call("bad", token, 400)
	call("0", token, 400)
	var result struct {
		Title      string             `json:"title"`
		License    string             `json:"license"`
		Paragraphs []articleParagraph `json:"paragraphs"`
	}
	if err := json.Unmarshal(call(id, token, 200), &result); err != nil || result.Title != "Bilingual" || result.License != "fixture" || len(result.Paragraphs) != 2 || result.Paragraphs[0].Chinese != "第一段" || result.Paragraphs[1].English != "Second" {
		t.Fatal("invalid article content or order")
	}
	if _, err := db.Exec("UPDATE courses SET status='draft' WHERE id=?", course); err != nil {
		t.Fatal(err)
	}
	call(id, token, 404)
}
