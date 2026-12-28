# SCREENS.md — Screen Inventory & Traceability

Screen catalog for `rider_app/` mapped against `docs/design/` (Part 1–3) and `docs/srs-v1.2.md` §6.1.

## 1. Designed Screens (`docs/design/delivery partner UI (1-3).png`)

| Design Ref | Screen | Route | File | Requirement IDs | Design Status |
|---|---|---|---|---|---|
| Part 1 · 1.1 | Splash | `/splash` | `lib/features/auth/screens/splash_screen.dart` | `UI-SPLASH-01` | Designed (SRS loader override applied) |
| Part 1 · 1.2 | Login (Mobile Number) | `/login` | `lib/features/auth/screens/login_screen.dart` | `FR-AUTH-01`, `FR-AUTH-02`, `UI-LOGIN-01` | Designed |
| Part 1 · 1.3 | OTP Verification | `/otp` | `lib/features/auth/screens/otp_verification_screen.dart` | `UI-OTP-01`, `DEC-08`, `FR-AUTH-03..07` | Designed (6-box SRS override applied) |
| Part 1 · 2.1 / 2.2 / 2.3 | Dashboard (Home) | `/home` | `lib/features/dashboard/screens/dashboard_screen.dart` | `FR-DASH-01..10`, `UI-DASH-01`, `UI-DASH-02` | Designed |
| Part 1 · 3.1 / 3.2 | Assigned Orders List / Empty | `/orders` | `lib/features/orders/screens/assigned_orders_screen.dart` | `UI-ORD-02`, `FR-ASSIGN-09` | Designed |
| Part 1 · 3.3 / Part 2 · 1 | Order Details | `/orders/:orderId` | `lib/features/orders/screens/order_details_screen.dart` | `UI-ORD-01`, `FR-CALL-01`, `FR-REJECT-01` | Designed (call hidden pre-accept) |
| Part 1 · 3.4 & 3.6 | Order Accepted (Merged) | `/orders/:orderId/accepted` | `lib/features/orders/screens/order_accepted_screen.dart` | `UI-ORD-03` | Designed (merged per Appendix A) |
| Part 1 · 3.5 | Reject Confirmation Dialog | Modal on Order Details | `lib/features/orders/screens/order_details_screen.dart` | `FR-REJECT-01` | Designed |
| Part 2 · 2 | Navigate to Restaurant | `/orders/:orderId/navigate-restaurant` | `lib/features/orders/screens/navigate_restaurant_screen.dart` | `UI-MAP-01`, `UI-FLOW-01` | Designed (route preview canvas) |
| Part 2 · 3 | Reached Restaurant | `/orders/reached-restaurant` | `lib/features/orders/screens/reached_restaurant_screen.dart` | `FR-FLOW-07`, `FR-STACK-03` | Designed |
| Part 2 · 4 | Pickup Confirmation | `/orders/pickup-confirmation` | `lib/features/orders/screens/pickup_confirmation_screen.dart` | `FR-FLOW-07`, `FR-STACK-04` | Designed |
| Part 2 · 5 | Navigate to Customer | `/orders/navigate-customer` | `lib/features/orders/screens/navigate_customer_screen.dart` | `UI-MAP-01`, `FR-STACK-06`, `FR-STACK-07` | Designed |
| Part 2 · 6 | Enter Delivery OTP | `/orders/:orderId/otp` | `lib/features/otp/screens/delivery_otp_screen.dart` | `UI-OTP-02`, `UI-FLOW-02`, `FR-PAY-02`, `FR-OTP-03..09` | Designed |
| Part 2 · 7 | Delivery Success | `/orders/:orderId/success` | `lib/features/otp/screens/delivery_success_screen.dart` | `UI-DONE-01`, `DEC-20`, `FR-OTP-09` | Designed ("Earned" SRS override applied) |
| Part 3 · 1 | Order History | `/history` | `lib/features/history/screens/order_history_screen.dart` | `UI-HIST-01`, `FR-HIST-01`, `FR-HIST-02` | Designed |
| Part 3 · 2 | Order Details (History) | `/history/:orderId` | `lib/features/history/screens/history_detail_screen.dart` | `FR-HIST-03`, `FR-EARN-06` | Designed (first name, no phone, breakdown) |
| Part 3 · 3 | Profile | `/profile` | `lib/features/profile/screens/profile_screen.dart` | `UI-PROF-01`, `FR-PROF-01`, `FR-PROF-03`, `DEC-11` | Designed (Bank/Docs omitted per DEC-11) |
| Part 3 · 4 | Help & Support | `/support` | `lib/features/support/screens/help_support_screen.dart` | `FR-HELP-01..02`, `DEC-13`, `FR-SAFE-01` | Designed |
| Part 3 · 5 | Logout Confirmation Sheet | Modal on Profile | `lib/features/profile/screens/profile_screen.dart` | `FR-AUTH-09`, `FR-AUTH-10` | Designed |

