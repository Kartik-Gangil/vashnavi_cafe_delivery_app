# spec.md — Phase-by-Phase Implementation Specification
## Delivery Partner Application (Rider App + Backend)

| Field | Value |
|---|---|
| Source of truth | `srs.md` (SRS v1.1) **as amended by** `srs-v1.2-changes.md`; UI designs in `docs/design/` (Part 1, Part 2, Part 3 PNGs) |
| Audience | AI coding agent(s) implementing the system, one phase at a time |
| Spec version | 1.1 (aligned with UI designs and SRS v1.2 change set) |
| Rule of precedence | 1) `srs-v1.2-changes.md` overrides `srs.md`. 2) **Appendix I of this file overrides the phase text and Sections 1, 5.1-5.3 wherever they differ** (those older passages were written before the design review). 3) If anything still conflicts, **stop and ask the human**. Do not silently choose. |

---

## 0. How the agent must use this document

### 0.1 Working rules
1. **One phase at a time.** Do not start Phase N+1 until every item in Phase N's *Definition of Done* is true and the phase report (Appendix G) is written.
2. **Traceability.** Every requirement ID from the SRS (`FR-*`, `NFR-*`, `UI-*`, `API-*`, `LEG-*`) that a phase covers must appear in (a) a code comment or test tag near the implementation and (b) at least one automated test. Use the tag format `@req FR-ASSIGN-04` in test names/comments.
3. **No scope creep.** Anything listed under *Out of scope* in SRS 1.2 or in a phase's *Not in this phase* must not be built.
4. **Configurable, not hardcoded.** Every number marked "configurable" in the SRS goes into the config system (Appendix A). Never hardcode a timeout, limit or rate.
5. **Open Items are not decisions.** For each SRS Open Item (OI-xx) use the default in Section 2.3. Record the default in `docs/DECISIONS.md`. Never invent a different answer.
6. **Security non-negotiables:** the delivery OTP and any token must never appear in logs, API responses to riders, crash reports or analytics (NFR-SEC-07, FR-OTP-02). Secrets never enter git.
7. **Idempotency everywhere** a mobile client can retry (FR-FLOW-06).
8. **When blocked** (missing credential, ambiguous requirement, conflict) follow Section 0.3.
9. **Keep these living files updated:** `docs/PROGRESS.md` (phase status), `docs/DECISIONS.md` (decisions and defaults used), `docs/SETUP.md` (manual human steps), `docs/SRS-DELTA.md` (things this spec adds beyond SRS v1.1, see Appendix F).
10. **Tests are part of the work.** A phase without passing tests is not done.

### 0.2 Definition of Done (applies to every phase, plus phase-specific items)
- All phase tasks implemented and merged to the main branch via PR-sized commits
- Lint, type-check and all tests pass in CI
- New endpoints documented in `docs/openapi.yaml` (backend) and new screens listed in `docs/SCREENS.md` (app)
- No `TODO` left without an issue reference in `docs/PROGRESS.md`
- Phase report written (Appendix G)

### 0.3 Stop-and-ask conditions
Stop and ask the human when: a required external credential or account is missing (Firebase, Google Maps, Apple Developer); an SRS requirement is contradictory; a decision would change a business rule (payments, payouts, cancellation); an Open Item default would be unsafe for production; or a test cannot be made to pass without weakening the requirement. State the question, the options and your recommendation.

---

## 1. Product summary

A single-restaurant delivery system. This build delivers the **Delivery Partner (rider) app** and the **backend** that serves it. Riders log in with phone + Firebase OTP, go Online, are automatically assigned the nearest free rider's order, can accept or reject it and may hold up to two orders at a time (batched pickup), walk a forward-only fulfillment flow, and complete delivery only by entering the customer's 4-digit OTP. Admins handle exceptions (queued orders, reassignment, OTP override, COD cash, payouts) from a separate Admin Panel.

Key rules to keep in mind in every phase:
- A rider may **accept or reject** an assigned order (reject → order returns to the queue, Admin alerted and reassigns manually). 5-min Admin alert if an order is neither accepted nor rejected.
- A rider holds **at most 2 orders** (enforced in the database via rider slots, not only in code). Both are picked up together, then delivered one after another; only the *current stop* can be completed.
- A rider can request cancellation of an accepted order with a reason; **Admin approves** and chooses the outcome (reassign / cancel before pickup; FAILED after pickup).
- No rider available → order waits in a queue; **Admin assigns manually**. No automatic later assignment.
- Rider unresponsive / pings stop → **alert Admin only**; no automatic action.
- Customer may cancel only before `PICKED_UP`.
- COD: rider must confirm cash collected before completing.
- Rider login OTP = 6 digits (Firebase). Delivery OTP = 4 digits (backend-generated).
- English only; India (+91, IST).

---

## 2. Scope boundary of this build

### 2.1 What gets built

| Component | Built here? | Notes |
|---|---|---|
| Flutter rider app (Android + iOS) | Yes | All screens in SRS section 6 |
| Backend: rider-facing REST + WebSocket | Yes | SRS section 8 |
| Backend: **headless Admin API** | Yes | Every `FR-ADM-*` as REST + socket; **no admin UI** |
| Backend: **Integration API** for POS / Customer App | Yes (minimal) | Create order, mark ready, customer cancel, customer reads delivery OTP |
| Admin Panel web UI | **No** | Separate project; this build exposes the API it needs |
| Customer App | **No** | Only the backend interfaces it calls |
| Dev simulator CLI | Yes | `tools/sim` scripts to create orders, mark ready, cancel, read OTP, so the system can be tested end to end without the other apps |

### 2.2 Admin and integration authentication (assumption)
The Admin Panel's own login is out of scope. Implement `AdminGuard` accepting a JWT with `role=ADMIN` signed with `ADMIN_JWT_SECRET`, and `IntegrationGuard` accepting a static service token (`INTEGRATION_TOKEN`) for POS/Customer calls. Provide `tools/mint-admin-token` for development. Record in `docs/DECISIONS.md`. Replace when the Admin Panel SRS defines real auth.

### 2.3 Open Item defaults (use exactly these)

| OI | Default behaviour in this build |
|---|---|
| OI-01 Hosting | Cloud-agnostic. Deliver Docker images, `docker-compose` for local, environment variable docs. No cloud-specific code. |
| OI-02 Maps | Google Maps Platform behind a `MapsProvider` interface (`GoogleMapsProvider`, `HaversineFallbackProvider`). Navigation = deep-link to external maps app. |
| OI-03 After-`PICKED_UP` exceptions | Customer cancel and Admin reassign are **rejected** with `409 ACTION_NOT_ALLOWED_AFTER_PICKUP`. Only Admin OTP-override can complete such an order. No other handling is built. |
| OI-04 Geofence | **Not enforced.** Store lat/lng on every transition and log distance-to-target in the status log metadata (non-blocking) for later analysis. |
| OI-05 Customer status labels | Central mapping file `statusLabels.ts` (backend) so labels can change in one place. Table in SRS 5.3 is the starting point. |
| OI-06 Customer view while queued | Backend exposes status `PENDING_ASSIGNMENT`; Customer App decides display. Admin target time = configurable alert (`queue_alert_after_sec`, default 120). |
| OI-07 Customer SMS | Not built. `CustomerNotifier` interface only (push/socket/webhook). |
| OI-09 Retention | Pings 1 year (decided). Orders, audit log, chat: keep forever for now; no purge job. |
| OI-10 Rates | Seed **placeholder dev values** `base_fare=20.00`, `per_km_rate=5.00`. Production start-up must refuse to run with the placeholder rows (check by `is_placeholder` flag on the config row) and print a clear error. |
| OI-12 Branding / hours | Placeholder app name "Rider", support hours 09:00–23:00 IST, restaurant coordinates unset (start-up warning). All configurable. |

---

## 3. Tech stack and repository layout

### 3.1 Stack (decided in SRS) and implementation defaults (chosen here, changeable by human)

| Layer | Choice | Source |
|---|---|---|
| Mobile | Flutter (stable), Dart, Android 8.0+ (API 26), iOS 13+ | SRS decided |
| Backend runtime | Node.js LTS, **TypeScript (strict)** | SRS: Node.js; TS is a default |
| Backend framework | **NestJS** | default |
| Database | PostgreSQL 16 | SRS decided |
| Cache / live state / jobs | Redis 7, `ioredis`, **BullMQ** | SRS: Redis; BullMQ recommended |
| ORM / migrations | **Prisma** (migrations) with raw SQL where Prisma cannot express it (partial unique index, partitions) | default |
| Real-time | socket.io (NestJS gateway), namespaces `/rider`, `/admin`, `/customer` | SRS decided |
| Validation | `zod` or `class-validator` (pick one, use everywhere) | default |
| Logging | `pino` with redaction | default |
| Backend tests | Jest, supertest, Testcontainers (or docker-compose) | default |
| Auth | Firebase Phone Auth (6-digit) + backend JWT; `firebase-admin` | SRS decided |
| Push | FCM (APNs for iOS) | SRS decided |
| Maps | `google_maps_flutter`; server Routes API | SRS provisional |
| Flutter state | **Riverpod** | default |
| Flutter HTTP | `dio` | default |
| Flutter routing | `go_router` | default |
| Flutter local DB | `drift` with SQLCipher (`sqlcipher_flutter_libs`) | SRS: encrypted SQLite |
| Flutter secure storage | `flutter_secure_storage` | SRS recommended |
| Flutter location | `geolocator` + foreground service (`flutter_foreground_task` or equivalent) | SRS: foreground service |
| Flutter other | `firebase_auth`, `firebase_messaging`, `firebase_crashlytics`, `socket_io_client`, `connectivity_plus`, `url_launcher`, `permission_handler` | default |

### 3.2 Repository layout (monorepo)

```
/
├─ backend/                 NestJS app
│  ├─ src/
│  │  ├─ config/            typed config + DB-backed settings
│  │  ├─ common/            guards, filters, error codes, logging, idempotency
│  │  ├─ domain/            pure logic: state-machine, otp, earnings, geo, eligibility
│  │  ├─ modules/
│  │  │  ├─ auth/ rider/ orders/ dispatch/ tracking/ history/ support/
│  │  │  ├─ admin/ integration/ notifications/ alerts/ jobs/ realtime/
│  │  │  └─ maps/           MapsProvider implementations
│  │  └─ main.ts
│  ├─ prisma/               schema, migrations, seeds
│  └─ test/                 e2e tests
├─ rider_app/               Flutter app (feature-first)
│  └─ lib/
│     ├─ core/              network, storage, theme, router, errors, l10n, permissions
│     ├─ data/              api clients, repositories, local db (drift), sync queue
│     └─ features/          auth, dashboard, orders, otp, tracking, history, profile, support
├─ tools/
│  ├─ sim/                  dev simulator CLI (create/ready/cancel order, read OTP, fake rider pings)
│  └─ mint-admin-token/
├─ docs/                    SETUP, DECISIONS, PROGRESS, SRS-DELTA, openapi.yaml, SCREENS, RUNBOOKS
├─ docker-compose.yml       postgres, redis (AOF persistence ON)
└─ .github/workflows/       CI (default host; change if different)
```

---

## 4. Global engineering conventions

### 4.1 API conventions
- Base path `/api/v1/rider`, `/api/v1/admin`, `/api/v1/integration`, `/api/v1/customer`.
- Success: `{ "data": ... }`. Error: `{ "error": { "code": "STRING", "message": "human readable", "details": {} } }`. Error codes: Appendix D.
- JSON field names `snake_case`. IDs are UUIDs. Timestamps ISO-8601 UTC. Money as **string with 2 decimals** (never float). Distance km as number with 2 decimals.
- Pagination: cursor-based (`?cursor=&limit=`), default limit 20, max 100.
- All mutating rider endpoints accept `client_event_id` (UUID) and are idempotent on it (Section 4.4).
- Every request has a request id (`x-request-id`, generated if absent) logged on every line.

### 4.2 Time and locale
- Store UTC. All "today / this week / this month" boundaries are computed in `Asia/Kolkata`; week = Monday–Sunday (A-12).
- App formats: ₹, `DD MMM YYYY`, 12-hour time, km with 1 decimal (UI-GEN-04).

### 4.3 Real-time event envelope
```json
{ "event_id": "uuid", "type": "order.updated", "ts": "2026-12-05T10:00:00Z", "payload": { } }
```
Events are **hints**; the REST API is the source of truth. The app must reconcile from REST on socket reconnect, app resume and manual refresh (NFR-NOTIF-03).

### 4.4 Idempotency
Table `CLIENT_EVENT_RECEIPT(client_event_id PK, rider_id, order_id, result_status, result_body, created_at)`. On a repeated `client_event_id` return the stored result with the original HTTP status. Receipts are written in the **same DB transaction** as the state change.

