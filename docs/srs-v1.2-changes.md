# SRS v1.2 — Change Set
## Delivery Partner Application — aligned with UI designs (3 sheets), review decisions and industry practice

| Field | Value |
|---|---|
| Base document | `srs.md` v1.1 (DRAFT, 2026-12-05) |
| This document | v1.2 change set (DRAFT) — **overrides `srs.md` wherever they differ**; anything not mentioned here stays as in v1.1 |
| Inputs | UI designs: Part 1 (auth, dashboard, assigned orders), Part 2 (delivery workflow), Part 3 (history, profile, support, logout); owner decisions D-01..D-07; industry-practice defaults D-08..D-20 |
| Status | Pending owner review (names for sign-off still unassigned, OI-08) |

**How to read:** Section 1 lists every decision and who made it. Section 2 gives the new/changed requirements in SRS section order. Section 3 maps design screens to requirements. Section 4 lists defects in the design to fix. Section 5 lists new tests. Requirement IDs marked **(rev)** replace the v1.1 text; **(new)** are added; **(removed)** no longer apply.

---

## 1. Decisions log

### 1.1 Decided by the owner

| ID | Decision | Replaces in v1.1 |
|---|---|---|
| D-01 | A rider **can reject** an assigned order (before accepting). Admin is alerted and **reassigns manually**. | FR-ASSIGN-02 (zero rejection), FR-ASSIGN-08 |
| D-02 | A rider can hold **at most 2 orders** at a time (stacking). | FR-ASSIGN-03 (single active delivery rule), FR-ASSIGN-04 |
| D-03 | A rider can **request cancellation** of a delivery with a reason; **Admin approves**, and chooses at that time what happens to the order. | New (design "Cancel Delivery") |
| D-04 | Auto-dispatch: nearest **free** rider first. Where no rider is free, the stacking rule below applies (see 2.2). Recommended behaviour chosen by Claude on the owner's instruction "recommended rakh le"; switchable with `auto_stacking_enabled`. | FR-ASSIGN-03 |
| D-05 | Stacked orders use **true batching**: both orders are picked up together at the restaurant, then delivered one after another. | New |
| D-06 | Delivery sequence of two picked-up orders is **suggested nearest-drop-first**; the rider can change it. | New |
| D-07 | History uses design filters: tabs **All / Delivered / Cancelled** plus a **calendar** date picker, plus quick chips **Today / This Week / This Month**. | FR-HIST-02 |

Earlier decisions still in force: 6-digit Firebase login OTP; queue + manual admin assignment when no rider is available; admin alert when no accept within 5 min and when pings stop for 5 min; customer cancel only before pickup; COD with cash tracking; delivery OTP 4 digits, lock after 5 wrong tries, Admin override; resend OTP via push + in-app; location pings in Redis, DB only for active deliveries (1-year retention); Android + iOS (Flutter); English only; Google Maps provisional; scale 10-50 riders.

### 1.2 Defaults assumed by Claude (change any of these and say so)

| ID | Default | Why |
|---|---|---|
| D-08 | Login OTP screen shows **6 boxes** (design shows 4). | Firebase supports only 6 digits. |
| D-09 | New terminal status **FAILED** (undelivered / returned to restaurant), set only by Admin. Closes OI-03 together with D-03. | Design legend shows "Returned / failed"; needed once riders can request cancellation after pickup. |
| D-10 | Rejection needs **no admin approval** and takes effect immediately. A reason is optional (chips). | Matches design dialog; fast reassignment. |
| D-11 | Profile **Bank Details** and **Documents** are **not in Release 1.0** (menu items hidden). **Personal Information** is read-only. | Payouts are out of scope; avoids storing bank/KYC data without a legal review (DPDP). |
| D-12 | **Earnings Summary** is in scope (today / week / month totals and per-delivery list). | Design item; low risk. |
| D-13 | **Help & Support hub** per design (FAQs, chat, call, WhatsApp, email, T&C). Support hours shown from config; the design's "24x7" claim is shown only if config says so. | Owner decided chat is staffed in restaurant hours. |
| D-14 | **Notification centre** (bell icon): in-app list of operational notifications, 30 days. | Design shows bell; standard practice. |
| D-15 | **Call Customer / Call Restaurant** in scope. Customer number is revealed only after the rider accepts, only while the order is open, never stored on the device, and every call is audit-logged. Masked (proxy) calling is the target and is provider-dependent (OI-13). | Privacy (DPDP) and common practice. |
| D-16 | **SOS** button (Should): confirm, alert Admin with location, offer call to 112. | Standard for gig-delivery apps. |
| D-17 | **Mock-location detection** (Should): flag pings, alert Admin, do not block. | Prevents GPS spoofing without false lockouts. |
| D-18 | Pickup and arrival use the design's **confirmation screens** (replacing the confirmation dialogs of FR-FLOW-07). "I Have Reached" at the customer goes straight to the OTP screen, as in the design. | Follow design. |
| D-19 | **T&C consent** shown at login and logged with version and time. | Design shows the line; DPDP consent record. |
| D-20 | Earnings wording is **"Earned"**, not "Paid to you". | Payouts happen outside the app. |

