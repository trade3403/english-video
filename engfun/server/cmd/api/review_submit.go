package main

import (
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"strconv"
	"strings"
	"time"
)

type reviewInput struct {
	RequestID string `json:"request_id"`
	WordID    string `json:"word_id"`
	Grade     *int   `json:"grade"`
	Version   uint32 `json:"version"`
}

func submitReview(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		var in reviewInput
		dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 4096))
		dec.DisallowUnknownFields()
		if dec.Decode(&in) != nil || dec.Decode(new(any)) != io.EOF {
			status(w, 400, "invalid_input")
			return
		}
		word, err := strconv.ParseUint(in.WordID, 10, 64)
		if err != nil || word == 0 || in.Grade == nil || *in.Grade < 0 || *in.Grade > 3 || in.Version == 0 || len(in.RequestID) == 0 || len(in.RequestID) > 64 || strings.TrimSpace(in.RequestID) != in.RequestID {
			status(w, 400, "invalid_input")
			return
		}
		for _, c := range in.RequestID {
			if !(c >= 'a' && c <= 'z' || c >= '0' && c <= '9' || c == '-' || c == '_') {
				status(w, 400, "invalid_input")
				return
			}
		}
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
		var priorWord uint64
		var priorGrade int
		var priorVersion, nextVersion sql.NullInt64
		var nextDue sql.NullTime
		err = tx.QueryRowContext(ctx, "SELECT word_id,grade,input_version,next_due,next_version FROM review_logs WHERE user_id=? AND request_id=?", user, in.RequestID).Scan(&priorWord, &priorGrade, &priorVersion, &nextDue, &nextVersion)
		if err == nil {
			if priorWord != word || priorGrade != *in.Grade || !priorVersion.Valid || priorVersion.Int64 != int64(in.Version) || !nextDue.Valid || !nextVersion.Valid {
				status(w, 409, "request_conflict")
				return
			}
			if tx.Commit() != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, map[string]any{"next_due": nextDue.Time.UTC(), "version": nextVersion.Int64})
			return
		}
		if !errors.Is(err, sql.ErrNoRows) {
			status(w, 503, "unavailable")
			return
		}
		var interval, reps, version uint32
		err = tx.QueryRowContext(ctx, "SELECT interval_days,repetitions,version FROM review_cards WHERE user_id=? AND word_id=? FOR UPDATE", user, word).Scan(&interval, &reps, &version)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		if version != in.Version || version == ^uint32(0) {
			status(w, 409, "version_conflict")
			return
		}
		now := time.Now().UTC().Truncate(time.Microsecond)
		next, err := scheduleReview(now, interval, reps, *in.Grade)
		if err != nil {
			status(w, 409, "invalid_review_state")
			return
		}
		if _, err := tx.ExecContext(ctx, "UPDATE review_cards SET due_at=?,interval_days=?,repetitions=?,version=? WHERE user_id=? AND word_id=?", next.Due, next.IntervalDays, next.Repetitions, version+1, user, word); err != nil {
			status(w, 503, "unavailable")
			return
		}
		if _, err := tx.ExecContext(ctx, "INSERT INTO review_logs(user_id,word_id,request_id,grade,reviewed_at,input_version,next_due,next_version) VALUES (?,?,?,?,?,?,?,?)", user, word, in.RequestID, *in.Grade, now, version, next.Due, version+1); err != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		catalogJSON(w, map[string]any{"next_due": next.Due, "version": version + 1})
	}
}
