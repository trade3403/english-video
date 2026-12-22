-- name: SaveWord :exec
INSERT INTO user_words (user_id, word_id) VALUES (?, ?)
ON DUPLICATE KEY UPDATE saved_at = saved_at;

-- name: RemoveWord :exec
DELETE FROM user_words WHERE user_id = ? AND word_id = ?;

-- name: ListSavedWords :many
SELECT w.id, w.lemma, w.ipa, w.meaning FROM user_words uw
JOIN words w ON w.id = uw.word_id
WHERE uw.user_id = ? ORDER BY w.id;