---

## 2. Requirement changes by SRS section

### 2.1 Section 1 — Scope and terminology

**1.2 Scope (rev)** — add to *In scope*: reject order; stacking (max 2 orders); rider cancel request; Earnings Summary; notification centre; Help & Support hub; call customer / restaurant; SOS; T&C consent. Remove from *Out of scope*: nothing. Add to *Out of scope*: Bank Details, Documents (KYC) screens, rider payouts, order-batching incentives, proof-of-delivery photo, masked-calling provider integration (until OI-13), in-app turn-by-turn navigation.

**1.5 Terminology (new)**

| Term | Meaning |
|---|---|
| Non-terminal order | Status in ASSIGNED, ACCEPTED, REACHED_RESTAURANT, PICKED_UP, REACHED_CUSTOMER |
| Free rider | ACTIVE, ONLINE, fresh ping, **zero** non-terminal orders |
| Stack-eligible rider | ACTIVE, ONLINE, fresh ping, **exactly one** non-terminal order, and that order is ASSIGNED, ACCEPTED or REACHED_RESTAURANT (food not yet picked up) |
| Stack / stacking | A rider holding two non-terminal orders |
| Current stop | Among picked-up orders, the one the rider must deliver next |
| Rider slot | 1 or 2; position of an order among the rider's non-terminal orders |
| FAILED | Terminal status: order could not be delivered after pickup (returned to restaurant) |

### 2.2 Section 5.2 — Order assignment (rev)

| ID | Requirement | Priority |
|---|---|---|
| FR-ASSIGN-01 | Unchanged: dispatch runs when the order is marked ready. | Must |
| FR-ASSIGN-02 **(rev)** | Candidate classes: *free riders* and *stack-eligible riders* as defined in 1.5 (A-08 freshness rule still applies). | Must |
| FR-ASSIGN-03 **(rev)** | Selection order: (1) nearest free rider; (2) only if no free rider **and** `auto_stacking_enabled`: nearest stack-eligible rider; (3) otherwise queue (FR-ASSIGN-05). "Nearest" = Haversine shortlist of up to 5, then shortest route distance to the restaurant; tie → rider idle longest, then lowest rider id. Rider with a rejection for this order is excluded. | Must |
| FR-ASSIGN-04 **(rev)** | A rider shall never hold more than `max_orders_per_rider` (2) non-terminal orders. Assignment is atomic (rider row lock + rider slot uniqueness) and safe under concurrent dispatches. | Must |
| FR-ASSIGN-05, 06, 07 | Unchanged: queue, manual admin assignment, "rider free" nudge. Admin manual assignment follows the same cap and stacking rule (FR-STACK-02). | Must |
| FR-ASSIGN-08 **(removed)** | Zero-rejection rule removed; see FR-REJECT. | — |
| FR-ASSIGN-09 **(rev)** | Assignment event, push and order view carry: order id, customer name, locality, delivery address, items (name, qty, price), subtotal, delivery charge, total amount, payment type (and COD amount), `pickup_distance_km` and `pickup_eta_min` (rider → restaurant, refreshed on view), `drop_distance_km` and `drop_eta_min` (restaurant → customer), rider slot, status. The customer's phone number is **not** included. | Must |

### 2.3 Section 5.2a — Reject order (new)

| ID | Requirement | Priority |
|---|---|---|
| FR-REJECT-01 | The rider can reject an order only while its status is ASSIGNED. The app asks "Are you sure you want to reject this order?" with **Cancel** and **Yes, Reject**, and optional reason chips (Too far, Vehicle issue, Not available, Other). | Must |
| FR-REJECT-02 | Rejection is applied in one transaction: order returns to PENDING_ASSIGNMENT, rider slot is freed, acknowledgment timer is cancelled, a rejection record is stored (rider, order, reason, time) and the assignment history is closed with reason REJECTED. | Must |
| FR-REJECT-03 | Admin receives an `ORDER_REJECTED` alert (rider, order, reason). The order stays in the queue until Admin assigns it. **There is no automatic re-dispatch.** | Must |
| FR-REJECT-04 | Automatic dispatch never offers the same order to the rider who rejected it. Admin may still assign it to that rider deliberately. | Must |
| FR-REJECT-05 | Rejecting one of two stacked orders leaves the other unchanged. | Must |
| FR-REJECT-06 | Rejecting any order not in ASSIGNED returns `409 ORDER_NOT_REJECTABLE` (use cancel request instead). | Must |
| FR-REJECT-07 | Rejection counts per rider (day / week) are shown in the Admin fleet view. No in-app penalty in Release 1.0. | Should |
| FR-ACK-01 **(rev)** | "Accept Order" is a real choice (accept or reject). | Must |
| FR-ACK-02 **(rev)** | The 5-minute alert is per order and fires only for orders still in ASSIGNED (neither accepted nor rejected). | Must |

### 2.4 Section 5.2b — Stacking and batching (new)

