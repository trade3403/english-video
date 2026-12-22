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

func TestCatalog(t *testing.T) {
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
	u := insert("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "catalog@example.invalid", "fixture")
	defer db.Exec("DELETE FROM users WHERE id=?", u)
	c := insert("INSERT INTO categories(slug,name) VALUES (?,?)", "catalog-fixture", "阅读")
	defer db.Exec("DELETE FROM categories WHERE id=?", c)
	defer db.Exec("DELETE FROM courses WHERE category_id=?", c)
	first := insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Published A", "A1", "published")
	insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Published B", "A1", "published")
	draft := insert("INSERT INTO courses(category_id,title,level,status) VALUES (?,?,?,?)", c, "Hidden", "A1", "draft")
	insert("INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", first, "reading", 1, "Lesson")
	defer db.Exec("DELETE FROM lessons WHERE course_id=?", first)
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
	mux.HandleFunc("GET /api/v1/categories", catalog(db, secret))
	mux.HandleFunc("GET /api/v1/courses", catalog(db, secret))
	mux.HandleFunc("GET /api/v1/courses/{id}", catalog(db, secret))
	call := func(path, bearer string, code int) string {
		t.Helper()
		w := httptest.NewRecorder()
		r := httptest.NewRequest("GET", path, nil)
		r.Header.Set("Authorization", "Bearer "+bearer)
		mux.ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.String()
	}
	call("/api/v1/courses", "", 401)
	call("/api/v1/courses?limit=101", token, 400)
	call("/api/v1/courses?cursor=!", token, 400)
	if !strings.Contains(call("/api/v1/categories", token, 200), "catalog-fixture") {
		t.Fatal("missing category")
	}
	var page struct {
		Items []courseItem `json:"items"`
		Next  string       `json:"next_cursor"`
	}
	path := "/api/v1/courses?category=catalog-fixture&level=A1&limit=1"
	if err := json.Unmarshal([]byte(call(path, token, 200)), &page); err != nil || len(page.Items) != 1 || page.Items[0].Title != "Published A" || page.Next == "" {
		t.Fatal("invalid first page")
	}
	if body := call(path+"&cursor="+page.Next, token, 200); !strings.Contains(body, "Published B") || strings.Contains(body, "Hidden") {
		t.Fatal("invalid second page")
	}
	if !strings.Contains(call("/api/v1/courses/"+strconv.FormatInt(first, 10), token, 200), "Lesson") {
		t.Fatal("missing lesson")
	}
	call("/api/v1/courses/"+strconv.FormatInt(draft, 10), token, 404)
}