### 4.5 Logging redaction
Redact: `authorization`, `otp`, `delivery_otp*`, `id_token`, `fcm_token`, `password`, any field whose key contains `token` or `secret`. Add a unit test that fails if a log line contains a 4-digit OTP value used in the test.

### 4.6 Git and testing
- Small commits, conventional messages (`feat(dispatch): ...`). One PR per task group when working with a human reviewer.
- Backend: unit tests for `domain/`, e2e for every endpoint (happy + each documented error), concurrency tests where stated.
- App: unit tests for logic and repositories, widget tests for each screen state, integration tests for the critical flows.
- Fake clock and fake connectivity utilities are built early (Phase 0/1) and reused.

---

## 5. Domain reference

### 5.1 Order statuses
`NEW, PENDING_ASSIGNMENT, ASSIGNED, ACCEPTED, REACHED_RESTAURANT, PICKED_UP, REACHED_CUSTOMER, DELIVERED, CANCELLED, FAILED`

**Non-terminal statuses** (order occupies a rider slot): `ASSIGNED, ACCEPTED, REACHED_RESTAURANT, PICKED_UP, REACHED_CUSTOMER`. A rider may hold up to 2 (see Appendix I for stacking, eligibility and the new transitions; Appendix I replaces 5.2 and 5.3 wherever they differ).

Order also has a pre-dispatch state before `READY_FOR_DISPATCH` is set by the kitchen. Represent as `NEW` (created, not ready). Dispatch begins when status moves `NEW → (dispatch)`.

### 5.2 Rider-driven transitions
Rider transitions go through `POST /orders/{id}/transition`:

| From | To | Extra rules |
|---|---|---|
| ASSIGNED | ACCEPTED | cancels acknowledgment timer |
| ACCEPTED | REACHED_RESTAURANT | alerts kitchen/admin |
| REACHED_RESTAURANT | PICKED_UP | generates delivery OTP; starts customer live tracking |
| PICKED_UP | REACHED_CUSTOMER | customer app can now show OTP |

`DELIVERED` is **never** set through the transition endpoint; only by OTP verification (Phase 7) or Admin override. `CANCELLED` and assignment changes are system/admin/customer-driven.

### 5.3 Dispatch eligibility (A-08)
A rider is eligible if: `account_status = ACTIVE` AND `work_status = ONLINE` AND has no order in an active status AND last ping age ≤ `rider_ping_max_age_sec` (default 120).

### 5.4 Event catalog
| Direction | Event | Payload (summary) |
|---|---|---|
| server → rider | `order.assigned` | full order view |
| server → rider | `order.updated` | order id, status, changed fields |
| server → rider | `order.cancelled` | order id, reason, payout_review flag |
| server → rider | `order.unassigned` | order id, reason ("reassigned") |
| server → rider | `support.message` | message |
| server → rider | `session.replaced` | — |
| server → rider | `account.suspended` | — |
| rider → server | `heartbeat` | — |
| rider → server | `support.send` | body, optional order_id |
| server → admin | `alert.created`, `fleet.updated`, `order.updated`, `rider.location`, `support.message` | |

---

## 6. Phase overview

| Phase | Name | Main output | Depends on |
|---|---|---|---|
| 0 | Foundations & tooling | Repos, CI, Docker, config, base apps | — |
| 1 | Data layer & core domain logic | Schema, migrations, pure domain modules | 0 |
| 2 | Authentication & session | Login end to end (backend + app) | 1 |
| 3 | App shell, status, dashboard, realtime | Online/Offline, dashboard, sockets, push registration | 2 |
| 4 | Dispatch, queue, timers & Admin/Integration API | Auto-assignment, queue, admin endpoints | 1, 3 |
| 5 | Order lifecycle (backend) | Transitions, cancel, reassign, COD flag, events | 4 |
| 6 | Order lifecycle (rider app) | Assigned list, 7-step flow, notices | 5 |
| 7 | Delivery OTP, COD & completion | OTP verify/lock/resend/override + UI | 5, 6 |
| 8 | Location tracking & maps | Pings, background tracking, map, navigate | 3, 5 |
| 9 | Offline queue & sync | Encrypted queue, sync, conflicts | 6, 7, 8 |
| 10 | History, earnings, profile, support chat | Remaining rider features | 5, 7 |
| 11 | Hardening & non-functional | Security, performance, observability, legal, accessibility | 1–10 |
| 12 | QA, UAT & release | Full acceptance suite, staging, store release | 11 |

Phases 8 and 10 can run in parallel after Phase 7 if two agents are used; all others are sequential.

---

# PHASES

---

## Phase 0 — Foundations & tooling

**Goal:** a runnable skeleton of backend, app and local infrastructure, with CI and conventions in place, so every later phase only adds features.

**Covers:** NFR-OBS-01 (logging base), C-01, C-02, NFR-SEC-09 (secrets handling).

### Tasks
**Backend**
- P0.1 Create `backend/` NestJS TypeScript (strict) project; ESLint, Prettier, Jest, supertest.
- P0.2 `docker-compose.yml`: PostgreSQL 16, Redis 7 with **AOF persistence enabled** (timers depend on it). Healthchecks.
- P0.3 Typed config module: reads env, validates at start-up, fails fast. Provide `.env.example` with every variable (no secrets). Variables include `DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`, `ADMIN_JWT_SECRET`, `INTEGRATION_TOKEN`, `OTP_ENCRYPTION_KEY` (32 bytes base64), `FIREBASE_*`, `GOOGLE_MAPS_SERVER_KEY`, `AUTH_MODE` (`firebase` | `emulator`; `emulator` forbidden when `NODE_ENV=production`, enforce at start-up).
- P0.4 Prisma initialised; first empty migration; `npm run db:migrate`, `db:seed`.
- P0.5 Common layer: request-id middleware, pino logger with redaction (Section 4.5), global exception filter producing the error envelope, error-code enum (Appendix D), response envelope interceptor.
- P0.6 `GET /health` (checks Postgres and Redis) and `GET /version`.
- P0.7 Test utilities: Testcontainers (or compose) bootstrap, fake clock, DB reset helper.
- P0.8 CI pipeline: install, lint, type-check, unit tests, e2e tests (with services), build.

**Flutter app**
- P0.9 Create `rider_app/` with **three flavors**: `dev`, `staging`, `prod` (separate app ids, Firebase configs, API base URLs, Maps keys placeholders).
- P0.10 Feature-first folder structure (Section 3.2), Riverpod, go_router, dio client scaffold, theme with **high-contrast outdoor-readable palette** (UI-GEN-03), 48dp/44pt minimum tap targets, text scale support up to 130% (UI-GEN-02).
- P0.11 Localization: use `flutter gen-l10n` with English only; **every user-visible string lives in ARB** (UI-GEN-05). Add a lint/test that fails on hardcoded user strings in widgets where practical.
- P0.12 Crashlytics wiring (with PII scrubbing), global error handler.
- P0.13 CI job: `flutter analyze`, `flutter test`, build dev flavor.

**Docs**
- P0.14 `docs/SETUP.md`: the **manual human steps** (agent cannot do these): create Firebase projects (dev/staging/prod), enable Phone Auth, add Android SHA-1/256 keys and iOS APNs auth key, enable App Check (Play Integrity / App Attest), create Google Cloud project with billing and Maps SDK for Android/iOS + Routes API, restrict keys (app-restricted client keys, IP-restricted server key), Apple Developer account, Play Console. Use clear placeholders in code until credentials arrive.
- P0.15 Create `docs/DECISIONS.md`, `PROGRESS.md`, `SRS-DELTA.md`.

### Not in this phase
Any feature code, screens beyond a placeholder home, any DB tables.

### Definition of Done (phase-specific)
- `docker compose up` + `npm run start:dev` → `/health` returns OK
- `flutter run --flavor dev` launches a placeholder screen
- CI green for both projects
- Start-up fails with a clear message when a required env var is missing or `AUTH_MODE=emulator` in production

---

## Phase 1 — Data layer & core domain logic

**Goal:** the complete database schema and all **pure business logic** as small, heavily unit-tested modules. No endpoints yet.

**Covers:** SRS section 7 (data), FR-FLOW-01/02 (rules), FR-OTP-01/02/05/06 (logic), FR-EARN-01..03, FR-ASSIGN-02/03/04 (logic + DB guarantee), NFR-SCAL-02 (partitioning).

### Tasks
**Schema (Prisma + raw SQL migration where needed)**
- P1.1 Tables exactly as SRS 7.2: `rider`, `order`, `order_status_log`, `location_ping`, `payout_config`, `support_message`, `admin_audit_log`, `client_event_receipt`.
- P1.2 **Additions required by this spec** (record in `SRS-DELTA.md`):
  - `app_config(key PK, value JSONB, updated_at, updated_by)` — runtime-editable settings (Appendix A)
  - `admin_alert(alert_id PK, type, order_id?, rider_id?, payload JSONB, dedupe_key UNIQUE, created_at, acknowledged_at?, acknowledged_by?)`
  - `order_assignment(id PK, order_id, rider_id, assigned_at, unassigned_at?, reason?)` — history, needed to distinguish "reassigned/cancelled" (409) from "not yours" (403)
  - `payout_config.is_placeholder BOOLEAN`
- P1.3 Enums: `account_status (ACTIVE, SUSPENDED, DEACTIVATED)`, `work_status (ONLINE, OFFLINE)`, `order_status` (Section 5.1 plus `NEW`), `payment_type (COD, ONLINE)`, `platform`, `alert_type (ORDER_NOT_ACCEPTED, NO_PING, ORDER_QUEUED, RIDER_FREE_WITH_QUEUE, OTP_LOCKED, PAYOUT_REVIEW)`, `audit_action` (list in SRS 7.2).
- P1.4 Constraints:
  - `rider.mobile_number` UNIQUE, E.164 format check (`+91` + 10 digits)
  - **Rider slots** so one rider has at most 2 non-terminal orders: add `order.rider_slot SMALLINT CHECK (rider_slot IN (1,2))` and a **partial unique index** on `order(rider_id, rider_slot)` where `status IN ('ASSIGNED','ACCEPTED','REACHED_RESTAURANT','PICKED_UP','REACHED_CUSTOMER')`. Assignment takes the lowest free slot under a rider-row lock. This guarantees FR-ASSIGN-04 / FR-STACK-01 even under races (see Appendix I).
  - `order_status_log` has no UPDATE/DELETE (revoke privileges for the app role, or trigger that raises) — immutable.
  - Indexes: `order(status)`, `order(rider_id, status)`, `order(ready_at)` for queue, `order_status_log(order_id, server_ts)`, `location_ping(rider_id, server_ts)`, `support_message(rider_id, created_at)`.
- P1.5 `location_ping` is **range-partitioned monthly on `server_ts`**. Provide a SQL function/job helper that creates the next 2 months' partitions; seed creates current and next month.
- P1.6 Seeds (dev only): 5 riders (numbers in `+91 99999 0000x` range), 1 placeholder payout config (`is_placeholder=true`), default `app_config` rows (Appendix A).

**Pure domain modules (`backend/src/domain/`), each with exhaustive unit tests**
- P1.7 `state-machine`: transition table (Section 5.2 plus system transitions), `canTransition(from,to,actor)`, `isActive(status)`, `isCancellable(status)` (true for `NEW`, `PENDING_ASSIGNMENT`, `ASSIGNED`, `ACCEPTED`, `REACHED_RESTAURANT`). Test every pair in the full matrix (allowed and forbidden).
- P1.8 `otp`: `generateDeliveryOtp()` (cryptographically secure 4-digit, leading zeros allowed), `encrypt/decrypt` (AES-256-GCM with random nonce, key from env), `constantTimeEquals`. Tests: format, uniqueness not required, tamper detection.
- P1.9 `earnings`: `compute(base, perKm, distanceKm) → string` using decimal arithmetic (no float), rounding half-up to 2 decimals. `selectConfigAt(configRows, assignedAt)`.
- P1.10 `geo`: Haversine; `shortlist(riders, point, n)`.
- P1.11 `eligibility`: pure function per Section 5.3 with injectable clock.
- P1.12 `config` service: typed getters for Appendix A keys, DB value overrides env default, in-memory cache with Redis pub/sub invalidation.
- P1.13 `status-labels` mapping module (OI-05).

### Not in this phase
HTTP endpoints, sockets, jobs, Firebase.

### Definition of Done (phase-specific)
- `npm run db:migrate` on an empty database creates everything; rollback script exists for each migration
- Concurrency test: two transactions try to put the same rider on two active orders → exactly one succeeds, the other violates the unique index
- Status-log immutability test passes (an UPDATE/DELETE attempt fails)
- Domain unit-test coverage ≥ 95% lines for `domain/`