| ID | Requirement | Priority |
|---|---|---|
| FR-STACK-01 | Maximum 2 non-terminal orders per rider (`max_orders_per_rider`). | Must |
| FR-STACK-02 | A second order can be given to a rider (automatically or by Admin) **only while every order the rider already holds is in ASSIGNED, ACCEPTED or REACHED_RESTAURANT**, so both can be picked up in the same visit. Otherwise `409 STACK_NOT_ALLOWED`. | Must |
| FR-STACK-03 | At the restaurant, "Reached Restaurant" applies to all the rider's accepted orders (the app sends one transition per order). | Must |
| FR-STACK-04 | The pickup screen lists every order the rider holds, with its items; the rider confirms each order after checking its items. Each confirmed order moves to PICKED_UP independently. | Must |
| FR-STACK-05 | When two picked-up, undelivered orders exist, the backend computes a **suggested delivery sequence** (nearest drop point first, measured from the restaurant; tie → earlier `assigned_at`) and stores `delivery_seq` 1 and 2. | Must |
| FR-STACK-06 | The rider may swap the sequence until the first of the two reaches REACHED_CUSTOMER. After that the sequence is locked. | Must |
| FR-STACK-07 | Only the **current stop** (`delivery_seq = 1` among undelivered picked-up orders) can move to REACHED_CUSTOMER or accept OTP entry. Other attempts return `409 NOT_CURRENT_STOP`. When the current stop is DELIVERED the other order becomes the current stop. | Must |
| FR-STACK-08 | Each order keeps its own OTP, COD cash flag, earnings and history record. | Must |
| FR-STACK-09 | Cancellation, rejection, reassignment or failure of one stacked order does not affect the other; slots and sequence are recalculated. | Must |
| FR-STACK-10 | `auto_stacking_enabled` (default true) can turn off automatic stacking; Admin manual stacking stays available. | Must |
| FR-STACK-11 | Batching has no extra incentive in Release 1.0 (earnings are per order, FR-EARN-01). | Must |

### 2.5 Section 5.3 — State machine (rev)

**Statuses:** `NEW, PENDING_ASSIGNMENT, ASSIGNED, ACCEPTED, REACHED_RESTAURANT, PICKED_UP, REACHED_CUSTOMER, DELIVERED, CANCELLED, FAILED`.

| From | To | Actor | Notes |
|---|---|---|---|
| NEW | ASSIGNED / PENDING_ASSIGNMENT | system | dispatch |
| PENDING_ASSIGNMENT | ASSIGNED | admin | manual |
| ASSIGNED | ACCEPTED | rider | |
| **ASSIGNED** | **PENDING_ASSIGNMENT** | **rider (reject)** | new |
| ACCEPTED | REACHED_RESTAURANT | rider | per order, applied to all accepted orders together |
| REACHED_RESTAURANT | PICKED_UP | rider | per order |
| PICKED_UP | REACHED_CUSTOMER | rider | current stop only |
| REACHED_CUSTOMER | DELIVERED | rider (OTP) / admin (override) | |
| ASSIGNED, ACCEPTED, REACHED_RESTAURANT | ASSIGNED (other rider) | admin | reassign |
| NEW, PENDING_ASSIGNMENT, ASSIGNED, ACCEPTED, REACHED_RESTAURANT | CANCELLED | customer, or admin (including approved rider cancel request) | |
| **PICKED_UP, REACHED_CUSTOMER** | **FAILED** | **admin only** | new; reason mandatory |
| PICKED_UP | DELIVERED | admin override | exception |

Everything else is forbidden. FR-FLOW-01..06 stay as v1.1.

| ID | Requirement | Priority |
|---|---|---|
| FR-FLOW-07 **(rev)** | Confirmation uses the design screens, not dialogs: tapping "I Have Reached" at the restaurant opens the **Reached Restaurant** screen with **Confirm Arrival**; **Confirm Pickup** is on the Pickup Confirmation screen. "I Have Reached" at the customer moves directly to REACHED_CUSTOMER and the OTP screen. | Must |
| FR-FLOW-08 **(rev)** | Customer-facing labels: ASSIGNED "Rider assigned"; ACCEPTED "Rider heading to restaurant"; REACHED_RESTAURANT "Rider at restaurant"; PICKED_UP "Out for delivery"; REACHED_CUSTOMER "Rider arrived"; DELIVERED "Delivered"; CANCELLED "Cancelled"; FAILED "Delivery failed". To be reconciled with the Customer App SRS (OI-05). | Must |
| FR-FLOW-09 **(new)** | The app's "On the way to restaurant" stage is the ACCEPTED status; "On the way to customer" is PICKED_UP. No separate backend statuses are added. | Must |

### 2.6 Section 5.5 — Cancellation, rider cancel request and failure (rev/new)

**FR-CANCEL-01..04 stay** (customer cancel before pickup; payout review when cancelled after REACHED_RESTAURANT). Add: **FR-CANCEL-05** — a stacked order cancelled by the customer frees its slot; the other order is unaffected.

