package integration

import (
	"database/sql"
	"errors"
	"os"
	"testing"

	"github.com/go-sql-driver/mysql"
)

func TestLearningSchema(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	var count int
	if err := db.QueryRow("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema=DATABASE() AND table_name NOT IN ('schema_migrations')").Scan(&count); err != nil || count != 34 {
		t.Fatalf("expected 34 business tables, got %d: %v", count, err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()
	exec := func(q string, args ...any) int64 {
		t.Helper()
		r, err := tx.Exec(q, args...)
		if err != nil {
			t.Fatal(err)
		}
		id, err := r.LastInsertId()
		if err != nil {
			t.Fatal(err)
		}
		return id
	}
	reject := func(code uint16, q string, args ...any) {
		t.Helper()
		_, err := tx.Exec(q, args...)
		var e *mysql.MySQLError
		if !errors.As(err, &e) || e.Number != code {
			t.Fatalf("expected %d, got %v", code, err)
		}
	}
	u := exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "learning@example.invalid", "fixture")
	v := exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "other@example.invalid", "fixture")
	session := exec("INSERT INTO speaking_sessions(user_id,topic) VALUES (?,?)", u, "Travel")
	exec("INSERT INTO speaking_receipts(session_id,request_id,input_text,reply_text) VALUES (?,?,?,?)", session, "turn", "Hello", "Welcome")
	reject(1062, "INSERT INTO speaking_receipts(session_id,request_id,input_text,reply_text) VALUES (?,?,?,?)", session, "turn", "Hello", "Welcome")
	reject(1452, "INSERT INTO speaking_receipts(session_id,request_id,input_text,reply_text) VALUES (?,?,?,?)", 0, "turn", "Hello", "Welcome")
	exec("DELETE FROM speaking_sessions WHERE id=?", session)
	if err := tx.QueryRow("SELECT COUNT(*) FROM speaking_receipts WHERE session_id=?", session).Scan(&count); err != nil || count != 0 {
		t.Fatalf("speaking receipt cascade: %d %v", count, err)
	}
	w := exec("INSERT INTO words(lemma,normalized_lemma,ipa,part_of_speech,meaning) VALUES (?,?,?,?,?)", "learn", "learn", "", "verb", "学习")
	exec("INSERT INTO user_words(user_id,word_id) VALUES (?,?)", u, w)
	reject(1062, "INSERT INTO user_words(user_id,word_id) VALUES (?,?)", u, w)
	exec("INSERT INTO review_cards(user_id,word_id,due_at) VALUES (?,?,UTC_TIMESTAMP(6))", u, w)
	reject(1452, "INSERT INTO review_cards(user_id,word_id,due_at) VALUES (?,?,UTC_TIMESTAMP(6))", v, w)
	reject(3819, "INSERT INTO review_logs(user_id,word_id,request_id,grade) VALUES (?,?,?,?)", u, w, "bad", 6)
	exec("INSERT INTO learning_events(user_id,request_id,kind,duration_seconds,occurred_at) VALUES (?,?,?,1,UTC_TIMESTAMP(6))", u, "event", "reading")
	reject(1062, "INSERT INTO learning_events(user_id,request_id,kind,duration_seconds,occurred_at) VALUES (?,?,?,1,UTC_TIMESTAMP(6))", u, "event", "reading")
	exec("INSERT INTO learning_events(user_id,request_id,kind,duration_seconds,occurred_at) VALUES (?,?,?,1,UTC_TIMESTAMP(6))", v, "event", "reading")
	exec("DELETE FROM user_words WHERE user_id=? AND word_id=?", u, w)
	if err := tx.QueryRow("SELECT COUNT(*) FROM review_cards WHERE user_id=? AND word_id=?", u, w).Scan(&count); err != nil || count != 0 {
		t.Fatalf("cascade: %d %v", count, err)
	}
}
