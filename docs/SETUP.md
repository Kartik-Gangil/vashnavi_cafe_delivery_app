# SETUP.md — Local Run, Quality Checks & Pending Human Setup

## 1. Commands (`delivery_app/rider_app`)

```powershell
cd f:\projects\vashnavi_cafe_application\delivery_app\rider_app
flutter pub get --offline
flutter gen-l10n
flutter analyze
flutter test
flutter run
```

## 2. Dev Test Flows (Mock Mode)

> **Note:** `appConfigProvider` in `rider_app/lib/core/config/app_config.dart` currently defaults to live API mode (`useLiveApiOverride: true`). Override `useLiveApiOverride: false` to run the mock flows below. `batteryGuideDismissed` is currently in-memory only.

- **Login (`UI-LOGIN-01`):**
  - `9876543210` (or any 10-digit number except the test error numbers below) → proceeds to 6-digit OTP screen.
  - `9999900000` → triggers unregistered number inline error (`FR-AUTH-02`).
  - `9999900009` → triggers inactive/suspended account flow (`FR-AUTH-08`, `N5`).
- **Login OTP (`UI-OTP-01`):**
  - Enter `123456` → logs in (or any 6 digits other than `000000`; `000000` triggers inline invalid OTP error `FR-AUTH-05`).
- **Delivery OTP (`UI-OTP-02`):**
  - Mock orders `#1035` / `#1036` accept `8421` as valid delivery OTP; entering wrong digits decrements attempts left and locks on the 5th failure (`N4`).

## 3. Manual Human Steps Still Required Before Production (`spec.md` Appendix H)

1. Provide exported SVG/PNG assets for `rider_app/assets/` (see missing asset list in `docs/PROGRESS.md`).
2. Create Firebase projects (`dev`, `staging`, `prod`), enable Phone Auth & App Check, add `google-services.json` and `GoogleService-Info.plist`.
3. Create Google Cloud project with Maps SDK (Android/iOS) + Routes API and supply platform-restricted API keys.
4. Confirm restaurant coordinates, support phone/WhatsApp/email, support hours, T&C / Privacy Policy legal text, and FAQ content.
5. Connect `rider_app` repositories to the live NestJS backend (`backend/`) once built.
