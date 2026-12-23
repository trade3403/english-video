package main

import (
	"bytes"
	"crypto/sha256"
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"strconv"
)

type quizSubmission struct {
	RequestID string            `json:"request_id"`
	Version   uint32            `json:"version"`
	Answers   map[string]string `json:"answers"`
}

func submitQuiz(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		id, err := strconv.ParseUint(r.PathValue("id"), 10, 64)
		var in quizSubmission
		dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 65536))
		dec.DisallowUnknownFields()
		if err != nil || id == 0 || dec.Decode(&in) != nil || dec.Decode(new(any)) != io.EOF || in.Version == 0 || len(in.Answers) == 0 || len(in.Answers) > 500 || len(in.RequestID) == 0 || len(in.RequestID) > 64 {
			status(w, 400, "invalid_input")
			return
		}
		for _, c := range in.RequestID {
			if !(c >= 'a' && c <= 'z' || c >= '0' && c <= '9' || c == '-' || c == '_') {
				status(w, 400, "invalid_input")
				return
			}
		}
		for q, o := range in.Answers {
			for _, raw := range []string{q, o} {
				n, err := strconv.ParseUint(raw, 10, 64)
				if err != nil || n == 0 || strconv.FormatUint(n, 10) != raw {
					status(w, 400, "invalid_answer")
					return
				}
			}
		}
		payload, _ := json.Marshal(in)
		hash := sha256.Sum256(payload)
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
		var attempt, priorQuiz uint64
		var score, maximum uint64
		var priorHash []byte
		err = tx.QueryRowContext(ctx, "SELECT id,quiz_id,score,max_score,input_hash FROM quiz_attempts WHERE user_id=? AND request_id=?", user, in.RequestID).Scan(&attempt, &priorQuiz, &score, &maximum, &priorHash)
		if err == nil {
			if priorQuiz != id || !bytes.Equal(priorHash, hash[:]) {
				status(w, 409, "request_conflict")
				return
			}
			if tx.Commit() != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, map[string]any{"attempt_id": strconv.FormatUint(attempt, 10), "score": score, "max_score": maximum})
			return
		}
		if !errors.Is(err, sql.ErrNoRows) {
			status(w, 503, "unavailable")
			return
		}
		var version uint32
		err = tx.QueryRowContext(ctx, "SELECT q.version FROM quizzes q JOIN lessons l ON l.id=q.lesson_id JOIN courses c ON c.id=l.course_id WHERE q.id=? AND q.status='published' AND c.status='published' FOR SHARE", id).Scan(&version)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		if version != in.Version {
			status(w, 409, "version_conflict")
			return
		}
		rows, err := tx.QueryContext(ctx, "SELECT id,points FROM questions WHERE quiz_id=? ORDER BY id FOR SHARE", id)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		points := make(map[string]uint32)
		for rows.Next() {
			var q string
			var p uint32
			if rows.Scan(&q, &p) != nil {
				status(w, 503, "unavailable")
				return
			}
			points[q] = p
			maximum += uint64(p)
		}
		if rows.Err() != nil || rows.Close() != nil {
			status(w, 503, "unavailable")
			return
		}
		if len(points) != len(in.Answers) || maximum == 0 || maximum > uint64(^uint32(0)) {
			status(w, 400, "invalid_answers")
			return
		}
		awarded := make(map[string]uint32)
		for q, o := range in.Answers {
			p, ok := points[q]
			if !ok {
				status(w, 400, "invalid_answer")
				return
			}
			var correct bool
			err := tx.QueryRowContext(ctx, "SELECT is_correct FROM question_options WHERE question_id=? AND id=? FOR SHARE", q, o).Scan(&correct)
			if errors.Is(err, sql.ErrNoRows) {
				status(w, 400, "invalid_answer")
				return
			}
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			if correct {
				awarded[q] = p
				score += uint64(p)
			}
		}
		result, err := tx.ExecContext(ctx, "INSERT INTO quiz_attempts(user_id,quiz_id,request_id,score,max_score,input_hash) VALUES (?,?,?,?,?,?)", user, id, in.RequestID, score, maximum, hash[:])
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		attemptID, err := result.LastInsertId()
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		for q, o := range in.Answers {
			if _, err := tx.ExecContext(ctx, "INSERT INTO quiz_answers(attempt_id,question_id,option_id,awarded_points) VALUES (?,?,?,?)", attemptID, q, o, awarded[q]); err != nil {
				status(w, 503, "unavailable")
				return
			}
		}
		if tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		catalogJSON(w, map[string]any{"attempt_id": strconv.FormatInt(attemptID, 10), "score": score, "max_score": maximum})
	}
}
