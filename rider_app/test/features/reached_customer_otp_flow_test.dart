import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/network/delivery_api_client.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/services/location_tracker.dart';
import 'package:rider_app/core/services/push_token_service.dart';
import 'package:rider_app/core/storage/secure_token_storage.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/delivery_api_models.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/data/repositories/delivery_repository.dart';
import 'package:rider_app/features/orders/screens/order_details_screen.dart';
import 'package:rider_app/features/otp/screens/delivery_otp_screen.dart';

class _NoopTokenProvider implements PushTokenProvider {
  @override
  Future<String?> getPushToken() async => null;
}

class _FixedLocationProvider implements LocationProvider {
  @override
  Future<GeoCoordinates?> getCurrentLocation() async =>
      const GeoCoordinates(latitude: 26.9124, longitude: 75.7873);
}

void main() {
  testWidgets(
      'Picked up -> I Have Reached Customer -> DeliveryOtpScreen works cleanly and is idempotent',
      (tester) async {
    var serverStatus = 'PICKED_UP';
    var outForDeliveryCalls = 0;

    final mockClient = MockClient((req) async {
      if (req.url.path == '/api/delivery/orders') {
        return http.Response(
          jsonEncode({
            'deliveries': [
              {
                'id': 'del_rc_1',
                'orderId': 'ord_rc_1',
                'restaurantId': 'rest_1',
                'status': serverStatus,
                'deliveryOtpHash': r'$2a$10$hash',
                'order': {'orderNumber': '3001', 'customerName': 'Meera'},
              }
            ],
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_rc_1' &&
          req.method == 'GET') {
        return http.Response(
          jsonEncode({
            'id': 'del_rc_1',
            'orderId': 'ord_rc_1',
            'status': serverStatus,
            'deliveryOtpHash': r'$2a$10$hash',
            'order': {'orderNumber': '3001', 'customerName': 'Meera'},
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_rc_1/out-for-delivery' &&
          req.method == 'POST') {
        outForDeliveryCalls++;
        serverStatus = 'OUT_FOR_DELIVERY';
        return http.Response(
          jsonEncode({
            'id': 'del_rc_1',
            'status': 'OUT_FOR_DELIVERY',
            'outForDeliveryAt': '2027-01-01T00:00:00.000Z',
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    final tokenStorage = InMemoryTokenStorage();
    await tokenStorage.writeAccessToken('jwt_test');
    const config = AppConfig(
      apiBaseUrl: 'https://restro-pos.test',
      useLiveApiOverride: true,
    );
    final apiClient = DeliveryApiClient(
      baseUrl: config.apiBaseUrl,
      tokenStorage: tokenStorage,
      httpClient: mockClient,
    );
    final repo = DeliveryRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
      config: config,
      pushRegistrationService: PushRegistrationService(
        tokenStorage: tokenStorage,
        pushTokenProvider: _NoopTokenProvider(),
        config: config,
      ),
    );

    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        deliveryApiClientProvider.overrideWithValue(apiClient),
        deliveryRepositoryProvider.overrideWithValue(repo),
        locationProvider.overrideWithValue(_FixedLocationProvider()),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(riderStateProvider.notifier);
    await notifier.refreshOrdersAsync();
    expect(
      container.read(riderStateProvider).heldOrders.first.status,
      OrderStatus.pickedUp,
    );

    final router = GoRouter(
      initialLocation: RoutePaths.orderDetails('del_rc_1'),
      routes: [
        GoRoute(
          path: '/orders/:orderId',
          builder: (_, state) =>
              OrderDetailsScreen(orderId: state.pathParameters['orderId']!),
        ),
        GoRoute(
          path: '/orders/:orderId/otp',
          builder: (_, state) =>
              DeliveryOtpScreen(orderId: state.pathParameters['orderId']!),
        ),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    // Button is visible directly on OrderDetailsScreen after pickup.
    expect(find.text('I Have Reached Customer'), findsOneWidget);
    await tester.tap(find.text('I Have Reached Customer'));
    await tester.pumpAndSettle();

    // Transitions backend -> OUT_FOR_DELIVERY and opens DeliveryOtpScreen.
    expect(outForDeliveryCalls, 1);
    expect(
      container.read(riderStateProvider).heldOrders.first.apiStatus,
      DeliveryStatus.outForDelivery,
    );
    expect(
      container.read(riderStateProvider).heldOrders.first.status,
      OrderStatus.reachedCustomer,
    );
    expect(find.text('Enter OTP'), findsOneWidget);

    // Calling markReachedCustomerAsync again is idempotent (no silent false).
    final repeatRes = await notifier.markReachedCustomerAsync('del_rc_1');
    expect(repeatRes.success, isTrue);
  });

  test('markReachedCustomerAsync recovers when server already OUT_FOR_DELIVERY (409)',
      () async {
    final mockClient = MockClient((req) async {
      if (req.url.path == '/api/delivery/orders') {
        return http.Response(
          jsonEncode({
            'deliveries': [
              {
                'id': 'del_409',
                'orderId': 'ord_409',
                'restaurantId': 'rest_1',
                'status': 'PICKED_UP',
                'order': {'orderNumber': '3002', 'customerName': 'Kabir'},
              }
            ],
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_409/out-for-delivery') {
        return http.Response(
          jsonEncode({'code': 'INVALID_TRANSITION', 'error': 'Already OFD'}),
          409,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_409' &&
          req.method == 'GET') {
        return http.Response(
          jsonEncode({
            'id': 'del_409',
            'orderId': 'ord_409',
            'status': 'OUT_FOR_DELIVERY',
            'order': {'orderNumber': '3002', 'customerName': 'Kabir'},
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    final tokenStorage = InMemoryTokenStorage();
    await tokenStorage.writeAccessToken('jwt_test');
    const config = AppConfig(
      apiBaseUrl: 'https://restro-pos.test',
      useLiveApiOverride: true,
    );
    final apiClient = DeliveryApiClient(
      baseUrl: config.apiBaseUrl,
      tokenStorage: tokenStorage,
      httpClient: mockClient,
    );
    final repo = DeliveryRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
      config: config,
      pushRegistrationService: PushRegistrationService(
        tokenStorage: tokenStorage,
        pushTokenProvider: _NoopTokenProvider(),
        config: config,
      ),
    );

    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        deliveryApiClientProvider.overrideWithValue(apiClient),
        deliveryRepositoryProvider.overrideWithValue(repo),
        locationProvider.overrideWithValue(_FixedLocationProvider()),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(riderStateProvider.notifier);
    await notifier.refreshOrdersAsync();
    final res = await notifier.markReachedCustomerAsync('del_409');
    expect(res.success, isTrue);
    expect(
      container.read(riderStateProvider).heldOrders.first.status,
      OrderStatus.reachedCustomer,
    );
  });
}
