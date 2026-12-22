# REST API contract baseline
Design only; OpenAPI 3.1 executable contract and implementation follow. Prefix /api/v1. JSON UTF-8. Bearer access token except auth and health. IDs represented as strings to avoid client integer precision issues. UTC RFC3339 timestamps; local dates YYYY-MM-DD.
| Method/path | Request / response |
|---|---|
| POST /auth/register | email,password,nickname -> user,access_token,refresh_token (201) |
| POST /auth/login | email,password -> tokens,user |
| POST /auth/refresh | refresh_token -> rotated tokens |
| POST /auth/logout | refresh_token -> 204 |
| GET/PATCH /users/me | profile / nickname,level,timezone |
| GET /home | recommendations, daily goal summary |
| GET /courses | category,level,cursor,limit -> items,next_cursor |
| GET /courses/{id} | course, lessons |
| GET /articles/{id} | bilingual paragraphs |
| GET /videos/{id} | media URL, duration, resume position |
| GET /videos/{id}/subtitles | ordered bilingual cues in milliseconds |
| GET /listening/{id} | audio URL, transcript, quiz reference |
| GET /grammar/{id} | explanation,rules,quiz reference |
| GET /words | q,cursor,limit -> entries |
| GET /words/{id} | IPA, meaning, examples |
| PUT/DELETE /me/words/{id} | idempotent favorite / removal |
| GET /reviews/due | due cards,cursor |
| POST /reviews/submit | request_id,word_id,grade,version -> next_due,version |
| GET /quizzes/{id} | version, questions and options without answers |
| POST /quizzes/{id}/submit | request_id,version,answers -> attempt,score,feedback |
| POST /speaking/sessions | topic -> session_id |
| POST /speaking/sessions/{id}/messages | text,request_id -> provider reply or explicit unavailable |
| POST /pronunciation/evaluate | authorized audio reference,session_id -> evaluation/status |
| GET /study-plans/today | local_date,goal,tasks |
| PUT /study-plans/today/tasks/{id} | completed -> updated task |
| POST /learning/events | request_id,kind,lesson_id,duration_seconds,occurred_at -> accepted event |
| GET /learning/statistics | from,to -> daily and cumulative metrics |
| POST /admin/courses | draft content, role required |
| POST /admin/courses/{id}/publish | version, role required |
Errors: {error:{code,message,request_id}}; 400 invalid input, 401 invalid auth, 403 forbidden, 404 missing/hidden resource, 409 conflict, 429 throttled, 503 dependency unavailable. Limit 1..100 default 20; opaque cursor. Idempotency and optimistic versions for writes. No private provider credentials in responses. Health endpoints /healthz and /readyz outside version prefix.
