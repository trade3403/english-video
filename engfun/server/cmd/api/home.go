package main

import (
	"database/sql"
	"errors"
	"net/http"
	"time"
)

func homeSummary(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		ctx := r.Context()
		tx, err := db.BeginTx(ctx, &sql.TxOptions{Isolation: sql.LevelRepeatableRead, ReadOnly: true})
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer tx.Rollback()
		var level, zone string
		err = tx.QueryRowContext(ctx, "SELECT level,timezone FROM user_profiles WHERE user_id=?", user).Scan(&level, &zone)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		location, err := time.LoadLocation(zone)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		date := time.Now().In(location).Format("2006-01-02")
		var target uint32
		var goal any
		err = tx.QueryRowContext(ctx, "SELECT target_minutes FROM study_plans WHERE user_id=? AND local_date=?", user, date).Scan(&target)
		if err == nil {
			goal = target
		} else if !errors.Is(err, sql.ErrNoRows) {
			status(w, 503, "unavailable")
			return
		}
		var seconds uint64
		var completed uint32
		err = tx.QueryRowContext(ctx, "SELECT seconds,completed_count FROM daily_statistics WHERE user_id=? AND local_date=?", user, date).Scan(&seconds, &completed)
		if err != nil && !errors.Is(err, sql.ErrNoRows) {
			status(w, 503, "unavailable")
			return
		}
		rows, err := tx.QueryContext(ctx, "SELECT id,category_id,title,level,version FROM courses WHERE status='published' ORDER BY (level=?) DESC,id DESC LIMIT 8", level)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		items := make([]courseItem, 0)
		for rows.Next() {
			var c courseItem
			if err := rows.Scan(&c.ID, &c.Category, &c.Title, &c.Level, &c.Version); err != nil {
				status(w, 503, "unavailable")
				return
			}
			items = append(items, c)
		}
		if rows.Err() != nil || rows.Close() != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		catalogJSON(w, map[string]any{"recommendations": items, "daily_goal": map[string]any{"local_date": date, "timezone": zone, "target_minutes": goal, "studied_seconds": seconds, "completed_count": completed}})
	}
}
