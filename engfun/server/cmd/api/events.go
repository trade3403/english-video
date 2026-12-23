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

type eventInput struct {
	RequestID string    `json:"request_id"`
	Kind      string    `json:"kind"`
	LessonID  *string   `json:"lesson_id"`
	Duration  uint32    `json:"duration_seconds"`
	Occurred  time.Time `json:"occurred_at"`
}

func learningEvent(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		var in eventInput
		dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 4096))
		dec.DisallowUnknownFields()
		if dec.Decode(&in) != nil || dec.Decode(new(any)) != io.EOF || len(in.RequestID) == 0 || len(in.RequestID) > 64 || in.Duration > 14400 || in.Occurred.IsZero() {
			status(w, 400, "invalid_event")
			return
		}
		for _, c := range in.RequestID {
			if !(c >= 'a' && c <= 'z' || c >= '0' && c <= '9' || c == '-' || c == '_') {
				status(w, 400, "invalid_event")
				return
			}
		}
		if in.Kind != "study" && in.Kind != "lesson_completed" || in.Kind == "study" && in.Duration == 0 || in.Kind == "lesson_completed" && in.LessonID == nil {
			status(w, 400, "invalid_event")
			return
		}
		var lesson any
		var lessonKey string
		if in.LessonID != nil {
			id, err := strconv.ParseUint(*in.LessonID, 10, 64)
			if err != nil || id == 0 || strconv.FormatUint(id, 10) != *in.LessonID {
				status(w, 400, "invalid_lesson")
				return
			}
			lesson, lessonKey = id, *in.LessonID
		}
		in.Occurred = in.Occurred.UTC().Truncate(time.Microsecond)
		ctx := r.Context()
		tx, err := db.BeginTx(ctx, nil)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer tx.Rollback()
		var locked uint64
		if err := tx.QueryRowContext(ctx, "SELECT id FROM users WHERE id=? FOR UPDATE", user).Scan(&locked); err != nil {
			status(w, 503, "unavailable")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		var priorID string
		var priorKind string
		var priorLesson sql.NullString
		var priorDuration uint32
		var priorTime time.Time
		err = tx.QueryRowContext(ctx, "SELECT id,kind,lesson_id,duration_seconds,occurred_at FROM learning_events WHERE user_id=? AND request_id=?", user, in.RequestID).Scan(&priorID, &priorKind, &priorLesson, &priorDuration, &priorTime)
		if err == nil {
			if priorKind != in.Kind || priorLesson.String != lessonKey || priorDuration != in.Duration || !priorTime.Equal(in.Occurred) {
				status(w, 409, "request_conflict")
				return
			}
			if tx.Commit() != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, map[string]any{"event_id": priorID, "accepted": true})
			return
		}
		if !errors.Is(err, sql.ErrNoRows) {
			status(w, 503, "unavailable")
			return
		}
		now := time.Now().UTC()
		if in.Occurred.Before(now.AddDate(0, 0, -30)) || in.Occurred.After(now.Add(5*time.Minute)) {
			status(w, 400, "invalid_event_time")
			return
		}
		if lesson != nil {
			var found uint64
			err := tx.QueryRowContext(ctx, "SELECT l.id FROM lessons l JOIN courses c ON c.id=l.course_id WHERE l.id=? AND c.status='published' FOR SHARE", lesson).Scan(&found)
			if errors.Is(err, sql.ErrNoRows) {
				status(w, 404, "not_found")
				return
			}
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
		}
		var zone string
		if err := tx.QueryRowContext(ctx, "SELECT timezone FROM user_profiles WHERE user_id=? FOR SHARE", user).Scan(&zone); err != nil {
			status(w, 503, "unavailable")
			return
		}
		loc, err := time.LoadLocation(zone)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		date := in.Occurred.In(loc).Format("2006-01-02")
		result, err := tx.ExecContext(ctx, "INSERT INTO learning_events(user_id,request_id,kind,lesson_id,duration_seconds,occurred_at) VALUES (?,?,?,?,?,?)", user, in.RequestID, in.Kind, lesson, in.Duration, in.Occurred)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		id, err := result.LastInsertId()
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		completed := 0
		if in.Kind == "lesson_completed" {
			completed = 1
		}
		if _, err := tx.ExecContext(ctx, "INSERT INTO daily_statistics(user_id,local_date,seconds,completed_count) VALUES (?,?,?,?) ON DUPLICATE KEY UPDATE seconds=seconds+?,completed_count=completed_count+?", user, date, in.Duration, completed, in.Duration, completed); err != nil {
			status(w, 503, "unavailable")
			return
		}
		if tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		catalogJSON(w, map[string]any{"event_id": strconv.FormatInt(id, 10), "accepted": true})
	}
}
