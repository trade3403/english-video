package main

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"time"
)

func randomRefresh() (string, [32]byte, error) {
	raw := make([]byte, 32)
	_, err := rand.Read(raw)
	token := base64.RawURLEncoding.EncodeToString(raw)
	return token, sha256.Sum256([]byte(token)), err
}

func newSession(ctx context.Context, db *sql.DB, user uint64) (string, error) {
	token, hash, err := randomRefresh()
	if err != nil {
		return "", err
	}
	family := make([]byte, 16)
	if _, err := rand.Read(family); err != nil {
		return "", err
	}
	_, err = db.ExecContext(ctx, "INSERT INTO user_sessions(user_id,token_hash,family_id,expires_at) VALUES (?,?,?,?)", user, hash[:], family, time.Now().UTC().Add(30*24*time.Hour))
	return token, err
}

func readRefresh(w http.ResponseWriter, r *http.Request) ([32]byte, bool) {
	var input struct {
		Token string `json:"refresh_token"`
	}
	dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 4096))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&input); err != nil || dec.Decode(new(any)) != io.EOF {
		status(w, 400, "invalid_request")
		return [32]byte{}, false
	}
	raw, err := base64.RawURLEncoding.DecodeString(input.Token)
	if err != nil || len(raw) != 32 || base64.RawURLEncoding.EncodeToString(raw) != input.Token {
		status(w, 400, "invalid_request")
		return [32]byte{}, false
	}
	return sha256.Sum256([]byte(input.Token)), true
}

func writeTokens(w http.ResponseWriter, access, refresh string) {
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Cache-Control", "no-store")
	_ = json.NewEncoder(w).Encode(map[string]any{"access_token": access, "refresh_token": refresh, "token_type": "Bearer", "expires_in": 900})
}

func refresh(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		hash, ok := readRefresh(w, r)
		if !ok {
			return
		}
		ctx := r.Context()
		tx, err := db.BeginTx(ctx, nil)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer tx.Rollback()
		var user uint64
		var family []byte
		var expiry time.Time
		var revoked sql.NullTime
		var state string
		err = tx.QueryRowContext(ctx, "SELECT s.user_id,s.family_id,s.expires_at,s.revoked_at,u.status FROM user_sessions s JOIN users u ON u.id=s.user_id WHERE s.token_hash=? FOR UPDATE", hash[:]).Scan(&user, &family, &expiry, &revoked, &state)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 401, "invalid_session")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		now := time.Now().UTC()
		if revoked.Valid || !expiry.After(now) || state != "active" {
			if _, err := tx.ExecContext(ctx, "UPDATE user_sessions SET revoked_at=COALESCE(revoked_at,?) WHERE user_id=? AND family_id=?", now, user, family); err != nil || tx.Commit() != nil {
				status(w, 503, "unavailable")
				return
			}
			status(w, 401, "invalid_session")
			return
		}
		next, nextHash, err := randomRefresh()
		if err != nil {
			status(w, 500, "internal_error")
			return
		}
		access, err := familyAccess(secret, user, family, now)
		if err != nil {
			status(w, 500, "internal_error")
			return
		}
		if _, err := tx.ExecContext(ctx, "UPDATE user_sessions SET revoked_at=? WHERE token_hash=?", now, hash[:]); err != nil {
			status(w, 503, "unavailable")
			return
		}
		if _, err := tx.ExecContext(ctx, "INSERT INTO user_sessions(user_id,token_hash,family_id,expires_at) VALUES (?,?,?,?)", user, nextHash[:], family, expiry); err != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		writeTokens(w, access, next)
	}
}

func logout(db *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		hash, ok := readRefresh(w, r)
		if !ok {
			return
		}
		_, err := db.ExecContext(r.Context(), "UPDATE user_sessions s JOIN user_sessions origin ON s.user_id=origin.user_id AND s.family_id=origin.family_id SET s.revoked_at=COALESCE(s.revoked_at,UTC_TIMESTAMP(6)) WHERE origin.token_hash=?", hash[:])
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		w.WriteHeader(http.StatusNoContent)
	}
}
