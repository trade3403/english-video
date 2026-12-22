package main

import (
	"context"
	"database/sql"
	"errors"
	"net/http"
	"net/http/httptest"
	"os"
	"testing"
)

type fakeDB struct{ err error }

func (f fakeDB) PingContext(context.Context) error { return f.err }

func TestHealth(t *testing.T) {
	for _, tc := range []struct {
		path string
		err  error
		code int
		body string
	}{
		{"/healthz", errors.New("offline"), 200, "{\"status\":\"ok\"}\n"},
		{"/readyz", nil, 200, "{\"status\":\"ready\"}\n"},
		{"/readyz", errors.New("offline"), 503, "{\"status\":\"unavailable\"}\n"},
	} {
		w := httptest.NewRecorder()
		handler(fakeDB{tc.err}).ServeHTTP(w, httptest.NewRequest(http.MethodGet, tc.path, nil))
		if w.Code != tc.code || w.Body.String() != tc.body {
			t.Fatalf("%s: got %d %s", tc.path, w.Code, w.Body.String())
		}
	}
}

func TestMySQLReadiness(t *testing.T) {
	dsn := os.Getenv("MYSQL_DSN")
	if dsn == "" {
		t.Fatal("MYSQL_DSN required for integration test")
	}
	db, err := sql.Open("mysql", dsn)
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	w := httptest.NewRecorder()
	handler(db).ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/readyz", nil))
	if w.Code != 200 {
		t.Fatalf("readiness: %d", w.Code)
	}
	var value int
	if err := db.QueryRow("SELECT 1").Scan(&value); err != nil || value != 1 {
		t.Fatalf("database query failed: %v", err)
	}
}
