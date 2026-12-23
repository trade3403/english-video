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
)

func speakingMessage(db *sql.DB, secret []byte, provider tutorProvider) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		user, err := authorizedUser(r, db, secret)
		if err != nil {
			status(w, 401, "unauthorized")
			return
		}
		id, err := strconv.ParseUint(r.PathValue("id"), 10, 64)
		var in struct {
			RequestID string `json:"request_id"`
			Text      string `json:"text"`
		}
		dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8192))
		dec.DisallowUnknownFields()
		if err != nil || id == 0 || dec.Decode(&in) != nil || dec.Decode(new(any)) != io.EOF || len(in.RequestID) == 0 || len(in.RequestID) > 64 || len(in.Text) > 4000 || strings.TrimSpace(in.Text) == "" {
			status(w, 400, "invalid_message")
			return
		}
		for _, c := range in.RequestID {
			if !(c >= 'a' && c <= 'z' || c >= '0' && c <= '9' || c == '-' || c == '_') {
				status(w, 400, "invalid_message")
				return
			}
		}
		ctx, cancel := context.WithTimeout(r.Context(), 12*time.Second)
		defer cancel()
		tx, err := db.BeginTx(ctx, nil)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer tx.Rollback()
		var topic, state string
		err = tx.QueryRowContext(ctx, "SELECT topic,status FROM speaking_sessions WHERE id=? AND user_id=? FOR UPDATE", id, user).Scan(&topic, &state)
		if errors.Is(err, sql.ErrNoRows) {
			status(w, 404, "not_found")
			return
		}
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		w.Header().Set("Cache-Control", "no-store")
		var prior, reply string
		err = tx.QueryRowContext(ctx, "SELECT input_text,reply_text FROM speaking_receipts WHERE session_id=? AND request_id=?", id, in.RequestID).Scan(&prior, &reply)
		if err == nil {
			if prior != in.Text {
				status(w, 409, "request_conflict")
				return
			}
			if tx.Commit() != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, tutorMessage{Role: "assistant", Text: reply})
			return
		}
		if !errors.Is(err, sql.ErrNoRows) {
			status(w, 503, "unavailable")
			return
		}
		if state != "active" {
			status(w, 409, "session_closed")
			return
		}
		rows, err := tx.QueryContext(ctx, "SELECT role,text FROM speaking_messages WHERE session_id=? ORDER BY id DESC LIMIT 20", id)
		if err != nil {
			status(w, 503, "unavailable")
			return
		}
		defer rows.Close()
		history := make([]tutorMessage, 0, 21)
		for rows.Next() {
			var m tutorMessage
			if rows.Scan(&m.Role, &m.Text) != nil {
				status(w, 503, "unavailable")
				return
			}
			history = append(history, m)
		}
		if rows.Err() != nil || rows.Close() != nil {
			status(w, 503, "unavailable")
			return
		}
		for i, j := 0, len(history)-1; i < j; i, j = i+1, j-1 {
			history[i], history[j] = history[j], history[i]
		}
		history = append(history, tutorMessage{Role: "user", Text: in.Text})
		answer, err := provider.Reply(ctx, topic, history)
		if err != nil || answer.Role != "assistant" || strings.TrimSpace(answer.Text) == "" || len(answer.Text) > 16000 {
			status(w, 503, "provider_unavailable")
			return
		}
		if _, err := tx.ExecContext(ctx, "INSERT INTO speaking_messages(session_id,role,text) VALUES (?,'user',?),(?,'assistant',?)", id, in.Text, id, answer.Text); err != nil {
			status(w, 503, "unavailable")
			return
		}
		if _, err := tx.ExecContext(ctx, "INSERT INTO speaking_receipts(session_id,request_id,input_text,reply_text) VALUES (?,?,?,?)", id, in.RequestID, in.Text, answer.Text); err != nil || tx.Commit() != nil {
			status(w, 503, "unavailable")
			return
		}
		catalogJSON(w, answer)
	}
}