| ID | Requirement | Priority |
|---|---|---|
| FR-RCANCEL-01 | "Cancel Delivery" (workflow quick actions and a link on the OTP screen) is available for orders in ACCEPTED, REACHED_RESTAURANT, PICKED_UP or REACHED_CUSTOMER. For ASSIGNED orders the rider uses Reject. | Must |
| FR-RCANCEL-02 | The rider chooses a **reason** (Vehicle breakdown; Accident or emergency; Customer unreachable; Cannot find address; Food issue; Other) and, for Other, a note (max 300 chars), then confirms. | Must |
| FR-RCANCEL-03 | Sending the request does **not** change the order status. The order gets `cancel_request_pending`, Admin receives a high-priority `RIDER_CANCEL_REQUEST` alert, and the rider sees "Cancel request sent. Waiting for admin." | Must |
| FR-RCANCEL-04 | One pending request per order. The rider may continue the delivery meanwhile. If the order reaches DELIVERED the request is closed as WITHDRAWN; the rider can also withdraw it. | Must |
| FR-RCANCEL-05 | Admin decides: **Reject request** (rider continues), or **Approve** with an outcome. Before pickup (up to REACHED_RESTAURANT): **Reassign** (to a chosen eligible rider or back to the queue) **or Cancel order**. After pickup: **Mark FAILED** (reassignment is not possible because the food is with the rider). Admin may add a payout adjustment and a note. | Must |
| FR-RCANCEL-06 | The rider receives the decision (push `CANCEL_REQUEST_DECISION`, notification centre, socket event). On approval the order leaves the rider's screen with a notice; on rejection the notice says to continue the delivery. | Must |
| FR-RCANCEL-07 | If no decision in `cancel_request_alert_min` (default 5), the alert escalates. The request is never auto-approved. | Must |
| FR-RCANCEL-08 | Decisions are audit-logged (admin, request, outcome, note). COD cash already collected stays in cash-settlement tracking (FR-PAY-04). | Must |
| FR-FAIL-01 | FAILED is terminal, set only by Admin, with a mandatory reason (Customer unreachable, Rider cannot deliver, Address issue, Other). The rider is freed, the customer is notified, and Admin may set a payout adjustment. | Must |
| FR-FAIL-02 | FAILED orders appear in the rider's History under **Cancelled** with a "Failed" chip. | Must |

### 2.7 Section 5.7 — Delivery OTP and COD (rev)
FR-OTP-01..08 and FR-PAY-01..05 stay, applied **per order**. Add **FR-OTP-09:** OTP entry and verification are accepted only for the current stop (`NOT_CURRENT_STOP` otherwise). The success screen of a stacked delivery shows **"Next delivery: #id" with a Navigate button** instead of "Back to Dashboard" while another order is pending.

### 2.8 Section 5.1 — Dashboard (rev/new)

| ID | Requirement | Priority |
|---|---|---|
| FR-DASH-01 **(rev)** | Status pill (Online green / Offline grey) in the header. Online state has no toggle control; going offline is via the pill. Offline state shows "You are offline — Go online to start receiving orders" and a **Go Online** button. Going Online keeps the v1.1 conditions (session, location permission, services). | Must |
| FR-DASH-02 **(rev)** | Going Offline asks "Go offline? You will stop receiving new orders." (**Cancel** / **Go Offline**). It is blocked while the rider holds any non-terminal order ("Complete your active delivery first"). | Must |
| FR-DASH-03 **(rev)** | The Active Delivery card shows the **current order** (id, status chip, View Details) and "+1 more" when a second order is held. Empty state: "No active delivery — Go online to start receiving orders". | Must |
| FR-DASH-04 **(rev)** | The Assigned Orders tile counts orders in ASSIGNED (not yet accepted), 0 to 2, with a View action. | Must |
| FR-DASH-05 **(rev)** | The Completed Today tile counts DELIVERED orders today (IST), with View opening History filtered to Today / Delivered. | Must |
| FR-DASH-08 **(new)** | **Today's Summary**: deliveries today and earnings today (earnings plus adjustments). | Must |
| FR-DASH-09 **(new)** | Header greeting "Hello, {first name}" and a hamburger menu with: Profile, Earnings Summary, Help & Support, Terms & Conditions, app version. | Should |
| FR-DASH-10 **(new)** | A bell icon opens the notification centre (FR-NOTIF-01). | Must |
| FR-DASH-06, 07 | Unchanged (manual refresh; permission revoked while online). | Must |

### 2.9 Section 4 — Authentication (rev/new)

| ID | Requirement | Priority |
|---|---|---|
| FR-AUTH-01 **(rev)** | Login shows "By continuing, you agree to our Terms & Conditions" with a link to the T&C screen. | Must |
| FR-AUTH-13 **(new)** | On successful verification the backend stores `terms_version_accepted` and `terms_accepted_at`; if the T&C version changes the rider must accept again at next login. | Must |
| UI-OTP-01 **(rev)** | **Six** OTP boxes; text "Enter the 6 digit code sent to +91 XXXXX XXXXX"; resend countdown 30 s; "Verify OTP"; "Change Mobile Number". | Must |
| UI-SPLASH-01 **(new)** | Splash shows logo, "Vaishnavi Cafe Delivery Partner", tagline and a loading indicator (the three dots are a loader, not an onboarding carousel); it routes to Login or Dashboard after the session check. | Must |

