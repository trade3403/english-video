package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	_ "github.com/go-sql-driver/mysql"
)

type pinger interface {
	PingContext(context.Context) error
}

func handler(db pinger) http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		status(w, http.StatusOK, "ok")
	})
	mux.HandleFunc("GET /readyz", func(w http.ResponseWriter, r *http.Request) {
		ctx, cancel := context.WithTimeout(r.Context(), 2*time.Second)
		defer cancel()
		if err := db.PingContext(ctx); err != nil {
			status(w, http.StatusServiceUnavailable, "unavailable")
			return
		}
		status(w, http.StatusOK, "ready")
	})
	return mux
}

func status(w http.ResponseWriter, code int, value string) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(code)
	_ = json.NewEncoder(w).Encode(map[string]string{"status": value})
}

func main() {
	dsn := os.Getenv("MYSQL_DSN")
	if dsn == "" {
		log.Fatal("MYSQL_DSN is required")
	}
	db, err := sql.Open("mysql", dsn)
	if err != nil {
		log.Fatal("invalid database configuration")
	}
	defer db.Close()
	db.SetMaxOpenConns(20)
	db.SetMaxIdleConns(5)
	db.SetConnMaxLifetime(3 * time.Minute)
	ctx, cancel := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer cancel()
	check, stop := context.WithTimeout(ctx, 5*time.Second)
	err = db.PingContext(check)
	stop()
	if err != nil {
		log.Fatal("database unavailable")
	}
	addr := os.Getenv("HTTP_ADDR")
	if addr == "" {
		addr = ":8080"
	}
	mux := http.NewServeMux()
	mux.Handle("/", handler(db))
	mux.HandleFunc("POST /api/v1/auth/register", register(db))
	secret := []byte(os.Getenv("JWT_SECRET"))
	if len(secret) < 32 {
		log.Fatal("JWT_SECRET must contain at least 32 bytes")
	}
	mux.HandleFunc("POST /api/v1/auth/login", login(db, secret))
	mux.HandleFunc("POST /api/v1/auth/refresh", refresh(db, secret))
	mux.HandleFunc("POST /api/v1/auth/logout", logout(db))
	mux.HandleFunc("GET /api/v1/users/me", protectedProfile(db, secret))
	mux.HandleFunc("PATCH /api/v1/users/me", protectedProfile(db, secret))
	mux.HandleFunc("GET /api/v1/categories", catalog(db, secret))
	mux.HandleFunc("GET /api/v1/courses", catalog(db, secret))
	mux.HandleFunc("GET /api/v1/courses/{id}", catalog(db, secret))
	mux.HandleFunc("GET /api/v1/articles/{id}", article(db, secret))
	mux.HandleFunc("GET /api/v1/videos/{id}", video(db, secret, false))
	mux.HandleFunc("GET /api/v1/videos/{id}/subtitles", video(db, secret, true))
	mux.HandleFunc("GET /api/v1/listening/{id}", listening(db, secret))
	mux.HandleFunc("GET /api/v1/grammar/{id}", grammar(db, secret))
	mux.HandleFunc("GET /api/v1/home", homeSummary(db, secret))
	mux.HandleFunc("GET /api/v1/words", dictionary(db, secret))
	mux.HandleFunc("GET /api/v1/words/{id}", dictionary(db, secret))
	mux.HandleFunc("GET /api/v1/me/words", favorites(db, secret))
	mux.HandleFunc("PUT /api/v1/me/words/{id}", favorites(db, secret))
	mux.HandleFunc("DELETE /api/v1/me/words/{id}", favorites(db, secret))
	mux.HandleFunc("GET /api/v1/reviews/due", dueReviews(db, secret))
	mux.HandleFunc("POST /api/v1/reviews/submit", submitReview(db, secret))
	mux.HandleFunc("GET /api/v1/quizzes/{id}", quizDetail(db, secret))
	mux.HandleFunc("POST /api/v1/quizzes/{id}/submit", submitQuiz(db, secret))
	mux.HandleFunc("GET /api/v1/me/quiz-attempts", quizHistory(db, secret))
	mux.HandleFunc("GET /api/v1/me/quiz-attempts/{id}", quizHistory(db, secret))
	mux.HandleFunc("GET /api/v1/study-plans/today", studyPlan(db, secret))
	mux.HandleFunc("PUT /api/v1/study-plans/today", studyPlan(db, secret))
	mux.HandleFunc("PUT /api/v1/study-plans/today/tasks/{id}", studyPlan(db, secret))
	mux.HandleFunc("POST /api/v1/learning/events", learningEvent(db, secret))
	mux.HandleFunc("GET /api/v1/learning/statistics", learningStatistics(db, secret))
	mux.HandleFunc("POST /api/v1/speaking/sessions", speakingSession(db, secret))
	mux.HandleFunc("GET /api/v1/speaking/sessions/{id}", speakingSession(db, secret))
	mux.HandleFunc("PUT /api/v1/speaking/sessions/{id}/close", speakingSession(db, secret))
	provider, err := newHTTPTutor(os.Getenv("TUTOR_BASE_URL"), os.Getenv("TUTOR_MODEL"), os.Getenv("TUTOR_API_KEY"))
	if err != nil {
		log.Fatal("invalid tutor configuration")
	}
	mux.HandleFunc("POST /api/v1/speaking/sessions/{id}/messages", speakingMessage(db, secret, provider))
	stt, err := newSTT(os.Getenv("STT_BASE_URL"), os.Getenv("STT_MODEL"), os.Getenv("STT_API_KEY"))
	if err != nil {
		log.Fatal("invalid STT configuration")
	}
	mux.HandleFunc("POST /api/v1/speaking/transcriptions", transcribeAudio(db, secret, stt))
	tts, err := newTTS(os.Getenv("TTS_BASE_URL"), os.Getenv("TTS_MODEL"), os.Getenv("TTS_API_KEY"))
	if err != nil {
		log.Fatal("invalid TTS configuration")
	}
	mux.HandleFunc("POST /api/v1/speaking/synthesis", synthesizeSpeech(db, secret, tts))
	srv := &http.Server{Addr: addr, Handler: mux, ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 15 * time.Second, WriteTimeout: 15 * time.Second, IdleTimeout: 60 * time.Second}
	go func() {
		<-ctx.Done()
		shutdown, done := context.WithTimeout(context.Background(), 10*time.Second)
		defer done()
		_ = srv.Shutdown(shutdown)
	}()
	log.Print("Engfun API listening")
	if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
		log.Fatal("HTTP server failed")
	}
}
