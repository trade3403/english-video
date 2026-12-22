package main

import (
	"database/sql"
	"errors"
	"net/http"
	"strconv"
)

type grammarRule struct {
	ID       string `json:"id"`
	Position uint32 `json:"position"`
	Rule     string `json:"rule_text"`
	Example  string `json:"example"`
}

func grammar(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if _, err := authorizedUser(r, db, secret); err != nil {
			status(w, 401, "unauthorized")
			return
		}
		id, err := strconv.ParseUint(r.PathValue("id"), 10, 64)
		if err != nil || id == 0 {
			status(w, 400, "invalid_id")
			return
		}
		ctx := r.Context()
		tx, err := db.BeginTx(ctx, &sql.TxOptions{Isolation: sql.LevelRepeatableRead, ReadOnly: true})
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer tx.Rollback()
		var title, courseID, level, explanation string
		err = tx.QueryRowContext(ctx, "SELECT l.title,c.id,c.level,g.explanation FROM grammar_lessons g JOIN lessons l ON l.id=g.lesson_id JOIN courses c ON c.id=l.course_id WHERE g.lesson_id=? AND l.kind='grammar' AND c.status='published'", id).Scan(&title, &courseID, &level, &explanation)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		rows, err := tx.QueryContext(ctx, "SELECT id,position,rule_text,example FROM grammar_rules WHERE lesson_id=? ORDER BY position", id)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		items := make([]grammarRule, 0)
		for rows.Next() {
			var rule grammarRule
			if err := rows.Scan(&rule.ID, &rule.Position, &rule.Rule, &rule.Example); err != nil {
				status(w, 503, "unavailable")
				return
			}
			items = append(items, rule)
		}
		if rows.Err() != nil || rows.Close() != nil {
			status(w, 503, "unavailable")
			return
		}
		var quizID string
		var quiz any
		err = tx.QueryRowContext(ctx, "SELECT id FROM quizzes WHERE lesson_id=? AND status='published' ORDER BY version DESC,id DESC LIMIT 1", id).Scan(&quizID)
		if err == nil {
			quiz = quizID
		} else if !errors.Is(err, sql.ErrNoRows) {
			status(w, 503, "unavailable")
			return
		}
		if err := tx.Commit(); err != nil {
			status(w, 503, "unavailable")
			return
		}
		catalogJSON(w, map[string]any{"id": strconv.FormatUint(id, 10), "course_id": courseID, "title": title, "level": level, "explanation": explanation, "rules": items, "quiz_id": quiz})
	}
}