### 2.10 Section 5.10 — Location tracking (rev)

| ID | Requirement | Priority |
|---|---|---|
| FR-TRACK-02 **(rev)** | The database stores pings while the rider holds at least one order in ACCEPTED, REACHED_RESTAURANT, PICKED_UP or REACHED_CUSTOMER. `order_id` on a ping is the current stop, or the lowest-slot active order before pickup. Idle pings stay in Redis only. | Must |
| FR-TRACK-03 **(rev)** | Customer live tracking starts per order at PICKED_UP. | Must |
| FR-TRACK-07 **(new)** | The app detects mock/simulated locations (Android provider mock flag, iOS simulated-by-software flag). Flagged pings are stored with `is_mock = true`, and Admin gets a deduplicated `MOCK_LOCATION` alert. Pings are not blocked. | Should |

### 2.11 Sections 5.12 and 5.9 — History and earnings (rev/new)

| ID | Requirement | Priority |
|---|---|---|
| FR-HIST-02 **(rev)** | Tabs **All / Delivered / Cancelled** (default Delivered); quick chips **Today / This Week / This Month**; a calendar icon opens a date or date-range picker (IST, max 92 days). "Cancelled" lists CANCELLED and FAILED orders the rider had accepted (rejected orders are not shown). | Must |
| FR-HIST-01 **(rev)** | List grouped by day ("Today, 31 May 2024", "Yesterday, …"); each card: order id, status chip, time, restaurant, locality, rider earnings (blank for cancelled/failed unless adjusted), distance and duration. | Must |
| FR-HIST-03 **(rev)** | Detail: status banner with timestamp; Order ID and type (Prepaid/COD); customer **first name only**, **no phone number**; delivery address; earnings breakdown (base fare, distance pay, adjustment, total); distance (km) and time (minutes from pickup to delivery). | Must |
| FR-EARN-06 **(new)** | Earnings breakdown replaces the design's "Item total / Delivery charge" lines, which showed the customer's bill, not the rider's pay. | Must |
| FR-EARN-07 **(new)** | **Earnings Summary** screen: totals and delivery counts for Today / This Week / This Month and a per-day list. A weekly bar chart is optional (Could). Wording: "Earned". | Should |

### 2.12 Section 5.13 — Profile, settings and Help & Support (rev/new)

| ID | Requirement | Priority |
|---|---|---|
| FR-PROF-01 **(rev)** | Read-only: photo, name, mobile, vehicle model, registration number, vehicle type with EV tag, and a "Verified Partner" badge when Admin has marked the rider verified. | Must |
| FR-PROF-03 **(new)** | Profile menu: Personal Information (read-only), Earnings Summary, Help & Support, App Settings, Log Out. **Bank Details and Documents are removed from Release 1.0.** | Must |
| FR-SET-01 **(new)** | App Settings: preferred navigation app (Google Maps / system chooser), notification sound test with link to system notification settings, battery-optimization guide (Android), app version, Terms, Privacy Policy. No language selector. | Should |
| FR-HELP-01 **(new)** | Help & Support hub: Quick Help list — FAQs, Contact Support (opens chat), Call Support, WhatsApp Support, Email Support — plus Terms & Conditions. Numbers and addresses come from config. | Must |
| FR-HELP-02 **(new)** | The hub header shows the configured support hours. The design's "24x7 Customer Support" is shown only when config states 24x7. Chat is staffed in restaurant hours (FR-SUP-02). | Must |
| FR-HELP-03 **(new)** | FAQs are static content (bundled or remote JSON) supplied by the owner (OI-14). | Should |
| FR-SUP-01..04 | Unchanged. | — |
| FR-SAFE-01 **(new)** | A safety banner ("Your safety is our priority. Please follow traffic rules and deliver safely.") with the support number appears on the Help hub and on workflow screens. | Could |

### 2.13 Notifications, calling, SOS (new)

