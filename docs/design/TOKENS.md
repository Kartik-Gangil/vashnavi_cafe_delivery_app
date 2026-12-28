# TOKENS.md — Design Tokens (Vaishnavi Cafe Delivery Partner)

Canonical theme and status-colour token specification derived from `docs/design/delivery partner UI (1-3).png`, `docs/srs-v1.2.md` (UI-GEN-02..08, Appendix A), and `docs/spec.md` (Appendix I.6).

All UI widgets in `rider_app` MUST reference `AppColors`, `AppStatusTokens`, `AppSpacing`, `AppRadii`, and `AppTypography` in `rider_app/lib/core/theme/` rather than inline hex values or font sizes.

---

## 1. Brand & Core Palette

| Token | Hex | Usage | Contrast vs White / On-Color |
|---|---|---|---|
| `primary` | `#1E3A8A` | Brand primary, headers, primary CTAs, active nav, icons | 10.4:1 on `#FFFFFF` |
| `primaryDark` | `#172554` | Pressed / deep accent | 14.7:1 on `#FFFFFF` |
| `primarySoft` | `#EFF6FF` | Highlighted info cards, selected chips, badges | 1.07:1 (pair with `primary`) |
| `onPrimary` | `#FFFFFF` | Text & icons on `primary` | 10.4:1 |
| `surface` | `#FFFFFF` | Cards, sheets, bottom nav, inputs | — |
| `background` | `#F8FAFC` | Screen scaffold background | — |
| `surfaceMuted` | `#F1F5F9` | Secondary pills, subtle dividers, placeholder wells | — |
| `border` | `#E2E8F0` | Card borders, input outlines, dividers | — |
| `textPrimary` | `#0F172A` | Headings, order IDs, amounts | 17.4:1 on `#FFFFFF` |
| `textSecondary` | `#475569` | Subtitles, addresses, metadata | 7.6:1 on `#FFFFFF` |
| `textMuted` | `#475569` | Captions (kept >= 4.5:1 WCAG AA; `#64748B` only for decorative icons) | 7.6:1 on `#FFFFFF` |
| `success` | `#16A34A` | Success icons, Online dot | — |
| `successBg` | `#DCFCE7` | Success banner, Online pill bg, Delivered chip bg | pair with `#166534` (6.8:1) |
| `successText` | `#166534` | Text on `successBg` | 6.8:1 |
| `warning` | `#D97706` | Warnings, pending sync, COD highlight | — |
| `warningBg` | `#FEF3C7` | Pending/COD chip bg | pair with `#92400E` (6.9:1) |
| `warningText` | `#92400E` | Text on `warningBg` | 6.9:1 |
| `danger` | `#DC2626` | Logout CTA, Reject/Cancel errors, SOS | 4.8:1 on `#FFFFFF` |
| `dangerBg` | `#FEE2E2` | Error / Cancelled chip bg | pair with `#991B1B` (6.9:1) |
| `dangerText` | `#991B1B` | Text on `dangerBg` | 6.9:1 |

---

## 2. Order Status Token Table (`UI-GEN-06`, `UI-GEN-07`)

Every status chip ALWAYS displays both its token colour AND its text label.

| Backend Status | Label | Background | Foreground | Border |
|---|---|---|---|---|
| `NEW` | `New` | `#EFF6FF` | `#1E40AF` | `#BFDBFE` |
| `PENDING_ASSIGNMENT` | `Queued` | `#FEF3C7` | `#92400E` | `#FDE68A` |
| `ASSIGNED` | `New` | `#EFF6FF` | `#1D4ED8` | `#BFDBFE` |
| `ACCEPTED` | `On the Way` | `#FEF3C7` | `#B45309` | `#FDE68A` |
| `REACHED_RESTAURANT` | `At Restaurant` | `#FFEDD5` | `#9A3412` | `#FED7AA` |
| `PICKED_UP` | `Out for Delivery` | `#DBEAFE` | `#1E40AF` | `#93C5FD` |
| `REACHED_CUSTOMER` | `At Customer` | `#E0E7FF` | `#3730A3` | `#C7D2FE` |
| `DELIVERED` | `Delivered` | `#DCFCE7` | `#166534` | `#86EFAC` |
| `CANCELLED` | `Cancelled` | `#FEE2E2` | `#991B1B` | `#FECACA` |
| `FAILED` | `Failed` | `#F1F5F9` | `#334155` | `#CBD5E1` |

---

## 3. Work Status & Payment Tokens

| Token | Label | Background | Foreground | Dot / Accent |
|---|---|---|---|---|
| `work_online` | `Online` | `#DCFCE7` | `#166534` | `#16A34A` |
| `work_offline` | `Offline` | `#F1F5F9` | `#334155` | `#64748B` |
| `pay_prepaid` | `Prepaid` | `#DCFCE7` | `#166534` | `#16A34A` |
| `pay_cod` | `COD` | `#FEF3C7` | `#92400E` | `#D97706` |

---

## 4. Typography, Spacing, Radii & Accessibility (`UI-GEN-02`, `UI-GEN-03`)

- **Font family:** Platform default Roboto (Android) / SF Pro (iOS) with tabular numerals where appropriate.
- **Scale:** `h1` 24/bold, `h2` 20/bold, `h3` 17/semi-bold, `title` 16/semi-bold, `body` 14/regular, `bodyMedium` 14/medium, `caption` 12/medium, `button` 15/semi-bold.
- **Text scaling:** Tested up to `1.30x` without clipping or overflow (`Flexible` / `Expanded` / `Wrap` / scrollable layouts).
- **Spacing:** `xxs=4`, `xs=8`, `sm=12`, `md=16`, `lg=20`, `xl=24`, `xxl=32`.
- **Radii:** `sm=8`, `md=12`, `lg=16`, `xl=24`, `pill=999`.
- **Minimum touch target:** `48.0 dp` height/width on all buttons, chips, icon actions, and list tiles.
- **Primary actions:** Bottom-anchored (`SafeArea` + sticky footer bar) on workflow and auth screens.
