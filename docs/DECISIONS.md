# DECISIONS.md — Precedence Calls, Open-Item Defaults & Assumptions

Date initialized: 2026-12-07

## 1. User-Approved Scope & Execution Decisions (2026-12-07)

1. **Flutter UI-Only Scope (`rider_app/`):**
   - Per user instruction on 2026-12-07, this delivery implements **Flutter screens and UI flows only** inside `delivery_app/rider_app/` (no `backend/` NestJS server or `tools/` CLI in this scope), using minimal Riverpod state and deterministic mock repositories.
   - All architectural rules from `AGENTS.md` and `docs/spec.md` that apply to the Flutter app (`rider_app/` layout, `#1E3A8A` tokens, ARB localization via `flutter gen-l10n`, TDD test-first workflow with `@req`/`@tc` tags, accessibility, SRS overrides over designs) are strictly followed.
2. **Missing Screens N1–N20 Included:**
   - Per user instruction on 2026-12-07, both the designed screens (`docs/design/` Part 1–3) AND minimal N1–N20 screens from `docs/srs-v1.2.md` §6.1 are implemented using the unified `TOKENS.md` design system and cataloged in `docs/SCREENS.md`.
3. **Assets, Firebase & Google Maps Placeholders:**
   - Per user instruction on 2026-12-07 and `AGENTS.md` §6, custom vector (`CustomPainter`) and Material icon placeholders are used for missing visual assets (brand scooter, rider avatar, storefront, pickup bag, OTP shield, EV badge), and Firebase Phone Auth / Google Maps / Location services are abstracted behind fake/dev providers so the app compiles, navigates, and passes tests without external keys.

## 2. Precedence Calls Applied (`AGENTS.md` §2 & `srs-v1.2.md` Appendix A)

| Conflict | Rule Applied | Decision | Date |
|---|---|---|---|
| Design Part 1·1.3 shows 4 login OTP boxes vs SRS DEC-08 / UI-OTP-01 | `srs-v1.2.md` wins | Login OTP screen uses **6 boxes** ("Enter the 6 digit code sent to +91 ..."). | 2026-12-07 |
| Design Part 1·3.4 & 3.6 show two "Order Accepted" variants | `srs-v1.2.md` UI-ORD-03 | Merged into one **Order Accepted** screen with Start Navigation, View Order Details, and Go to Dashboard. | 2026-12-07 |
| Design Part 1·3.3 & Part 3·2 show customer phone/call icon before accept and in History | `srs-v1.2.md` FR-CALL-01, FR-HIST-03 | Customer phone and Call icon are hidden before acceptance and in History; History Detail shows first name only. | 2026-12-07 |
| Design Part 2·7 says "Paid to you" and Part 3·2 shows item total as Total Earnings | `srs-v1.2.md` DEC-20, FR-EARN-06 | Success screen uses **"Earned"** with breakdown; History Detail shows Base Fare, Distance Pay, Adjustment, and Total Earned. | 2026-12-07 |
| Design Part 3·4 says "24x7 Customer Support" | `srs-v1.2.md` DEC-13, FR-HELP-02 | "24x7 Customer Support" renders only when `AppConfig.is24x7Support` is true; otherwise configured hours (`09:00 AM - 11:00 PM IST`) are shown. | 2026-12-07 |
| Design Part 1·1.1 shows 3 dots on Splash | `srs-v1.2.md` UI-SPLASH-01 | Rendered as an animated loading indicator, not an onboarding carousel. | 2026-12-07 |
| Design Part 1·3.3/3.4 rider name & order totals vary (`Rahul` vs `Rohit Kumar`, `₹128/200/270`) | `srs-v1.2.md` Appendix A #1-2 | Consistent mock dataset (`Rohit Kumar` on profile/home, coherent order item totals + delivery charges + calculated rider earnings). | 2026-12-07 |
| Design Part 3·3 shows Bank Details & Documents | `srs-v1.2.md` DEC-11, FR-PROF-03 | Excluded from Release 1.0 Profile menu. | 2026-12-07 |
| `spec.md` §2.3 OI-12 app name "Rider" vs SRS UI-GEN-08 | `AGENTS.md` §2 | App name is **"Vaishnavi Cafe Delivery Partner"**, primary colour `#1E3A8A`. | 2026-12-07 |
| `spec.md` Phase 6 confirmation dialogs vs SRS DEC-18 / FR-FLOW-07 | `srs-v1.2.md` wins | Full-screen Reached Restaurant (`Confirm Arrival`) and Pickup Confirmation (`Confirm Pickup`) replace confirmation dialogs. | 2026-12-07 |

## 3. Open-Item Defaults Used (`spec.md` §2.3 & Appendix A/I.5)

- **OI-10 (Rates):** Placeholder dev values `base_fare = 20.00`, `per_km_rate = 5.00` (displayed in mock earnings calculation).
- **OI-12 / OI-16 (Branding / Support):** App name `"Vaishnavi Cafe Delivery Partner"`, support hours `09:00 AM - 11:00 PM IST` (`is24x7 = false` by default, configurable), placeholder support phone `+91 98765 43210`, WhatsApp `+91 98765 43210`, email `support@vaishnavicafe.com`, restaurant `"Vaishnavi Cafe & Restaurant"`.
- **OI-14 (FAQ content):** Bundled static placeholder FAQ items covering login, accepting/rejecting, stacked orders, OTP verification, COD cash, and payouts.
- **OI-17 (T&C / Privacy Policy):** Placeholder text with version `v1.0` (`FR-AUTH-13`).
- **Config defaults:** `login_resend_cooldown_sec = 30`, `otp_resend_cooldown_sec = 30`, `otp_resend_max = 3`, `otp_max_attempts = 5`, `max_orders_per_rider = 2`, `sos_number = "112"`, `history_max_range_days = 92`.
