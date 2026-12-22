-- name: ListPublishedCourses :many
SELECT id, category_id, title, level, version FROM courses
WHERE status = 'published' AND id > ?
ORDER BY id LIMIT ?;

-- name: GetPublishedCourse :one
SELECT id, category_id, title, level, version FROM courses
WHERE id = ? AND status = 'published';