| ID | Requirement | Priority |
|---|---|---|
| NFR-NOTIF-01 **(rev)** | Allowed push types: ASSIGNMENT, CANCELLED, UNASSIGNED, SUPPORT_REPLY, CANCEL_REQUEST_DECISION. Nothing else. | Must |
| NFR-NOTIF-04 **(new)** | The assignment alert uses an Android high-importance channel with a distinct sound and heads-up display, and an iOS time-sensitive interruption level; in the foreground the app plays a sound and vibrates. | Should |
| FR-NOTIF-01 | Notification centre: reverse-chronological list (last 30 days) of the five push types, unread badge on the bell, tap to open the related screen, mark as read. | Must |
| FR-CALL-01 | Call Customer and Call Restaurant quick actions appear on order screens. Call Customer is enabled only while the rider has accepted the order and it is non-terminal. | Must |
| FR-CALL-02 | The customer's number is fetched only when the rider taps Call (`GET /orders/{id}/contact`), is not stored locally, is not shown in History, and each call attempt is audit-logged. When a masked-calling provider is configured (OI-13) the call goes to a proxy number. | Must |
| FR-CALL-03 | Restaurant phone comes from config. | Must |
| FR-SOS-01 | SOS entry points: Help & Support and the active-order screen. Tapping SOS asks for confirmation, sends the rider's location and active order ids to Admin (`SOS` alert, critical), then offers a call to 112. | Should |
| FR-SOS-02 | SOS is not queued offline; if there is no connectivity the app shows "Call 112 now" and the dialer. SOS is rate limited (3 per 10 minutes). | Should |

### 2.14 Section 5.15 — Admin interface additions

| ID | Requirement | Priority |
|---|---|---|
| FR-ADM-11 | Manual assign and reassign respect the stacking rule and cap. | Must |
| FR-ADM-12 | Alerts centre adds: ORDER_REJECTED, RIDER_CANCEL_REQUEST, SOS, MOCK_LOCATION. | Must |
| FR-ADM-13 | Cancel-request inbox with decision actions (FR-RCANCEL-05). | Must |
| FR-ADM-14 | Mark order FAILED with reason and payout adjustment. | Must |
| FR-ADM-15 | Rider records add: vehicle model, registration number, EV flag, verified flag. | Must |
| FR-ADM-16 | Rejection counts per rider. | Should |

### 2.15 Section 6 — Screens and UI

Design primary colour: **#1E3A8A** on white; app name **"Vaishnavi Cafe Delivery Partner"** (closes the name part of OI-12).

| Design ref | Screen | Notes |
|---|---|---|
| 1.1 | Splash | UI-SPLASH-01 |
| 1.2 | Login | with T&C line |
| 1.3 | OTP | six boxes (D-08) |
| 2.1 / 2.2 / 2.3 | Dashboard (online idle / active / offline) | FR-DASH-01..10 |
| 3.1 / 3.2 | Assigned Orders list / empty | 0 to 2 items, filter icon filters by status, pull to refresh, "New" badge, pickup distance and ETA |
| 3.3 | Order Details (new order) | items, delivery charge, total, payment; Accept / Reject; call icon only after accept |
| 3.4 and 3.6 | Order Accepted | one screen: success, restaurant and distance, **Start Navigation**, View Order Details, Go to Dashboard link (the two design variants are merged) |
| 3.5 | Reject confirmation | plus optional reason chips |
| Part 2 · 1 | Order Details after accept | "Navigate to Restaurant" |
| Part 2 · 2 | Navigate to Restaurant | route map, distance and ETA card, Open in Maps, I Have Reached |
| Part 2 · 3 | Reached Restaurant | Confirm Arrival, Need Help? (lists all held orders) |
| Part 2 · 4 | Pickup Confirmation | Confirm Pickup (per-order checklist when stacked) |
| Part 2 · 5 | Navigate to Customer | route, distance and ETA, "Stop 1 of 2" and swap option when stacked |
| Part 2 · 6 | Enter OTP | 4 boxes, resend with timer, Verify OTP, Cancel Delivery |
| Part 2 · 7 | Delivery Success | earned amount, Back to Dashboard / Next delivery, View Order Details |
| Part 3 · 1 / 2 | History / History detail | FR-HIST |
| Part 3 · 3 | Profile | FR-PROF-01/03 |
| Part 3 · 4 | Help & Support | FR-HELP |
| Part 3 · 5 | Logout dialog | FR-AUTH-09 |

**Screens not in the designs and still to be drawn:** Reject reason chips; Cancel Delivery form and pending banner; cancel-decision notice; stacked-order views (pickup checklist, two-stop route, sequence swap); Notification centre; hamburger drawer; Earnings Summary; Personal Information; App Settings; FAQ list; SOS confirmation; T&C and Privacy viewers; location disclosure (N1); COD cash prompt (N3); OTP-locked (N4); account inactive (N5); support-hours notice (N6); battery guide (N7); order cancelled/reassigned/failed notice (N2); force-update; empty and error states for every list.

**UI rules added:** status chips never rely on colour alone (text label too); one status-colour token table is used everywhere (see Section 4); text on #1E3A8A and on status chips meets 4.5:1.

### 2.16 Section 7 — Data model changes

