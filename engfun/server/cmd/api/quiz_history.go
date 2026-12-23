package main

import (
	"database/sql"
	"encoding/base64"
	"errors"
	"net/http"
	"strconv"
	"time"
)

type quizHistoryItem struct {
	ID        string    `json:"id"`
	QuizID    string    `json:"quiz_id"`
	Score     uint32    `json:"score"`
	MaxScore  uint32    `json:"max_score"`
	Submitted time.Time `json:"submitted_at"`
}

func quizHistory(db *sql.DB, secret []byte) http.HandlerFunc {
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
			var item quizHistoryItem
			err = tx.QueryRowContext(ctx, "SELECT id,quiz_id,score,max_score,submitted_at FROM quiz_attempts WHERE id=? AND user_id=?", id, user).Scan(&item.ID, &item.QuizID, &item.Score, &item.MaxScore, &item.Submitted)
			if errors.Is(err, sql.ErrNoRows) {
				status(w, 404, "not_found")
				return
			}
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			item.Submitted = item.Submitted.UTC()
			rows, err := tx.QueryContext(ctx, "SELECT question_id,option_id,awarded_points FROM quiz_answers WHERE attempt_id=? ORDER BY question_id", id)
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			defer rows.Close()
			type answer struct {
				Question string `json:"question_id"`
				Option   string `json:"option_id"`
				Points   uint32 `json:"awarded_points"`
			}
			answers := make([]answer, 0)
			for rows.Next() {
				var a answer
				if rows.Scan(&a.Question, &a.Option, &a.Points) != nil {
					status(w, 503, "unavailable")
					return
				}
				answers = append(answers, a)
			}
			if rows.Err() != nil || rows.Close() != nil || tx.Commit() != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, map[string]any{"attempt": item, "answers": answers})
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
		rows, err := db.QueryContext(ctx, "SELECT id,quiz_id,score,max_score,submitted_at FROM quiz_attempts WHERE user_id=? AND (?=0 OR id<?) ORDER BY id DESC LIMIT ?", user, cursor, cursor, limit+1)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		items := make([]quizHistoryItem, 0)
		for rows.Next() {
			var item quizHistoryItem
			if rows.Scan(&item.ID, &item.QuizID, &item.Score, &item.MaxScore, &item.Submitted) != nil {
				status(w, 503, "unavailable")
				return
			}
			item.Submitted = item.Submitted.UTC()
			items = append(items, item)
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
