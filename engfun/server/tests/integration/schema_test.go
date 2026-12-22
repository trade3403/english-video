package integration

import (
	"database/sql"
	"errors"
	"os"
	"testing"

	"github.com/go-sql-driver/mysql"
)

func TestSchemaConstraints(t *testing.T) {
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()
	exec := func(query string, args ...any) int64 {
		t.Helper()
		r, err := tx.Exec(query, args...)
		if err != nil {
			t.Fatal(err)
		}
		id, err := r.LastInsertId()
		if err != nil {
			t.Fatal(err)
		}
		return id
	}
	reject := func(code uint16, query string, args ...any) {
		t.Helper()
		_, err := tx.Exec(query, args...)
		var mysqlErr *mysql.MySQLError
		if !errors.As(err, &mysqlErr) || mysqlErr.Number != code {
			t.Fatalf("expected MySQL error %d, got %v", code, err)
		}
	}
	user := exec("INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "fixture@example.invalid", "test-only")
	exec("INSERT INTO user_profiles(user_id,nickname) VALUES (?,?)", user, "测试")
	reject(1062, "INSERT INTO users(email_normalized,password_hash) VALUES (?,?)", "fixture@example.invalid", "test-only")
	reject(1452, "INSERT INTO user_profiles(user_id,nickname) VALUES (?,?)", user+100000, "orphan")
	category := exec("INSERT INTO categories(slug,name) VALUES (?,?)", "fixture", "阅读")
	course := exec("INSERT INTO courses(category_id,title,level) VALUES (?,?,?)", category, "双语课程", "A1")
	lesson := exec("INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", course, "video", 1, "Video")
	reject(1062, "INSERT INTO lessons(course_id,kind,position,title) VALUES (?,?,?,?)", course, "video", 1, "Duplicate")
	exec("INSERT INTO subtitle_cues(lesson_id,position,start_ms,end_ms,en_text,zh_text) VALUES (?,?,?,?,?,?)", lesson, 1, 0, 1000, "Hello", "你好")
	reject(3819, "INSERT INTO subtitle_cues(lesson_id,position,start_ms,end_ms,en_text,zh_text) VALUES (?,?,?,?,?,?)", lesson, 2, 1000, 500, "Invalid", "无效")
	if err := tx.Rollback(); err != nil {
		t.Fatal(err)
	}
	var count int
	if err := db.QueryRow("SELECT COUNT(*) FROM users WHERE email_normalized=?", "fixture@example.invalid").Scan(&count); err != nil || count != 0 {
		t.Fatalf("rollback check: count=%d err=%v", count, err)
	}
}
