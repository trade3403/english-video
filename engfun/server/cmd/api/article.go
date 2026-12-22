package main

import (
	"database/sql"
	"errors"
	"net/http"
	"strconv"
)

type articleParagraph struct {
	ID       string `json:"id"`
	Position uint32 `json:"position"`
	English  string `json:"en_text"`
	Chinese  string `json:"zh_text"`
}

func article(db *sql.DB, secret []byte) http.HandlerFunc {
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
		var title, source, license, courseID, level string
		err = tx.QueryRowContext(ctx, "SELECT a.title,a.source_url,a.license,c.id,c.level FROM articles a JOIN lessons l ON l.id=a.lesson_id JOIN courses c ON c.id=l.course_id WHERE a.lesson_id=? AND l.kind='reading' AND c.status='published'", id).Scan(&title, &source, &license, &courseID, &level)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		rows, err := tx.QueryContext(ctx, "SELECT id,position,en_text,zh_text FROM article_paragraphs WHERE lesson_id=? ORDER BY position", id)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		items := make([]articleParagraph, 0)
		for rows.Next() {
			var p articleParagraph
			if err := rows.Scan(&p.ID, &p.Position, &p.English, &p.Chinese); err != nil {
				status(w, 503, "unavailable")
				return
			}
			items = append(items, p)
		}
		if rows.Err() != nil || rows.Close() != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		catalogJSON(w, map[string]any{"id": strconv.FormatUint(id, 10), "course_id": courseID, "title": title, "level": level, "source_url": source, "license": license, "paragraphs": items})
	}
}
