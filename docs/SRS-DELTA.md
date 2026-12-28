# SRS-DELTA.md — Implementation Additions Beyond SRS v1.2

This document records implementation additions in `rider_app` beyond `docs/srs-v1.2.md` (per `AGENTS.md` §5 and §8.4).

1. **Dev / UI-Preview Simulation Controls (`rider_app`):**
   - Added an offline/connectivity toggle and dev auth bypass (`9876543210` / any 6-digit OTP `123456`, plus unregistered `9999900000` and suspended `9999900009` test numbers) in `DevFakeAuthGateway` and `AppStateNotifier` so all screens and error/edge states (N1–N20, stacking, COD, OTP lock, cancel request, offline banner) can be exercised locally without a running backend.
2. **Route & Map Fallback Canvas (`MapPreviewCard`):**
   - Added a custom route map preview widget matching `docs/design/delivery partner UI (2).png` (screens 2 & 5) with rider, restaurant, and customer markers and polyline, used when `GoogleMaps` SDK keys are not configured (`API-MAPS-03`).
3. **Custom Vector Placeholder Illustrations (`brand_illustrations.dart`):**
   - Added `CustomPainter` vector placeholders for the Splash/Offline scooter, Profile avatar, EV scooter badge, Reached Restaurant storefront, Pickup Confirmation bag, and Delivery OTP shield until final designer SVG/PNG assets are supplied (`AGENTS.md` §6).
