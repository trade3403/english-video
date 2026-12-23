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

func TestQuizDetail(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "quiz@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	c := insert("INSERT INTO categories(slug,name) VALUES (?,?)", "quiz-fixture", "测试")
	defer db.Exec("DELETE FROM categories WHERE id=?", c)
	course := insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Quiz", "A2", "published")
	defer db.Exec("DELETE FROM courses WHERE id=?", course)
	lesson := insert("INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", course, "grammar", 1, "Quiz")
	defer db.Exec("DELETE FROM lessons WHERE id=?", lesson)
	quiz := insert("INSERT INTO quizzes(lesson_id,version,status) VALUES (?,?,?)", lesson, 3, "published")
	defer db.Exec("DELETE FROM quizzes WHERE lesson_id=?", lesson)
	second := insert("INSERT INTO questions(quiz_id,position,prompt,points) VALUES (?,?,?,?)", quiz, 2, "Second", 2)
	first := insert("INSERT INTO questions(quiz_id,position,prompt,points) VALUES (?,?,?,?)", quiz, 1, "First", 1)
	defer db.Exec("DELETE FROM questions WHERE quiz_id=?", quiz)
	defer db.Exec("DELETE FROM question_options WHERE question_id IN (?,?)", first, second)
	insert("INSERT INTO question_options(question_id,position,text,is_correct) VALUES (?,?,?,?)", first, 2, "B", true)
	insert("INSERT INTO question_options(question_id,position,text,is_correct) VALUES (?,?,?,?)", first, 1, "A", false)
	secret := []byte("test-only-secret-0123456789abcdef")
	refresh, err := newSession(context.Background(), db, uint64(u))
	if err != nil {
		t.Fatal(err)
	}
	token, err := sessionAccess(context.Background(), db, secret, uint64(u), refresh)
	if err != nil {
		t.Fatal(err)
	}
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/v1/quizzes/{id}", quizDetail(db, secret))
	call := func(path, bearer string, code int) []byte {
		t.Helper()
		r := httptest.NewRequest("GET", path, nil)
		r.Header.Set("Authorization", "Bearer "+bearer)
		w := httptest.NewRecorder()
		mux.ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.Bytes()
	}
	path := "/api/v1/quizzes/" + strconv.FormatInt(quiz, 10)
	call(path, "", 401)
	call("/api/v1/quizzes/0", token, 400)
	body := call(path, token, 200)
	var result struct {
		Version   uint32         `json:"version"`
		Questions []quizQuestion `json:"questions"`
	}
	if err := json.Unmarshal(body, &result); err != nil || result.Version != 3 || len(result.Questions) != 2 || result.Questions[0].Prompt != "First" || len(result.Questions[0].Options) != 2 || result.Questions[0].Options[0].Text != "A" {
		t.Fatal("invalid quiz ordering or version")
	}
	if strings.Contains(string(body), "correct") || strings.Contains(string(body), "answer") {
		t.Fatal("answer key exposed")
	}
	if _, err := db.Exec("UPDATE quizzes SET status='draft' WHERE id=?", quiz); err != nil {
		t.Fatal(err)
	}
	call(path, token, 404)
	if _, err := db.Exec("UPDATE quizzes SET status='published' WHERE id=?", quiz); err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec("UPDATE courses SET status='draft' WHERE id=?", course); err != nil {
		t.Fatal(err)
	}
	call(path, token, 404)
}
