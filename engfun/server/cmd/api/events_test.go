package main

import (
	"context"
	"database/sql"
	"fmt"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"
)

func TestLearningEvent(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	res, err := db.Exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "event@example.invalid", "fixture")
	if err != nil {
		t.Fatal(err)
	}
	id, err := res.LastInsertId()
	if err != nil {
		t.Fatal(err)
	}
	defer db.Exec("DELETE FROM users WHERE id=?", id)
	if _, err := db.Exec("INSERT INTO user_profiles(user_id,nickname,level,timezone) VALUES (?,?,?,?)", id, "Learner", "A2", "Asia/Seoul"); err != nil {
		t.Fatal(err)
	}
	secret := []byte("test-only-secret-0123456789abcdef")
	refresh, err := newSession(context.Background(), db, uint64(id))
	if err != nil {
		t.Fatal(err)
	}
	token, err := sessionAccess(context.Background(), db, secret, uint64(id), refresh)
	if err != nil {
		t.Fatal(err)
	}
	now := time.Now().UTC().Truncate(time.Microsecond)
	call := func(bearer, key string, duration int, when time.Time, code int) string {
		t.Helper()
		body := fmt.Sprintf(`{"request_id":%q,"kind":"study","duration_seconds":%d,"occurred_at":%q}`, key, duration, when.Format(time.RFC3339Nano))
		r := httptest.NewRequest("POST", "/api/v1/learning/events", strings.NewReader(body))
		r.Header.Set("Authorization", "Bearer "+bearer)
		w := httptest.NewRecorder()
		learningEvent(db, secret).ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.String()
	}
	call("", "a", 60, now, 401)
	call(token, "a", 0, now, 400)
	call(token, "a", 60, now.Add(time.Hour), 400)
	first := call(token, "a", 60, now, 200)
	if call(token, "a", 60, now, 200) != first {
		t.Fatal("event replay changed")
	}
	call(token, "a", 61, now, 409)
	call(token, "b", 30, now, 200)
	loc, err := time.LoadLocation("Asia/Seoul")
	if err != nil {
		t.Fatal(err)
	}
	var seconds, completed, count int
	if err := db.QueryRow("SELECT seconds,completed_count FROM daily_statistics WHERE user_id=? AND local_date=?", id, now.In(loc).Format("2006-01-02")).Scan(&seconds, &completed); err != nil || seconds != 90 || completed != 0 {
		t.Fatal("incorrect daily aggregation")
	}
	if err := db.QueryRow("SELECT COUNT(*) FROM learning_events WHERE user_id=?", id).Scan(&count); err != nil || count != 2 {
		t.Fatal("duplicate event")
	}
}
