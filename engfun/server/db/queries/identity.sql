-- name: CreateUser :execresult
INSERT INTO users (email_normalized, password_hash) VALUES (?, ?);

-- name: GetUserByEmail :one
SELECT id, email_normalized, password_hash, status FROM users WHERE email_normalized = ?;

-- name: CreateProfile :exec
INSERT INTO user_profiles (user_id, nickname) VALUES (?, ?);

-- name: GetProfile :one
SELECT user_id, nickname, level, timezone FROM user_profiles WHERE user_id = ?;
