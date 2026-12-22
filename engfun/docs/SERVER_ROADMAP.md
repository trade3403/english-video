# Server implementation and acceptance roadmap
2026-12-22: user authorized cloud Go + MySQL backend. All stages below pending implementation. This is a plan, not a success record.
| Stage | Deliverables | Gate |
|---|---|---|
| S01 | Go module, config, HTTP health/readiness, MySQL connection, Docker, independent CI | unit/race tests, real DB ping, container smoke |
| S02 | executable schema migrations, seed fixtures, sqlc queries | fresh/upgrade migration, FK/unique/transaction tests |
| S03 | account/auth/profile | registration, login, expiry, rotation, revocation, cross-user tests |
| S04 | content/admin/media | publish filtering, pagination, bilingual cues, role tests |
| S05 | vocabulary/review | favorites idempotency, due schedule, concurrent update tests |
| S06 | quizzes/plan/history | server scoring, duplicate event, timezone and rollback tests |
| S07 | AI adapters | mocked contract tests plus separately verified real provider tests |
| S08 | Flutter integration | API repository, auth storage, offline/error states, end-to-end tests |
| S09 | cloud deployment | HTTPS, secrets, backups/restore, load test, device verification |
CI policy: inspect latest HEAD and run before changes; do not duplicate in-flight runs. Failure: inspect actual logs, fix and resubmit, no success entry. Success: record full source SHA, run/job IDs, actual test counts, DB version, migration results, image build/smoke and known limits in PROGRESS/HANDOVER/ROADMAP. No artifacts. Preserve APK Release. Never report mock as real.
Client outstanding: CI #83 (51079091279) failed 2 of 72 functional tests on 320dp/1.5 text scale, 17px horizontal overflow. This is an unresolved handoff item, not accepted progress. Fix separately; no speculative UI redesign. Latest accepted F11 record remains intact. F12.1 CI #82 succeeded but full responsive acceptance pending.
Cloud blockers: provider/region/domain, deployment access, licensed content, AI credentials and real devices. These do not block S01-S06 development in CI.
