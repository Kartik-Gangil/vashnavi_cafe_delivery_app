# AGENTS.md — Vaishnavi Cafe Delivery Partner App

Instructions for every AI coding agent working in this repository. Read this file fully before starting any task. These rules are mandatory; if a rule blocks you, stop and ask (section 9) instead of working around it.

---

## 1. Project at a glance

- **Product:** Delivery Partner (rider) app for a single restaurant, plus the backend that serves it. The Admin Panel and Customer App are separate projects; this repo only exposes the APIs they need.
- **Stack:** Flutter (Android 8.0+, iOS 13+) · Node.js LTS + TypeScript (strict) + NestJS · PostgreSQL 16 · Redis 7 + BullMQ · socket.io · Firebase Phone Auth + FCM · Google Maps Platform.
- **Layout:** monorepo with `backend/`, `rider_app/`, `tools/`, `docs/` as defined in `docs/spec.md` section 3.2. Do not invent a different layout.
- **Locale:** English only, India (+91), all day boundaries in IST (`Asia/Kolkata`).

---

## 2. Sources of truth and precedence

| Document | Role |
|---|---|
| `docs/srs-v1.2.md` | **The requirements.** Defines *what* the system must do: business rules, statuses, screens, errors, config, tests (TC-01..TC-54). |
| `docs/spec.md` | **The implementation plan.** Defines *how*: phases, stack choices, repo layout, conventions, task lists, Definition of Done. |
| `docs/design/` | **The UI designs** (Part 1, Part 2, Part 3). Define *how screens look and flow*. |
| `docs/srs.md`, `docs/srs-v1.2-changes.md` | Historical only. Do not use them as requirements; everything in them is consolidated into `srs-v1.2.md`. |

**Precedence when documents disagree:**
1. `srs-v1.2.md` wins on behaviour, business rules, data shown to users, error codes and acceptance criteria.
2. `spec.md` wins on implementation detail that the SRS does not specify (libraries, folder structure, phase order, internal names, extra defensive error codes).
3. Designs win on layout, visual style and screen order, **except** where `srs-v1.2.md` overrides them (see SRS Appendix A and the DEC-xx decisions in SRS section 1.7).
4. Anything still unclear or contradictory: **stop and ask**. Never pick silently.

Every precedence call you make goes into `docs/DECISIONS.md` (what conflicted, which rule you applied, date).

**Known conflicts already resolved (apply these, do not re-ask):**

| `spec.md` text | Follow instead |
|---|---|
| Header: source of truth is "`srs.md` as amended by `srs-v1.2-changes.md`" | `srs-v1.2.md` |
| 2.3 OI-03 default: "Only Admin OTP-override can complete such an order. No other handling is built." | SRS section 5.8: build the rider cancel request and the Admin Mark FAILED flow. Customer cancel and reassignment after pickup are still refused (`409 ACTION_NOT_ALLOWED_AFTER_PICKUP` is acceptable as the code). |
| 2.3 OI-12 default: app name "Rider" | App name "Vaishnavi Cafe Delivery Partner", primary colour `#1E3A8A` (SRS UI-GEN-08). Support hours stay a config placeholder. |
| 5.3 eligibility "no order in an active status" | SRS A-08 and FR-ASSIGN-02/03 (free and stack-eligible riders); `spec.md` Appendix I.2 says the same |
| Phase 3 "Online/Offline toggle"; Phase 6 "7-step flow" | Status pill + Go Online button (FR-DASH-01, UI-DASH-01); flow per SRS section 5.5 with confirmation screens (FR-FLOW-07) |
| `spec.md` Appendix I | Still applies; it is consistent with `srs-v1.2.md` and overrides the older phase text in `spec.md` |

---

## 3. How to work on a task

Follow `spec.md` section 0: **one phase at a time**, in the order of `spec.md` section 6. Do not start Phase N+1 until Phase N meets its Definition of Done and the phase report is in `docs/PROGRESS.md`.

For every task inside a phase:

