package main

import (
	"crypto/subtle"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/trade3403/english-video/engfun/server/internal/store"
	"golang.org/x/crypto/argon2"
)

func verifyPassword(password, encoded string) bool {
	p := strings.Split(encoded, "$")
	if len(p) != 6 || p[1] != "argon2id" || p[2] != "v=19" || p[3] != "m=65536,t=3,p=2" {
		return false
	}
	salt, err := base64.RawStdEncoding.DecodeString(p[4])
	if err != nil || len(salt) != 16 {
		return false
	}
	want, err := base64.RawStdEncoding.DecodeString(p[5])
	if err != nil || len(want) != 32 {
		return false
	}
	got := argon2.IDKey([]byte(password), salt, 3, 64*1024, 2, 32)
	return subtle.ConstantTimeCompare(got, want) == 1
}

func accessToken(secret []byte, id uint64, now time.Time) (string, error) {
	return jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.RegisteredClaims{
		Issuer:    "engfun",
		Subject:   strconv.FormatUint(id, 10),
		Audience:  jwt.ClaimStrings{"engfun-api"},
		IssuedAt:  jwt.NewNumericDate(now),
		ExpiresAt: jwt.NewNumericDate(now.Add(15 * time.Minute)),
	}).SignedString(secret)
}

func parseAccess(secret []byte, token string, now time.Time) (uint64, error) {
	claims := &jwt.RegisteredClaims{}
	_, err := jwt.ParseWithClaims(token, claims, func(*jwt.Token) (any, error) {
		return secret, nil
	}, jwt.WithValidMethods([]string{"HS256"}), jwt.WithIssuer("engfun"), jwt.WithAudience("engfun-api"), jwt.WithExpirationRequired(), jwt.WithTimeFunc(func() time.Time { return now }))
	if err != nil {
		return 0, err
	}
	id, err := strconv.ParseUint(claims.Subject, 10, 64)
	if err != nil || id == 0 {
		return 0, errors.New("invalid subject")
	}
	return id, nil
}

func login(db *sql.DB, secret []byte) http.HandlerFunc {
	slots := make(chan struct{}, 2)
	return func(w http.ResponseWriter, r *http.Request) {
		var input struct {
			Email    string `json:"email"`
			Password string `json:"password"`
		}
		dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8192))
		dec.DisallowUnknownFields()
		if err := dec.Decode(&input); err != nil || dec.Decode(new(any)) != io.EOF || len(input.Password) > 128 || len(input.Email) > 254 {
			status(w, 400, "invalid_request")
			return
		}
		select {
		case slots <- struct{}{}:
			defer func() { <-slots }()
		default:
			status(w, 429, "busy")
			return
		}
		user, err := store.New(db).GetUserByEmail(r.Context(), strings.ToLower(strings.TrimSpace(input.Email)))
		if err != nil && !errors.Is(err, sql.ErrNoRows) {
			status(w, 503, "unavailable")
			return
		}
		if errors.Is(err, sql.ErrNoRows) {
			_ = verifyPassword(input.Password, "$argon2id$v=19$m=65536,t=3,p=2$AAAAAAAAAAAAAAAAAAAAAA$AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA")
			status(w, 401, "invalid_credentials")
			return
		}
		if !verifyPassword(input.Password, user.PasswordHash) || string(user.Status) != "active" {
			status(w, 401, "invalid_credentials")
			return
		}
		token, err := accessToken(secret, user.ID, time.Now())
		if err != nil {
			status(w, 500, "internal_error")
			return
		}
		refreshToken, err := newSession(r.Context(), db, user.ID)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		token, err = sessionAccess(r.Context(), db, secret, user.ID, refreshToken)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		writeTokens(w, token, refreshToken)
	}
}
