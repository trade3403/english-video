# MySQL logical schema
Design only; executable migrations and integration tests required in S02.
All tables InnoDB utf8mb4; BIGINT UNSIGNED PK unless stated; UTC DATETIME(6); FK types match. Use explicit NOT NULL/defaults, unique constraints and indexes. User data deletion policy must be tested; avoid cascading published content deletion into history.
| Table | Key fields and constraints |
|---|---|
| users | id, email_normalized UNIQUE, password_hash, status, created_at |
| user_profiles | user_id PK/FK, nickname, level, timezone |
| user_sessions | id, user_id FK, token_hash UNIQUE, family_id, expires_at, revoked_at; index(user_id,expires_at) |
| categories | id, slug UNIQUE, name |
| courses | id, category_id FK, title, level, status, version; index(status,category_id,level,id) |
| lessons | id, course_id FK, kind, position, title; UNIQUE(course_id,position) |
| articles | lesson_id PK/FK, title, source_url, license |
| article_paragraphs | id, lesson_id FK, position, en_text, zh_text; UNIQUE(lesson_id,position) |
| media_assets | id, storage_key UNIQUE, mime, duration_ms, license |
| videos | lesson_id PK/FK, asset_id FK |
| subtitle_cues | id, lesson_id FK, position, start_ms, end_ms, en_text, zh_text; UNIQUE(lesson_id,position); CHECK(end_ms>start_ms) |
| listening_lessons | lesson_id PK/FK, asset_id FK |
| grammar_lessons | lesson_id PK/FK, explanation |
| grammar_rules | id, lesson_id FK, position, rule_text, example |
| words | id, lemma, normalized_lemma, ipa, part_of_speech, meaning; index(normalized_lemma) |
| word_examples | id, word_id FK, en_text, zh_text |
| user_words | user_id FK, word_id FK, saved_at; composite PK(user_id,word_id) |
| review_cards | user_id, word_id composite PK/FK to user_words, due_at, interval_days, repetitions, version; index(user_id,due_at) |
| review_logs | id, user_id, word_id, request_id, grade, reviewed_at; UNIQUE(user_id,request_id) |
| quizzes | id, lesson_id FK, version, status |
| questions | id, quiz_id FK, position, prompt, points |
| question_options | id, question_id FK, position, text, is_correct |
| quiz_attempts | id, user_id FK, quiz_id FK, request_id, score, max_score, submitted_at; UNIQUE(user_id,request_id) |
| quiz_answers | attempt_id FK, question_id FK, option_id FK, awarded_points; composite PK(attempt_id,question_id) |
| speaking_sessions | id, user_id FK, status, created_at |
| speaking_messages | id, session_id FK, role, text, provider_request_id, created_at |
| pronunciation_results | id, session_id FK, provider, score, status, created_at |
| study_plans | id, user_id FK, local_date, timezone, target_minutes; UNIQUE(user_id,local_date) |
| study_tasks | id, plan_id FK, kind, completed_at; UNIQUE(plan_id,kind) |
| learning_events | id, user_id FK, request_id, kind, lesson_id nullable FK, duration_seconds, occurred_at; UNIQUE(user_id,request_id) |
| daily_statistics | user_id FK, local_date, seconds, completed_count; composite PK(user_id,local_date) |
| content_versions | id, course_id FK, version, snapshot JSON, published_at; UNIQUE(course_id,version) |
| admin_audit_logs | id, actor_id FK, action, resource_type, resource_id, created_at |
Transactions: refresh rotation, favorite/review creation, review grade and schedule update, quiz scoring and answer insertion, learning event and daily aggregate. Idempotency keys scoped to user and operation; conflicting payload returns 409. Validate question/option ownership and quiz version in transaction. No answer key in learner response. Migrations versioned, test empty install and upgrade, backup before destructive changes.
