import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/network/delivery_api_client.dart';
import 'package:rider_app/core/network/delivery_worker_client.dart';
import 'package:rider_app/core/services/location_tracker.dart';
import 'package:rider_app/core/services/location_tracker_service.dart';
import 'package:rider_app/core/services/push_token_service.dart';
import 'package:rider_app/core/storage/secure_token_storage.dart';
import 'package:rider_app/core/utils/clock.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/repositories/delivery_repository.dart';

class _NoopTokenProvider implements PushTokenProvider {
  @override
  Future<String?> getPushToken() async => null;
}

class _FixedLocationProvider implements LocationProvider {
  @override
  Future<GeoCoordinates?> getCurrentLocation() async =>
      const GeoCoordinates(latitude: 26.9124, longitude: 75.7873);
}

class _FakeClock implements AppClock {
  _FakeClock(this._now);
  DateTime _now;

  @override
  DateTime nowUtc() => _now;

  void advance(Duration d) {
    _now = _now.add(d);
  }
}

void main() {
  group('LocationTrackerService & DeliveryWorkerClient (/location)', () {
    test('skips accuracy > 100m, enforces 2s min gap, sends on >=50m or 12s',
        () async {
      final sentBodies = <Map<String, dynamic>>[];
      var fakeNow = DateTime.utc(2026, 12, 31, 10, 0, 0);

      final storage = InMemoryTokenStorage();
      await storage.writeAccessToken('jwt_rider_1');

      final workerClient = DeliveryWorkerClient(
        workerBaseUrl: 'https://worker.example.com',
        tokenStorage: storage,
        httpClient: MockClient((req) async {
          expect(req.url.toString(), 'https://worker.example.com/location');
          expect(req.headers['Authorization'], 'Bearer jwt_rider_1');
          sentBodies.add(jsonDecode(req.body) as Map<String, dynamic>);
          return http.Response(jsonEncode({'accepted': true}), 202);
        }),
      );

      final tracker = LocationTrackerService(
        workerClient: workerClient,
        positionFetcher: () async => null,
        positionStreamFactory: () => const Stream.empty(),
        now: () => fakeNow,
      );
      addTearDown(tracker.dispose);

      tracker.start('del_gps_1');

      // Poor accuracy (> 100m) must be skipped client-side.
      final poorFix = await tracker.handleSampleForTest(
        const LocationSample(
          latitude: 26.9124,
          longitude: 75.7873,
          accuracy: 150.0,
          timestampMs: 1798715000000,
        ),
      );
      expect(poorFix, isFalse);
      expect(sentBodies, isEmpty);

      // Good fix goes through.
      final firstFix = await tracker.handleSampleForTest(
        const LocationSample(
          latitude: 26.9124,
          longitude: 75.7873,
          heading: 180.5,
          speed: 6.2,
          accuracy: 12.0,
          timestampMs: 1798715001000,
        ),
      );
      expect(firstFix, isTrue);
      expect(sentBodies.length, 1);
      expect(sentBodies.first['deliveryId'], 'del_gps_1');
      expect(sentBodies.first['lat'], 26.9124);
      expect(sentBodies.first['lng'], 75.7873);

      // Within 2s minSendGap must be blocked even if moved far.
      fakeNow = fakeNow.add(const Duration(seconds: 1));
      final tooSoon = await tracker.handleSampleForTest(
        const LocationSample(
          latitude: 26.9224,
          longitude: 75.7873,
          accuracy: 10.0,
          timestampMs: 1798715002000,
        ),
      );
      expect(tooSoon, isFalse);
      expect(sentBodies.length, 1);

      // Small movement (< 50m) after 3s (< 12s) must be skipped.
      fakeNow = fakeNow.add(const Duration(seconds: 3));
      final smallMove = await tracker.handleSampleForTest(
        const LocationSample(
          latitude: 26.9125,
          longitude: 75.7873,
          accuracy: 10.0,
          timestampMs: 1798715005000,
        ),
      );
      expect(smallMove, isFalse);
      expect(sentBodies.length, 1);

      // Movement >= 50m after >= 2s sends immediately.
      final largeMove = await tracker.handleSampleForTest(
        const LocationSample(
          latitude: 26.9134, // ~111m north
          longitude: 75.7873,
          accuracy: 10.0,
          timestampMs: 1798715006000,
        ),
      );
      expect(largeMove, isTrue);
      expect(sentBodies.length, 2);

      // Same spot after 12s sends via periodic cadence.
      fakeNow = fakeNow.add(const Duration(seconds: 12));
      final periodic = await tracker.handleSampleForTest(
        const LocationSample(
          latitude: 26.9134,
          longitude: 75.7873,
          accuracy: 10.0,
          timestampMs: 1798715018000,
        ),
        forceTimeCheck: true,
      );
      expect(periodic, isTrue);
      expect(sentBodies.length, 3);
    });

    test('handles 429 RATE_LIMITED and unreachable worker silently', () async {
      final storage = InMemoryTokenStorage();
      await storage.writeAccessToken('jwt_rider_1');

      final rateLimitedClient = DeliveryWorkerClient(
        workerBaseUrl: 'https://worker.example.com',
        tokenStorage: storage,
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({'code': 'RATE_LIMITED'}),
            429,
          ),
        ),
      );
      final status429 = await rateLimitedClient.sendLocationPing(
        const WorkerLocationPing(
          deliveryId: 'del_1',
          lat: 26.9124,
          lng: 75.7873,
          accuracy: 10.0,
          ts: 1798715000000,
        ),
      );
      expect(status429, WorkerLocationStatus.rateLimited);

      final failingClient = DeliveryWorkerClient(
        workerBaseUrl: 'https://worker.example.com',
        tokenStorage: storage,
        httpClient: MockClient((_) async {
          throw Exception('Connection refused');
        }),
      );
      final statusErr = await failingClient.sendLocationPing(
        const WorkerLocationPing(
          deliveryId: 'del_1',
          lat: 26.9124,
          lng: 75.7873,
          accuracy: 10.0,
          ts: 1798715000000,
        ),
      );
      expect(statusErr, WorkerLocationStatus.unreachable);
    });

    test('configures Android foreground service and iOS background settings',
        () {
      final androidSettings =
          LocationTrackerService.buildLocationSettingsForPlatform(
        TargetPlatform.android,
      );
      expect(androidSettings, isA<AndroidSettings>());
      final a = androidSettings as AndroidSettings;
      expect(a.foregroundNotificationConfig, isNotNull);
      expect(
        a.foregroundNotificationConfig!.notificationTitle,
        'Delivery in progress',
      );
      expect(
        a.foregroundNotificationConfig!.notificationText,
        'Sharing live location with the restaurant',
      );
      expect(a.foregroundNotificationConfig!.enableWakeLock, isTrue);
      expect(a.foregroundNotificationConfig!.setOngoing, isTrue);

      final iosSettings =
          LocationTrackerService.buildLocationSettingsForPlatform(
        TargetPlatform.iOS,
      );
      expect(iosSettings, isA<AppleSettings>());
      final i = iosSettings as AppleSettings;
      expect(i.allowBackgroundLocationUpdates, isTrue);
      expect(i.pauseLocationUpdatesAutomatically, isFalse);
      expect(i.showBackgroundLocationIndicator, isTrue);
    });
  });

  group('RiderStateNotifier live GPS lifecycle & Step A/B OTP verification',
      () {
    Future<RiderStateNotifier> buildNotifier({
      required http.Client posClient,
      required http.Client workerClient,
      required LocationTrackerService tracker,
      required DeliveryWorkerClient worker,
    }) async {
      final storage = InMemoryTokenStorage();
      await storage.writeAccessToken('jwt_rider_1');
      const config = AppConfig(
        apiBaseUrl: 'https://restro-pos-gamma.vercel.app',
        workerBaseUrl: 'https://worker.example.com',
        useLiveApiOverride: true,
      );
      final apiClient = DeliveryApiClient(
        baseUrl: config.apiBaseUrl,
        tokenStorage: storage,
        httpClient: posClient,
      );
      final repo = DeliveryRepository(
        apiClient: apiClient,
        tokenStorage: storage,
        config: config,
        pushRegistrationService: PushRegistrationService(
          tokenStorage: storage,
          pushTokenProvider: _NoopTokenProvider(),
          config: config,
        ),
      );
      final notifier = RiderStateNotifier(
        config: config,
        clock: _FakeClock(DateTime.utc(2026, 12, 31, 10, 0, 0)),
        repository: repo,
        locationProvider: _FixedLocationProvider(),
        workerClient: worker,
        locationTracker: tracker,
      );
      // Mark authenticated via restoreSession (profile returns active rider).
      await notifier.restoreSession();
      return notifier;
    }

    test('worker 400 INVALID_OTP and 429 OTP_LOCKED stop before POS /deliver',
        () async {
      var posDeliverCalls = 0;
      var workerOtpMode = 'INVALID';
      var serverOrders = [
        {
          'id': 'del_otp_w1',
          'orderId': 'ord_1',
          'restaurantId': 'rest_1',
          'status': 'OUT_FOR_DELIVERY',
          'deliveryOtpHash': r'$2a$10$hash',
          'order': {'orderNumber': '2001', 'customerName': 'Riya'},
        }
      ];

      final storage = InMemoryTokenStorage();
      await storage.writeAccessToken('jwt_rider_1');

      final posClient = MockClient((req) async {
        if (req.url.path == '/api/delivery/profile') {
          return http.Response(
            jsonEncode({
              'id': 'r1',
              'name': 'Kartik',
              'phone': '+919999999999',
              'status': 'AVAILABLE',
              'isActive': true,
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders') {
          return http.Response(jsonEncode({'deliveries': serverOrders}), 200);
        }
        if (req.url.path == '/api/delivery/orders/del_otp_w1/deliver') {
          posDeliverCalls++;
          return http.Response(
            jsonEncode({
              'id': 'del_otp_w1',
              'status': 'DELIVERED',
              'deliveredAt': '2026-12-31T10:05:00.000Z',
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final workerHttp = MockClient((req) async {
        if (req.url.path == '/location') {
          return http.Response(jsonEncode({'accepted': true}), 202);
        }
        if (req.url.path == '/otp/verify') {
          if (workerOtpMode == 'INVALID') {
            return http.Response(
              jsonEncode({
                'code': 'INVALID_OTP',
                'attemptsRemaining': 3,
                'error': 'Invalid OTP.',
              }),
              400,
            );
          }
          if (workerOtpMode == 'LOCKED') {
            return http.Response(
              jsonEncode({
                'code': 'OTP_LOCKED',
                'retryAfterSeconds': 300,
                'error': 'Locked.',
              }),
              429,
            );
          }
          return http.Response(
            jsonEncode({'code': 'CACHE_MISS'}),
            503,
          );
        }
        return http.Response('{}', 200);
      });

      final worker = DeliveryWorkerClient(
        workerBaseUrl: 'https://worker.example.com',
        tokenStorage: storage,
        httpClient: workerHttp,
      );
      final tracker = LocationTrackerService(
        workerClient: worker,
        positionFetcher: () async => null,
        positionStreamFactory: () => const Stream.empty(),
      );
      final notifier = await buildNotifier(
        posClient: posClient,
        workerClient: workerHttp,
        tracker: tracker,
        worker: worker,
      );
      addTearDown(notifier.dispose);

      // Active delivery started GPS tracking automatically.
      expect(tracker.isTracking, isTrue);
      expect(tracker.activeDeliveryId, 'del_otp_w1');

      // 1. Worker 400 INVALID_OTP shows attempts left and blocks POS /deliver.
      final invalidRes = await notifier.verifyDeliveryOtpAsync(
        'del_otp_w1',
        '1111',
      );
      expect(invalidRes.success, isFalse);
      expect(invalidRes.errorCode, 'INVALID_OTP');
      expect(invalidRes.attemptsLeft, 3);
      expect(invalidRes.errorMessage, 'Invalid OTP. Attempts left: 3');
      expect(posDeliverCalls, 0);

      // 2. Worker 429 OTP_LOCKED shows lock message and blocks POS /deliver.
      workerOtpMode = 'LOCKED';
      final lockedRes = await notifier.verifyDeliveryOtpAsync(
        'del_otp_w1',
        '2222',
      );
      expect(lockedRes.success, isFalse);
      expect(lockedRes.errorCode, 'OTP_LOCKED');
      expect(lockedRes.locked, isTrue);
      expect(
        lockedRes.errorMessage,
        'Too many attempts. Try again in 5 min or contact the restaurant.',
      );
      expect(posDeliverCalls, 0);

      // 3. Worker 503/CACHE_MISS falls back cleanly to POS /deliver and stops GPS.
      workerOtpMode = 'FALLBACK';
      serverOrders = [];
      final fallbackRes = await notifier.verifyDeliveryOtpAsync(
        'del_otp_w1',
        '4821',
      );
      expect(fallbackRes.success, isTrue);
      expect(posDeliverCalls, 1);
      expect(tracker.isTracking, isFalse);
    });

    test('stops GPS tracker on logout', () async {
      final storage = InMemoryTokenStorage();
      await storage.writeAccessToken('jwt_rider_1');

      final posClient = MockClient((req) async {
        if (req.url.path == '/api/delivery/profile') {
          return http.Response(
            jsonEncode({
              'id': 'r1',
              'name': 'Kartik',
              'phone': '+919999999999',
              'status': 'AVAILABLE',
              'isActive': true,
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders') {
          return http.Response(
            jsonEncode({
              'deliveries': [
                {
                  'id': 'del_active_1',
                  'orderId': 'ord_9',
                  'restaurantId': 'rest_1',
                  'status': 'ACCEPTED',
                  'order': {'orderNumber': '2009', 'customerName': 'Dev'},
                }
              ],
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final workerHttp = MockClient(
        (_) async => http.Response(jsonEncode({'accepted': true}), 202),
      );
      final worker = DeliveryWorkerClient(
        workerBaseUrl: 'https://worker.example.com',
        tokenStorage: storage,
        httpClient: workerHttp,
      );
      final tracker = LocationTrackerService(
        workerClient: worker,
        positionFetcher: () async => null,
        positionStreamFactory: () => const Stream.empty(),
      );
      final notifier = await buildNotifier(
        posClient: posClient,
        workerClient: workerHttp,
        tracker: tracker,
        worker: worker,
      );

      expect(tracker.isTracking, isTrue);
      expect(tracker.activeDeliveryId, 'del_active_1');

      // Direct dispose/logout stops tracker.
      notifier.dispose();
      expect(tracker.isTracking, isFalse);
    });
  });
}
