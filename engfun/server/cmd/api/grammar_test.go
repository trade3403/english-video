package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"strconv"
	"strings"
	"testing"
)

func TestGrammar(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "grammar@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	c := insert("INSERT INTO categories(slug,name) VALUES (?,?)", "grammar-fixture", "语法")
	defer db.Exec("DELETE FROM categories WHERE id=?", c)
	course := insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Grammar", "A2", "published")
	defer db.Exec("DELETE FROM courses WHERE id=?", course)
	lesson := insert("INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", course, "grammar", 1, "Present simple")
	defer db.Exec("DELETE FROM lessons WHERE id=?", lesson)
	insert("INSERT INTO grammar_lessons(lesson_id,explanation) VALUES (?,?)", lesson, "一般现在时")
	defer db.Exec("DELETE FROM grammar_lessons WHERE lesson_id=?", lesson)
	defer db.Exec("DELETE FROM grammar_rules WHERE lesson_id=?", lesson)
	defer db.Exec("DELETE FROM quizzes WHERE lesson_id=?", lesson)
	insert("INSERT INTO grammar_rules(lesson_id,position,rule_text,example) VALUES (?,?,?,?)", lesson, 2, "第三人称单数", "She reads.")
	insert("INSERT INTO grammar_rules(lesson_id,position,rule_text,example) VALUES (?,?,?,?)", lesson, 1, "习惯动作", "I read.")
	quiz := insert("INSERT INTO quizzes(lesson_id,version,status) VALUES (?,?,?)", lesson, 1, "published")
	insert("INSERT INTO quizzes(lesson_id,version,status) VALUES (?,?,?)", lesson, 2, "draft")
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
	mux.HandleFunc("GET /api/v1/grammar/{id}", grammar(db, secret))
	call := func(path, bearer string, code int) []byte {
		t.Helper()
		w := httptest.NewRecorder()
		r := httptest.NewRequest("GET", path, nil)
		r.Header.Set("Authorization", "Bearer "+bearer)
		mux.ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.Bytes()
	}
	path := "/api/v1/grammar/" + strconv.FormatInt(lesson, 10)
	call(path, "", 401)
	call("/api/v1/grammar/invalid", token, 400)
	var result struct {
		Explanation string        `json:"explanation"`
		Quiz        string        `json:"quiz_id"`
		Rules       []grammarRule `json:"rules"`
	}
	if err := json.Unmarshal(call(path, token, 200), &result); err != nil || result.Explanation != "一般现在时" || result.Quiz != strconv.FormatInt(quiz, 10) || len(result.Rules) != 2 || result.Rules[0].Example != "I read." {
		t.Fatal("invalid grammar content or quiz")
	}
	if _, err := db.Exec("UPDATE quizzes SET status='draft' WHERE lesson_id=?", lesson); err != nil {
		t.Fatal(err)
	}
	if !strings.Contains(string(call(path, token, 200)), `"quiz_id":null`) {
		t.Fatal("draft quiz exposed")
	}
	if _, err := db.Exec("UPDATE courses SET status='draft' WHERE id=?", course); err != nil {
		t.Fatal(err)
	}
	call(path, token, 404)
}
