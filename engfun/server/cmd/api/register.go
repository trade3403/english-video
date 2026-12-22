package main

import (
	"crypto/rand"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/mail"
	"strconv"
	"strings"
	"unicode/utf8"

	"github.com/go-sql-driver/mysql"
	"github.com/trade3403/english-video/engfun/server/internal/store"
	"golang.org/x/crypto/argon2"
)

type registration struct {
	Email    string `json:"email"`
	Password string `json:"password"`
	Nickname string `json:"nickname"`
}

func passwordHash(password string) (string, error) {
	salt := make([]byte, 16)
	if _, err := rand.Read(salt); err != nil {
		return "", err
	}
	key := argon2.IDKey([]byte(password), salt, 3, 64*1024, 2, 32)
	return fmt.Sprintf("$argon2id$v=19$m=65536,t=3,p=2$%s$%s", base64.RawStdEncoding.EncodeToString(salt), base64.RawStdEncoding.EncodeToString(key)), nil
}

func register(db *sql.DB) http.HandlerFunc {
	slots := make(chan struct{}, 2)
	return func(w http.ResponseWriter, r *http.Request) {
		var input registration
		dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8192))
		dec.DisallowUnknownFields()
		if err := dec.Decode(&input); err != nil || dec.Decode(new(any)) != io.EOF {
			status(w, 400, "invalid_request")
			return
		}
		input.Email = strings.ToLower(strings.TrimSpace(input.Email))
		input.Nickname = strings.TrimSpace(input.Nickname)
		addr, err := mail.ParseAddress(input.Email)
		if err != nil || addr.Address != input.Email || len(input.Email) > 254 || len(input.Password) < 12 || len(input.Password) > 128 || input.Nickname == "" || utf8.RuneCountInString(input.Nickname) > 100 {
			status(w, 400, "invalid_input")
			return
		}
		select {
		case slots <- struct{}{}:
			defer func() { <-slots }()
		default:
			status(w, 429, "busy")
			return
		}
		hash, err := passwordHash(input.Password)
		if err != nil {
			status(w, 500, "internal_error")
			return
		}
		tx, err := db.BeginTx(r.Context(), nil)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer tx.Rollback()
		q := store.New(tx)
		result, err := q.CreateUser(r.Context(), store.CreateUserParams{EmailNormalized: input.Email, PasswordHash: hash})
		if err != nil {
			var e *mysql.MySQLError
			if errors.As(err, &e) && e.Number == 1062 {
				status(w, 409, "email_exists")
			} else {
				status(w, 500, "internal_error")
			}
			return
		}
		id, err := result.LastInsertId()
		if err != nil || id <= 0 {
			status(w, 500, "internal_error")
			return
		}
		if err := q.CreateProfile(r.Context(), store.CreateProfileParams{UserID: uint64(id), Nickname: input.Nickname}); err != nil {
			status(w, 500, "internal_error")
			return
		}
		if err := tx.Commit(); err != nil {
			status(w, 500, "internal_error")
			return
		}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(201)
		_ = json.NewEncoder(w).Encode(map[string]string{"id": strconv.FormatInt(id, 10), "email": input.Email, "nickname": input.Nickname})
	}
}