| Table | Change |
|---|---|
| ORDER | Add statuses FAILED (and NEW already in spec); `rider_slot` (1 or 2), `delivery_seq` (1 or 2, nullable), `cancel_request_pending`, `subtotal`, `delivery_charge`, `reached_restaurant_at`, `picked_up_at`, `reached_customer_at`, `failed_reason`, `failed_at`, `failed_by`. Replace the "one active order per rider" index with a unique index on (`rider_id`, `rider_slot`) for non-terminal statuses, with a check that `rider_slot` is 1 or 2. |
| ORDER_ITEM (new) | `item_id`, `order_id`, `name`, `quantity`, `unit_price` |
| ORDER_REJECTION (new) | `id`, `order_id`, `rider_id`, `reason_code`, `created_at` |
| RIDER_CANCEL_REQUEST (new) | `id`, `order_id`, `rider_id`, `reason_code`, `note`, `status` (PENDING, APPROVED, REJECTED, WITHDRAWN), `created_at`, `decided_by`, `decided_at`, `decision_outcome` (REASSIGN, CANCEL, FAILED), `admin_note` |
| RIDER | Add `vehicle_model`, `vehicle_reg_number`, `is_ev`, `is_verified`, `terms_version_accepted`, `terms_accepted_at` |
| RIDER_NOTIFICATION (new) | `id`, `rider_id`, `type`, `title`, `body`, `payload`, `created_at`, `read_at` |
| SOS_EVENT (new) | `id`, `rider_id`, `order_ids`, `lat`, `lng`, `created_at`, `status`, `handled_by`, `handled_at` |
| CALL_LOG (new) | `id`, `rider_id`, `order_id`, `target` (CUSTOMER, RESTAURANT), `created_at` |
| LOCATION_PING | Add `is_mock` |
| ORDER_ASSIGNMENT | `reason` also takes REJECTED, CANCEL_APPROVED |
| ADMIN_ALERT types | Add ORDER_REJECTED, RIDER_CANCEL_REQUEST, SOS, MOCK_LOCATION |
| ADMIN_AUDIT_LOG actions | Add REJECT_DECISION, CANCEL_REQUEST_DECISION, MARK_FAILED, MANUAL_STACK |

### 2.17 Section 8 — API additions

| Endpoint | Purpose |
|---|---|
| `POST /orders/{id}/reject` | `reason_code?`, `client_event_id` |
| `POST /orders/{id}/cancel-request` | `reason_code`, `note?`, `client_event_id` |
| `POST /orders/{id}/cancel-request/withdraw` | withdraw pending request |
| `PUT /orders/sequence` | `{order_ids:[a,b]}` swap delivery sequence |
| `GET /orders/{id}/contact` | customer phone for a call, audit-logged, gated by FR-CALL-01 |
| `GET /notifications`, `POST /notifications/{id}/read`, `POST /notifications/read-all` | notification centre |
| `GET /earnings/summary?range=` | Earnings Summary |
| `GET /support/contacts` | support phone, WhatsApp, email, hours |
| `POST /sos` | `{lat, lng}` |
| Admin | `POST /admin/cancel-requests/{id}/decide` (`REJECT`, `APPROVE_REASSIGN`, `APPROVE_CANCEL`, `APPROVE_FAILED`, optional `new_rider_id`, `payout_adjustment`, `note`); `POST /admin/orders/{id}/mark-failed`; `GET /admin/cancel-requests`; `GET /admin/sos` and `POST /admin/sos/{id}/handle` |
| Integration | `POST /integration/orders` also takes `items[]`, `subtotal`, `delivery_charge` |

**New error codes:** `ORDER_NOT_REJECTABLE` (409), `STACK_NOT_ALLOWED` (409), `NOT_CURRENT_STOP` (409), `CANCEL_REQUEST_PENDING` (409), `CANCEL_NOT_ALLOWED_FOR_STATUS` (409), `CONTACT_NOT_AVAILABLE` (409), `TERMS_REQUIRED` (409, from `/auth/verify` when the current T&C version has not been accepted).

**Config additions:** `max_orders_per_rider=2`, `auto_stacking_enabled=true`, `cancel_request_alert_min=5`, `sos_number=112`, `support_phone`, `support_whatsapp`, `support_email`, `restaurant_name`, `restaurant_phone`, `terms_version`, `notification_retention_days=30`, `history_max_range_days=92`.

### 2.18 Sections 9 and 12 — NFR and legal additions

| ID | Requirement | Priority |
|---|---|---|
| NFR-SEC-10 | Mock-location handling per FR-TRACK-07. | Should |
| NFR-SEC-11 | The app and API meet OWASP MASVS Level 1 (checklist completed and filed before release). | Should |
| NFR-SEC-12 | The app warns (does not block) when the device is rooted or jailbroken. | Should |
| NFR-ACC-02 | WCAG 2.1 AA colour contrast and non-colour status cues. | Must |
| LEG-06 | T&C consent is recorded with version and time (FR-AUTH-13). | Must |
| LEG-07 | Customer phone numbers are exposed only per FR-CALL-02 and never cached or logged. | Must |
| LEG-08 | The app shows a support/grievance contact; the owner confirms with counsel which details are legally required. | Should |

### 2.19 Section 13 — New risks

