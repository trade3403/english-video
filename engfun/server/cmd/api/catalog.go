package main

import (
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"errors"
	"net/http"
	"strconv"
)

type courseItem struct {
	ID       string `json:"id"`
	Category string `json:"category_id"`
	Title    string `json:"title"`
	Level    string `json:"level"`
	Version  uint32 `json:"version"`
}

type lessonItem struct {
	ID       string `json:"id"`
	Kind     string `json:"kind"`
	Position uint32 `json:"position"`
	Title    string `json:"title"`
}

func catalogJSON(w http.ResponseWriter, value any) {
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(value)
}

func catalog(db *sql.DB, secret []byte) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if _, err := authorizedUser(r, db, secret); err != nil {
			status(w, 401, "unauthorized")
			return
		}
		ctx := r.Context()
		if r.URL.Path == "/api/v1/categories" {
			rows, err := db.QueryContext(ctx, "SELECT id,slug,name FROM categories ORDER BY id")
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			defer rows.Close()
			items := make([]map[string]string, 0)
			for rows.Next() {
				var id, slug, name string
				if err := rows.Scan(&id, &slug, &name); err != nil {
					status(w, 503, "unavailable")
					return
				}
				items = append(items, map[string]string{"id": id, "slug": slug, "name": name})
			}
			if rows.Err() != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, map[string]any{"items": items})
			return
		}
		if raw := r.PathValue("id"); raw != "" {
			id, err := strconv.ParseUint(raw, 10, 64)
			if err != nil || id == 0 {
				status(w, 400, "invalid_id")
				return
			}
			var c courseItem
			err = db.QueryRowContext(ctx, "SELECT id,category_id,title,level,version FROM courses WHERE id=? AND status='published'", id).Scan(&c.ID, &c.Category, &c.Title, &c.Level, &c.Version)
			if errors.Is(err, sql.ErrNoRows) {
				status(w, 404, "not_found")
				return
			}
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			rows, err := db.QueryContext(ctx, "SELECT id,kind,position,title FROM lessons WHERE course_id=? ORDER BY position", id)
			if err != nil {
				status(w, 503, "unavailable")
				return
			}
			defer rows.Close()
			lessons := make([]lessonItem, 0)
			for rows.Next() {
				var item lessonItem
				if err := rows.Scan(&item.ID, &item.Kind, &item.Position, &item.Title); err != nil {
					status(w, 503, "unavailable")
					return
				}
				lessons = append(lessons, item)
			}
			if rows.Err() != nil {
				status(w, 503, "unavailable")
				return
			}
			catalogJSON(w, map[string]any{"course": c, "lessons": lessons})
			return
		}
		query := r.URL.Query()
		limit := 20
		if raw := query.Get("limit"); raw != "" {
			n, err := strconv.Atoi(raw)
			if err != nil || n < 1 || n > 100 {
				status(w, 400, "invalid_limit")
				return
			}
			limit = n
		}
		var cursor uint64
		if raw := query.Get("cursor"); raw != "" {
			decoded, err := base64.RawURLEncoding.DecodeString(raw)
			if err != nil {
				status(w, 400, "invalid_cursor")
				return
			}
			cursor, err = strconv.ParseUint(string(decoded), 10, 64)
			if err != nil || cursor == 0 {
				status(w, 400, "invalid_cursor")
				return
			}
		}
		level := query.Get("level")
		if level != "" && level != "A1" && level != "A2" && level != "B1" && level != "B2" && level != "C1" && level != "C2" {
			status(w, 400, "invalid_level")
			return
		}
		category := query.Get("category")
		rows, err := db.QueryContext(ctx, "SELECT c.id,c.category_id,c.title,c.level,c.version FROM courses c JOIN categories k ON k.id=c.category_id WHERE c.status='published' AND c.id>? AND (?='' OR k.slug=?) AND (?='' OR c.level=?) ORDER BY c.id LIMIT ?", cursor, category, category, level, level, limit+1)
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
		if rows.Err() != nil {
			status(w, 503, "unavailable")
			return
		}
		next := ""
		if len(items) > limit {
			items = items[:limit]
			next = base64.RawURLEncoding.EncodeToString([]byte(items[len(items)-1].ID))
		}
		catalogJSON(w, map[string]any{"items": items, "next_cursor": next})
	}
}
