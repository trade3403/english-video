package main

import (
	"database/sql"
	"errors"
	"net/http"
	"strconv"
)

type subtitleCue struct {
	ID       string `json:"id"`
	Position uint32 `json:"position"`
	StartMS  uint64 `json:"start_ms"`
	EndMS    uint64 `json:"end_ms"`
	English  string `json:"en_text"`
	Chinese  string `json:"zh_text"`
}

func video(db *sql.DB, secret []byte, subtitles bool) http.HandlerFunc {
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
		var title, courseID, mime, license string
		var duration uint64
		err = tx.QueryRowContext(ctx, "SELECT l.title,c.id,m.mime,m.license,m.duration_ms FROM videos v JOIN lessons l ON l.id=v.lesson_id JOIN courses c ON c.id=l.course_id JOIN media_assets m ON m.id=v.asset_id WHERE v.lesson_id=? AND l.kind='video' AND c.status='published'", id).Scan(&title, &courseID, &mime, &license, &duration)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		if !subtitles {
			if err := tx.Commit(); err != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, map[string]any{"id": strconv.FormatUint(id, 10), "course_id": courseID, "title": title, "mime": mime, "license": license, "duration_ms": duration, "media_url": nil, "media_status": "unavailable"})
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
		if rows.Err() != nil || rows.Close() != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		catalogJSON(w, map[string]any{"video_id": strconv.FormatUint(id, 10), "items": items})
	}
}
