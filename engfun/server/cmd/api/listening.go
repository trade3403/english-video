package main

import (
	"database/sql"
	"errors"
	"net/http"
	"strconv"
)

func listening(db *sql.DB, secret []byte) http.HandlerFunc {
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
		var title, courseID, mime, license, level string
		var duration uint64
		err = tx.QueryRowContext(ctx, "SELECT l.title,c.id,c.level,m.mime,m.license,m.duration_ms FROM listening_lessons a JOIN lessons l ON l.id=a.lesson_id JOIN courses c ON c.id=l.course_id JOIN media_assets m ON m.id=a.asset_id WHERE a.lesson_id=? AND l.kind='listening' AND c.status='published'", id).Scan(&title, &courseID, &level, &mime, &license, &duration)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		rows, err := tx.QueryContext(ctx, "SELECT id,position,start_ms,end_ms,en_text,zh_text FROM subtitle_cues WHERE lesson_id=? ORDER BY position", id)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		items := make([]subtitleCue, 0)
		for rows.Next() {
			var cue subtitleCue
			if err := rows.Scan(&cue.ID, &cue.Position, &cue.StartMS, &cue.EndMS, &cue.English, &cue.Chinese); err != nil {
				status(w, 503, "unavailable")
				return
			}
			items = append(items, cue)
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
		catalogJSON(w, map[string]any{"id": strconv.FormatUint(id, 10), "course_id": courseID, "title": title, "level": level, "mime": mime, "license": license, "duration_ms": duration, "audio_url": nil, "media_status": "unavailable", "transcript": items, "quiz_id": quiz})
	}
}