---

## Phase 2 — Authentication & session

**Goal:** a registered rider can log in on the app with phone + 6-digit Firebase OTP and get a persistent, secure session; suspended/unknown numbers are handled.

**Covers:** FR-AUTH-01..12, NFR-SEC-01..06 (auth parts), UI-LOGIN-01, UI-OTP-01, API-FIREBASE-01, TC-01..05 (login parts).

### Backend tasks
- P2.1 `POST /auth/check-number` — body `{mobile_number}`. Returns `{registered:true}` only for an `ACTIVE` rider; otherwise `404 NUMBER_NOT_REGISTERED` (and `403 ACCOUNT_INACTIVE` for suspended/deactivated). No OTP is sent here (the app calls Firebase after a positive answer). Rate limit: per number and per IP (Appendix A) via Redis, `429 RATE_LIMITED` with `retry_after`.
- P2.2 `POST /auth/verify` — body `{firebase_id_token, platform, device_id}`. Verify with Firebase Admin SDK, require `phone_number` claim to equal a rider's `mobile_number` and rider `ACTIVE`. Create a new session id, store in `rider.current_session_id`, issue **JWT** (30 days, claims: `sub` rider_id, `role=RIDER`, `sid`). Publish an internal `session.replaced` event for the old session (delivered via socket in Phase 3). Rate limited.
- P2.3 `AUTH_MODE=emulator` path for dev/test: accepts tokens from the Firebase Auth emulator; hard-disabled in production (Phase 0 check).
- P2.4 `JwtAuthGuard`: validates signature/expiry, then checks `sid == rider.current_session_id` and `account_status == ACTIVE`; returns `401 UNAUTHENTICATED` or `401 ACCOUNT_INACTIVE`. Cache rider auth state in Redis (`rider:{id}:authstate`, short TTL) and **delete the cache key whenever account status or session changes** so suspension is effective on the next request (FR-AUTH-08).
- P2.5 `POST /auth/logout` — clears `current_session_id`; **blocked with `409 ACTIVE_DELIVERY_EXISTS`** if the rider has an active order (FR-AUTH-10).
- P2.6 Rider-scoped data access helper that injects `rider_id` from the JWT in every query (NFR-SEC-04); never trust a rider id from the body or path.
- P2.7 Tests: check-number matrix (registered/unknown/suspended/rate-limited), verify (valid/invalid/expired Firebase token, mismatched phone), single-device invalidation, logout blocked/allowed, guard behaviour after suspension (simulate via DB update + cache invalidation).

### Flutter tasks
- P2.8 Splash: reads token from secure storage; if present call `GET /me` (Phase 3 provides; until then a stub) to validate; route to Dashboard or Login. Loading state shown.
- P2.9 Login screen (UI-LOGIN-01): fixed `+91` prefix, 10-digit numeric input, "Send OTP" enabled only at 10 digits (FR-AUTH-01). On tap: call `check-number`; errors shown inline: not registered ("This number is not registered. Contact the restaurant admin."), inactive ("Your account is inactive. Contact the restaurant admin."), rate limited, network error. Then call Firebase `verifyPhoneNumber`.
- P2.10 OTP screen (UI-OTP-01): 6-digit input, SMS autofill where supported, 30-second resend countdown (configurable value from constants file), "Change number" returns to the previous screen keeping the number (FR-AUTH-06/07). Wrong code → inline "Invalid OTP code entered. Please try again." and field stays editable (FR-AUTH-05). Handle Firebase errors: invalid code, expired code, too many requests, quota, network. Handle Android **auto-verification** (instant verification without typing).
- P2.11 After Firebase success: send ID token to `/auth/verify`; store JWT with `flutter_secure_storage` (Android Keystore-backed, iOS Keychain) (NFR-SEC-02). Store nothing else sensitive.
- P2.12 Dio interceptor: attaches JWT; on `401` clears the session and navigates to Login with message from the error code (`UNAUTHENTICATED` → generic expired message; `ACCOUNT_INACTIVE` → screen N5). A session-replaced response shows "Logged in on another device" (FR-AUTH-11).
- P2.13 Logout use-case (called from Phase 3 profile screen): confirmation dialog text "Are you sure you want to log out?"; calls API; handles `ACTIVE_DELIVERY_EXISTS` by showing "Complete your active delivery before logging out"; on success wipes secure storage and local DB (Phase 9) and returns to Login (FR-AUTH-09/10).
- P2.14 Tests: widget tests for each screen state (loading, error, disabled button), unit tests for the auth repository, integration test with the Firebase emulator where feasible.

### Not in this phase
Dashboard content, FCM token registration, sockets.

### Definition of Done (phase-specific)
- Full login works on both platforms against the dev backend with a real or emulated Firebase
- Unknown number never triggers a Firebase SMS (verify by test: Firebase is not called)
- Token is stored only in secure storage (test/inspection)
- Second login on another device invalidates the first on its next API call

---

## Phase 3 — App shell, Online/Offline, dashboard, real-time connection, push registration

**Goal:** after login the rider sees a working shell: dashboard with counters, Online/Offline toggle with permission handling, a live socket connection and push registration.

**Covers:** FR-DASH-01..07, FR-PROF-02 (logout entry), NFR-COMP-01..03, UI-DASH-01/02, UI-PERM-01, UI-BATT-01, NFR-NOTIF-03 (reconcile), API-FCM-01 (registration), TC-05, TC-25.

