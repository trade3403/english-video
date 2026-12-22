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

func TestVideo(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "video@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	c := insert("INSERT INTO categories(slug,name) VALUES (?,?)", "video-fixture", "视频")
	defer db.Exec("DELETE FROM categories WHERE id=?", c)
	course := insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Video", "A2", "published")
	defer db.Exec("DELETE FROM courses WHERE id=?", course)
	lesson := insert("INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", course, "video", 1, "Video lesson")
	defer db.Exec("DELETE FROM lessons WHERE id=?", lesson)
	asset := insert("INSERT INTO media_assets(storage_key,mime,duration_ms,license) VALUES (?,?,?,?)", "private/fixture.mp4", "video/mp4", 5000, "fixture")
	defer db.Exec("DELETE FROM media_assets WHERE id=?", asset)
	insert("INSERT INTO videos(lesson_id,asset_id) VALUES (?,?)", lesson, asset)
	defer db.Exec("DELETE FROM videos WHERE lesson_id=?", lesson)
	defer db.Exec("DELETE FROM subtitle_cues WHERE lesson_id=?", lesson)
	insert("INSERT INTO subtitle_cues(lesson_id,position,start_ms,end_ms,en_text,zh_text) VALUES (?,?,?,?,?,?)", lesson, 2, 1000, 2000, "Second", "第二句")
	insert("INSERT INTO subtitle_cues(lesson_id,position,start_ms,end_ms,en_text,zh_text) VALUES (?,?,?,?,?,?)", lesson, 1, 0, 1000, "First", "第一句")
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
	mux.HandleFunc("GET /api/v1/videos/{id}", video(db, secret, false))
	mux.HandleFunc("GET /api/v1/videos/{id}/subtitles", video(db, secret, true))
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
	path := "/api/v1/videos/" + strconv.FormatInt(lesson, 10)
	call(path, "", 401)
	call(path+"/subtitles", "", 401)
	call("/api/v1/videos/invalid", token, 400)
	body := string(call(path, token, 200))
	if !strings.Contains(body, `"duration_ms":5000`) || !strings.Contains(body, `"media_url":null`) || strings.Contains(body, "private/fixture") {
		t.Fatal("invalid metadata or private key exposed")
	}
	var result struct {
		Items []subtitleCue `json:"items"`
	}
	if err := json.Unmarshal(call(path+"/subtitles", token, 200), &result); err != nil || len(result.Items) != 2 || result.Items[0].Chinese != "第一句" || result.Items[1].StartMS != 1000 {
		t.Fatal("invalid subtitle order or timing")
	}
	if _, err := db.Exec("UPDATE courses SET status='draft' WHERE id=?", course); err != nil {
		t.Fatal(err)
	}
	call(path, token, 404)
	call(path+"/subtitles", token, 404)
}
