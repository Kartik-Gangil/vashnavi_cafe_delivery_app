# PROGRESS.md — Delivery Partner Flutter App Status

## Flutter UI Scope (`rider_app/`) — 2026-12-07

Status: DONE (Flutter UI & mock state scope per user approval; see `docs/DECISIONS.md`)

### Summary of Completed Work
- Scaffolded `delivery_app/rider_app/` with feature-first structure (`lib/core/`, `lib/data/`, `lib/features/`), Riverpod (`flutter_riverpod`), `go_router`, `intl`, `url_launcher`, and `flutter gen-l10n` (`lib/l10n/app_en.arb`).
- Created unified design tokens (`docs/design/TOKENS.md` and `lib/core/theme/app_tokens.dart`) with primary `#1E3A8A`, WCAG 2.1 AA contrast-verified status tokens (`AppStatusTokens`), 48dp minimum touch targets, and 130% text scaling support.
- Implemented all designed screens from `docs/design/` Part 1–3 plus N1–N20 from `docs/srs-v1.2.md` §6.1, applying all SRS overrides (`DEC-08` 6-box login OTP, `UI-ORD-03` merged Order Accepted, `FR-CALL-01`/`FR-HIST-03` phone redaction, `DEC-20` "Earned" wording, `DEC-11` no Bank/Docs, `DEC-13` configurable support hours).
- Built deterministic Riverpod mock state (`RiderStateNotifier` + `MockSeedData`) supporting auth flows, Online/Offline permission gating, single and stacked (2-order) delivery workflows, reject/cancel requests, COD cash confirmation, 4-digit OTP verification/lock, history filtering, earnings summary, notifications, support chat, SOS, and offline simulation.

### Missing Assets Requiring Final Designer Files (`AGENTS.md` §6)
Placeholder vector/Material graphics (`lib/core/widgets/brand_illustrations.dart`) are currently used for:
1. `brand_scooter_logo` (Splash & Offline state illustration)
2. `rider_avatar_placeholder` (Profile header & Drawer avatar)
3. `restaurant_storefront_illustration` (Reached Restaurant screen)
4. `pickup_bag_illustration` (Pickup Confirmation screen)
5. `delivery_otp_shield_illustration` (Enter Delivery OTP screen)

### Pending Human / Production Steps
- Export and add the 5 visual assets above under `rider_app/assets/`.
- Supply Firebase configs (`google-services.json`, `GoogleService-Info.plist`) and Google Maps API keys when wiring real backend/SDKs.
- Build the NestJS backend (`backend/`) and replace `MockSeedData` / `RiderStateNotifier` with live REST + WebSocket repositories per `docs/spec.md`.