| ID | Risk | Mitigation |
|---|---|---|
| R-11 | Stacking increases delivery delay and customer complaints | `auto_stacking_enabled` switch, stack only before pickup, monitor delay metrics in pilot |
| R-12 | Reject misuse leaves orders in the queue | Admin sees rejection counts (FR-REJECT-07); review policy after pilot |
| R-13 | Direct calls expose customer numbers | Reveal only on tap, audit log, masked calling when provider chosen (OI-13) |
| R-14 | Admin is the bottleneck for rejects, cancel requests and queue | Alert escalation, staffing in open hours (A-06) |
| R-15 | Design inconsistencies cause rework | Section 4 list sent to the designer before build |

### 2.20 Section 15 — Open items

| ID | Item | State |
|---|---|---|
| OI-03 | After-pickup exceptions | **Closed**: FAILED plus rider cancel request (D-03, D-09) |
| OI-12 | Branding and hours | **Partly closed**: name and colour set; support hours, restaurant coordinates and phone still open |
| OI-13 | Masked-calling provider (proxy numbers) and cost | New |
| OI-14 | FAQ content | New |
| OI-15 | Final status-colour token table and design fixes (Section 4) | New |
| OI-16 | Support phone, WhatsApp, email and support hours | New |
| OI-17 | Terms & Conditions and Privacy Policy text | New |
| OI-18 | Rejection policy (limits or consequences, if any) | New |
| OI-19 | Maximum distance between a stacking rider and the restaurant | New (default: none) |

---

## 3. Design coverage check

Every screen in the three sheets is mapped above. Elements in the designs that this change set does **not** carry into Release 1.0: Bank Details, Documents, a language or other App Settings beyond FR-SET-01, "Paid to you" wording, customer phone in History, the 24x7 claim unless configured, the 4-digit login OTP, and the design note "one active delivery per partner at a time" (replace with "up to two orders at a time; one current stop").

## 4. Defects to send back to the designer

1. Rider name differs (Rahul on Home, Rohit Kumar on Profile).
2. Order #1035 total shown as ₹128, ₹200 and ₹270 on different screens.
3. History shows "Total Earnings ₹200" equal to the item total, while the success screen shows ₹40 earned. Use the earnings breakdown.
4. Status colours are inconsistent: "On the way" is orange in Part 1 and blue in Part 3; "Picked Up" is yellow in one legend and orange in another icon set. Provide one token table covering NEW, ASSIGNED, ACCEPTED, REACHED_RESTAURANT, PICKED_UP, REACHED_CUSTOMER, DELIVERED, CANCELLED, FAILED, with text labels.
5. The legend entry "In Progress — order is being prepared" is not a rider status; remove or rename.
6. Two variants of the "Order Accepted" screen (3.4 and 3.6); keep one.
7. Login OTP screen must show six boxes.
8. "Paid to you" and "24x7" wording (see D-13, D-20).
9. Add the missing screens listed in 2.15.
10. Splash dots: confirm they are a loader.
11. Customer phone and call icon appear before acceptance and in History; remove both.

## 5. Test changes

**Modified:** TC-06 (nearest **free** rider first); TC-07 (queue when nobody is free and no stack-eligible rider); TC-08 (concurrency: cap of 2 orders, never 3); TC-09 (acknowledgment alert per order); TC-12/13/14 (per order, with two orders); TC-16/17/18 (cancel and reassign with stacked orders); TC-27 (five push types); TC-23 (new History filters).

**New:**

| ID | Scope | Pass criteria |
|---|---|---|
| TC-31 | Reject | Order returns to queue, admin alert, no auto re-dispatch, rejecting rider excluded; non-ASSIGNED order returns `ORDER_NOT_REJECTABLE` |
| TC-32 | Dispatch priority | Free rider chosen over nearer busy rider; stack only when no free rider; queue when no stack-eligible rider; `auto_stacking_enabled=false` disables stacking |
| TC-33 | Stack rule | Second order refused when the first is PICKED_UP (`STACK_NOT_ALLOWED`); never more than 2 orders |
| TC-34 | Batch flow | Two orders: reach restaurant together, per-order pickup, sequential delivery, next-stop CTA, both earn correctly |
| TC-35 | Sequence | Suggested nearest-drop-first, rider can swap until first arrival, `NOT_CURRENT_STOP` enforced |
| TC-36 | Rider cancel before pickup | Pending request, order unchanged, admin Reassign or Cancel works, rider notified |
| TC-37 | Rider cancel after pickup | Admin FAILED outcome, rider freed, history shows Failed; reject path keeps order |
| TC-38 | Cancel request lifecycle | Duplicate refused, withdraw works, escalation alert after 5 min, no auto-approve |
| TC-39 | SOS | Alert with location reaches Admin; offline shows Call 112; rate limit |
| TC-40 | Notification centre | Five types stored, unread badge, read state |
| TC-41 | Calling | Contact refused before accept and after terminal; call logged; number absent from local DB and History |
| TC-42 | Terms consent | Version and time stored; new version forces re-accept |
| TC-43 | Mock location | Flagged ping stored, alert deduplicated, ping not blocked |
| TC-44 | Earnings | Breakdown correct (base, distance, adjustment); summary equals sum of items |
| TC-45 | Dashboard | Pill, offline confirm, counters, Today's Summary match data |

*End of change set.*
