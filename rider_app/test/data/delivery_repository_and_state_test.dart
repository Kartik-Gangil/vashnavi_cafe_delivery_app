import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/network/delivery_api_client.dart';
import 'package:rider_app/core/services/location_tracker.dart';
import 'package:rider_app/core/services/phone_auth_service.dart';
import 'package:rider_app/core/services/push_token_service.dart';
import 'package:rider_app/core/storage/secure_token_storage.dart';
import 'package:rider_app/core/theme/app_tokens.dart';
import 'package:rider_app/core/utils/clock.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/delivery_api_models.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/data/models/rider.dart';
import 'package:rider_app/data/repositories/delivery_repository.dart';

class _FakePushTokenProvider implements PushTokenProvider {
  @override
  Future<String?> getPushToken() async => 'ExponentPushToken[test-token]';
}

class _FakeLocationPermissionService implements LocationPermissionService {
  _FakeLocationPermissionService({
    required this.checkResult,
    required this.requestResult,
  });

  LocationPermissionResult checkResult;
  LocationPermissionResult requestResult;
  bool openedSettings = false;

  @override
  Future<LocationPermissionResult> checkPermission() async => checkResult;

  @override
  Future<LocationPermissionResult> requestAlwaysPermission() async =>
      requestResult;

  @override
  Future<void> openAppSettings() async {
    openedSettings = true;
  }
}

