package main

import (
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"strconv"
	"time"
)

type planTask struct {
	ID        string `json:"id"`
	Kind      string `json:"kind"`
	Completed bool   `json:"completed"`
}

func studyPlan(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		ctx := r.Context()
		tx, err := db.BeginTx(ctx, nil)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer tx.Rollback()
		var zone string
		if err := tx.QueryRowContext(ctx, "SELECT timezone FROM user_profiles WHERE user_id=? FOR UPDATE", user).Scan(&zone); err != nil {
			status(w, 503, "unavailable")
			return
		}
		loc, err := time.LoadLocation(zone)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		date := time.Now().In(loc).Format("2006-01-02")
		var planID uint64
		var goal uint32
		if r.Method == http.MethodPut && r.PathValue("id") == "" {
			var in struct {
				Target uint32 `json:"target_minutes"`
			}
			dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 4096))
			dec.DisallowUnknownFields()
			if dec.Decode(&in) != nil || dec.Decode(new(any)) != io.EOF || in.Target < 1 || in.Target > 480 {
				status(w, 400, "invalid_goal")
				return
			}
			if _, err := tx.ExecContext(ctx, "INSERT INTO study_plans(user_id,local_date,timezone,target_minutes) VALUES (?,?,?,?) ON DUPLICATE KEY UPDATE target_minutes=?", user, date, zone, in.Target, in.Target); err != nil {
				status(w, 503, "unavailable")
				return
			}
		}
		err = tx.QueryRowContext(ctx, "SELECT id,target_minutes FROM study_plans WHERE user_id=? AND local_date=? FOR UPDATE", user, date).Scan(&planID, &goal)
		if errors.Is(err, sql.ErrNoRows) {
			if r.Method != http.MethodGet {
				status(w, 404, "not_found")
				return
			}
			catalogJSON(w, map[string]any{"local_date": date, "timezone": zone, "target_minutes": nil, "tasks": []planTask{}})
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		if r.Method == http.MethodPut && r.PathValue("id") == "" {
			for _, kind := range []string{"vocabulary", "listening", "reading", "speaking"} {
				if _, err := tx.ExecContext(ctx, "INSERT INTO study_tasks(plan_id,kind) VALUES (?,?) ON DUPLICATE KEY UPDATE kind=kind", planID, kind); err != nil {
					status(w, 503, "unavailable")
					return
				}
			}
		}
		if raw := r.PathValue("id"); raw != "" {
			id, err := strconv.ParseUint(raw, 10, 64)
			var in struct {
				Completed *bool `json:"completed"`
			}
			dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 4096))
			dec.DisallowUnknownFields()
			if err != nil || id == 0 || dec.Decode(&in) != nil || dec.Decode(new(any)) != io.EOF || in.Completed == nil {
				status(w, 400, "invalid_task")
				return
			}
			var task planTask
			err = tx.QueryRowContext(ctx, "SELECT id,kind,completed_at IS NOT NULL FROM study_tasks WHERE id=? AND plan_id=? FOR UPDATE", id, planID).Scan(&task.ID, &task.Kind, &task.Completed)
			if errors.Is(err, sql.ErrNoRows) {
				status(w, 404, "not_found")
				return
			}
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			if task.Completed != *in.Completed {
				if _, err := tx.ExecContext(ctx, "UPDATE study_tasks SET completed_at=IF(?,UTC_TIMESTAMP(6),NULL) WHERE id=? AND plan_id=?", *in.Completed, id, planID); err != nil {
					status(w, 503, "unavailable")
					return
				}
			}
			task.Completed = *in.Completed
			if tx.Commit() != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, task)
			return
		}
		rows, err := tx.QueryContext(ctx, "SELECT id,kind,completed_at IS NOT NULL FROM study_tasks WHERE plan_id=? ORDER BY id", planID)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		tasks := make([]planTask, 0)
		for rows.Next() {
			var task planTask
			if rows.Scan(&task.ID, &task.Kind, &task.Completed) != nil {
				status(w, 503, "unavailable")
				return
			}
			tasks = append(tasks, task)
		}
		if rows.Err() != nil || rows.Close() != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		catalogJSON(w, map[string]any{"id": strconv.FormatUint(planID, 10), "local_date": date, "timezone": zone, "target_minutes": goal, "tasks": tasks})
	}
}