### Backend tasks
- P3.1 `GET /me` → profile (name, mobile, vehicle_type, profile_photo_url, work_status, account_status).
- P3.2 `PATCH /me/status` — body `{work_status, lat?, lng?, client_event_id}`. Going `ONLINE` requires lat/lng (written to Redis as the first ping so the rider is immediately eligible-aware). Going `OFFLINE` with an active order → `409 ACTIVE_DELIVERY_EXISTS` (FR-DASH-02). Emits `fleet.updated` to admin. After a rider becomes `ONLINE` run the "rider free with queue" check hook (Phase 4 implements the hook; stub now).
- P3.3 `POST /devices/fcm-token` — body `{fcm_token, platform}`; upsert on rider; invalid/old token cleanup when FCM reports unregistered (wire in Phase 4's notifier).
- P3.4 `GET /dashboard` → `{ work_status, active_order (summary|null), assigned_count (0|1), completed_today (IST) }`.
- P3.5 Socket gateway `/rider`: authenticate with JWT in handshake (same guard logic including `sid`), join room `rider:{id}`, `heartbeat` every `socket_heartbeat_sec` writes `rider:{id}:presence` with TTL; on `session.replaced` / `account.suspended` internal events emit the event and disconnect the socket. Admin namespace `/admin` skeleton (AdminGuard) — events added later.
- P3.6 Tests: status transitions, active-order guard, dashboard counts incl. IST day boundary (fake clock), socket auth (valid, expired, wrong `sid`), presence TTL.

### Flutter tasks
- P3.7 App shell with bottom navigation (Dashboard, Orders, History, Profile) per wireframes; History/Profile can show placeholders until Phase 10 but Profile already hosts **Logout** (Phase 2 use-case) and read-only identity fields (UI-PROF-01 basic).
- P3.8 **Permission service** implementing the full flow (NFR-COMP-03, UI-PERM-01): (1) show N1 disclosure screen explaining why location (including background) is needed, (2) request While-In-Use, (3) request Always/background (Android 10+ separate step; iOS "Always" upgrade), (4) check device location services on. States: granted, denied, permanently denied (deep link to settings), services off. Going Online is **blocked** unless the required level is granted (TC-25).
- P3.9 Dashboard screen (UI-DASH-01): large ONLINE/OFFLINE switch indicating state by colour **and** text; Active Delivery card (hidden when none); Assigned badge; Completed-today counter; pull-to-refresh / refresh button (FR-DASH-05/06). Offline switch blocked during active delivery with "Complete your active delivery first." (FR-DASH-02).
- P3.10 Connectivity banner (UI-DASH-02) driven by `connectivity_plus` + socket state (persistent header banner).
- P3.11 FCM: request notification permission (iOS and Android 13+), register/refresh token with backend, show foreground notifications, handle taps (deep-link routing stub; real targets in Phase 6).
- P3.12 Socket client: connect after login, auto-reconnect with backoff, send heartbeat, expose a Riverpod stream of events; **on every (re)connect and app resume refetch `/dashboard` and active order** (reconcile).
- P3.13 FR-DASH-07: if permission/services are revoked while Online and idle → call status OFFLINE and show reason; during active delivery show a persistent warning (the no-ping alert in Phase 8 handles the backend side).
- P3.14 Android battery-optimization guide (N7, UI-BATT-01) shown once at first login with a button to the system setting; dismissible.
- P3.15 Handle `session.replaced` and `account.suspended` socket events: clear session, go to Login/N5.
- P3.16 Tests: widget tests for every dashboard state, permission-flow unit tests with a fake permission gateway, socket reconnection test with a fake server.

### Not in this phase
Order list/flow, location pings, maps.

### Definition of Done (phase-specific)
- Rider can go Online/Offline; blocked correctly without permission and with an active order
- Admin token holder can suspend a rider (use DB or the Phase 4 endpoint when available) and the app logs out immediately via socket
- Notification permission and token registration work on both platforms

---

## Phase 4 — Dispatch, queue, timers, Admin API & Integration API

**Goal:** when an order is ready, the system assigns it to the nearest eligible rider atomically, or queues it for manual admin assignment; timers and alerts exist; Admin and Integration APIs are available.

**Covers:** FR-ASSIGN-01..09, FR-ACK-01..04, FR-REASSIGN-01 (assignment part), FR-ADM-01..05/08 (partial), FR-AUTH-08 (suspend), NFR-SEC-06, NFR-PERF-04, API-MAPS-02, API-FCM-01, TC-06, 07, 08, 09, 04.

### Backend tasks
**Integration API (minimal, service-token protected)**
- P4.1 `POST /integration/orders` — creates an order in `NEW` with: `customer_id`, `customer_name`, `delivery_address`, `drop_lat/lng`, `payment_type`, `total_amount`, `cod_amount?`. Pickup coordinates come from `app_config` (restaurant location).
- P4.2 `POST /integration/orders/{id}/ready` — sets `ready_at`, runs dispatch.

**Maps abstraction**
- P4.3 `MapsProvider` interface: `routeDistances(origins[], destination)` and `route(origin, destination)`. Implementations: `GoogleMapsProvider` (Routes API: route matrix for the shortlist; single route for restaurant→customer; timeouts, 1 retry), `HaversineFallbackProvider` (straight-line × `route_fallback_factor`, default 1.3, configurable — addition recorded in SRS-DELTA). Automatic fallback on provider error with a warning log and metric. Budget protection: cache identical route queries for a short TTL; quota/usage counters.

**Dispatch engine**
- P4.4 `DispatchService.dispatch(orderId)`:
  1. Load order; ignore if not `NEW`/`PENDING_ASSIGNMENT` re-run.
  2. Candidate riders per Section 5.3 (last ping from Redis).
  3. Rank by Haversine to restaurant, shortlist `dispatch_shortlist_size` (default 5).
  4. Get route distances from `MapsProvider`; pick the shortest. Tie → rider idle longest.
  5. Compute `distance_km` restaurant→customer (route; fallback per above) and store.
  6. **Atomic assignment** in one transaction: lock the rider row (`SELECT … FOR UPDATE`), re-check eligibility and no active order, set order `ASSIGNED` + `rider_id` + `assigned_at`, insert `order_assignment`, write `order_status_log`. If the partial unique index or re-check fails, try the next candidate.
  7. After commit: emit `order.assigned` (socket), send FCM push (title/body operational only), schedule the acknowledgment timer.
  8. If no candidate: set `PENDING_ASSIGNMENT`, create `ORDER_QUEUED` alert (dedupe key per order), emit to admin. **Do not auto-retry** (FR-ASSIGN-06).
- P4.5 Dispatch must complete within `NFR-PERF-04` (5 s): enforce timeouts on Maps calls; on overall budget exceeded use fallback and continue.
- P4.6 `NotificationService` (FCM wrapper): data+notification message, **dry-run mode** for tests, removes invalid tokens. Allowed push types are an enum with exactly four values: `ASSIGNMENT, CANCELLED, UNASSIGNED, SUPPORT_REPLY` (NFR-NOTIF-01/02) — adding a fifth must require changing the enum (and a test asserts the enum).

**Timers (BullMQ)**
- P4.7 Acknowledgment timer: delayed job `ack:{orderId}:{riderId}:{assignedAtEpoch}` with delay `accept_timeout_min`. On fire: only if order is still `ASSIGNED`, same rider, same `assigned_at` → create `ORDER_NOT_ACCEPTED` alert (dedupe key) and emit to admin. No auto-reassign (FR-ACK-02). Timer removed on accept, cancel, reassign (FR-ACK-03). Jobs persisted (Redis AOF) and restored after restart; test by restarting the worker (FR-ACK-04).
- P4.8 "Rider free with queue" hook (FR-ASSIGN-07): called when a rider becomes ONLINE or finishes/cancels an order; if the queue is non-empty create `RIDER_FREE_WITH_QUEUE` alert (deduped per rider per queue-state) and notify admin.
- P4.9 Queue-age alert: repeatable job (every 30 s) flags queued orders older than `queue_alert_after_sec` (default 120; OI-06) by re-alerting with escalation count.

**Alerts**
- P4.10 `AlertsService` with dedupe keys; admin socket event `alert.created`; REST list + acknowledge.

**Admin API (AdminGuard; every mutating call writes `admin_audit_log` — NFR-SEC-06)**
- P4.11 Riders: `POST /admin/riders` (name, mobile +91, vehicle_type, photo_url), `GET /admin/riders`, `PATCH /admin/riders/{id}` (identity fields), `POST /admin/riders/{id}/suspend|deactivate|reactivate`. Suspend/deactivate: set status, **delete auth cache, clear session, emit `account.suspended`**, set work_status OFFLINE. If the rider has an active order: allowed, but create an Admin alert and require the admin to reassign (do not auto-handle).
- P4.12 Fleet: `GET /admin/fleet` (rider status, last position from Redis, active order id).
- P4.13 Queue: `GET /admin/queue` (FIFO by `ready_at`), `POST /admin/orders/{id}/assign` `{rider_id}` — rider must be ONLINE, ACTIVE, no active order; uses the same atomic assignment routine.
- P4.14 `GET/PUT /admin/payout-config` (append new dated row; never edit old rows — FR-EARN-03), `GET/PUT /admin/config` for allow-listed `app_config` keys.
- P4.15 `GET /admin/alerts`, `POST /admin/alerts/{id}/ack`.
- P4.16 Start-up guard: in production refuse to start if the latest payout config `is_placeholder=true` or restaurant coordinates are missing (OI-10, OI-12).

**Simulator**
- P4.17 `tools/sim`: commands `create-order`, `ready`, `fake-rider-online --lat --lng` (calls rider APIs with a dev token), so dispatch can be exercised without the app.

**Tests**
- P4.18 Unit: shortlist/tie-break. E2E: TC-06 (3 riders, nearest chosen), TC-07 (none eligible → `PENDING_ASSIGNMENT` + alert + manual assign works), TC-08 (two orders ready at once, one free rider → exactly one assigned; run 50 times), TC-09 (timer fires once, not after accept, survives restart, uses fake clock), Maps failure fallback, stale-ping rider excluded, suspended rider excluded.

### Not in this phase
Rider transitions, cancel, OTP, location ping API (riders' pings come from the simulator/Redis directly for tests).

### Definition of Done (phase-specific)
- The concurrency test passes repeatedly with no double assignment
- No code path assigns a queued order automatically
- Every admin mutation has an audit-log test
- Alert dedupe verified (same condition does not create duplicates)

---

## Phase 5 — Order lifecycle (backend)

**Goal:** the complete server-side order flow after assignment: acknowledgment, forward-only steps, cancellation, reassignment effects, COD flag, event propagation, idempotency and audit.

**Covers:** FR-FLOW-01..06, FR-ACK-01/03, FR-CANCEL-01..04, FR-REASSIGN-01..04, FR-PAY-01/02 (backend), FR-OTP-01 (generation only), FR-EARN-01/02 (distance + calc readiness), NFR-SEC-04, TC-10 (backend), 11, 16, 17, 18, 26.

### Tasks
- P5.1 `GET /orders/active` and `GET /orders/{id}` — the order must belong to the caller (via JWT rider id); **never include the delivery OTP**. View fields: order id, customer name, address, drop lat/lng, pickup lat/lng, amount, payment_type, cod_amount, distance_km, status, timestamps, `allowed_next_action`.
- P5.2 `POST /orders/{id}/transition` — body `{to_status, client_event_id, client_ts, lat, lng, source?}`.
  - Validate ownership; if not the current assignee: check `order_assignment` history → `409 ORDER_REASSIGNED` if previously assigned to the caller and reassigned, `409 ORDER_CANCELLED` if cancelled, else `403 FORBIDDEN` (FR-OFF-05, NFR-SEC-04).
  - Reject `to_status` of `DELIVERED`/`CANCELLED` (`400 VALIDATION_ERROR`).
  - Validate with the state machine; `409 INVALID_TRANSITION` for skipped, repeated or out-of-order (FR-FLOW-02).
  - Single DB transaction: update order (set the timestamp column), insert `order_status_log` (from, to, `server_ts`, `client_ts`, actor, lat/lng, `source`, metadata with distance-to-target for OI-04), write idempotency receipt.
  - Side effects after commit: cancel ack timer on `ACCEPTED`; `REACHED_RESTAURANT` → event `order.rider_at_restaurant` to admin (kitchen alert; integration webhook hook configurable); `PICKED_UP` → generate and **encrypt-store** delivery OTP, reset `otp_failed_attempts`, `otp_resend_count`; `REACHED_CUSTOMER` → customer notification.
- P5.3 `OrderEventPublisher`: publishes `order.updated` to `/rider` room, `/admin`, and a customer channel (`CustomerNotifier` interface, default = socket namespace `/customer` room `order:{id}` secured by integration token, plus optional webhook URL from config — OI-05).
- P5.4 `POST /orders/{id}/cash-collected` — only for `COD` and status `REACHED_CUSTOMER`; sets `cash_collected=true`, `cash_collected_at`; idempotent.
- P5.5 **Customer cancel**: `POST /customer/orders/{id}/cancel` (IntegrationGuard) `{reason}`. Allowed statuses from `isCancellable`. After `PICKED_UP` → `409 ACTION_NOT_ALLOWED_AFTER_PICKUP` (FR-CANCEL-01, OI-03). Effects in one transaction: status `CANCELLED`, `cancelled_at/by/reason`, close the open `order_assignment`, free the rider; after commit remove timers, emit `order.cancelled` to rider + FCM push `CANCELLED`, run the "rider free with queue" hook. If the previous status was `REACHED_RESTAURANT`: set `payout_review_flag=true` and create `PAYOUT_REVIEW` alert (FR-CANCEL-03).
- P5.6 **Admin payout adjustment**: `POST /admin/orders/{id}/payout-adjustment` `{amount>=0, reason}` → sets `earnings_adjustment`, `adjustment_reason`, audit log (FR-CANCEL-03, FR-EARN-04).
- P5.7 **Admin reassign**: `POST /admin/orders/{id}/reassign` `{rider_id, reason}` — allowed in `ASSIGNED, ACCEPTED, REACHED_RESTAURANT` only; otherwise `409 ACTION_NOT_ALLOWED_AFTER_PICKUP`. Transaction: close old assignment (`reason`), lock new rider, check ONLINE/ACTIVE/free, assign (status back to `ASSIGNED`, new `assigned_at`), log with previous rider, audit. After commit: old rider gets `order.unassigned` + push `UNASSIGNED`; new rider normal assignment flow (event, push, new ack timer); old timers removed (FR-REASSIGN-01..04). Subsequent calls from the old rider return `409 ORDER_REASSIGNED`.
- P5.8 `GET /admin/orders` (filters: status, rider, date) and `GET /admin/orders/{id}` including the status log (no OTP value).
- P5.9 `GET /customer/orders/{id}/delivery-otp` (IntegrationGuard): returns the decrypted OTP **only** when status is `REACHED_CUSTOMER`; otherwise `409 OTP_NOT_AVAILABLE`. Add to SRS-DELTA (this is the interface A-05 implies).
- P5.10 Config: `status-labels` mapping used by customer-facing events.
- P5.11 Tests: full happy path through `REACHED_CUSTOMER` (TC-10 backend), skipped/duplicate/out-of-order (TC-11), idempotent retry returns identical response and creates one log row, cancel in each cancellable status and rejection after pickup (TC-16), payout-review flow (TC-17), reassign + stale events from old rider (TC-18), data isolation across riders (TC-26), OTP never in any rider response (snapshot test over all rider endpoints), concurrency: transition and cancel racing.

### Not in this phase
OTP verification/completion (Phase 7), location, offline client behavior.

### Definition of Done (phase-specific)
- Every transition produces exactly one `order_status_log` row; log immutability still enforced
- A property-style test generates random sequences of transition calls and asserts the order never reaches an invalid state
- OpenAPI updated for rider, admin, integration and customer endpoints

---

## Phase 6 — Order lifecycle (rider app)

**Goal:** the rider can see an assigned order, acknowledge it and move through the 7-step flow in the app, with live updates and clear handling of cancellation/reassignment.

**Covers:** FR-ASSIGN-08/09, FR-ACK-01, FR-FLOW-01..07, FR-CANCEL-02, FR-REASSIGN-02, FR-DASH-03/04, UI-ORD-01, UI-FLOW-01, UI-NOTICE-01, NFR-NOTIF-03, TC-10 (app), TC-16/18 (rider side).

### Tasks
- P6.1 Orders tab: **Assigned Orders list** (0 or 1 item) and **Order Detail** (UI-ORD-01): customer name, address, order amount, payment type (COD amount highlighted), distance. **Primary "Accept Order" button and secondary "Reject Order" button** (design 3.3), with the reject confirmation dialog and optional reason chips (FR-REJECT-01). Reject is shown only while the order is ASSIGNED; after acceptance the equivalent is "Cancel Delivery" (cancel request, see Appendix I).
- P6.2 **Active order screen** with a stage stepper (Accepted → At restaurant → Picked up → At customer → Delivered) and one primary action button labelled with the next step: "Accept Order", "Reached Restaurant", "Pickup Confirmed", "Reached Customer" (UI-FLOW-01). A map card placeholder is reserved (Phase 8 fills it).
- P6.3 **Confirmation dialogs** on the steps `Reached Restaurant`, `Pickup Confirmed`, `Reached Customer` (FR-FLOW-07). Pickup dialog text asks the rider to verify the order items.
- P6.4 Each action: generate `client_event_id` (UUID v4) **once per user intent** and reuse it on retries; capture current lat/lng (best-effort, short timeout; if unavailable send nulls); call `/transition`; optimistic UI disabled state while in flight; success updates local state from the response.
- P6.5 Error mapping: `INVALID_TRANSITION` → refetch order and show current state with a short notice; `ORDER_CANCELLED` / `ORDER_REASSIGNED` → notice modal N2 (UI-NOTICE-01) then clear the active order and return to Dashboard; network error → inline retry (offline queue arrives in Phase 9; this phase still shows a clear "no connection" state).
- P6.6 State management: single `activeOrderProvider` fed by REST (on start, resume, reconnect, manual refresh) and socket events (`order.assigned`, `order.updated`, `order.cancelled`, `order.unassigned`). Reducer ignores events older than the current known `updated_at`.
- P6.7 **New assignment UX**: on `order.assigned` (foreground) show an in-app banner and navigate to the order; in background/terminated the FCM tap deep-links to the order detail (`/orders/{id}`); ensure a push received while the app is killed still opens the correct screen.
- P6.8 Dashboard active card and Assigned badge (FR-DASH-03/04) now bound to real data.
- P6.9 Cancellation notice N2: message distinguishes "Order cancelled by customer" and "Order reassigned"; if `payout_review` is true show "Admin will review your payout".
- P6.10 **Polling fallback** (NFR-REL-03): if the socket is disconnected for more than 10 s, poll the active order every `polling_interval_sec` (default 15) until reconnected.
- P6.11 Tests: widget tests for every stage and error state; integration test (mock server) walking steps 1–5; test that the reducer handles out-of-order events; test deep-link from a simulated push payload.

### Not in this phase
OTP entry/completion, COD cash prompt (Phase 7), maps, offline queue.

### Definition of Done (phase-specific)
- With the simulator creating and readying an order, a rider on a real device receives the push, opens the order, and walks to `REACHED_CUSTOMER`
- Cancelling or reassigning from the Admin API immediately clears the screen and shows the notice
- Reject appears only for ASSIGNED orders and Cancel Delivery only after acceptance (widget tests)

---

## Phase 7 — Delivery OTP, COD cash & completion

**Goal:** delivery can only be completed by the correct 4-digit customer OTP (or an Admin override), with attempt limits, resend, COD cash confirmation and earnings calculation.

**Covers:** FR-OTP-01..08, FR-PAY-02..04, FR-FLOW-05, FR-EARN-01/02, FR-ADM-06/07, UI-FLOW-02, UI-OTP-02, UI-DONE-01, NFR-SEC-06/07, TC-12, 13, 14, 15, 22 (partly).

### Backend tasks
- P7.1 `POST /orders/{id}/otp/verify` — body `{otp, client_event_id}`; rider must be the assignee; status must be `REACHED_CUSTOMER`.
  - If `payment_type=COD` and not `cash_collected` → `409 CASH_NOT_CONFIRMED`.
  - If `otp_locked` → `409 OTP_LOCKED`.
  - Increment attempts **atomically** (single SQL `UPDATE … SET otp_failed_attempts = otp_failed_attempts + 1 … RETURNING`) only when the comparison fails; on reaching `otp_max_attempts` (default 5) set `otp_locked=true`, create `OTP_LOCKED` alert, emit to admin.
  - Wrong → `422 OTP_INVALID` with `attempts_left`.
  - Correct → **one transaction** (FR-FLOW-05): log `OTP_VERIFIED` event, set `DELIVERED`, `delivered_at`, compute and store `earnings` using the payout config effective at `assigned_at` and the stored `distance_km`, close assignment, free rider, write idempotency receipt. After commit: events to rider/admin/customer, run "rider free with queue" hook.
  - Constant-time comparison; never log the submitted OTP.
- P7.2 `POST /orders/{id}/otp/resend` — rider is assignee, status `REACHED_CUSTOMER`; limit `otp_resend_max` (default 3) per order and `otp_resend_cooldown_sec` (default 30) → `429 RATE_LIMITED` with `retry_after`. Action: `CustomerNotifier.sendOtpReminder(orderId)` = push/socket telling the customer to open the app to see the code. **The reminder never contains the code** (A-10, FR-OTP-08).
- P7.3 `POST /admin/orders/{id}/override-delivery` — body `{reason (required), cash_collected?: boolean}`; allowed when the order is in an active status ≥ `PICKED_UP` (covers locked OTP, customer device failure and OI-03). For COD the admin must state whether cash was collected; sets `delivered_via_override=true`; same completion routine as P7.1 (earnings, freeing the rider); audit log with reason (FR-OTP-07, NFR-SEC-06).
- P7.4 Admin COD: `GET /admin/cash` (per rider and per order: collected, unsettled), `POST /admin/orders/{id}/cash-settle` (sets `cash_settled_at/by`, audit) (FR-PAY-04).
- P7.5 Tests: invalid then valid (TC-13); lockout at 5 and override (TC-14); resend limits and cooldown, reminder has no code (TC-15); COD blocked until confirmed (TC-12); concurrent wrong attempts from two requests never exceed the limit by more than zero (atomic); earnings correct for rounding cases; completion transaction rolls back fully if any step fails (inject failure); OTP absent from logs.

### Flutter tasks
- P7.6 **COD cash prompt** (N3, UI-FLOW-02): at `REACHED_CUSTOMER` for COD, show "Collect ₹X in cash" with a confirm button; calls `/cash-collected`; **Verify & Complete stays disabled until confirmed**.
- P7.7 **OTP screen** (UI-OTP-02): custom 4-digit keypad, masked/visible toggle, "Verify & Complete", inline error with attempts left, **locked state N4** with "Contact support" button (opens support chat; chat arrives in Phase 10 — link to the route, show a placeholder until then), resend button with cooldown timer and remaining resend count.
- P7.8 Online-only behaviour: if there is no connectivity show "Connect to the internet to continue." and do not queue anything (FR-OFF-06).
- P7.9 **Delivery completion screen** (UI-DONE-01): success message, earnings for this delivery, buttons Home and History. Dashboard counters refresh.
- P7.10 Map the errors: `OTP_INVALID`, `OTP_LOCKED`, `CASH_NOT_CONFIRMED`, `RATE_LIMITED`, `ORDER_CANCELLED/REASSIGNED`.
- P7.11 Tests: widget tests for COD gating, keypad, error states, locked state; integration test for the full 7-step flow end to end through the simulator (TC-10 complete).

### Not in this phase
Offline queue (OTP verify is explicitly never queued), history screen.

### Definition of Done (phase-specific)
- A full order from `ready` to `DELIVERED` works on a device with the simulator, for both ONLINE and COD payment
- Admin override completes a locked order and appears in audit log
- Snapshot test proves no rider-facing response or log contains the delivery OTP

---

## Phase 8 — Location tracking & maps

**Goal:** reliable GPS pings from the rider (including background), a live location pipeline, alerts when pings stop, and the map/route/navigate experience.

**Covers:** FR-TRACK-01..06, FR-DASH-07, UI-MAP-01, UI-PERM-01 (complete), UI-BATT-01, API-MAPS-01..03, NFR-PERF-03, NFR-SEC-08, TC-19, TC-25, TC-30.

### Backend tasks
- P8.1 `POST /location/pings` — body `{pings:[{lat,lng,accuracy_m,client_ts,order_id?}], client_event_id}`; max `max_ping_batch` (100); validate coordinates, reject timestamps in the future by > 5 min; rider scoped. Behaviour:
  - Update Redis `rider:{id}:loc` **only if** `client_ts` is newer than the stored value (out-of-order tolerant).
  - Persist rows to `location_ping` **only if** the rider currently has an active order and the ping's `order_id` matches it (FR-TRACK-02). Idle pings never touch the DB.
  - Reject pings from riders with `work_status=OFFLINE` (NFR-SEC-08) with `409 RIDER_OFFLINE` (app must not send them).
- P8.2 Broadcast `rider.location` to `/admin` and to the customer tracking room for the order **only once status ≥ `PICKED_UP`** (FR-TRACK-03). Throttle broadcasts to at most one per 5 s per rider.
- P8.3 **No-ping watcher** (FR-TRACK-05): repeatable job every 60 s; for each active delivery whose latest ping age > `no_ping_alert_min` (default 5 min) create a `NO_PING` alert with a dedupe key per order per outage (new alert only after pings resumed and stopped again). Takes **no automatic action**.
- P8.4 **Partition maintenance job**: daily, create upcoming monthly partitions; **purge job** drops partitions entirely older than `ping_retention_days` (365) (FR-TRACK-04). Tests with fake clock.
- P8.5 `GET /orders/{id}/route` — rider is assignee; returns `{polyline, distance_km, duration_min}` from `MapsProvider` (rider→current target depending on status: restaurant until `PICKED_UP`, then customer); cached briefly; the Maps server key stays on the server (API-MAPS-02/03). On provider failure returns `503 MAPS_UNAVAILABLE` (app falls back).
- P8.6 Tests: out-of-order pings, batch limits, DB write only during active delivery, offline rider rejection, broadcast gating by status (TC), no-ping alert fires once and re-arms (TC-19), purge boundary.

### Flutter tasks
- P8.7 **Tracking service**:
  - Android: **foreground service** with persistent notification ("Delivery in progress" / "You are online"), started when going Online, stopped when Offline.
  - iOS: background location (`UIBackgroundModes: location`, `allowsBackgroundLocationUpdates`, `pausesLocationUpdatesAutomatically=false`), blue-bar indicator acceptable.
  - Intervals (A-09, configurable): 10 s during an active delivery, 30 s Online idle, **none while Offline** (NFR-SEC-08). Adjust interval dynamically when an order becomes active/inactive.
  - Batch pings (up to 100) and send; on failure keep in memory until Phase 9 gives them durable storage; attach `order_id` while a delivery is active.
- P8.8 Complete the permission flow from Phase 3 now that real background tracking exists: handle "permission downgraded while running" (FR-DASH-07).
- P8.9 **Map screen** (UI-MAP-01) embedded in the active order screen: rider marker, restaurant marker, customer marker, route polyline from `/orders/{id}/route` (refresh route when the target changes after pickup, not on every ping). Camera follows rider with a recenter button.
- P8.10 **Navigate button**: Android `google.navigation:q=<lat>,<lng>`; fallback `https://www.google.com/maps/dir/?api=1&destination=<lat>,<lng>`; iOS prefer `comgooglemaps://` if installed else Apple Maps URL. If no app can open, show the address text with a copy button.
- P8.11 **Maps failure fallback** (API-MAPS-03): if tiles or route fail, still show the order card, address and Navigate button; show a small non-blocking notice.
- P8.12 Android OEM resilience: detect likely background kill (no pings for > 2 intervals while Online) and show the battery-optimization guide again (UI-BATT-01) once per day at most.
- P8.13 Tests: unit tests for the interval controller (state → interval), fake location stream, widget tests for map failure states; **manual device test plan** in `docs/TESTPLAN-device.md` for TC-30 (2-hour delivery, 3 Android OEMs + 1 iPhone, no ping gap > 60 s).

### Not in this phase
Durable offline storage of pings (Phase 9).

### Definition of Done (phase-specific)
- Live location visible through the admin socket and in Redis; database holds pings only for active deliveries
- Killing the rider's network for > 5 minutes during a delivery creates exactly one `NO_PING` alert
- TC-30 device run is executed and recorded (or explicitly flagged as pending human devices)

---

## Phase 9 — Offline queue & sync

**Goal:** the app keeps working through connectivity drops: actions are stored in an encrypted local queue and synced in order without duplicates; conflicts are resolved cleanly.

**Covers:** FR-OFF-01..07, FR-AUTH-12, NFR-REL-02/03, NFR-SEC-02, TC-20, 21, 22.

### Tasks
- P9.1 **Encrypted local DB** (drift + SQLCipher). The DB key is generated once, stored in secure storage, and never logged. DB is wiped on logout (FR-AUTH-09).
- P9.2 Queue table: `id, type (TRANSITION | CASH_COLLECTED | PING_BATCH), order_id, payload JSON, client_event_id (unique), client_ts, attempts, last_error, created_at, status (PENDING|SENDING|DONE|DROPPED)`.
- P9.3 **What is queued** (FR-OFF-02): `ACCEPTED/REACHED_*/PICKED_UP` transitions, `cash-collected`, ping batches. **What is not queued** (FR-OFF-06): login, OTP verify, OTP resend, support chat send, history refresh — these show "Connect to the internet to continue." Add a test asserting the allow-list.
- P9.4 **Optimistic local state**: when offline, apply the transition locally, mark it "pending sync" in the UI (small badge), and preserve the local state across app restarts. The next action in the flow remains available only if the local state allows it (forward-only rules mirrored in the app using the same transition table).
- P9.5 **Sync engine**: triggers on connectivity regained, app resume, and periodic timer. Sends items in **chronological order by `client_ts`**, one at a time for transitions (so order is preserved), batched for pings. Exponential backoff with jitter on network/5xx; stop the run on the first network failure.
- P9.6 **Conflict handling** (FR-OFF-04/05):
  - `409 INVALID_TRANSITION`: refetch the order; if the server is already at or beyond the target, mark the item DONE (idempotent success); otherwise DROP the item and inform the rider.
  - `409 ORDER_CANCELLED` / `ORDER_REASSIGNED`: DROP **all** queued items for that order, clear the local active order, show notice N2.
  - `401`: keep the queue (FR-AUTH-12); after re-login only sync items whose order is still assigned to this rider, drop the rest.
  - `422/400` validation: DROP with a logged reason.
- P9.7 **Queue expiry** (A-13): items older than `offline_queue_ttl_hours` (24) are dropped with a visible notice.
- P9.8 Backend adjustments (small): accept `source=OFFLINE_SYNC`, use `client_ts` for the log's `client_ts`, reject events whose `client_ts` is earlier than the order's `assigned_at` with `422 STALE_EVENT`. Pings endpoint already tolerates old/out-of-order pings (Phase 8).
- P9.9 Connect Phase 8 ping batches to the durable queue (cap queue size, e.g. 5,000 pings; drop oldest idle pings first, never drop delivery pings before idle ones).
- P9.10 Banner and counters: offline banner shows pending queue size; "Sync now" action in profile/debug.
- P9.11 Tests (with fake connectivity and fake server):
  - TC-20: advance 3 steps offline, reconnect → server receives them in order, no duplicates, log has `source=OFFLINE_SYNC`
  - TC-21: reassign on the server while the rider is offline, rider reconnects → 409 handled, queue cleared, notice shown
  - TC-22: OTP verify attempted offline is blocked, nothing queued
  - App killed mid-sync and restarted → no duplicate and no loss (idempotency)
  - Network flapping during sync, expiry, `401` path

### Not in this phase
Server-side changes beyond P9.8.

### Definition of Done (phase-specific)
- A chaos integration test toggling the network randomly during a full delivery ends with a correct server state and zero duplicate log rows
- DB file on a rooted-device inspection is unreadable without the key (verify the encrypted DB opens only with the key)

---

## Phase 10 — History, earnings, profile & support chat

**Goal:** the remaining rider-facing features: delivery history with earnings, read-only profile, and live support chat with the admin side.

**Covers:** FR-HIST-01..05, FR-EARN-01..05, FR-PROF-01, FR-SUP-01..04, FR-ADM-09 (API), UI-HIST-01, UI-PROF-01, UI-CHAT-01, NFR-NOTIF-01 (support reply push), TC-23, 24.

### Backend tasks
- P10.1 `GET /history?range=today|week|month&cursor=&limit=` — rider's `DELIVERED` orders newest first, plus cancelled orders that carry a payout adjustment (FR-HIST-05, Could). Boundaries in IST (Monday–Sunday week). Response includes `totals: {orders, earnings}` for the range (FR-HIST-04, Could).
- P10.2 `GET /history/{id}` — own orders only: Order ID, delivered date/time, distance, earnings, adjustment + reason, payment type, delivery address (FR-HIST-03).
- P10.3 Earnings display value = `earnings + earnings_adjustment`; keep both fields in the response.
- P10.4 **Support chat**: `GET /support/messages?cursor=` (history), `POST /support/messages` `{body, order_id?, client_event_id}` (online only), `support.message` socket events both ways, unread counters. Max body length 1000 chars; trim; reject empty. Rate limit sends (e.g., 20/min).
- P10.5 `GET /support/hours` → `{open, close, is_open_now}` from config (restaurant open hours; placeholder until OI-12). Outside hours messages are still stored (FR-SUP-02) and the response flags `outside_hours=true`.
- P10.6 Admin chat API (for the Admin Panel console): `GET /admin/support/threads` (by rider, unread counts, last message), `GET /admin/support/riders/{id}/messages`, `POST /admin/support/riders/{id}/messages`; admin reply triggers push `SUPPORT_REPLY` to the rider and socket event.
- P10.7 Tests: history filters with IST boundaries around midnight and week/month edges (TC-23); data isolation; chat send/receive, outside-hours flag, push on admin reply (TC-24), pagination.

### Flutter tasks
- P10.8 **History screen** (UI-HIST-01): segmented control Today / This Week / This Month, order cards (id, time, earnings, payment type), infinite scroll, loading/empty/error/offline states ("Connect to the internet to continue." for refresh when offline — cached last page may be shown read-only), totals header.
- P10.9 **History detail** screen with all FR-HIST-03 fields.
- P10.10 **Profile screen** finalised (UI-PROF-01): photo, name, mobile, vehicle type — **no edit affordance**; Help & Support entry; Logout.
- P10.11 **Support chat screen** (UI-CHAT-01, FR-SUP-01..04): message list with history, text input, send with pending/failed states (online only), real-time incoming messages, "Support available 9:00 AM – 11:00 PM" style notice from `/support/hours` outside hours (N6), automatically attach the active order id (FR-SUP-04), unread badge on the Profile tab. Wire the **"Contact support" button from the OTP-locked state (N4)** to this screen.
- P10.12 Handle `SUPPORT_REPLY` push tap → opens chat.
- P10.13 Tests: widget tests for filters and states, chat state machine tests, deep-link tests.

### Not in this phase
Attachments in chat, ratings, withdrawals (all out of scope).

### Definition of Done (phase-specific)
- Rider and the Admin API can hold a live conversation
- History totals equal the sum of listed items for every range (property test)

---

## Phase 11 — Hardening & non-functional requirements

**Goal:** make the system safe, observable, performant, accessible and store-ready.

**Covers:** NFR-PERF-01..04, NFR-SCAL-01/02, NFR-REL-01/03/04, NFR-SEC-03..09, NFR-OBS-01/02, NFR-ACC-01, NFR-COMP-01..03, LEG-01..05, UI-GEN-01..05, API-FIREBASE-01, R-01..R-04, TC-26, 27, 28, 29.

### Tasks
**Security**
- P11.1 Authorization audit: automated test iterating **every** rider endpoint with another rider's ids, expired token, replaced session, suspended rider → expected 401/403/409 (TC-26). Admin and integration endpoints tested without/with wrong tokens.
- P11.2 OTP/secret leak audit: snapshot tests over all rider responses; run the full e2e suite with log capture and assert no OTP, token, FCM token or Firebase ID token appears (NFR-SEC-07).
- P11.3 Rate-limit review: login endpoints, OTP resend, chat send, pings; add **Firebase App Check** enforcement (Play Integrity / App Attest) for client calls to Firebase (R-02, API-FIREBASE-01).
- P11.4 TLS: enforce HTTPS/WSS, HSTS; document TLS 1.3 requirement at the termination layer (NFR-SEC-03). Security headers; CORS closed for rider API.
- P11.5 Dependency and secret scanning in CI; Maps keys restricted (documented verification step in `SETUP.md`).

**Reliability and operations**
- P11.6 Redis persistence verified (AOF), restart test for timers and queues (FR-ACK-04). Graceful shutdown for workers and sockets.
- P11.7 Backups: scripted daily PostgreSQL backup + restore script, restore test documented; RPO 24 h / RTO 4 h targets recorded (NFR-REL-04).
- P11.8 `GET /app/config` → `{min_supported_version_android, min_supported_version_ios, maintenance:false}` and an app-side **force-update gate** (Should; addition to SRS-DELTA).

**Observability**
- P11.9 Metrics endpoint (Prometheus format): socket connections, dispatch latency histogram, queue depth, API error rates, Maps/Firebase call counts and fallbacks, alert counts (NFR-OBS-02). Sample dashboard JSON and alert rules in `docs/observability/`.
- P11.10 Crashlytics verification on both platforms with PII scrubbing.

**Performance and scale**
- P11.11 Load-test scripts (k6): 150 simulated riders pinging at configured rates plus a 1,500 orders/day profile (TC-29). Targets: REST p95 < 300 ms; server-side event dispatch < 100 ms; end-to-end event delivery p95 < 1 s; dispatch < 5 s. Fix findings (indexes via `EXPLAIN`, batching, pooling). Record results in `docs/perf/`.
- P11.12 Verify ping volume handling and partition pruning (NFR-SCAL-02).

**Client quality**
- P11.13 Accessibility pass (UI-GEN-02, NFR-ACC-01): tap targets, contrast 4.5:1, 130% text scale without clipping, semantics labels for the toggle, stepper and keypad. Automated checks where available plus a manual checklist.
- P11.14 UI-GEN-01 audit: every screen has loading, empty, error, offline and permission-denied states; track in `docs/SCREENS.md`.
- P11.15 Compatibility smoke on Android 8 and iOS 13 plus latest versions (TC-28); notification behaviour tests (TC-27: only the four push types are ever sent).
- P11.16 Hardcoded-string and date/currency format audit (UI-GEN-04/05).

**Legal and store readiness**
- P11.17 Finalise the location disclosure text (UI-PERM-01) and the in-app privacy policy link (LEG-01/02). Provide the **privacy policy draft outline** (data collected: identity, phone, location, earnings; retention: pings 1 year; purposes; contact) for the owner and counsel to complete (LEG-03 — legal review is a human task).
- P11.18 Store checklists in `docs/STORE.md`: Google Play background-location declaration and prominent-disclosure video script, Apple background-location justification text, data safety / privacy nutrition label answers (LEG-04).

### Definition of Done (phase-specific)
- Load test targets met or deviations documented with owner decisions
- Security and leak audits green and part of CI
- All Must UI-GEN and accessibility items checked off in `SCREENS.md`

---

## Phase 12 — QA, UAT & release

**Goal:** prove the system against the SRS acceptance matrix, deploy to staging, run UAT, and release.

**Covers:** SRS section 10 (all), section 11, section 14 (M5, M6), R-03, R-08.

### Tasks
- P12.1 **Automate TC-01 … TC-30** where possible (backend e2e, app integration tests with the simulator). Tag each with `@req` IDs. Device-only cases (TC-28, TC-30, parts of TC-25) get scripted manual checklists with an expected-result column in `docs/TESTPLAN-device.md`.
- P12.2 **Traceability checker** (`tools/trace-check`): parses `srs.md` for every **Must** requirement ID and fails CI if an ID has no `@req` test tag or no implementation reference. Output `docs/TRACEABILITY.md`.
- P12.3 **Staging deployment**: container images, environment manifests and a deployment guide that works on the host chosen in OI-01. Until OI-01 is decided, deliver a generic Docker-based deployment guide and mark the pending decision. Migrations run automatically and are reversible; pre-release DB backup step.
- P12.4 **CI/CD**: on merge → build, test, deploy to staging; manual approval gate for production; previous image retained for rollback (SRS 11.1).
- P12.5 **Mobile release pipeline**: signed builds per flavor, Play internal testing track, TestFlight, staged rollout plan; documented signing key handling (never in git).
- P12.6 **Runbooks** (`docs/RUNBOOKS/`): Firebase OTP outage, Maps/Routes outage (fallback behaviour), socket outage (polling), queue stall (admin manual assignment), Redis loss, rollback procedure (SRS 11.2).
- P12.7 **UAT**: plan, scripts and acceptance form with real riders and admin staff on staging with real orders: full flow ONLINE and COD, cancel before pickup, reassign, OTP lock + override, offline drop, support chat. Capture defects with severity S1–S4 (SRS 10.3).
- P12.8 **Pilot plan**: small group of riders, daily review of alerts and defect counts, rollback criteria, success metrics from SRS 2.2 (OBJ-01..04) measured from logs/DB with provided SQL/dashboards.
- P12.9 **Release gate checklist** (SRS 10.4): all Must tests passed, zero open S1/S2, successful UAT, **sign-off by Product Owner and Technical Approver** (human; names still unassigned, OI-08).
- P12.10 Handover: updated `docs/openapi.yaml`, architecture overview, config reference, operations guide, Admin Panel integration guide listing every `FR-ADM-*` endpoint and event.

### Definition of Done (phase-specific)
- Traceability checker passes
- Release gate checklist complete with human sign-offs recorded
- Production deployment and rollback both rehearsed on staging

---

# APPENDICES

## Appendix A — Configuration defaults (all runtime-configurable via `app_config`; env provides initial value)

| Key | Default | SRS reference |
|---|---|---|
| `accept_timeout_min` | 5 | FR-ACK-02 |
| `no_ping_alert_min` | 5 | FR-TRACK-05 |
| `rider_ping_max_age_sec` | 120 | A-08 |
| `ping_interval_active_sec` | 10 | A-09, NFR-PERF-03 |
| `ping_interval_idle_sec` | 30 | A-09 |
| `max_ping_batch` | 100 | spec addition |
| `ping_retention_days` | 365 | FR-TRACK-04 |
| `dispatch_shortlist_size` | 5 | FR-ASSIGN-03 |
| `route_fallback_factor` | 1.3 | spec addition (Haversine → route estimate) |
| `queue_alert_after_sec` | 120 | OI-06 (placeholder) |
| `otp_max_attempts` | 5 | FR-OTP-06 |
| `otp_resend_max` | 3 | A-11 |
| `otp_resend_cooldown_sec` | 30 | A-11 |
| `login_resend_cooldown_sec` | 30 | FR-AUTH-06 |
| `jwt_ttl_days` | 30 | NFR-SEC-01 |
| `rate_check_number_per_number_per_hour` | 5 | NFR-SEC-05 (value to confirm) |
| `rate_check_number_per_ip_per_hour` | 20 | NFR-SEC-05 (value to confirm) |
| `offline_queue_ttl_hours` | 24 | A-13 |
| `socket_heartbeat_sec` | 20 | spec addition |
| `presence_ttl_sec` | 45 | spec addition |
| `polling_interval_sec` | 15 | NFR-REL-03 |
| `support_open_time` / `support_close_time` | 09:00 / 23:00 IST | OI-12 (placeholder) |
| `restaurant_lat` / `restaurant_lng` | unset (required in prod) | OI-12 |
| `min_supported_version_android/ios` | `0.0.0` | Phase 11 |

## Appendix B — State transition matrix (system-wide)

| From | To | Actor | Allowed |
|---|---|---|---|
| NEW | PENDING_ASSIGNMENT | system | no eligible rider |
| NEW | ASSIGNED | system | dispatch success |
| PENDING_ASSIGNMENT | ASSIGNED | admin | manual assign |
| ASSIGNED | ACCEPTED | rider | ack |
| ASSIGNED / ACCEPTED / REACHED_RESTAURANT | ASSIGNED (new rider) | admin | reassign |
| ACCEPTED | REACHED_RESTAURANT | rider | |
| REACHED_RESTAURANT | PICKED_UP | rider | |
| PICKED_UP | REACHED_CUSTOMER | rider | |
| REACHED_CUSTOMER | DELIVERED | rider (OTP) / admin (override) | |
| PICKED_UP | DELIVERED | admin (override) | OI-03 exception only |
| NEW / PENDING_ASSIGNMENT / ASSIGNED / ACCEPTED / REACHED_RESTAURANT | CANCELLED | customer / admin | |
| anything else | — | — | forbidden |

## Appendix C — Alert types

| Type | Raised when | Dedupe key |
|---|---|---|
| ORDER_QUEUED | no eligible rider | `queued:{orderId}` (+ escalation counter) |
| ORDER_NOT_ACCEPTED | ASSIGNED older than `accept_timeout_min` | `noack:{orderId}:{assignedAt}` |
| NO_PING | active delivery without ping > `no_ping_alert_min` | `noping:{orderId}:{outageStart}` |
| RIDER_FREE_WITH_QUEUE | rider becomes free and queue not empty | `free:{riderId}:{queueHeadOrderId}` |
| OTP_LOCKED | wrong attempts reach limit | `otplock:{orderId}` |
| PAYOUT_REVIEW | cancel after REACHED_RESTAURANT | `payout:{orderId}` |

## Appendix D — Error codes

| HTTP | Code | Source |
|---|---|---|
| 400 | VALIDATION_ERROR | SRS |
| 401 | UNAUTHENTICATED, ACCOUNT_INACTIVE | SRS |
| 403 | FORBIDDEN | SRS |
| 404 | NOT_FOUND, NUMBER_NOT_REGISTERED | SRS / spec |
| 409 | INVALID_TRANSITION, ORDER_CANCELLED, ORDER_REASSIGNED, OTP_LOCKED | SRS |
| 409 | ACTIVE_DELIVERY_EXISTS, ACTION_NOT_ALLOWED_AFTER_PICKUP, CASH_NOT_CONFIRMED, OTP_NOT_AVAILABLE, RIDER_OFFLINE | **spec additions** |
| 422 | OTP_INVALID (with `attempts_left`), STALE_EVENT | SRS / spec |
| 429 | RATE_LIMITED (with `retry_after`) | SRS |
| 503 | MAPS_UNAVAILABLE | spec addition |
| 5xx | SERVER_ERROR | SRS |

## Appendix E — SRS requirement → phase map

| SRS area | Phase(s) |
|---|---|
| FR-AUTH-01..12, NFR-SEC-01/02/05, UI-LOGIN/OTP-01 | 2 |
| FR-DASH-01..07, FR-PROF-02, UI-DASH, UI-PERM, UI-BATT | 3 (+8 for DASH-07 completion) |
| FR-ASSIGN-01..09, FR-ACK-01..04 | 4 (UI parts in 6) |
| FR-FLOW-01..07, FR-CANCEL-01..04, FR-REASSIGN-01..04 | 5 (UI in 6) |
| FR-OTP-01..08, FR-PAY-01..04, FR-EARN-01..03 | 5 (generation, COD flag), 7 |
| FR-TRACK-01..06, API-MAPS-01..03, UI-MAP-01 | 8 |
| FR-OFF-01..07 | 9 (UI banner in 3) |
| FR-HIST-01..05, FR-PROF-01, FR-SUP-01..04, FR-EARN-04/05 | 10 |
| FR-ADM-01..10 (API side) | 4, 5, 7, 10 (audit viewer endpoint `GET /admin/audit-log` in Phase 5 — Should) |
| NFR-PERF, NFR-SCAL, NFR-REL, NFR-OBS, NFR-ACC, NFR-COMP, LEG | 11 |
| Section 10 tests, section 11 deployment | 12 |

## Appendix F — Items this spec adds beyond SRS v1.1 (feed into SRS v1.2)

1. Tables: `app_config`, `admin_alert`, `order_assignment`; column `payout_config.is_placeholder`; status `NEW`
2. Error codes: `ACTIVE_DELIVERY_EXISTS`, `ACTION_NOT_ALLOWED_AFTER_PICKUP`, `CASH_NOT_CONFIRMED`, `OTP_NOT_AVAILABLE`, `RIDER_OFFLINE`, `STALE_EVENT`, `NUMBER_NOT_REGISTERED`, `MAPS_UNAVAILABLE`
3. Endpoints: `GET /orders/{id}/route`, `GET /support/hours`, `GET /app/config`, customer `GET /customer/orders/{id}/delivery-otp` and `POST /customer/orders/{id}/cancel`, Integration `POST /integration/orders` and `/ready`
4. Config: `route_fallback_factor`, `max_ping_batch`, `socket_heartbeat_sec`, `presence_ttl_sec`, queue alert timing
5. Admin override for COD requires the admin to state whether cash was collected
6. Admin/Integration authentication approach (Section 2.2)
7. Decision on logging redaction and Firebase App Check enforcement
8. Admin can suspend a rider who has an active order; this creates an alert and requires manual reassignment

## Appendix G — Phase report template (write to `docs/PROGRESS.md` at the end of every phase)

```
## Phase N — <name> — <date>
Status: DONE | DONE WITH DEVIATIONS | BLOCKED
Requirements covered: <IDs>
Tests added: <count>, all passing: yes/no (CI link)
Deviations from spec/SRS: <list or "none"> (each with reason and DECISIONS.md reference)
Defaults used for Open Items: <list>
Open questions for the human: <list>
Manual human steps still pending: <list>
Next phase can start: yes/no
```

## Appendix H — Manual human tasks (agent cannot complete)

1. Create Firebase projects (dev/staging/prod); enable Phone Auth and App Check; upload Android SHA keys and iOS APNs key
2. Create the Google Cloud project, enable billing, Maps SDK (Android/iOS) and Routes API; set budget alerts; restrict keys
3. Apple Developer account, Play Console account, app identifiers, signing keys
4. Decide hosting (OI-01) and provide credentials
5. Provide real values: restaurant coordinates, base fare and per-km rate, support hours, app name/branding (OI-10, OI-12)
6. Decide OI-03 (post-pickup exceptions), OI-04 (geofence), OI-05 (customer status reconciliation) when the Customer App SRS is available
7. Legal review of privacy policy and data protection obligations (LEG-03)
8. Name reviewers and approvers for sign-off (OI-08); perform UAT and sign the release gate
9. Run physical-device tests for TC-28 and TC-30

## Appendix I — Amendments from the design review (OVERRIDES the phase text above wherever they differ)

Source: `srs-v1.2-changes.md` (requirement text) and the three UI sheets in `docs/design/`. This appendix says **what changes in each phase**. Read each phase's original text first, then apply the amendments for that phase. If a phase task below contradicts the original task, the amendment wins.

### I.1 Locked decisions (summary; full list in `srs-v1.2-changes.md` section 1)
Reject allowed for ASSIGNED orders (Admin alerted, manual reassign). Max 2 orders per rider. Rider cancel request with reason → Admin approves and chooses outcome. Dispatch: nearest **free** rider first; if none, stack onto nearest stack-eligible rider (switch `auto_stacking_enabled`); else queue for Admin. True batching (joint pickup, sequential delivery), nearest-drop-first suggested sequence, rider can swap. History: All/Delivered/Cancelled tabs + calendar + Today/Week/Month chips. New terminal status `FAILED` (Admin only). Bank Details and Documents screens excluded from 1.0. Brand: "Vaishnavi Cafe Delivery Partner", primary `#1E3A8A`.

### I.2 Domain rules (replace Sections 5.2 and 5.3 where different)

**Statuses and slots.** Statuses per Section 5.1. A *non-terminal order* occupies a rider slot (1 or 2). `rider_slot` is assigned at assignment (lowest free slot) and released at DELIVERED / CANCELLED / FAILED / reject / reassign-away.

**Rider classes (pure functions in `domain/eligibility`, injectable clock):**
- `isFree(rider)`: ACTIVE, ONLINE, ping age ≤ `rider_ping_max_age_sec`, zero non-terminal orders.
- `isStackEligible(rider)`: ACTIVE, ONLINE, fresh ping, exactly one non-terminal order, that order's status ∈ {ASSIGNED, ACCEPTED, REACHED_RESTAURANT}, `auto_stacking_enabled`.

**Dispatch algorithm (replaces P4.4 steps 2–8):**
1. Skip if the order is not `NEW` / `PENDING_ASSIGNMENT`.
2. Build candidates: free riders, excluding any rider with a rejection recorded for this order.
3. If none: build stack-eligible candidates (same exclusion).
4. Within the chosen class: Haversine shortlist (`dispatch_shortlist_size`), then route distance to the restaurant via `MapsProvider`; pick the shortest; tie → idle longest → lowest rider id.
5. Compute `distance_km` restaurant → customer and store it.
6. Atomic assignment: lock the rider row, re-check eligibility **and** slot availability and (for stacking) that every held order is still pre-pickup, assign lowest free slot, set status `ASSIGNED`, write assignment history and status log; on any failure try the next candidate.
7. After commit: socket `order.assigned`, push `ASSIGNMENT`, notification-centre row, acknowledgment timer for **this order**.
8. If nobody qualifies: `PENDING_ASSIGNMENT` + `ORDER_QUEUED` alert; **no automatic retry**.

**Manual assignment / reassignment by Admin** uses the same atomic routine and the same cap and stacking rule (`409 STACK_NOT_ALLOWED` both when a held order is already PICKED_UP or later and when the rider already holds 2 orders).

**Reject (rider):** only from `ASSIGNED`. One transaction: close assignment (reason REJECTED), insert `order_rejection`, free the slot, status → `PENDING_ASSIGNMENT`, remove the acknowledgment timer; after commit raise `ORDER_REJECTED` alert and notify Admin. No re-dispatch. The other stacked order is untouched.

**Batch rules:** "Reached Restaurant" is sent per accepted order (app sends one transition each, in one tap). Pickup is per order. When two undelivered orders are PICKED_UP compute `delivery_seq` (nearest drop first measured from the restaurant using `MapsProvider`, fallback Haversine; tie → earlier `assigned_at`). The sequence is swappable via `PUT /orders/sequence` until any order reaches `REACHED_CUSTOMER`. Only the current stop (`delivery_seq = 1`, or the single remaining order) may transition to `REACHED_CUSTOMER` or have OTP verified (`409 NOT_CURRENT_STOP`). When it is DELIVERED the other order becomes the current stop.

**Rider cancel request:** allowed for ACCEPTED, REACHED_RESTAURANT, PICKED_UP, REACHED_CUSTOMER (`409 CANCEL_NOT_ALLOWED_FOR_STATUS` otherwise). Creates `rider_cancel_request` (one PENDING per order, else `409 CANCEL_REQUEST_PENDING`), sets `order.cancel_request_pending`, raises `RIDER_CANCEL_REQUEST` alert; order status does **not** change. Escalate with a repeat alert after `cancel_request_alert_min`. Admin decision endpoint outcomes: `REJECT`; `APPROVE_REASSIGN` (before pickup only; to a chosen eligible rider or back to queue); `APPROVE_CANCEL` (before pickup only); `APPROVE_FAILED` (after pickup only). Each outcome runs in one transaction, releases slots, closes assignment history (reason CANCEL_APPROVED), writes audit and status log, optionally sets payout adjustment, notifies the rider (push `CANCEL_REQUEST_DECISION`, socket, notification row) and customer. A request is auto-closed WITHDRAWN if the order reaches DELIVERED or the rider withdraws it. COD cash already collected remains in settlement tracking.

**FAILED:** terminal, Admin only, from PICKED_UP / REACHED_CUSTOMER, reason mandatory (`failed_reason`), frees slots, notifies customer (label "Delivery failed"), optional payout adjustment.

**Transitions (extends Appendix B):** add `ASSIGNED → PENDING_ASSIGNMENT` (rider reject), `PICKED_UP|REACHED_CUSTOMER → FAILED` (admin), `ACCEPTED|REACHED_RESTAURANT → CANCELLED` also by admin approval of a rider cancel request. `PICKED_UP → DELIVERED` by Admin override remains.

**Pings:** stored in the database while the rider has any order in ACCEPTED..REACHED_CUSTOMER; `order_id` = current stop, or the lowest-slot active order before pickup. Customer live tracking is per order from PICKED_UP.

**Dashboard counters:** Assigned = number of orders in ASSIGNED (0–2). Active Delivery = current order (+ "+1 more").

### I.3 Schema additions (apply in Phase 1; update the Prisma schema and migrations)
- `order`: `rider_slot`, `delivery_seq`, `cancel_request_pending`, `subtotal`, `delivery_charge`, `reached_restaurant_at`, `picked_up_at`, `reached_customer_at`, `failed_reason`, `failed_at`, `failed_by`; status enum gains `FAILED`.
- New tables: `order_item`, `order_rejection`, `rider_cancel_request`, `rider_notification`, `sos_event`, `call_log`.
- `rider`: `vehicle_model`, `vehicle_reg_number`, `is_ev`, `is_verified`, `terms_version_accepted`, `terms_accepted_at`.
- `location_ping.is_mock BOOLEAN DEFAULT false`.
- `order_assignment.reason` values: `REASSIGNED`, `REJECTED`, `CANCEL_APPROVED`, `COMPLETED`, `CANCELLED`.
- `alert_type` gains `ORDER_REJECTED`, `RIDER_CANCEL_REQUEST`, `SOS`, `MOCK_LOCATION`; `audit_action` gains `REJECT_DECISION`, `CANCEL_REQUEST_DECISION`, `MARK_FAILED`, `MANUAL_STACK`.
- Seeds: add dev items for sample orders and vehicle details for dev riders.

### I.4 API additions (record in `docs/openapi.yaml`)
Rider: `POST /orders/{id}/reject`, `POST /orders/{id}/cancel-request`, `POST /orders/{id}/cancel-request/withdraw`, `PUT /orders/sequence`, `GET /orders/{id}/contact`, `GET /notifications`, `POST /notifications/{id}/read`, `POST /notifications/read-all`, `GET /earnings/summary?range=`, `GET /support/contacts`, `POST /sos`. Admin: `GET /admin/cancel-requests`, `POST /admin/cancel-requests/{id}/decide`, `POST /admin/orders/{id}/mark-failed`, `GET /admin/sos`, `POST /admin/sos/{id}/handle`. Integration: `POST /integration/orders` accepts `items[]`, `subtotal`, `delivery_charge`.
Error codes added: `ORDER_NOT_REJECTABLE`, `STACK_NOT_ALLOWED`, `NOT_CURRENT_STOP`, `CANCEL_REQUEST_PENDING`, `CANCEL_NOT_ALLOWED_FOR_STATUS`, `CONTACT_NOT_AVAILABLE`, `TERMS_REQUIRED` (409, returned by `/auth/verify` when the rider has not accepted the current T&C version).

### I.5 Config additions (extend Appendix A)
`max_orders_per_rider=2`, `auto_stacking_enabled=true`, `cancel_request_alert_min=5`, `sos_number=112`, `support_phone`, `support_whatsapp`, `support_email`, `restaurant_name`, `restaurant_phone`, `terms_version`, `notification_retention_days=30`, `history_max_range_days=92`. `accept_timeout_min` now applies per order.

### I.6 Amendments per phase

**Phase 0**
- Add the three UI sheets to `docs/design/` and create `docs/design/TOKENS.md` with the theme: primary `#1E3A8A`, white surfaces, status-colour table (placeholder until the designer fixes OI-15; use text labels with every colour). App display name "Vaishnavi Cafe Delivery Partner" (flavor suffixes for dev/staging).
- Extend `tools/sim` with: `reject`, `cancel-request`, `mark-failed`, `create-order --items`, and a two-order scenario.

**Phase 1**
- Implement all I.3 schema items. Replace the unique-index test with: three concurrent assignments to one rider → at most two succeed; slots never duplicate.
- Domain modules: `eligibility` (`isFree`, `isStackEligible`), new `stacking` (`nextSlot`, `canStack`, `suggestSequence`), `state-machine` updated with the extended transition table and `FAILED`, plus rider-cancel-request outcome rules (pure function: stage → allowed outcomes). Exhaustive tests.

**Phase 2**
- Login screen: add "By continuing, you agree to our Terms & Conditions" with link (T&C viewer screen with placeholder text, OI-17). Backend `POST /auth/verify` accepts `terms_version`, stores `terms_version_accepted/terms_accepted_at`; if the stored version differs from `terms_version` config return `409 TERMS_REQUIRED` (new code) so the app shows the T&C and re-sends with acceptance.
- OTP screen shows **six boxes** and "Enter the 6 digit code sent to +91 …" (design shows four; follow the SRS decision, not the picture).
- Splash per UI-SPLASH-01 (loader, not a carousel).

**Phase 3**
- Dashboard per design 2.1/2.2/2.3 and FR-DASH-01..10: status pill, **Go Online** button in the offline state, "Go offline?" confirmation dialog, greeting with first name, hamburger drawer (Profile, Earnings Summary, Help & Support, Terms, version — items link to stubs until Phase 10), bell icon (links to a stub until Phase 10), Active Delivery card with "+1 more", Assigned and Completed Today tiles, Today's Summary (deliveries and earnings).
- Backend `GET /dashboard` returns `assigned_count` (orders in ASSIGNED), `active_order` (current order summary + `more_count`), `completed_today`, `earnings_today`.
- `PATCH /me/status` OFFLINE is blocked when **any** non-terminal order exists.
- Logout is blocked when any non-terminal order exists.

**Phase 4**
- Replace P4.4 with the dispatch algorithm in I.2. Candidates, atomic assignment, rider-class priority, exclusion of riders who rejected the order, `auto_stacking_enabled`.
- P4.7 acknowledgment timer is **per order**; job id includes order, rider and `assigned_at`.
- Add `POST /orders/{id}/reject` (rider) with all effects in I.2 and the `ORDER_REJECTED` alert; Admin fleet view includes rejection counts.
- Admin manual assign/reassign follow stacking rules and the cap.
- Integration `POST /integration/orders` stores `order_item` rows, `subtotal`, `delivery_charge`.
- Rider order view adds `pickup_distance_km` and `pickup_eta_min` (rider → restaurant, computed on view with a 60 s cache) and `drop_distance_km` / `drop_eta_min`.
- Tests: TC-06 (free first), TC-07, TC-08 (cap of 2), TC-09, TC-31, TC-32, TC-33.

**Phase 5**
- Transition endpoint: enforce `NOT_CURRENT_STOP` and the batch rules; compute and store `delivery_seq` when two picked-up orders exist; add `PUT /orders/sequence` with its lock rule.
- Add rider cancel-request endpoints, withdrawal, Admin decision endpoint with all four outcomes, `mark-failed`, and FAILED handling (events, notifications, audit).
- Add `GET /orders/{id}/contact` (gated per FR-CALL-01/02; writes `call_log`; returns `409 CONTACT_NOT_AVAILABLE` otherwise); the customer phone is never in any other rider response.
- Store `reached_restaurant_at`, `picked_up_at`, `reached_customer_at`.
- Customer-cancel, reassignment and failure all release slots, recalculate sequence and re-run the "rider free" hook.
- Write `rider_notification` rows for ASSIGNMENT, CANCELLED, UNASSIGNED, CANCEL_REQUEST_DECISION; push types enum now has these four plus SUPPORT_REPLY.
- Tests: TC-34, 35, 36, 37, 38, 41; random-sequence property test now includes reject, cancel request and FAILED.

**Phase 6** (screens follow the design sheets exactly; ids below are the SRS v1.2 section 2.15 table)
- Assigned Orders list (0–2 cards: id, "New" badge, customer name, locality, amount, payment type, pickup distance and ETA; pull to refresh; filter icon filters by status), empty state, Order Details (items, delivery charge, total, payment, Accept / Reject; no phone before acceptance).
- Reject confirmation dialog with optional reason chips; reject is **online-only**.
- **Order Accepted** screen (merged 3.4/3.6): success message, restaurant and distance, **Start Navigation**, View Order Details, Go to Dashboard.
- Workflow screens per Part 2: Order Details after accept → Navigate to Restaurant (map is a placeholder until Phase 8) → Reached Restaurant (**Confirm Arrival**) → Pickup Confirmation (**Confirm Pickup**) → Navigate to Customer. These full-screen confirmations replace the confirmation dialogs of P6.3. "I Have Reached" at the customer goes directly to REACHED_CUSTOMER and the OTP screen.
- Stacked behaviour: Reached Restaurant lists both orders and sends one transition per order in one tap; Pickup Confirmation has a per-order item checklist; Navigate to Customer shows "Stop 1 of 2" and a swap action (`PUT /orders/sequence`).
- Quick actions bar on workflow screens: Call Customer (only after accept), Call Restaurant, Chat Support, **Cancel Delivery** (opens the cancel-request form: reason list, note for Other, confirm; then a "Cancel request sent. Waiting for admin." banner; withdraw action). Cancel Delivery is hidden for ASSIGNED orders.
- Notices: cancel-decision approved/rejected, order cancelled, reassigned, failed (N2 variants).
- Update tests: TC-31, 33, 34, 35, 36 rider side.

**Phase 7**
- OTP verification only for the current stop (`NOT_CURRENT_STOP`); COD gating per order.
- Delivery Success screen shows the earnings for this order with the wording **"Earned"** (not "Paid to you"), and either **Next delivery** (Navigate) when another order is pending, or Back to Dashboard; View Order Details.
- Cancel Delivery link on the OTP screen (opens the cancel-request form).

**Phase 8**
- Pings: persist while any order is in ACCEPTED..REACHED_CUSTOMER; `order_id` per I.2; accept `is_mock`; implement mock-location detection on the app (Android mock flag, iOS simulated-by-software) and a deduplicated `MOCK_LOCATION` alert (Should).
- Map screens match Part 2 screens 2 and 5: route polyline, distance and ETA card, "Open in Maps", "I Have Reached"; two-stop view when stacked (restaurant leg shared; customer legs per stop).
- Route endpoint returns the leg for the current target (restaurant, or the current stop).

**Phase 9**
- Online-only (never queued, show "Connect to the internet to continue."): reject, cancel-request, withdraw, sequence swap, contact lookup, SOS (shows "Call 112 now" and opens the dialer), notification-centre refresh.
- Queued as before: transitions (per order, ordered by `client_ts`), cash-collected, ping batches. Conflict handling extended: `ORDER_NOT_REJECTABLE`, `NOT_CURRENT_STOP`, `STACK_NOT_ALLOWED` drop the item with a notice.
- Tests: two-order offline scenario (both Reached Restaurant and Pickup events queued, synced in order).

**Phase 10**
- History per design Part 3: tabs All / Delivered / Cancelled (default Delivered), chips Today / This Week / This Month, calendar icon (date or range, max `history_max_range_days`), day-grouped list, status chips (Delivered, Cancelled, Failed). "Cancelled" includes CANCELLED and FAILED accepted by the rider; rejected orders never appear. Detail screen: banner, order info, **first name only**, address, **earnings breakdown (base, distance pay, adjustment, total)**, distance and time. No customer phone.
- `GET /earnings/summary` and the Earnings Summary screen (Today / Week / Month, per-day list).
- Profile per FR-PROF-01/03: vehicle model, registration, EV tag, Verified badge; menu Personal Information (read-only), Earnings Summary, Help & Support, App Settings, Log Out. **Do not build Bank Details or Documents.**
- App Settings (FR-SET-01) and Help & Support hub (FR-HELP-01/02/03; contacts from `GET /support/contacts`; FAQs from bundled JSON; support hours from config; the "24x7" text only if configured).
- Notification centre: `GET /notifications`, read endpoints, bell badge, deep links; retention `notification_retention_days`.
- Support chat unchanged except the entry points (Help hub, OTP-locked state, quick action).
- SOS: backend `POST /sos` (rate limit 3 per 10 min, creates `SOS` alert), app confirmation dialog, then offers `tel:112`.
- Tests: TC-23 (new filters), TC-39, TC-40, TC-44, TC-45.

**Phase 11**
- Add: MASVS L1 checklist (`docs/security/MASVS-L1.md`), root/jailbreak warning, contrast and non-colour-status audit against `TOKENS.md` (NFR-ACC-02), notification channels (Android high-importance with sound; iOS time-sensitive) and foreground sound/vibration (NFR-NOTIF-04), customer-phone leak audit (no phone in logs, local DB, history, snapshots; LEG-07), T&C versioning flow test.
- Load profile: add stacked-order scenarios and rejection bursts.
- Legal docs: add the grievance/support contact item (LEG-08) to `docs/STORE.md` and the privacy outline.

**Phase 12**
- Automate or script TC-31 … TC-45 and the modified tests listed in `srs-v1.2-changes.md` section 5.
- Add a **design-fidelity review**: every screen in `docs/design/` compared with the built screen on a device; deviations recorded with reasons (for example: six OTP boxes instead of four, merged Order Accepted screen, no phone in History).
- Pilot metrics also track rejection rate, stacked-order share and added delivery time for stacked orders (R-11, R-12).

### I.7 Extra items for the human (extends Appendix H)
- Send `srs-v1.2-changes.md` section 4 to the designer; ask for the missing screens listed in its section 2.15 and one status-colour token table (OI-15).
- Decide: masked-calling provider (OI-13), FAQ content (OI-14), support phone / WhatsApp / email and hours (OI-16), T&C and Privacy text (OI-17), rejection policy (OI-18), stacking distance limit (OI-19).
- Confirm the defaults D-08..D-20 in `srs-v1.2-changes.md` section 1.2.

*End of spec.md*
