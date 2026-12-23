package main

import (
	"context"
	"database/sql"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"strconv"
	"strings"
	"testing"
)

func TestSubmitQuiz(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "quiz-submit@example.invalid", "fixture")
	c := insert("INSERT INTO categories(slug,name) VALUES (?,?)", "quiz-submit", "Quiz")
	defer db.Exec("DELETE FROM categories WHERE id=?", c)
	course := insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Quiz", "A2", "published")
	defer db.Exec("DELETE FROM courses WHERE id=?", course)
	lesson := insert("INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", course, "grammar", 1, "Quiz")
	defer db.Exec("DELETE FROM lessons WHERE id=?", lesson)
	quiz := insert("INSERT INTO quizzes(lesson_id,version,status) VALUES (?,?,?)", lesson, 3, "published")
	defer db.Exec("DELETE FROM quizzes WHERE id=?", quiz)
	q := insert("INSERT INTO questions(quiz_id,position,prompt,points) VALUES (?,?,?,?)", quiz, 1, "First", 5)
	defer db.Exec("DELETE FROM questions WHERE id=?", q)
	defer db.Exec("DELETE FROM question_options WHERE question_id=?", q)
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	good := insert("INSERT INTO question_options(question_id,position,text,is_correct) VALUES (?,?,?,?)", q, 1, "A", true)
	bad := insert("INSERT INTO question_options(question_id,position,text,is_correct) VALUES (?,?,?,?)", q, 2, "B", false)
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
	mux.HandleFunc("POST /api/v1/quizzes/{id}/submit", submitQuiz(db, secret))
	path := "/api/v1/quizzes/" + strconv.FormatInt(quiz, 10) + "/submit"
	call := func(bearer, key string, version int, option int64, code int) string {
		t.Helper()
		body := fmt.Sprintf(`{"request_id":%q,"version":%d,"answers":{"%d":"%d"}}`, key, version, q, option)
		r := httptest.NewRequest("POST", path, strings.NewReader(body))
		r.Header.Set("Authorization", "Bearer "+bearer)
		w := httptest.NewRecorder()
		mux.ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.String()
	}
	call("", "a", 3, good, 401)
	call(token, "a", 2, good, 409)
	call(token, "a", 3, 99999999, 400)
	first := call(token, "a", 3, good, 200)
	if !strings.Contains(first, `"score":5`) || call(token, "a", 3, good, 200) != first {
		t.Fatal("invalid score or replay")
	}
	call(token, "a", 3, bad, 409)
	if !strings.Contains(call(token, "b", 3, bad, 200), `"score":0`) {
		t.Fatal("wrong answer awarded points")
	}
	var count int
	if err := db.QueryRow("SELECT COUNT(*) FROM quiz_attempts WHERE user_id=?", u).Scan(&count); err != nil || count != 2 {
		t.Fatal("duplicate attempt")
	}
}