1. **Read** the phase text in `spec.md`, its amendments in `spec.md` Appendix I.6, and every SRS requirement and TC the task covers. List those IDs before writing code.
2. **For UI tasks, open the design** for each screen involved (section 6 of this file).
3. **Write the tests first** (section 4). Run them and confirm they fail for the right reason.
4. **Implement** the smallest change that makes the tests pass.
5. **Refactor** with all tests green.
6. **Run the full checks:** format, lint, type-check, all tests (not only the new ones), and the security checks in section 7.
7. **Update the living docs** (section 8.4) and commit.

---

## 4. Test-first rules (mandatory)

No production code is written before a failing test exists for it.

- **Red → Green → Refactor.** Write the test, run it, see it fail, then implement. A test that passes before the implementation exists is not proving anything; fix the test.
- **Tests come from the SRS.** Each test checks a requirement or acceptance case. Tag it with the IDs it covers, e.g. `it('@req FR-REJECT-02 @tc TC-31 returns order to queue', ...)` or `testWidgets('@req UI-OTP-01 shows six boxes', ...)`. The implementation carries a matching `// @req FR-REJECT-02` comment.
- **Test the documented failure paths, not only the happy path.** Every error code listed for an endpoint in SRS section 8.3 gets its own test.
- **Never weaken a test to make it pass.** Do not delete, skip, loosen assertions on, or mark as expected-failure any test that encodes a requirement. If a test cannot pass without changing the requirement, stop and ask.
- **Deterministic tests only.** Use the fake clock, fake connectivity and fake Maps/Firebase/FCM providers from `spec.md` (built in Phases 0-1). No real network calls, no sleeps, no dependence on wall-clock time or test order.
- **Test levels** (from `spec.md` section 4.6):
  - Backend: unit tests for every pure module in `backend/src/domain/`; e2e tests (supertest + real Postgres/Redis via Testcontainers or docker-compose) for every endpoint; concurrency tests for assignment, stacking cap and OTP attempts.
  - App: unit tests for logic and repositories; widget tests for every screen state (loading, empty, error, offline, permission-denied per UI-GEN-01); integration tests for critical flows (login, single and stacked delivery, offline sync).
- **Acceptance tests:** each `TC-xx` in SRS section 10.2 maps to at least one automated test, except cases that need physical devices or people (TC-28, TC-30, UAT), which are listed in `docs/PROGRESS.md` as manual.
- **Bug fixes start with a test** that reproduces the bug.
- **Coverage is a floor, not a goal:** `backend/src/domain/` at 100% branch coverage; overall backend and app at 80% lines or higher. Do not write trivial tests to hit numbers.

---

## 5. Following the SRS and spec

- **Traceability.** Every SRS ID (`FR-*`, `NFR-*`, `UI-*`, `API-*`, `LEG-*`) a task covers appears in a test tag and near the implementation. The phase report lists the IDs covered.
- **No scope creep.** Do not build anything in SRS section 1.2 *Out of scope* (e.g. Bank Details, Documents/KYC, payouts, incentives, more than 2 stacked orders, in-app turn-by-turn navigation, regional languages, masked-calling integration, proof-of-delivery photo) or in a phase's *Not in this phase*. No unrequested features or refactors.
- **Business rules are not yours to change.** Rejection, stacking, cancellation, OTP, COD, earnings and payout rules come only from the SRS. Never invent, relax or "improve" them.
- **Configurable, not hardcoded.** Every value in SRS section 8.5 and `spec.md` Appendix A/I.5 is read from config (`app_config`, env for the initial value). Values listed as fixed in SRS 8.5 live in one constants file.
- **Open items are not decisions.** For OI-xx use the default in `spec.md` section 2.3 (as corrected in section 2 of this file) and record it in `docs/DECISIONS.md`. Never invent a different answer.
- **Names match the SRS exactly:** statuses, error codes, push types, alert types, socket event names, config keys and table names.
- **Spec additions beyond the SRS** (extra tables, codes, endpoints, config) are recorded in `docs/SRS-DELTA.md`.

---

## 6. UI: designs, assets, flows and screens

