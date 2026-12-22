package main

import (
	"database/sql"
	"encoding/base64"
	"errors"
	"net/http"
	"strconv"
)

func favorites(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		ctx := r.Context()
		if r.Method == http.MethodGet {
			limit := 20
			if raw := r.URL.Query().Get("limit"); raw != "" {
				limit, err = strconv.Atoi(raw)
				if err != nil || limit < 1 || limit > 100 {
					status(w, 400, "invalid_limit")
					return
				}
			}
			var cursor uint64
			if raw := r.URL.Query().Get("cursor"); raw != "" {
				decoded, err := base64.RawURLEncoding.DecodeString(raw)
				if err != nil {
					status(w, 400, "invalid_cursor")
					return
				}
				cursor, err = strconv.ParseUint(string(decoded), 10, 64)
				if err != nil || cursor == 0 {
					status(w, 400, "invalid_cursor")
					return
				}
			}
			rows, err := db.QueryContext(ctx, "SELECT w.id,w.lemma,w.ipa,w.part_of_speech,w.meaning FROM user_words f JOIN words w ON w.id=f.word_id WHERE f.user_id=? AND f.word_id>? ORDER BY f.word_id LIMIT ?", user, cursor, limit+1)
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			defer rows.Close()
			items := make([]wordEntry, 0)
			for rows.Next() {
				entry := wordEntry{Saved: true}
				if err := rows.Scan(&entry.ID, &entry.Lemma, &entry.IPA, &entry.POS, &entry.Meaning); err != nil {
					status(w, 503, "unavailable")
					return
				}
				items = append(items, entry)
			}
			if rows.Err() != nil {
				status(w, 503, "unavailable")
				return
			}
			next := ""
			if len(items) > limit {
				items = items[:limit]
				next = base64.RawURLEncoding.EncodeToString([]byte(items[len(items)-1].ID))
			}
			catalogJSON(w, map[string]any{"items": items, "next_cursor": next})
			return
		}
		id, err := strconv.ParseUint(r.PathValue("id"), 10, 64)
		if err != nil || id == 0 {
			status(w, 400, "invalid_id")
			return
		}
		if r.Method == http.MethodDelete {
			if _, err := db.ExecContext(ctx, "DELETE FROM user_words WHERE user_id=? AND word_id=?", user, id); err != nil {
				status(w, 503, "unavailable")
				return
			}
			w.WriteHeader(http.StatusNoContent)
			return
		}
		tx, err := db.BeginTx(ctx, nil)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer tx.Rollback()
		var exists uint64
		err = tx.QueryRowContext(ctx, "SELECT id FROM words WHERE id=? FOR SHARE", id).Scan(&exists)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		if _, err := tx.ExecContext(ctx, "INSERT INTO user_words(user_id,word_id) VALUES (?,?) ON DUPLICATE KEY UPDATE saved_at=saved_at", user, id); err != nil {
			status(w, 503, "unavailable")
			return
		}
		if _, err := tx.ExecContext(ctx, "INSERT INTO review_cards(user_id,word_id,due_at) VALUES (?,?,UTC_TIMESTAMP(6)) ON DUPLICATE KEY UPDATE version=version", user, id); err != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		w.WriteHeader(http.StatusNoContent)
	}
}
