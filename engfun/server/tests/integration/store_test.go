package integration

import (
	"context"
	"database/sql"
	"errors"
	"os"
	"testing"

	"github.com/trade3403/english-video/engfun/server/internal/store"
)

func TestGeneratedStore(t *testing.T) {
	ctx := context.Background()
	db, err := sql.Open("mysql", os.Getenv("MYSQL_DSN"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	tx, err := db.BeginTx(ctx, nil)
	if err != nil {
		t.Fatal(err)
	}
	defer tx.Rollback()
	q := store.New(tx)
	r, err := q.CreateUser(ctx, store.CreateUserParams{EmailNormalized: "store@example.invalid", PasswordHash: "fixture"})
	if err != nil {
		t.Fatal(err)
	}
	id, err := r.LastInsertId()
	if err != nil {
		t.Fatal(err)
	}
	user, err := q.GetUserByEmail(ctx, "store@example.invalid")
	if err != nil || user.ID != uint64(id) {
		t.Fatalf("user lookup: %v", err)
	}
	if err := q.CreateProfile(ctx, store.CreateProfileParams{UserID: user.ID, Nickname: "学习者"}); err != nil {
		t.Fatal(err)
	}
	profile, err := q.GetProfile(ctx, user.ID)
	if err != nil || profile.Nickname != "学习者" {
		t.Fatalf("profile: %v", err)
	}
	if _, err := q.GetProfile(ctx, user.ID+100000); !errors.Is(err, sql.ErrNoRows) {
		t.Fatalf("missing profile: %v", err)
	}
	if err := tx.Rollback(); err != nil {
		t.Fatal(err)
	}
	if _, err := store.New(db).GetUserByEmail(ctx, "store@example.invalid"); !errors.Is(err, sql.ErrNoRows) {
		t.Fatalf("rollback: %v", err)
	}
}
