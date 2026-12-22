package main

import (
	"database/sql"
	"encoding/base64"
	"errors"
	"net/http"
	"strconv"
	"strings"
	"unicode/utf8"
)

type wordEntry struct {
	ID      string `json:"id"`
	Lemma   string `json:"lemma"`
	IPA     string `json:"ipa"`
	POS     string `json:"part_of_speech"`
	Meaning string `json:"meaning"`
	Saved   bool   `json:"saved"`
}

func dictionary(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		ctx := r.Context()
		if raw := r.PathValue("id"); raw != "" {
			id, err := strconv.ParseUint(raw, 10, 64)
			if err != nil || id == 0 {
				status(w, 400, "invalid_id")
				return
			}
			tx, err := db.BeginTx(ctx, &sql.TxOptions{Isolation: sql.LevelRepeatableRead, ReadOnly: true})
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			defer tx.Rollback()
			var entry wordEntry
			err = tx.QueryRowContext(ctx, "SELECT w.id,w.lemma,w.ipa,w.part_of_speech,w.meaning,EXISTS(SELECT 1 FROM user_words f WHERE f.word_id=w.id AND f.user_id=?) FROM words w WHERE w.id=?", user, id).Scan(&entry.ID, &entry.Lemma, &entry.IPA, &entry.POS, &entry.Meaning, &entry.Saved)
			if errors.Is(err, sql.ErrNoRows) {
				status(w, 404, "not_found")
				return
			}
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			rows, err := tx.QueryContext(ctx, "SELECT id,en_text,zh_text FROM word_examples WHERE word_id=? ORDER BY id", id)
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			defer rows.Close()
			examples := make([]map[string]string, 0)
			for rows.Next() {
				var eid, en, zh string
				if err := rows.Scan(&eid, &en, &zh); err != nil {
					status(w, 503, "unavailable")
					return
				}
				examples = append(examples, map[string]string{"id": eid, "en_text": en, "zh_text": zh})
			}
			if rows.Err() != nil || rows.Close() != nil || tx.Commit() != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, map[string]any{"word": entry, "examples": examples})
			return
		}
		q := strings.ToLower(strings.TrimSpace(r.URL.Query().Get("q")))
		if utf8.RuneCountInString(q) > 100 {
			status(w, 400, "invalid_query")
			return
		}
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
		prefix := strings.NewReplacer("!", "!!", "%", "!%", "_", "!_").Replace(q) + "%"
		rows, err := db.QueryContext(ctx, "SELECT w.id,w.lemma,w.ipa,w.part_of_speech,w.meaning,EXISTS(SELECT 1 FROM user_words f WHERE f.word_id=w.id AND f.user_id=?) FROM words w WHERE w.id>? AND w.normalized_lemma LIKE ? ESCAPE '!' ORDER BY w.id LIMIT ?", user, cursor, prefix, limit+1)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		items := make([]wordEntry, 0)
		for rows.Next() {
			var entry wordEntry
			if err := rows.Scan(&entry.ID, &entry.Lemma, &entry.IPA, &entry.POS, &entry.Meaning, &entry.Saved); err != nil {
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
	}
}
