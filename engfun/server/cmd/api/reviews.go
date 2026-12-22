package main

import (
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"strconv"
	"time"
)

type reviewCursor struct {
	Due time.Time `json:"due"`
	ID  string    `json:"id"`
}

type dueCard struct {
	Word         wordEntry `json:"word"`
	Due          time.Time `json:"due_at"`
	IntervalDays uint32    `json:"interval_days"`
	Repetitions  uint32    `json:"repetitions"`
	Version      uint32    `json:"version"`
}

func dueReviews(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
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
		var cursorID uint64
		cursorDue := time.Date(1000, 1, 1, 0, 0, 0, 0, time.UTC)
		if raw := r.URL.Query().Get("cursor"); raw != "" {
			decoded, err := base64.RawURLEncoding.DecodeString(raw)
			var cursor reviewCursor
			if err != nil || json.Unmarshal(decoded, &cursor) != nil {
				status(w, 400, "invalid_cursor")
				return
			}
			cursorID, err = strconv.ParseUint(cursor.ID, 10, 64)
			if err != nil || cursorID == 0 || cursor.Due.Year() < 1000 || cursor.Due.Year() > 9999 {
				status(w, 400, "invalid_cursor")
				return
			}
			cursorDue = cursor.Due.UTC()
		}
		rows, err := db.QueryContext(r.Context(), "SELECT w.id,w.lemma,w.ipa,w.part_of_speech,w.meaning,c.due_at,c.interval_days,c.repetitions,c.version FROM review_cards c JOIN words w ON w.id=c.word_id WHERE c.user_id=? AND c.due_at<=UTC_TIMESTAMP(6) AND (c.due_at>? OR (c.due_at=? AND c.word_id>?)) ORDER BY c.due_at,c.word_id LIMIT ?", user, cursorDue, cursorDue, cursorID, limit+1)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		items := make([]dueCard, 0)
		for rows.Next() {
			var card dueCard
			card.Word.Saved = true
			if err := rows.Scan(&card.Word.ID, &card.Word.Lemma, &card.Word.IPA, &card.Word.POS, &card.Word.Meaning, &card.Due, &card.IntervalDays, &card.Repetitions, &card.Version); err != nil {
				status(w, 503, "unavailable")
				return
			}
			card.Due = card.Due.UTC()
			items = append(items, card)
		}
		if rows.Err() != nil {
			status(w, 503, "unavailable")
			return
		}
		next := ""
		if len(items) > limit {
			items = items[:limit]
			last := items[len(items)-1]
			data, err := json.Marshal(reviewCursor{Due: last.Due, ID: last.Word.ID})
			if err != nil {
				status(w, 500, "internal_error")
				return
			}
			next = base64.RawURLEncoding.EncodeToString(data)
		}
		w.Header().Set("Cache-Control", "no-store")
		catalogJSON(w, map[string]any{"items": items, "next_cursor": next})
	}
}
