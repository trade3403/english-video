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

func TestQuizHistory(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "history@example.invalid", "fixture")
	v := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "history-other@example.invalid", "fixture")
	c := insert("INSERT INTO categories(slug,name) VALUES (?,?)", "history-fixture", "Quiz")
	defer db.Exec("DELETE FROM categories WHERE id=?", c)
	course := insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Quiz", "A2", "draft")
	defer db.Exec("DELETE FROM courses WHERE id=?", course)
	lesson := insert("INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", course, "grammar", 1, "Quiz")
	defer db.Exec("DELETE FROM lessons WHERE id=?", lesson)
	quiz := insert("INSERT INTO quizzes(lesson_id,version,status) VALUES (?,?,?)", lesson, 1, "archived")
	defer db.Exec("DELETE FROM quizzes WHERE id=?", quiz)
	q := insert("INSERT INTO questions(quiz_id,position,prompt,points) VALUES (?,?,?,?)", quiz, 1, "Question", 5)
	defer db.Exec("DELETE FROM questions WHERE id=?", q)
	o := insert("INSERT INTO question_options(question_id,position,text,is_correct) VALUES (?,?,?,?)", q, 1, "A", true)
	defer db.Exec("DELETE FROM question_options WHERE id=?", o)
	defer db.Exec("DELETE FROM users WHERE id IN (?,?)", u, v)
	first := insert("INSERT INTO quiz_attempts(user_id,quiz_id,request_id,score,max_score) VALUES (?,?,?,?,?)", u, quiz, "first", 0, 5)
	second := insert("INSERT INTO quiz_attempts(user_id,quiz_id,request_id,score,max_score) VALUES (?,?,?,?,?)", u, quiz, "second", 5, 5)
	private := insert("INSERT INTO quiz_attempts(user_id,quiz_id,request_id,score,max_score) VALUES (?,?,?,?,?)", v, quiz, "private", 5, 5)
	insert("INSERT INTO quiz_answers(attempt_id,question_id,option_id,awarded_points) VALUES (?,?,?,?)", second, q, o, 5)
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
	mux.HandleFunc("GET /api/v1/me/quiz-attempts", quizHistory(db, secret))
	mux.HandleFunc("GET /api/v1/me/quiz-attempts/{id}", quizHistory(db, secret))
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
	path := "/api/v1/me/quiz-attempts"
	call(path, "", 401)
	call(path+"?cursor=!", token, 400)
	call(path+"?limit=0", token, 400)
	call(path+"/0", token, 400)
	call(path+"/"+strconv.FormatInt(private, 10), token, 404)
	var page struct {
		Items []quizHistoryItem `json:"items"`
		Next  string            `json:"next_cursor"`
	}
	if err := json.Unmarshal(call(path+"?limit=1", token, 200), &page); err != nil || len(page.Items) != 1 || page.Items[0].ID != strconv.FormatInt(second, 10) || page.Next == "" {
		t.Fatal("invalid first page")
	}
	if err := json.Unmarshal(call(path+"?limit=1&cursor="+page.Next, token, 200), &page); err != nil || len(page.Items) != 1 || page.Items[0].ID != strconv.FormatInt(first, 10) || page.Next != "" {
		t.Fatal("invalid second page")
	}
	body := string(call(path+"/"+strconv.FormatInt(second, 10), token, 200))
	if !strings.Contains(body, `"awarded_points":5`) || strings.Contains(body, "is_correct") {
		t.Fatal("invalid historical answer")
	}
}
