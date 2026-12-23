package main

import (
	"database/sql"
	"net/http"
	"time"
)

type dailyLearning struct {
	Date      string `json:"local_date"`
	Seconds   uint64 `json:"seconds"`
	Completed uint64 `json:"completed_count"`
}

func learningStatistics(db *sql.DB, secret []byte) http.HandlerFunc {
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
		var zone string
		if tx.QueryRowContext(ctx, "SELECT timezone FROM user_profiles WHERE user_id=?", user).Scan(&zone) != nil {
			status(w, 503, "unavailable")
			return
		}
		loc, err := time.LoadLocation(zone)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		const layout = "2006-01-02"
		today, _ := time.Parse(layout, time.Now().In(loc).Format(layout))
		from, to := today.AddDate(0, 0, -6), today
		for key, dst := range map[string]*time.Time{"from": &from, "to": &to} {
			if raw := r.URL.Query().Get(key); raw != "" {
				parsed, err := time.Parse(layout, raw)
				if err != nil || parsed.Format(layout) != raw {
					status(w, 400, "invalid_date")
					return
				}
				*dst = parsed
			}
		}
		if from.After(to) || to.After(today) || to.Sub(from) > 365*24*time.Hour {
			status(w, 400, "invalid_range")
			return
		}
		rows, err := tx.QueryContext(ctx, "SELECT DATE_FORMAT(local_date,'%Y-%m-%d'),seconds,completed_count FROM daily_statistics WHERE user_id=? AND local_date BETWEEN ? AND ? ORDER BY local_date", user, from.Format(layout), to.Format(layout))
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		found := make(map[string]dailyLearning)
		for rows.Next() {
			var d dailyLearning
			if rows.Scan(&d.Date, &d.Seconds, &d.Completed) != nil {
				status(w, 503, "unavailable")
				return
			}
			found[d.Date] = d
		}
		if rows.Err() != nil || rows.Close() != nil {
			status(w, 503, "unavailable")
			return
		}
		daily := make([]dailyLearning, 0)
		var rangeSeconds, rangeCompleted uint64
		for day := from; !day.After(to); day = day.AddDate(0, 0, 1) {
			key := day.Format(layout)
			d := found[key]
			d.Date = key
			daily = append(daily, d)
			rangeSeconds += d.Seconds
			rangeCompleted += d.Completed
		}
		var totalSeconds, totalCompleted uint64
		if tx.QueryRowContext(ctx, "SELECT COALESCE(SUM(seconds),0),COALESCE(SUM(completed_count),0) FROM daily_statistics WHERE user_id=?", user).Scan(&totalSeconds, &totalCompleted) != nil {
			status(w, 503, "unavailable")
			return
		}
		active, err := tx.QueryContext(ctx, "SELECT DATE_FORMAT(local_date,'%Y-%m-%d') FROM daily_statistics WHERE user_id=? AND local_date<=? AND (seconds>0 OR completed_count>0) ORDER BY local_date DESC", user, today.Format(layout))
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer active.Close()
		streak := 0
		expected := today
		for active.Next() {
			var date string
			if active.Scan(&date) != nil {
				status(w, 503, "unavailable")
				return
			}
			if streak == 0 && date == today.AddDate(0, 0, -1).Format(layout) {
				expected = today.AddDate(0, 0, -1)
			}
			if date != expected.Format(layout) {
				break
			}
			streak++
			expected = expected.AddDate(0, 0, -1)
		}
		if active.Err() != nil || active.Close() != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		catalogJSON(w, map[string]any{"from": from.Format(layout), "to": to.Format(layout), "timezone": zone, "daily": daily, "range_seconds": rangeSeconds, "range_completed_count": rangeCompleted, "total_seconds": totalSeconds, "total_completed_count": totalCompleted, "streak_days": streak})
	}
}
