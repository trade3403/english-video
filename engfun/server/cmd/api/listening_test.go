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

func TestListening(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "listening@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	c := insert("INSERT INTO categories(slug,name) VALUES (?,?)", "listening-fixture", "听力")
	defer db.Exec("DELETE FROM categories WHERE id=?", c)
	course := insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Listening", "B1", "published")
	defer db.Exec("DELETE FROM courses WHERE id=?", course)
	lesson := insert("INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", course, "listening", 1, "Listening lesson")
	defer db.Exec("DELETE FROM lessons WHERE id=?", lesson)
	asset := insert("INSERT INTO media_assets(storage_key,mime,duration_ms,license) VALUES (?,?,?,?)", "private/listening.mp3", "audio/mpeg", 5000, "fixture")
	defer db.Exec("DELETE FROM media_assets WHERE id=?", asset)
	insert("INSERT INTO listening_lessons(lesson_id,asset_id) VALUES (?,?)", lesson, asset)
	defer db.Exec("DELETE FROM listening_lessons WHERE lesson_id=?", lesson)
	defer db.Exec("DELETE FROM subtitle_cues WHERE lesson_id=?", lesson)
	defer db.Exec("DELETE FROM quizzes WHERE lesson_id=?", lesson)
	insert("INSERT INTO subtitle_cues(lesson_id,position,start_ms,end_ms,en_text,zh_text) VALUES (?,?,?,?,?,?)", lesson, 2, 1000, 2000, "Second", "第二句")
	insert("INSERT INTO subtitle_cues(lesson_id,position,start_ms,end_ms,en_text,zh_text) VALUES (?,?,?,?,?,?)", lesson, 1, 0, 1000, "First", "第一句")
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
	mux.HandleFunc("GET /api/v1/listening/{id}", listening(db, secret))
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
	path := "/api/v1/listening/" + strconv.FormatInt(lesson, 10)
	call(path, "", 401)
	call("/api/v1/listening/invalid", token, 400)
	body := call(path, token, 200)
	var result struct {
		Quiz       string        `json:"quiz_id"`
		Transcript []subtitleCue `json:"transcript"`
	}
	if err := json.Unmarshal(body, &result); err != nil || result.Quiz != strconv.FormatInt(quiz, 10) || len(result.Transcript) != 2 || result.Transcript[0].Chinese != "第一句" {
		t.Fatal("invalid transcript or published quiz")
	}
	if strings.Contains(string(body), "private/listening") || !strings.Contains(string(body), `"audio_url":null`) {
		t.Fatal("invalid audio availability or private key exposed")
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
