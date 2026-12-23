package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
)

func TestStudyPlan(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = db.Close() })
	secret := []byte("test-only-secret-0123456789abcdef")
	tokenFor := func(email string) string {
		t.Helper()
		res, err := db.Exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", email, "fixture")
		if err != nil {
			t.Fatal(err)
		}
		id, err := res.LastInsertId()
		if err != nil {
			t.Fatal(err)
		}
		t.Cleanup(func() { _, _ = db.Exec("DELETE FROM users WHERE id=?", id) })
		if _, err := db.Exec("INSERT INTO user_profiles(user_id,nickname,level,timezone) VALUES (?,?,?,?)", id, "Learner", "A2", "Asia/Seoul"); err != nil {
			t.Fatal(err)
		}
		refresh, err := newSession(context.Background(), db, uint64(id))
		if err != nil {
			t.Fatal(err)
		}
		token, err := sessionAccess(context.Background(), db, secret, uint64(id), refresh)
		if err != nil {
			t.Fatal(err)
		}
		return token
	}
	a, b := tokenFor("plan@example.invalid"), tokenFor("plan-other@example.invalid")
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/v1/study-plans/today", studyPlan(db, secret))
	mux.HandleFunc("PUT /api/v1/study-plans/today", studyPlan(db, secret))
	mux.HandleFunc("PUT /api/v1/study-plans/today/tasks/{id}", studyPlan(db, secret))
	path := "/api/v1/study-plans/today"
	call := func(method, path, bearer, body string, code int) []byte {
		t.Helper()
		r := httptest.NewRequest(method, path, strings.NewReader(body))
		r.Header.Set("Authorization", "Bearer "+bearer)
		w := httptest.NewRecorder()
		mux.ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.Bytes()
	}
	call("GET", path, "", "", 401)
	call("PUT", path, a, `{"target_minutes":0}`, 400)
	if !strings.Contains(string(call("GET", path, a, "", 200)), `"target_minutes":null`) {
		t.Fatal("unexpected default goal")
	}
	var plan struct {
		Target uint32     `json:"target_minutes"`
		Tasks  []planTask `json:"tasks"`
	}
	if err := json.Unmarshal(call("PUT", path, a, `{"target_minutes":25}`, 200), &plan); err != nil || plan.Target != 25 || len(plan.Tasks) != 4 {
		t.Fatal("invalid generated plan")
	}
	task := path + "/tasks/" + plan.Tasks[0].ID
	call("PUT", path, b, `{"target_minutes":15}`, 200)
	call("PUT", task, b, `{"completed":true}`, 404)
	call("PUT", task, a, `{"completed":true}`, 200)
	call("PUT", task, a, `{"completed":true}`, 200)
	if err := json.Unmarshal(call("PUT", path, a, `{"target_minutes":30}`, 200), &plan); err != nil || plan.Target != 30 || len(plan.Tasks) != 4 || !plan.Tasks[0].Completed {
		t.Fatal("goal update lost task state")
	}
	call("PUT", task, a, `{"completed":false}`, 200)
	if err := json.Unmarshal(call("GET", path, a, "", 200), &plan); err != nil || plan.Tasks[0].Completed {
		t.Fatal("task reset failed")
	}
}