- **Design first.** Before building or changing a screen, open its design in `docs/design/` and the matching row in SRS section 6.1 (design ref → requirements). Match layout, hierarchy, copy, spacing and screen-to-screen flow.
- **Only use assets that exist in the repository** (logos, icons, illustrations, fonts under `docs/design/` or `rider_app/assets/`). Do not download, generate or hotlink images, icons or fonts from the internet. If an asset is missing, use a clearly named placeholder, list it in `docs/PROGRESS.md`, and ask for the real file.
- **Design tokens.** Put colours, typography, spacing and radii in one theme file in `rider_app/lib/core/theme/`, taken from the designs. Primary colour `#1E3A8A`. Status chips use a single token table (UI-GEN-07) and always show a text label (UI-GEN-06). No hex values or font sizes inline in widgets.
- **The SRS corrects the designs where they are wrong.** Apply SRS Appendix A, for example: 6 login OTP boxes not 4 (DEC-08); "Earned" not "Paid to you" (DEC-20); no customer phone or call icon before acceptance or in History (FR-CALL-01, FR-HIST-03); one merged "Order Accepted" screen (UI-ORD-03); "24x7" only when configured (DEC-13).
- **Screens not in the designs** (SRS 6.1, N1-N20): build them with the same tokens and components as the nearest designed screen, keep them minimal, and list each one in `docs/SCREENS.md` as "not yet designed". Do not invent new visual styles.
- **Flows follow SRS section 5.5** (state machine and step table) and the design screen order. One primary action per stage, bottom-anchored (UI-FLOW-01, UI-GEN-03).
- **Accessibility is part of done:** touch targets ≥ 48 dp / 44 pt, contrast ≥ 4.5:1, text scaling to 130% (UI-GEN-02, NFR-ACC-02). All user-facing strings are externalized (UI-GEN-05). Formats per UI-GEN-04.
- **If `docs/design/` or a needed design is missing, stop and ask** before building that screen.

---

## 7. Security protocols (non-negotiable)

Baseline: OWASP ASVS for the backend and OWASP MASVS Level 1 for the app (NFR-SEC-11), plus every NFR-SEC and LEG requirement in the SRS.

**Secrets and configuration**
- Never commit secrets, keys, tokens, `.env` files, keystores, `google-services.json` / `GoogleService-Info.plist` with production values, or service-account files. Commit only `.env.example` with dummy values.
- Secrets come from environment variables or a secrets manager (NFR-SEC-09). The only key allowed in the app bundle is the platform-restricted Maps SDK key.
- If you find a secret in the code or history, stop and tell the human; do not try to rewrite history yourself.

**Sensitive data**
- The delivery OTP, login/Firebase tokens, JWTs, FCM tokens and customer phone numbers never appear in logs, error messages, crash reports, analytics or rider API responses (FR-OTP-02, NFR-SEC-07, LEG-07). Logging redaction per `spec.md` section 4.5 with a test that fails if an OTP value is logged.
- Delivery OTP and customer phone are encrypted at rest (AES-256-GCM, key from env). OTP comparison is constant-time.
- On the device, tokens live only in `flutter_secure_storage`; the local database is encrypted (SQLCipher). Customer phone numbers are never stored on the device (FR-CALL-02).
- Collect location only while ONLINE, and only after the disclosure screen (NFR-SEC-08, UI-PERM-01, LEG-01).

**API security**
- Authenticate every endpoint except the auth endpoints; check authorization on every request: riders only see their own data (NFR-SEC-04), admin and integration routes use their own guards (`spec.md` section 2.2).
- Validate all input at the boundary with one validation library (schemas, lengths, enums, UUIDs). Reject unknown fields.
- Use the ORM or parameterized queries only. No string-built SQL, no `eval`, no dynamic `require`.
- Rate limits per SRS (number check, login OTP, delivery OTP resend, SOS). Return `429 RATE_LIMITED` with `retry_after`.
- TLS 1.3 for HTTPS and WSS (NFR-SEC-03). Never disable certificate validation, even in tests against real hosts.
- Idempotency on `client_event_id` for every mutating rider endpoint (FR-FLOW-06).
- Every Admin override or decision writes an audit log row (NFR-SEC-06).
- Errors return the standard envelope with a code; never stack traces or internal details.

