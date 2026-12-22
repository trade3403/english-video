package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http/httptest"
	"os"
	"testing"
	"time"
)

func TestHomeSummary(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "home@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	other := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "home-other@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", other)
	insert("INSERT INTO user_profiles(user_id,nickname,level,timezone) VALUES (?,?,?,?)", u, "Learner", "B1", "Asia/Seoul")
	insert("INSERT INTO user_profiles(user_id,nickname,level,timezone) VALUES (?,?,?,?)", other, "Other", "A1", "UTC")
	loc, err := time.LoadLocation("Asia/Seoul")
	if err != nil {
		t.Fatal(err)
	}
	date := time.Now().In(loc).Format("2006-01-02")
	insert("INSERT INTO study_plans(user_id,local_date,timezone,target_minutes) VALUES (?,?,?,?)", u, date, "Asia/Seoul", 25)
	insert("INSERT INTO daily_statistics(user_id,local_date,seconds,completed_count) VALUES (?,?,?,?)", u, date, 600, 2)
	insert("INSERT INTO daily_statistics(user_id,local_date,seconds,completed_count) VALUES (?,?,?,?)", other, date, 9999, 99)
	c := insert("INSERT INTO categories(slug,name) VALUES (?,?)", "home-fixture", "Home")
	defer db.Exec("DELETE FROM categories WHERE id=?", c)
	defer db.Exec("DELETE FROM courses WHERE category_id=?", c)
	insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Matching", "B1", "published")
	insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Fallback", "A1", "published")
	insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Hidden", "B1", "draft")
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
	type summary struct {
		Recommendations []courseItem `json:"recommendations"`
		Goal            struct {
			Date      string  `json:"local_date"`
			Target    *uint32 `json:"target_minutes"`
			Seconds   uint64  `json:"studied_seconds"`
			Completed uint32  `json:"completed_count"`
		} `json:"daily_goal"`
	}
	call := func(token string, code int) summary {
		t.Helper()
		w := httptest.NewRecorder()
		r := httptest.NewRequest("GET", "/api/v1/home", nil)
		r.Header.Set("Authorization", "Bearer "+token)
		homeSummary(db, secret).ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		var result summary
		if err := json.Unmarshal(w.Body.Bytes(), &result); err != nil {
			t.Fatal(err)
		}
		return result
	}
	call("", 401)
	result := call(tokenFor(u), 200)
	if result.Goal.Date != date || result.Goal.Target == nil || *result.Goal.Target != 25 || result.Goal.Seconds != 600 || result.Goal.Completed != 2 {
		t.Fatal("invalid daily goal or user isolation")
	}
	if len(result.Recommendations) != 2 || result.Recommendations[0].Title != "Matching" || result.Recommendations[1].Title != "Fallback" {
		t.Fatal("invalid recommendation ordering or draft visibility")
	}
	if result := call(tokenFor(other), 200); result.Goal.Target != nil {
		t.Fatal("missing goal must not be fabricated")
	}
}
