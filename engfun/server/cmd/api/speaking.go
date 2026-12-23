package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"
)

type tutorMessage struct {
	Role string `json:"role"`
	Text string `json:"text"`
}

type tutorProvider interface {
	Reply(ctx context.Context, topic string, history []tutorMessage) (tutorMessage, error)
}

var errTutorUnavailable = errors.New("tutor provider unavailable")

type unavailableTutor struct{}

func (unavailableTutor) Reply(context.Context, string, []tutorMessage) (tutorMessage, error) {
	return tutorMessage{}, errTutorUnavailable
}

func speakingSession(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		ctx := r.Context()
		if r.Method == http.MethodPost {
			var in struct {
				Topic string `json:"topic"`
			}
			dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 4096))
			dec.DisallowUnknownFields()
			if dec.Decode(&in) != nil || dec.Decode(new(any)) != io.EOF {
				status(w, 400, "invalid_topic")
				return
			}
			in.Topic = strings.TrimSpace(in.Topic)
			if in.Topic == "" || utf8.RuneCountInString(in.Topic) > 255 {
				status(w, 400, "invalid_topic")
				return
			}
			result, err := db.ExecContext(ctx, "INSERT INTO speaking_sessions(user_id,topic) VALUES (?,?)", user, in.Topic)
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			id, err := result.LastInsertId()
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, map[string]any{"session_id": strconv.FormatInt(id, 10), "topic": in.Topic, "status": "active"})
			return
		}
		id, err := strconv.ParseUint(r.PathValue("id"), 10, 64)
		if err != nil || id == 0 {
			status(w, 400, "invalid_id")
			return
		}
		tx, err := db.BeginTx(ctx, nil)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer tx.Rollback()
		var topic, state string
		var created time.Time
		err = tx.QueryRowContext(ctx, "SELECT topic,status,created_at FROM speaking_sessions WHERE id=? AND user_id=? FOR UPDATE", id, user).Scan(&topic, &state, &created)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		if r.Method == http.MethodPut && state != "closed" {
			if _, err := tx.ExecContext(ctx, "UPDATE speaking_sessions SET status='closed' WHERE id=? AND user_id=?", id, user); err != nil {
				status(w, 503, "unavailable")
				return
			}
			state = "closed"
		}
		if tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		catalogJSON(w, map[string]any{"session_id": strconv.FormatUint(id, 10), "topic": topic, "status": state, "created_at": created.UTC()})
	}
}
