# Engfun technical route
Status: proposed engineering baseline, not deployed.
Go modular monolith, Gin HTTP, database/sql with sqlc generated queries, MySQL 8.4 LTS InnoDB, golang-migrate, OpenAPI 3.1, Docker. Pin supported Go toolchain and dependency versions in first implementation CL. Single API /api/v1 for Flutter Android/iOS. Object storage for licensed media; signed URLs where private. AI provider adapters behind interfaces; no fabricated AI results. No Redis/Kubernetes initially.
## Layout
engfun/server/{cmd/api,internal/{config,auth,handler,service,repository,middleware},db/{migrations,queries},api,tests/integration}; Dockerfile, compose.yaml, go.mod. Separate .github/workflows/engfun-server-cloud.yml scoped to server paths. Preserve app workflow and APK release.
## Layers
HTTP validates input and auth; services enforce business rules and transactions; repositories use parameterized SQL; provider adapters handle deadlines and errors. Configuration via env, fail fast on missing secrets. /healthz process liveness; /readyz checks DB with deadline. Graceful shutdown, bounded connection pool, request IDs and structured logs. TLS at cloud ingress; DB private network; least privilege runtime DB account, separate migration account.
## Auth
Argon2id password hashes with unique salts; short-lived signed JWT access tokens with issuer/audience/expiry validation; opaque random refresh tokens stored as hashes, rotated transactionally with reuse detection and session revocation. Never trust client user ID. Rate limit login and registration. Secrets supplied by deployment environment.
## Delivery
CI runs gofmt check, go vet, go test -race, real MySQL migrations and integration tests, OpenAPI contract checks, Docker build and health smoke. No Actions Artifacts. Cloud provider, region, domain, storage and AI credentials undecided. No automatic production deployment until authorized. Backups encrypted, restore tested; migration compatibility and rollback plan required.
