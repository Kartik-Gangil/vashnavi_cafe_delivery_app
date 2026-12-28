import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/network/delivery_api_client.dart';
import 'package:rider_app/core/network/delivery_api_exception.dart';
import 'package:rider_app/core/storage/secure_token_storage.dart';
import 'package:rider_app/data/models/delivery_api_models.dart';

void main() {
  const baseUrl = 'https://restro-pos-gamma.vercel.app';

  group('DeliveryApiClient (delivery-app-api.json v1.0.0)', () {
    test('AppConfig uses https://restro-pos-gamma.vercel.app/ as default baseUrl and normalizes trailing slash', () async {
      const config = AppConfig();
      expect(config.apiBaseUrl, 'https://restro-pos-gamma.vercel.app/');
      expect(config.isLiveApiEnabled, isTrue);

      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_abc');
      final mockHttp = MockClient((req) async {
        expect(
          req.url.toString(),
          'https://restro-pos-gamma.vercel.app/api/delivery/auth/logout',
        );
        return http.Response(jsonEncode({'ok': true}), 200);
      });
      final client = DeliveryApiClient(
        baseUrl: config.apiBaseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );
      expect(await client.logout(), isTrue);
    });
    test('POST /api/delivery/auth/verify-otp exchanges idToken without Bearer header', () async {
      final tokenStorage = InMemoryTokenStorage();
      final mockHttp = MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.url.toString(), '$baseUrl/api/delivery/auth/verify-otp');
        expect(req.headers.containsKey('Authorization'), isFalse);
        expect(jsonDecode(req.body), {'idToken': 'firebase_id_token_12345'});

        return http.Response(
          jsonEncode({
            'accessToken': 'jwt_rider_token',
            'expiresIn': 2592000,
            'rider': {
              'id': 'clx_rider_1',
              'restaurantId': 'clx_rest_1',
              'phone': '+919811122233',
              'name': 'Amit Kumar',
              'status': 'OFFLINE',
              'isVerified': true,
            },
          }),
          200,
        );
      });

      final client = DeliveryApiClient(
        baseUrl: '$baseUrl/',
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );

      final res = await client.verifyOtp(idToken: 'firebase_id_token_12345');
      expect(res.accessToken, 'jwt_rider_token');
      expect(res.expiresIn, 2592000);
      expect(res.rider.id, 'clx_rider_1');
      expect(res.rider.restaurantId, 'clx_rest_1');
      expect(res.rider.phone, '+919811122233');
      expect(res.rider.name, 'Amit Kumar');
      expect(res.rider.status, DeliveryPartnerStatus.offline);
      expect(res.rider.isVerified, isTrue);
    });

    test('Protected endpoints reject immediately with 401 when token is absent', () async {
      final tokenStorage = InMemoryTokenStorage();
      final mockHttp = MockClient((req) async {
        fail('HTTP request should not be sent when accessToken is missing');
      });
      final client = DeliveryApiClient(
        baseUrl: baseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );

      expect(
        () => client.getProfile(),
        throwsA(
          isA<DeliveryApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
        ),
      );
    });

    test('POST /api/delivery/auth/logout sends Bearer token and parses ok', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_123');
      final mockHttp = MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.url.toString(), '$baseUrl/api/delivery/auth/logout');
        expect(req.headers['Authorization'], 'Bearer tok_123');
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final client = DeliveryApiClient(
        baseUrl: baseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );
      expect(await client.logout(), isTrue);
    });

    test('GET /api/delivery/profile parses full rider profile', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_123');
      final mockHttp = MockClient((req) async {
        expect(req.method, 'GET');
        expect(req.url.toString(), '$baseUrl/api/delivery/profile');
        expect(req.headers['Authorization'], 'Bearer tok_123');
        return http.Response(
          jsonEncode({
            'id': 'clx_rider_1',
            'restaurantId': 'clx_rest_1',
            'phone': '+919811122233',
            'name': 'Amit Kumar',
            'photoUrl': null,
            'vehicleType': 'BIKE',
            'vehicleNumber': 'RJ20AB1234',
            'status': 'AVAILABLE',
            'isVerified': true,
            'isActive': true,
            'lastLatitude': 25.19,
            'lastLongitude': 75.84,
            'lastLocationAt': '2026-12-25T11:25:00.000Z',
          }),
          200,
        );
      });

      final client = DeliveryApiClient(
        baseUrl: baseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );
      final profile = await client.getProfile();
      expect(profile.id, 'clx_rider_1');
      expect(profile.vehicleType, 'BIKE');
      expect(profile.vehicleNumber, 'RJ20AB1234');
      expect(profile.status, DeliveryPartnerStatus.available);
      expect(profile.isActive, isTrue);
      expect(profile.lastLatitude, 25.19);
      expect(profile.lastLongitude, 75.84);
      expect(profile.lastLocationAt, DateTime.utc(2026, 12, 25, 11, 25));
    });

    test('PATCH /api/delivery/status toggles AVAILABLE and OFFLINE only', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_123');
      final mockHttp = MockClient((req) async {
        expect(req.method, 'PATCH');
        expect(req.url.toString(), '$baseUrl/api/delivery/status');
        expect(jsonDecode(req.body), {'status': 'AVAILABLE'});
        return http.Response(
          jsonEncode({'id': 'clx_rider_1', 'status': 'AVAILABLE'}),
          200,
        );
      });

      final client = DeliveryApiClient(
        baseUrl: baseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );
      final res = await client.updateStatus(DeliveryPartnerStatus.available);
      expect(res.status, DeliveryPartnerStatus.available);
      expect(
        () => client.updateStatus(DeliveryPartnerStatus.suspended),
        throwsArgumentError,
      );
    });

    test('GET /api/delivery/orders and GET /api/delivery/orders/{deliveryId}', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_123');
      final mockHttp = MockClient((req) async {
        expect(req.headers['Authorization'], 'Bearer tok_123');
        if (req.url.path == '/api/delivery/orders') {
          expect(req.method, 'GET');
          return http.Response(
            jsonEncode({
              'deliveries': [
                {
                  'id': 'clx_del_1',
                  'orderId': 'clx_order_1',
                  'restaurantId': 'clx_rest_1',
                  'status': 'ASSIGNED',
                  'estimatedMinutes': 12,
                  'distanceKm': 2.4,
                  'assignedAt': '2026-12-25T11:20:00.000Z',
                },
              ],
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders/clx_del_1') {
          expect(req.method, 'GET');
          return http.Response(
            jsonEncode({
              'id': 'clx_del_1',
              'orderId': 'clx_order_1',
              'status': 'ASSIGNED',
              'assignedAt': '2026-12-25T11:20:00.000Z',
              'acceptedAt': null,
              'pickedUpAt': null,
              'outForDeliveryAt': null,
              'deliveredAt': null,
              'failedAt': null,
              'failureReason': null,
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final client = DeliveryApiClient(
        baseUrl: baseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );

      final list = await client.listOrders();
      expect(list, hasLength(1));
      expect(list.first.id, 'clx_del_1');
      expect(list.first.orderId, 'clx_order_1');
      expect(list.first.status, DeliveryStatus.assigned);
      expect(list.first.estimatedMinutes, 12);
      expect(list.first.distanceKm, 2.4);

      final detail = await client.getOrderDetail('clx_del_1');
      expect(detail.id, 'clx_del_1');
      expect(detail.assignedAt, DateTime.utc(2026, 12, 25, 11, 20));
      expect(detail.acceptedAt, isNull);
    });

    test('POST /api/delivery/orders/{deliveryId}/{action} covers all 5 lifecycle actions', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_123');
      final recordedCalls = <String, Map<String, dynamic>>{};

      final mockHttp = MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.headers['Authorization'], 'Bearer tok_123');
        final decodedBody = req.body.isEmpty
            ? <String, dynamic>{}
            : jsonDecode(req.body) as Map<String, dynamic>;
        recordedCalls[req.url.path] = decodedBody;

        final action = req.url.pathSegments.last;
        final statusMap = {
          'accept': 'ACCEPTED',
          'pickup': 'PICKED_UP',
          'out-for-delivery': 'OUT_FOR_DELIVERY',
          'deliver': 'DELIVERED',
          'fail': 'FAILED',
        };
        return http.Response(
          jsonEncode({
            'id': 'clx_del_1',
            'status': statusMap[action],
            'acceptedAt': '2026-12-25T11:21:00.000Z',
          }),
          200,
        );
      });

      final client = DeliveryApiClient(
        baseUrl: baseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );

      final a1 = await client.performOrderAction(
        deliveryId: 'clx_del_1',
        action: DeliveryAction.accept,
      );
      expect(a1.status, DeliveryStatus.accepted);

      final a2 = await client.performOrderAction(
        deliveryId: 'clx_del_1',
        action: DeliveryAction.pickup,
      );
      expect(a2.status, DeliveryStatus.pickedUp);

      final a3 = await client.performOrderAction(
        deliveryId: 'clx_del_1',
        action: DeliveryAction.outForDelivery,
      );
      expect(a3.status, DeliveryStatus.outForDelivery);

      final a4 = await client.performOrderAction(
        deliveryId: 'clx_del_1',
        action: DeliveryAction.deliver,
        request: const DeliveryActionRequest(
          otp: '8421',
          codCollected: true,
          latitude: 25.19,
          longitude: 75.84,
        ),
      );
      expect(a4.status, DeliveryStatus.delivered);
      expect(
        recordedCalls['/api/delivery/orders/clx_del_1/deliver'],
        {
          'otp': '8421',
          'codCollected': true,
          'latitude': 25.19,
          'longitude': 75.84,
        },
      );

      final a5 = await client.performOrderAction(
        deliveryId: 'clx_del_1',
        action: DeliveryAction.fail,
        request: const DeliveryActionRequest(
          reason: 'Customer unreachable',
          note: 'No answer after 3 calls',
        ),
      );
      expect(a5.status, DeliveryStatus.failed);
      expect(
        recordedCalls['/api/delivery/orders/clx_del_1/fail'],
        {
          'reason': 'Customer unreachable',
          'note': 'No answer after 3 calls',
        },
      );
    });

    test('POST /api/delivery/location and POST /api/delivery/push-tokens', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_123');
      final mockHttp = MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.headers['Authorization'], 'Bearer tok_123');
        if (req.url.path == '/api/delivery/location') {
          expect(jsonDecode(req.body), {'latitude': 25.19, 'longitude': 75.84});
          return http.Response(
            jsonEncode({'ok': true, 'latitude': 25.19, 'longitude': 75.84}),
            200,
          );
        }
        if (req.url.path == '/api/delivery/push-tokens') {
          expect(jsonDecode(req.body), {
            'deviceId': 'dev-1',
            'expoPushToken': 'ExponentPushToken[abc]',
            'platform': 'android',
            'appVersion': '1.0.0+1',
            'locale': 'en-IN',
          });
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        return http.Response('Not found', 404);
      });

      final client = DeliveryApiClient(
        baseUrl: baseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );

      final loc = await client.updateLocation(latitude: 25.19, longitude: 75.84);
      expect(loc.ok, isTrue);
      expect(loc.latitude, 25.19);
      expect(loc.longitude, 75.84);

      final pushOk = await client.registerPushToken(
        const PushTokenRequest(
          deviceId: 'dev-1',
          expoPushToken: 'ExponentPushToken[abc]',
          platform: 'android',
          appVersion: '1.0.0+1',
          locale: 'en-IN',
        ),
      );
      expect(pushOk, isTrue);
    });

    test('Parses API errorFormat envelope with code, message, and fieldErrors', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_123');
      final mockHttp = MockClient((req) async {
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'VALIDATION_ERROR',
              'message': 'Validation failed',
              'fieldErrors': {
                'otp': ['OTP must be 4 digits'],
              },
            },
          }),
          400,
        );
      });

      final client = DeliveryApiClient(
        baseUrl: baseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );

      expect(
        () => client.performOrderAction(
          deliveryId: 'clx_del_1',
          action: DeliveryAction.deliver,
          request: const DeliveryActionRequest(otp: '12'),
        ),
        throwsA(
          isA<DeliveryApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.code, 'code', 'VALIDATION_ERROR')
              .having((e) => e.firstFieldError, 'firstFieldError', 'OTP must be 4 digits'),
        ),
      );
    });
  });
}
