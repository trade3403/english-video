# Engfun cloud backend requirements
Status: approved scope by user on 2026-12-22; design baseline, implementation not yet accepted.
## Product scope
One shared cloud service for Android and iOS, not separate per-platform backends. Existing five tabs and home structure remain. Writing excluded. No changes to B line.
| ID | Capability | Acceptance |
|---|---|---|
| R01 | Account registration/login/logout/profile | unique normalized email, hashed password, session rotation/revocation, cross-user isolation |
| R02 | Home and course discovery | published content only, category/level filters, pagination, stable ordering |
| R03 | Bilingual reading | ordered bilingual paragraphs, saved words, reading progress |
| R04 | Video and listening | playable authorized media URLs, ordered timestamped bilingual cues, resume position; client handles sentence loop |
| R05 | Dictionary and vocabulary | search, examples, IPA, idempotent favorites, due review scheduling |
| R06 | Grammar and quizzes | lessons, server-side scoring, wrong answers, attempt history; never expose correct answers before submission |
| R07 | AI speaking | authenticated sessions, provider-backed replies, explicit unavailable state, consent and retention for audio; real pronunciation provider required |
| R08 | Study plan and history | daily tasks, timezone-aware dates, idempotent learning events, cross-device sync |
| R09 | Content operations | role-gated draft/publish/versioning, audit trail; admin web UI optional later |
| R10 | Operations | health/readiness, structured redacted logs, migrations, backups and restore drill, HTTPS |
## Nonfunctional
All user-owned resources scoped by authenticated user ID, parameterized SQL, bounded requests and pagination, rate limits for auth and AI, no secrets in Git, no raw passwords/tokens/audio in logs. UTC timestamps; IANA user timezone for daily goals. Initial performance targets (not measurements): p95 read <300ms and write <500ms excluding media/AI, 100 concurrent simulated users; validate on stated environment. Accessibility and offline/error states in client. Production content licensing and privacy policy required.
## Out of scope
Writing, payment, microservices, B line, production deployment without infrastructure authorization. Mock content must be labeled. Device playback and real AI acceptance separate from CI.