## 2. Additional SRS Screens (`N1–N20` — Built Using `TOKENS.md`, Not Yet Drawn by Designer)

| Ref | Screen / Component | Route / Host | File | Requirement IDs | Design Status |
|---|---|---|---|---|---|
| N1 | Location Permission Disclosure | `/location-disclosure` | `lib/features/dashboard/screens/location_disclosure_screen.dart` | `UI-PERM-01`, `LEG-01` | not yet designed |
| N2 | Order Notice Banner/Modal | `AppShell` | `lib/core/widgets/app_shell.dart` | `UI-NOTICE-01` | not yet designed |
| N3 | COD Cash Collection Prompt | Embedded on Delivery OTP | `lib/features/otp/screens/delivery_otp_screen.dart` | `UI-FLOW-02`, `FR-PAY-02` | not yet designed |
| N4 | OTP Locked State | Embedded on Delivery OTP | `lib/features/otp/screens/delivery_otp_screen.dart` | `UI-OTP-02`, `FR-OTP-06` | not yet designed |
| N5 | Account Inactive | `/account-inactive` | `lib/features/auth/screens/account_inactive_screen.dart` | `FR-AUTH-08` | not yet designed |
| N6 | Support Hours Notice | Embedded on Support Chat | `lib/features/support/screens/support_chat_screen.dart` | `UI-CHAT-01`, `FR-SUP-02` | not yet designed |
| N7 | Battery-Optimization Guide | `/battery-guide` | `lib/features/dashboard/screens/battery_guide_screen.dart` | `UI-BATT-01` | not yet designed |
| N8 | Reject Reason Chips | Embedded in Reject Dialog | `lib/features/orders/screens/order_details_screen.dart` | `FR-REJECT-01` | not yet designed |
| N9 | Cancel Delivery Form & Pending Banner | Modal & QuickActionsRow | `lib/features/orders/widgets/quick_actions_row.dart` | `FR-RCANCEL-01..04` | not yet designed |
| N10 | Stacked-Order Views | Reached / Pickup / Nav Customer | `lib/features/orders/screens/` | `FR-STACK-03..07` | not yet designed |
| N11 | Notification Centre | `/notifications` | `lib/features/dashboard/screens/notifications_screen.dart` | `FR-NOTIF-01`, `NFR-NOTIF-01` | not yet designed |
| N12 | Hamburger Drawer | `AppShell` | `lib/core/widgets/app_shell.dart` | `FR-DASH-09` | not yet designed |
| N13 | Earnings Summary | `/profile/earnings` | `lib/features/profile/screens/earnings_summary_screen.dart` | `FR-EARN-07` | not yet designed |
| N14 | Personal Information | `/profile/personal-info` | `lib/features/profile/screens/personal_info_screen.dart` | `FR-PROF-03` | not yet designed |
| N15 | App Settings | `/profile/settings` | `lib/features/profile/screens/app_settings_screen.dart` | `FR-SET-01` | not yet designed |
| N16 | FAQ List | `/support/faqs` | `lib/features/support/screens/faq_screen.dart` | `FR-HELP-03` | not yet designed |
| N17 | SOS Confirmation Dialog | Dialog on Help & Support | `lib/features/support/screens/help_support_screen.dart` | `FR-SOS-01`, `FR-SOS-02` | not yet designed |
| N18 | Terms & Privacy Viewers | `/legal/:docType` | `lib/features/support/screens/legal_doc_screen.dart` | `FR-AUTH-01`, `LEG-02` | not yet designed |
| N19 | Force-Update Gate | `/force-update` | `lib/features/auth/screens/force_update_screen.dart` | `spec.md §11.1` | not yet designed |
| N20 | Loading, Empty, Error, Offline, Permission Views | Shared widgets | `lib/core/widgets/state_views.dart` | `UI-GEN-01` | not yet designed |
