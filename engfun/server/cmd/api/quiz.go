package main

import (
	"database/sql"
	"errors"
	"net/http"
	"strconv"
)

type quizOption struct {
	ID   string `json:"id"`
	Text string `json:"text"`
}

type quizQuestion struct {
	ID      string       `json:"id"`
	Prompt  string       `json:"prompt"`
	Points  uint32       `json:"points"`
	Options []quizOption `json:"options"`
}

func quizDetail(db *sql.DB, secret []byte) http.HandlerFunc {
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
		var version uint32
		var lessonID string
		err = tx.QueryRowContext(ctx, "SELECT q.version,q.lesson_id FROM quizzes q JOIN lessons l ON l.id=q.lesson_id JOIN courses c ON c.id=l.course_id WHERE q.id=? AND q.status='published' AND c.status='published'", id).Scan(&version, &lessonID)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		rows, err := tx.QueryContext(ctx, "SELECT q.id,q.prompt,q.points,o.id,o.text FROM questions q LEFT JOIN question_options o ON o.question_id=q.id WHERE q.quiz_id=? ORDER BY q.position,q.id,o.position,o.id", id)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		items := make([]quizQuestion, 0)
		for rows.Next() {
			var question quizQuestion
			var optionID, optionText sql.NullString
			if err := rows.Scan(&question.ID, &question.Prompt, &question.Points, &optionID, &optionText); err != nil {
				status(w, 503, "unavailable")
				return
			}
			if len(items) == 0 || items[len(items)-1].ID != question.ID {
				question.Options = make([]quizOption, 0)
				items = append(items, question)
			}
			if optionID.Valid {
				last := &items[len(items)-1]
				last.Options = append(last.Options, quizOption{ID: optionID.String, Text: optionText.String})
			}
		}
		if rows.Err() != nil || rows.Close() != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		catalogJSON(w, map[string]any{"id": strconv.FormatUint(id, 10), "lesson_id": lessonID, "version": version, "questions": items})
	}
}