void main() {
  const baseUrl = 'https://restro.example.vercel.app';
  const liveConfig = AppConfig(
    apiBaseUrl: baseUrl,
    useLiveApiOverride: true,
  );

  RiderStateNotifier buildNotifier({
    required InMemoryTokenStorage tokenStorage,
    required MockClient httpClient,
    LocationProvider locationProvider = const FallbackLocationProvider(
      defaultCoordinates: GeoCoordinates(latitude: 25.19, longitude: 75.84),
    ),
  }) {
    final apiClient = DeliveryApiClient(
      baseUrl: baseUrl,
      tokenStorage: tokenStorage,
      httpClient: httpClient,
    );
    final repo = DeliveryRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
      config: liveConfig,
      pushRegistrationService: PushRegistrationService(
        tokenStorage: tokenStorage,
        pushTokenProvider: _FakePushTokenProvider(),
        config: liveConfig,
      ),
    );
    return RiderStateNotifier(
      config: liveConfig,
      clock: FakeClock(DateTime.utc(2026, 12, 25, 11, 20)),
      repository: repo,
      phoneAuthService: DevPhoneAuthService(),
      locationProvider: locationProvider,
    );
  }

  group('DeliveryRepository & RiderStateNotifier Live API Integration', () {
    test('Full flow: verify-otp -> profile -> orders -> push-token -> status -> lifecycle -> logout', () async {
      final tokenStorage = InMemoryTokenStorage(initialDeviceId: 'dev-xyz');
      var deliveryStatus = 'ASSIGNED';
      var riderStatus = 'OFFLINE';
      final calledEndpoints = <String>[];

      final mockHttp = MockClient((req) async {
        calledEndpoints.add('${req.method} ${req.url.path}');
        if (req.url.path == '/api/delivery/auth/verify-otp') {
          return http.Response(
            jsonEncode({
              'accessToken': 'jwt_live_token',
              'expiresIn': 2592000,
              'rider': {
                'id': 'clx_rider_1',
                'restaurantId': 'clx_rest_1',
                'phone': '+919811122233',
                'name': 'Amit Kumar',
                'status': riderStatus,
                'isVerified': true,
              },
            }),
            200,
          );
        }
        expect(req.headers['Authorization'], 'Bearer jwt_live_token');

        if (req.url.path == '/api/delivery/profile') {
          return http.Response(
            jsonEncode({
              'id': 'clx_rider_1',
              'restaurantId': 'clx_rest_1',
              'phone': '+919811122233',
              'name': 'Amit Kumar',
              'photoUrl': null,
              'vehicleType': 'BIKE',
              'vehicleNumber': 'RJ20AB1234',
              'status': riderStatus,
              'isVerified': true,
              'isActive': true,
              'lastLatitude': 25.19,
              'lastLongitude': 75.84,
              'lastLocationAt': '2026-12-25T11:25:00.000Z',
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/push-tokens') {
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        if (req.url.path == '/api/delivery/status') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          riderStatus = body['status'] as String;
          return http.Response(
            jsonEncode({'id': 'clx_rider_1', 'status': riderStatus}),
            200,
          );
        }
        if (req.url.path == '/api/delivery/location') {
          return http.Response(
            jsonEncode({'ok': true, 'latitude': 25.19, 'longitude': 75.84}),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders') {
          return http.Response(
            jsonEncode({
              'deliveries': [
                {
                  'id': 'clx_del_1',
                  'orderId': 'clx_order_1',
                  'restaurantId': 'clx_rest_1',
                  'status': deliveryStatus,
                  'estimatedMinutes': 14,
                  'distanceKm': 3.2,
                  'assignedAt': '2026-12-25T11:20:00.000Z',
                },
              ],
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders/clx_del_1') {
          return http.Response(
            jsonEncode({
              'id': 'clx_del_1',
              'orderId': 'clx_order_1',
              'status': deliveryStatus,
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
        if (req.url.path == '/api/delivery/orders/clx_del_1/accept') {
          deliveryStatus = 'ACCEPTED';
          return http.Response(
            jsonEncode({
              'id': 'clx_del_1',
              'status': 'ACCEPTED',
              'acceptedAt': '2026-12-25T11:21:00.000Z',
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders/clx_del_1/pickup') {
          deliveryStatus = 'PICKED_UP';
          return http.Response(
            jsonEncode({
              'id': 'clx_del_1',
              'status': 'PICKED_UP',
              'pickedUpAt': '2026-12-25T11:25:00.000Z',
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders/clx_del_1/out-for-delivery') {
          deliveryStatus = 'OUT_FOR_DELIVERY';
          return http.Response(
            jsonEncode({
              'id': 'clx_del_1',
              'status': 'OUT_FOR_DELIVERY',
              'outForDeliveryAt': '2026-12-25T11:26:00.000Z',
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders/clx_del_1/deliver') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['otp'], '8421');
          expect(body['latitude'], 25.19);
          expect(body['longitude'], 75.84);
          deliveryStatus = 'DELIVERED';
          return http.Response(
            jsonEncode({
              'id': 'clx_del_1',
              'status': 'DELIVERED',
              'deliveredAt': '2026-12-25T11:35:00.000Z',
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/auth/logout') {
          return http.Response(jsonEncode({'ok': true}), 200);
        }
        return http.Response('Unexpected ${req.url.path}', 500);
      });

      final notifier = buildNotifier(
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );

      // 1. Send & verify OTP
      final sendRes = await notifier.sendLoginOtpAsync('9811122233');
      expect(sendRes.success, isTrue);

      final authRes = await notifier.verifyLoginOtpAsync('123456');
      expect(authRes.success, isTrue);
      expect(await tokenStorage.readAccessToken(), 'jwt_live_token');
      expect(notifier.state.isAuthenticated, isTrue);
      expect(notifier.state.rider.name, 'Amit Kumar');
      expect(notifier.state.heldOrders, hasLength(1));
      expect(notifier.state.heldOrders.first.id, 'clx_del_1');

      // 2. Go online (PATCH /api/delivery/status + POST /api/delivery/location)
      await notifier.setLocationPermission(LocationPermissionLevel.alwaysGranted);
      final onlineRes = await notifier.tryGoOnlineAsync();
      expect(onlineRes.success, isTrue);
      expect(notifier.state.workStatus, WorkStatus.online);

      // 3. Order detail & lifecycle transitions
      final detail = await notifier.fetchOrderDetailAsync('clx_del_1');
      expect(detail?.status, OrderStatus.assigned);

      expect((await notifier.acceptOrderAsync('clx_del_1')).success, isTrue);
      expect(notifier.state.heldOrders.first.status, OrderStatus.accepted);

      expect(notifier.markAllReachedRestaurant(), isTrue);
      expect((await notifier.confirmPickupAsync('clx_del_1')).success, isTrue);
      expect(notifier.state.heldOrders.first.apiStatus, DeliveryStatus.pickedUp);

      expect(
        (await notifier.markReachedCustomerAsync('clx_del_1')).success,
        isTrue,
      );
      expect(
        notifier.state.heldOrders.first.apiStatus,
        DeliveryStatus.outForDelivery,
      );

      final deliverRes = await notifier.verifyDeliveryOtpAsync('clx_del_1', '8421');
      expect(deliverRes.success, isTrue);
      expect(notifier.state.heldOrders, isEmpty);
      expect(notifier.state.historyOrders, hasLength(1));
      expect(notifier.state.historyOrders.first.status, OrderStatus.delivered);

      // 4. Logout clears token from FlutterSecureStorage
      final loggedOut = await notifier.logoutAsync();
      expect(loggedOut, isTrue);
      expect(notifier.state.isAuthenticated, isFalse);
      expect(await tokenStorage.readAccessToken(), isNull);
      expect(
        calledEndpoints,
        containsAll([
          'POST /api/delivery/auth/verify-otp',
          'GET /api/delivery/profile',
          'GET /api/delivery/orders',
          'POST /api/delivery/push-tokens',
          'PATCH /api/delivery/status',
          'POST /api/delivery/location',
          'GET /api/delivery/orders/clx_del_1',
          'POST /api/delivery/orders/clx_del_1/accept',
          'POST /api/delivery/orders/clx_del_1/pickup',
          'POST /api/delivery/orders/clx_del_1/out-for-delivery',
          'POST /api/delivery/orders/clx_del_1/deliver',
          'POST /api/delivery/auth/logout',
        ]),
      );

      notifier.dispose();
    });

    test('restoreSession handles 403 suspended rider and 401 expired token', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'expired_tok');
      final mock401 = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'error': {'code': 'UNAUTHORIZED', 'message': 'Token expired'},
          }),
          401,
        );
      });

      final n401 = buildNotifier(
        tokenStorage: tokenStorage,
        httpClient: mock401,
      );
      await n401.restoreSession();
      expect(n401.state.isAuthenticated, isFalse);
      expect(await tokenStorage.readAccessToken(), isNull);
      n401.dispose();

      final activeStorage = InMemoryTokenStorage(initialToken: 'valid_tok');
      final mockSuspended = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'id': 'clx_rider_1',
            'restaurantId': 'clx_rest_1',
            'phone': '+919811122233',
            'name': 'Amit Kumar',
            'status': 'SUSPENDED',
            'isVerified': true,
            'isActive': false,
          }),
          200,
        );
      });
      final nSuspended = buildNotifier(
        tokenStorage: activeStorage,
        httpClient: mockSuspended,
      );
      await nSuspended.restoreSession();
      expect(nSuspended.state.accountInactive, isTrue);
      expect(nSuspended.state.isAuthenticated, isFalse);
      nSuspended.dispose();
    });

    test('rejectOrderAsync and submitCancelRequestAsync hit /fail with reason and note', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_123');
      final failBodies = <Map<String, dynamic>>[];

      final mockHttp = MockClient((req) async {
        if (req.url.path == '/api/delivery/orders') {
          return http.Response(
            jsonEncode({
              'deliveries': [
                {
                  'id': 'del_1',
                  'orderId': 'ord_1',
                  'restaurantId': 'rest_1',
                  'status': 'ASSIGNED',
                },
                {
                  'id': 'del_2',
                  'orderId': 'ord_2',
                  'restaurantId': 'rest_1',
                  'status': 'ACCEPTED',
                },
              ],
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/fail')) {
          failBodies.add(jsonDecode(req.body) as Map<String, dynamic>);
          final id = req.url.pathSegments[req.url.pathSegments.length - 2];
          return http.Response(
            jsonEncode({
              'id': id,
              'status': 'FAILED',
              'failedAt': '2026-12-25T11:30:00.000Z',
              'failureReason': failBodies.last['reason'],
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final notifier = buildNotifier(
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );
      await notifier.refreshOrdersAsync();
      expect(notifier.state.heldOrders, hasLength(2));

      final r1 = await notifier.rejectOrderAsync(
        'del_1',
        reason: RejectReasonCode.tooFar,
      );
      expect(r1.success, isTrue);

      final r2 = await notifier.submitCancelRequestAsync(
        'del_2',
        reason: CancelReasonCode.vehicleBreakdown,
        note: 'Flat tire',
      );
      expect(r2.success, isTrue);
      expect(notifier.state.heldOrders, isEmpty);
      expect(notifier.state.historyOrders, hasLength(2));
      expect(failBodies[0]['reason'], 'Too far');
      expect(failBodies[1]['reason'], 'Vehicle breakdown');
      expect(failBodies[1]['note'], 'Flat tire');
      notifier.dispose();
    });

    test('whileInUse location permission allows going online and syncs on startup', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_loc');
      final permService = _FakeLocationPermissionService(
        checkResult: LocationPermissionResult.whileInUseGranted,
        requestResult: LocationPermissionResult.whileInUseGranted,
      );
      final mockHttp = MockClient((req) async {
        if (req.url.path == '/api/delivery/status') {
          return http.Response(
            jsonEncode({'id': 'r1', 'status': 'AVAILABLE'}),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders') {
          return http.Response(jsonEncode({'deliveries': []}), 200);
        }
        if (req.url.path == '/api/delivery/location') {
          return http.Response(
            jsonEncode({'ok': true, 'latitude': 25.19, 'longitude': 75.84}),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final apiClient = DeliveryApiClient(
        baseUrl: baseUrl,
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );
      final repo = DeliveryRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
        config: liveConfig,
        pushRegistrationService: PushRegistrationService(
          tokenStorage: tokenStorage,
          pushTokenProvider: _FakePushTokenProvider(),
          config: liveConfig,
        ),
      );
      final notifier = RiderStateNotifier(
        config: liveConfig,
        clock: FakeClock(DateTime.utc(2026, 12, 25, 11, 20)),
        repository: repo,
        phoneAuthService: DevPhoneAuthService(),
        locationProvider: const FallbackLocationProvider(
          defaultCoordinates: GeoCoordinates(latitude: 25.19, longitude: 75.84),
        ),
        locationPermissionService: permService,
      );

      final result = await notifier.setLocationPermission(
        LocationPermissionLevel.alwaysGranted,
      );
      expect(result, LocationPermissionResult.whileInUseGranted);
      expect(
        notifier.state.locationPermission,
        LocationPermissionLevel.whileInUseOnly,
      );

      final onlineRes = await notifier.tryGoOnlineAsync();
      expect(onlineRes.success, isTrue);
      expect(notifier.state.workStatus, WorkStatus.online);

      permService.checkResult = LocationPermissionResult.granted;
      await notifier.syncLocationPermissionAsync();
      expect(
        notifier.state.locationPermission,
        LocationPermissionLevel.alwaysGranted,
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      notifier.dispose();
    });

    test('parses restro-POS order schema and preserves accepted state & priority', () async {
      final tokenStorage = InMemoryTokenStorage(initialToken: 'tok_ord');
      final mockHttp = MockClient((req) async {
        if (req.url.path == '/api/delivery/orders') {
          return http.Response(
            jsonEncode({
              'deliveries': [
                {
                  'id': 'del_1',
                  'orderId': 'ord_1',
                  'restaurantId': 'rest_1',
                  'status': 'ASSIGNED',
                  'order': {
                    'orderNumber': 104,
                    'customerAddress': '123 MG Road, Kota',
                    'subtotal': '400.00',
                    'taxTotal': '20.00',
                    'deliveryFee': '30.00',
                    'grandTotal': '450.00',
                    'note': 'Ring doorbell twice',
                    'customer': {'name': 'Rahul Sharma', 'phone': '+919876543210'},
                    'address': {
                      'addressLine1': '123 MG Road',
                      'landmark': 'Near City Mall',
                      'city': 'Kota',
                    },
                    'restaurant': {
                      'name': 'Spice Kitchen',
                      'addressLine1': 'Main Market',
                      'city': 'Kota',
                    },
                    'items': [
                      {
                        'id': 'i1',
                        'name': 'Paneer Butter Masala',
                        'variantName': 'Full',
                        'quantity': 2,
                        'unitPrice': '200.00',
                        'modifiers': [
                          {'name': 'Extra Butter', 'priceDelta': '0'},
                        ],
                        'lineNote': 'Less spicy',
                      },
                    ],
                    'payments': [
                      {'mode': 'CASH', 'amount': '450.00'},
                    ],
                  },
                },
                {
                  'id': 'del_2',
                  'orderId': 'ord_2',
                  'restaurantId': 'rest_1',
                  'status': 'ASSIGNED',
                  'order': {'orderNumber': 105},
                },
              ],
            }),
            200,
          );
        }
        if (req.url.path == '/api/delivery/orders/del_2/accept') {
          // Simulate minimal enveloped response without top-level status
          return http.Response(
            jsonEncode({
              'delivery': {'id': 'del_2'},
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final notifier = buildNotifier(
        tokenStorage: tokenStorage,
        httpClient: mockHttp,
      );
      await notifier.refreshOrdersAsync();
      expect(notifier.state.heldOrders, hasLength(2));

      final o1 = notifier.state.heldOrders.first;
      expect(o1.displayNumber, '#104');
      expect(o1.customerName, 'Rahul Sharma');
      expect(o1.customerPhone, '+919876543210');
      expect(o1.deliveryAddress, '123 MG Road, Kota');
      expect(o1.locality, 'Near City Mall');
      expect(o1.subtotal, 400.0);
      expect(o1.taxTotal, 20.0);
      expect(o1.deliveryCharge, 30.0);
      expect(o1.totalAmount, 450.0);
      expect(o1.paymentType, PaymentType.cod);
      expect(o1.codAmount, 450.0);
      expect(o1.orderNote, 'Ring doorbell twice');
      expect(o1.restaurantName, 'Spice Kitchen');
      expect(o1.items.single.displayName, 'Paneer Butter Masala (Full)');
      expect(o1.items.single.modifiers, ['Extra Butter']);
      expect(o1.items.single.lineNote, 'Less spicy');

      // Accept second order and ensure it transitions to accepted & becomes currentOrder
      final acceptRes = await notifier.acceptOrderAsync('del_2');
      expect(acceptRes.success, isTrue);
      expect(notifier.state.acceptedOrders, hasLength(1));
      expect(notifier.state.acceptedOrders.single.id, 'del_2');
      expect(notifier.state.currentOrder?.id, 'del_2');
      expect(AppStatusTokens.forStatus(OrderStatus.accepted).label, 'Accepted');
      notifier.dispose();
    });
  });
}
