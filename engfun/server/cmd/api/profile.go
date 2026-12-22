package main

import (
	"context"
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"strconv"
	"strings"
	"time"
	_ "time/tzdata"
	"unicode/utf8"

	"github.com/golang-jwt/jwt/v5"
)

type sessionClaims struct {
	Family string `json:"sid"`
	jwt.RegisteredClaims
}

func familyAccess(secret []byte, user uint64, family []byte, now time.Time) (string, error) {
	return jwt.NewWithClaims(jwt.SigningMethodHS256, sessionClaims{
		Family: hex.EncodeToString(family),
		RegisteredClaims: jwt.RegisteredClaims{
			Issuer: "engfun", Subject: strconv.FormatUint(user, 10), Audience: jwt.ClaimStrings{"engfun-api"},
			IssuedAt: jwt.NewNumericDate(now), ExpiresAt: jwt.NewNumericDate(now.Add(15 * time.Minute)),
		},
	}).SignedString(secret)
}

func sessionAccess(ctx context.Context, db *sql.DB, secret []byte, user uint64, refresh string) (string, error) {
	hash := sha256.Sum256([]byte(refresh))
	var family []byte
	err := db.QueryRowContext(ctx, "SELECT family_id FROM user_sessions WHERE token_hash=? AND user_id=? AND revoked_at IS NULL", hash[:], user).Scan(&family)
	if err != nil {
		return "", err
	}
	return familyAccess(secret, user, family, time.Now())
}

func authorizedUser(r *http.Request, db *sql.DB, secret []byte) (uint64, error) {
	token, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
	if !ok || len(token) > 4096 {
		return 0, errors.New("invalid authorization")
	}
	claims := &sessionClaims{}
	_, err := jwt.ParseWithClaims(token, claims, func(*jwt.Token) (any, error) {
		return secret, nil
	}, jwt.WithValidMethods([]string{"HS256"}), jwt.WithIssuer("engfun"), jwt.WithAudience("engfun-api"), jwt.WithExpirationRequired())
	if err != nil {
		return 0, err
	}
	id, err := strconv.ParseUint(claims.Subject, 10, 64)
	if err != nil || id == 0 {
		return 0, errors.New("invalid subject")
	}
	family, err := hex.DecodeString(claims.Family)
	if err != nil || len(family) != 16 {
		return 0, errors.New("invalid session")
	}
	var active bool
	err = db.QueryRowContext(r.Context(), "SELECT EXISTS(SELECT 1 FROM user_sessions s JOIN users u ON u.id=s.user_id WHERE s.user_id=? AND s.family_id=? AND s.revoked_at IS NULL AND s.expires_at>UTC_TIMESTAMP(6) AND u.status='active')", id, family).Scan(&active)
	if err != nil || !active {
		return 0, errors.New("inactive session")
	}
	return id, nil
}

func protectedProfile(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		id, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		if r.Method == http.MethodPatch {
			var input struct {
				Nickname string `json:"nickname"`
				Level    string `json:"level"`
				Timezone string `json:"timezone"`
			}
			dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 4096))
			dec.DisallowUnknownFields()
			if err := dec.Decode(&input); err != nil || dec.Decode(new(any)) != io.EOF {
				status(w, 400, "invalid_request")
				return
			}
			input.Nickname = strings.TrimSpace(input.Nickname)
			if input.Nickname == "" || utf8.RuneCountInString(input.Nickname) > 100 || !(input.Level == "A1" || input.Level == "A2" || input.Level == "B1" || input.Level == "B2" || input.Level == "C1" || input.Level == "C2") || input.Timezone == "" || input.Timezone == "Local" {
				status(w, 400, "invalid_input")
				return
			}
			if _, err := time.LoadLocation(input.Timezone); err != nil {
				status(w, 400, "invalid_timezone")
				return
			}
			if _, err := db.ExecContext(r.Context(), "UPDATE user_profiles SET nickname=?,level=?,timezone=? WHERE user_id=?", input.Nickname, input.Level, input.Timezone, id); err != nil {
				status(w, 503, "unavailable")
				return
			}
		}
		var email, nickname, level, zone string
		err = db.QueryRowContext(r.Context(), "SELECT u.email_normalized,p.nickname,p.level,p.timezone FROM users u JOIN user_profiles p ON p.user_id=u.id WHERE u.id=?", id).Scan(&email, &nickname, &level, &zone)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		w.Header().Set("Content-Type", "application/json")
		w.Header().Set("Cache-Control", "no-store")
		_ = json.NewEncoder(w).Encode(map[string]string{"id": strconv.FormatUint(id, 10), "email": email, "nickname": nickname, "level": level, "timezone": zone})
	}
}
