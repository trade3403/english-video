package main

import (
	"context"
	"database/sql"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
)

type fixtureTutor struct {
	calls int
}

func (p *fixtureTutor) Reply(_ context.Context, topic string, history []tutorMessage) (tutorMessage, error) {
	p.calls++
	if topic != "Travel" || len(history) != p.calls*2-1 {
		return tutorMessage{}, errTutorUnavailable
	}
	return tutorMessage{Role: "assistant", Text: "Welcome to class."}, nil
}

func TestSpeakingMessage(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	res, err := db.Exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "message@example.invalid", "fixture")
	if err != nil {
		t.Fatal(err)
	}
	user, err := res.LastInsertId()
	if err != nil {
		t.Fatal(err)
	}
	defer db.Exec("DELETE FROM users WHERE id=?", user)
	res, err = db.Exec("INSERT INTO speaking_sessions(user_id,topic) VALUES (?,?)", user, "Travel")
	if err != nil {
		t.Fatal(err)
	}
	id, err := res.LastInsertId()
	if err != nil {
		t.Fatal(err)
	}
	secret := []byte("test-only-secret-0123456789abcdef")
	refresh, err := newSession(context.Background(), db, uint64(user))
	if err != nil {
		t.Fatal(err)
	}
	token, err := sessionAccess(context.Background(), db, secret, uint64(user), refresh)
	if err != nil {
		t.Fatal(err)
	}
	p := &fixtureTutor{}
	call := func(provider tutorProvider, key, input string, code int) string {
		t.Helper()
		mux := http.NewServeMux()
		mux.HandleFunc("POST /api/v1/speaking/sessions/{id}/messages", speakingMessage(db, secret, provider))
		r := httptest.NewRequest("POST", fmt.Sprintf("/api/v1/speaking/sessions/%d/messages", id), strings.NewReader(fmt.Sprintf(`{"request_id":%q,"text":%q}`, key, input)))
		r.Header.Set("Authorization", "Bearer "+token)
		w := httptest.NewRecorder()
		mux.ServeHTTP(w, r)
		if w.Code != code {
			t.Fatalf("expected %d got %d: %s", code, w.Code, w.Body.String())
		}
		return w.Body.String()
	}
	call(unavailableTutor{}, "a", "Hello", 503)
	first := call(p, "a", "Hello", 200)
	if call(p, "a", "Hello", 200) != first || p.calls != 1 {
		t.Fatal("duplicate provider call")
	}
	call(p, "a", "Changed", 409)
	call(p, "b", "Next", 200)
	if _, err := db.Exec("UPDATE speaking_sessions SET status='closed' WHERE id=?", id); err != nil {
		t.Fatal(err)
	}
	call(p, "c", "Closed", 409)
	var count int
	if err := db.QueryRow("SELECT COUNT(*) FROM speaking_messages WHERE session_id=?", id).Scan(&count); err != nil || count != 4 {
		t.Fatal("incorrect message persistence")
	}
}