**Dependencies and build**
- Add a dependency only when needed; prefer well-maintained packages. Pin versions with lockfiles.
- Run `npm audit` and `dart pub outdated` (or the CI scanner) on every dependency change; do not merge with known high or critical vulnerabilities without asking.
- Release builds: no debug flags, no verbose logging, obfuscation on for Flutter, emulator auth mode hard-disabled in production (`spec.md` P2.3).

**Least privilege**
- Database, Redis and cloud credentials get only the permissions the service needs. API keys are restricted by app or IP (API-MAPS-01, API-MAPS-02).

---

## 8. Engineering standards

### 8.1 Code
- TypeScript `strict`; no `any` without a comment explaining why. Dart with `flutter_lints` (or stricter) and sound null safety.
- Follow `spec.md` section 4: API conventions, snake_case JSON, UUID ids, UTC timestamps, money as 2-decimal strings (never floats), cursor pagination, request ids, event envelope, REST as source of truth.
- Business logic lives in pure, tested modules (`backend/src/domain/`); controllers and widgets stay thin.
- Keep functions small and names clear. Match the existing style of the file you edit.

### 8.2 Git
- Small commits with conventional messages: `feat(dispatch): ...`, `fix(otp): ...`, `test(stack): ...`.
- One logical change per commit; tests in the same commit as the code they cover.
- Never force-push, rewrite shared history, skip hooks, or commit generated secrets.

### 8.3 Quality gates (must pass before a task is done)
- Format, lint, type-check: zero errors and no new warnings.
- All unit, widget, e2e and integration tests pass locally and in CI.
- Database migrations are versioned and reversible; tested up and down.
- New endpoints in `docs/openapi.yaml`; new screens in `docs/SCREENS.md`.

### 8.4 Living documents (keep current)
| File | Content |
|---|---|
| `docs/PROGRESS.md` | Phase status and phase reports (`spec.md` Appendix G), manual test list, open TODOs with references |
| `docs/DECISIONS.md` | Every default, precedence call and assumption you used |
| `docs/SETUP.md` | Manual human steps (accounts, credentials, keys) |
| `docs/SRS-DELTA.md` | Implementation additions beyond the SRS |
| `docs/SCREENS.md` | Screen list with design ref, requirement IDs and design status |
| `docs/openapi.yaml` | API contract |

Do not edit `docs/srs-v1.2.md` or `docs/spec.md` unless the human asks. Propose changes in `docs/DECISIONS.md` instead.

### 8.5 Commands
The repository is not scaffolded yet; Phase 0 of `spec.md` creates it. When Phase 0 lands, list the exact install, run, lint, type-check, test and coverage commands for `backend/` and `rider_app/` here and in `docs/SETUP.md`.

---

## 9. Stop and ask

Stop, explain the problem, give the options and your recommendation, and wait for the human when:
- a required credential, account or asset is missing (Firebase, Google Maps, Apple/Play accounts, design files, logos);
- documents contradict each other and section 2 does not resolve it;
- a change would alter a business rule (payments, payouts, cancellation, rejection, stacking, OTP);
- an open-item default would be unsafe in production;
- a test cannot pass without weakening the requirement;
- a security rule in section 7 would have to be bypassed;
- a destructive action is needed (dropping data, deleting files you did not create, rewriting history).

---

## 10. Definition of Done (every task)

- [ ] Requirement and TC IDs listed; tests written first and seen failing
- [ ] Implementation makes them pass; full test suite green
- [ ] Happy path and every documented error path tested
- [ ] UI matches the design and the SRS corrections; all screen states present; accessibility rules met
- [ ] Security checklist in section 7 respected; no secrets or sensitive data in code, logs or responses
- [ ] Lint, type-check and format clean; migrations reversible
- [ ] Living documents updated; precedence calls in `docs/DECISIONS.md`
- [ ] No out-of-scope work added
