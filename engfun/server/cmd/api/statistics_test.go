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

func TestLearningStatistics(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	makeUser := func(email string) uint64 {
		t.Helper()
		r, err := db.Exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", email, "fixture")
		if err != nil {
			t.Fatal(err)
		}
		id, err := r.LastInsertId()
		if err != nil {
			t.Fatal(err)
		}
		if _, err := db.Exec("INSERT INTO user_profiles(user_id,nickname,level,timezone) VALUES (?,?,?,?)", id, "Learner", "A2", "UTC"); err != nil {
			t.Fatal(err)
		}
		return uint64(id)
	}
	u := makeUser("stats@example.invalid")
	v := makeUser("stats-other@example.invalid")
	defer db.Exec("DELETE FROM users WHERE id IN (?,?)", u, v)
	today := time.Now().UTC()
	date := func(offset int) string { return today.AddDate(0, 0, offset).Format("2006-01-02") }
	for _, row := range []struct {
		user    uint64
		offset  int
		seconds int
		count   int
	}{{u, 0, 60, 1}, {u, -1, 30, 0}, {u, -4, 10, 1}, {v, 0, 999, 9}} {
		if _, err := db.Exec("INSERT INTO daily_statistics(user_id,local_date,seconds,completed_count) VALUES (?,?,?,?)", row.user, date(row.offset), row.seconds, row.count); err != nil {
			t.Fatal(err)
		}
	}
	secret := []byte("test-only-secret-0123456789abcdef")
	refresh, err := newSession(context.Background(), db, u)
	if err != nil {
		t.Fatal(err)
	}
	token, err := sessionAccess(context.Background(), db, secret, u, refresh)
	if err != nil {
		t.Fatal(err)
	}
	call := func(query, bearer string, code int) []byte {
		t.Helper()
		r := httptest.NewRequest("GET", "/api/v1/learning/statistics"+query, nil)
		r.Header.Set("Authorization", "Bearer "+bearer)
		w := httptest.NewRecorder()
		learningStatistics(db, secret).ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.Bytes()
	}
	call("", "", 401)
	call("?from=bad", token, 400)
	call("?from="+date(0)+"&to="+date(-1), token, 400)
	var result struct {
		Daily  []dailyLearning `json:"daily"`
		Range  uint64          `json:"range_seconds"`
		Total  uint64          `json:"total_seconds"`
		Count  uint64          `json:"total_completed_count"`
		Streak int             `json:"streak_days"`
	}
	if err := json.Unmarshal(call("?from="+date(-2)+"&to="+date(0), token, 200), &result); err != nil || len(result.Daily) != 3 || result.Daily[0].Seconds != 0 || result.Range != 90 || result.Total != 100 || result.Count != 2 || result.Streak != 2 {
		t.Fatalf("invalid statistics: %+v", result)
	}
}
