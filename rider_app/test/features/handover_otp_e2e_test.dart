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
  test('DeliverySummaryDto & DeliveryDetailDto map deliveryOtpHash != null and explicit requiresOtp cleanly', () {
    final withHash = DeliveryDetailDto.fromJson({
      'id': 'del_1',
      'orderId': 'ord_1',
      'status': 'OUT_FOR_DELIVERY',
      'deliveryOtpHash': r'$2a$10$secretHashValue',
    });
    expect(withHash.requiresOtp, isTrue);

    final withoutHash = DeliveryDetailDto.fromJson({
      'id': 'del_2',
      'orderId': 'ord_2',
      'status': 'OUT_FOR_DELIVERY',
      'deliveryOtpHash': null,
    });
    expect(withoutHash.requiresOtp, isFalse);

    final explicitFalseOverrides = DeliveryDetailDto.fromJson({
      'id': 'del_3',
      'orderId': 'ord_3',
      'status': 'OUT_FOR_DELIVERY',
      'requiresOtp': false,
      'deliveryOtpHash': 'should_be_ignored',
    });
    expect(explicitFalseOverrides.requiresOtp, isFalse);

    final summaryWithHash = DeliverySummaryDto.fromJson({
      'id': 'del_4',
      'orderId': 'ord_4',
      'restaurantId': 'rest_1',
      'status': 'OUT_FOR_DELIVERY',
      'deliveryOtpHash': 'hashed_otp',
    });
    expect(summaryWithHash.requiresOtp, isTrue);
  });

  testWidgets('E2E Handover OTP (requiresOtp == true): button gate, wrong OTP inline error, matching OTP delivers', (tester) async {
    final recordedRequests = <String>[];
    Map<String, dynamic>? lastDeliverBody;
    var serverStatus = 'OUT_FOR_DELIVERY';

    final mockClient = MockClient((req) async {
      recordedRequests.add('${req.method} ${req.url.path}');
      if (req.url.path == '/api/delivery/orders') {
        final list = serverStatus == 'DELIVERED'
            ? [
                {
                  'id': 'del_otp_1',
                  'orderId': 'ord_101',
                  'restaurantId': 'rest_1',
                  'status': 'DELIVERED',
                  'deliveredAt': '2026-12-30T10:30:00.000Z',
                  'order': {'orderNumber': '1042', 'customerName': 'Aarav'},
                }
              ]
            : [
                {
                  'id': 'del_otp_1',
                  'orderId': 'ord_101',
                  'restaurantId': 'rest_1',
                  'status': 'OUT_FOR_DELIVERY',
                  'deliveryOtpHash': r'$2a$10$hash',
                  'order': {'orderNumber': '1042', 'customerName': 'Aarav'},
                }
              ];
        return http.Response(jsonEncode({'deliveries': list}), 200);
      }

      if (req.url.path == '/api/delivery/orders/del_otp_1' &&
          req.method == 'GET') {
        return http.Response(
          jsonEncode({
            'id': 'del_otp_1',
            'orderId': 'ord_101',
            'status': serverStatus,
            'deliveryOtpHash': r'$2a$10$hash',
            'order': {'orderNumber': '1042', 'customerName': 'Aarav'},
          }),
          200,
        );
      }

      if (req.url.path == '/api/delivery/orders/del_otp_1/deliver' &&
          req.method == 'POST') {
        lastDeliverBody = jsonDecode(req.body) as Map<String, dynamic>;
        final otp = lastDeliverBody?['otp'];
        if (otp != '4821') {
          return http.Response(
            jsonEncode({
              'code': 'INVALID_OTP',
              'error': 'Invalid delivery handover OTP.',
            }),
            400,
          );
        }
        serverStatus = 'DELIVERED';
        return http.Response(
          jsonEncode({
            'id': 'del_otp_1',
            'status': 'DELIVERED',
            'deliveredAt': '2026-12-30T10:30:00.000Z',
          }),
          200,
        );
      }

      return http.Response('{}', 404);
    });

    final tokenStorage = InMemoryTokenStorage();
    await tokenStorage.writeAccessToken('rider_jwt_test');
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
      pushRegistrationService: PushRegistrationService(tokenStorage: tokenStorage, pushTokenProvider: _NoopTokenProvider(), config: config),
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
    expect(container.read(riderStateProvider).heldOrders.length, 1);
    expect(
      container.read(riderStateProvider).heldOrders.first.requiresOtp,
      isTrue,
    );

    final router = GoRouter(
      initialLocation: RoutePaths.orderDetails('del_otp_1'),
      routes: [
        GoRoute(
          path: RoutePaths.orders,
          builder: (_, _) => const Scaffold(body: Text('OrdersList')),
        ),
        GoRoute(
          path: '/orders/:orderId',
          builder: (_, state) =>
              OrderDetailsScreen(orderId: state.pathParameters['orderId']!),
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

    // Tap Mark as Delivered -> opens Verify Delivery OTP bottom sheet
    expect(find.widgetWithText(ElevatedButton, 'Mark as Delivered'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Mark as Delivered'));
    await tester.pumpAndSettle();

    expect(find.text('Verify Delivery OTP'), findsOneWidget);
    expect(
      find.text(
        'Ask the customer for the 4-digit delivery OTP shown in their order.',
      ),
      findsOneWidget,
    );

    // Button disabled until 4 digits entered
    ElevatedButton confirmBtn() => tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Confirm Delivery'),
        );
    expect(confirmBtn().onPressed, isNull);

    await tester.enterText(find.byType(TextField), '482');
    await tester.pump();
    expect(confirmBtn().onPressed, isNull);

    // Wrong 4-digit OTP -> keeps sheet open, clears field, shows exact inline error
    await tester.enterText(find.byType(TextField), '9999');
    await tester.pump();
    expect(confirmBtn().onPressed, isNotNull);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Delivery'));
    await tester.pumpAndSettle();

    expect(find.text('Verify Delivery OTP'), findsOneWidget);
    expect(
      find.text(
        'Invalid OTP. Please ask the customer to check their order screen.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
    expect(
      container.read(riderStateProvider).heldOrders.first.apiStatus,
      DeliveryStatus.outForDelivery,
    );

    // Matching OTP -> completes delivery and moves order to historyOrders
    await tester.enterText(find.byType(TextField), '4821');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Delivery'));
    await tester.pumpAndSettle();

    expect(lastDeliverBody?['otp'], '4821');
    expect(lastDeliverBody?['latitude'], 26.9124);
    expect(lastDeliverBody?['longitude'], 75.7873);
    expect(find.text('Order delivered!'), findsOneWidget);
    expect(container.read(riderStateProvider).heldOrders, isEmpty);
    expect(
      container.read(riderStateProvider).historyOrders.first.status,
      OrderStatus.delivered,
    );
    expect(
      recordedRequests,
      contains('POST /api/delivery/orders/del_otp_1/deliver'),
    );
  });

  testWidgets('E2E Handover OTP (requiresOtp == false): confirmation dialog submits without otp key', (tester) async {
    Map<String, dynamic>? deliverBody;

    final mockClient = MockClient((req) async {
      if (req.url.path == '/api/delivery/orders') {
        return http.Response(
          jsonEncode({
            'deliveries': [
              {
                'id': 'del_no_otp',
                'orderId': 'ord_102',
                'restaurantId': 'rest_1',
                'status': 'OUT_FOR_DELIVERY',
                'deliveryOtpHash': null,
                'order': {'orderNumber': '1043', 'customerName': 'Meera'},
              }
            ]
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_no_otp' &&
          req.method == 'GET') {
        return http.Response(
          jsonEncode({
            'id': 'del_no_otp',
            'orderId': 'ord_102',
            'status': 'OUT_FOR_DELIVERY',
            'deliveryOtpHash': null,
            'order': {'orderNumber': '1043', 'customerName': 'Meera'},
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_no_otp/deliver' &&
          req.method == 'POST') {
        deliverBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({'id': 'del_no_otp', 'status': 'DELIVERED'}),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final tokenStorage = InMemoryTokenStorage();
    await tokenStorage.writeAccessToken('rider_jwt_test');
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
      pushRegistrationService: PushRegistrationService(tokenStorage: tokenStorage, pushTokenProvider: _NoopTokenProvider(), config: config),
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

    await container.read(riderStateProvider.notifier).refreshOrdersAsync();

    final router = GoRouter(
      initialLocation: RoutePaths.orderDetails('del_no_otp'),
      routes: [
        GoRoute(
          path: RoutePaths.orders,
          builder: (_, _) => const Scaffold(body: Text('OrdersList')),
        ),
        GoRoute(
          path: '/orders/:orderId',
          builder: (_, state) =>
              OrderDetailsScreen(orderId: state.pathParameters['orderId']!),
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

    await tester.tap(find.widgetWithText(ElevatedButton, 'Mark as Delivered'));
    await tester.pumpAndSettle();

    // Simple confirmation dialog, NOT OTP input
    expect(find.text('Verify Delivery OTP'), findsNothing);
    expect(find.text('Confirm Delivery'), findsWidgets);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Delivery'));
    await tester.pumpAndSettle();

    expect(deliverBody, isNotNull);
    expect(deliverBody!.containsKey('otp'), isFalse);
    expect(find.text('Order delivered!'), findsOneWidget);
  });

  testWidgets('E2E Handover OTP (409 INVALID_TRANSITION): closes sheet and refreshes order detail', (tester) async {
    var detailFetchCount = 0;

    final mockClient = MockClient((req) async {
      if (req.url.path == '/api/delivery/orders') {
        return http.Response(
          jsonEncode({
            'deliveries': [
              {
                'id': 'del_409',
                'orderId': 'ord_103',
                'restaurantId': 'rest_1',
                'status': 'OUT_FOR_DELIVERY',
                'requiresOtp': true,
                'order': {'orderNumber': '1044', 'customerName': 'Kabir'},
              }
            ]
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_409' &&
          req.method == 'GET') {
        detailFetchCount++;
        return http.Response(
          jsonEncode({
            'id': 'del_409',
            'orderId': 'ord_103',
            'status': 'OUT_FOR_DELIVERY',
            'requiresOtp': true,
            'order': {'orderNumber': '1044', 'customerName': 'Kabir'},
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_409/deliver' &&
          req.method == 'POST') {
        return http.Response(
          jsonEncode({
            'code': 'INVALID_TRANSITION',
            'error': 'Order is not out for delivery.',
          }),
          409,
        );
      }
      return http.Response('{}', 404);
    });

    final tokenStorage = InMemoryTokenStorage();
    await tokenStorage.writeAccessToken('rider_jwt_test');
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
      pushRegistrationService: PushRegistrationService(tokenStorage: tokenStorage, pushTokenProvider: _NoopTokenProvider(), config: config),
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

    await container.read(riderStateProvider.notifier).refreshOrdersAsync();

    final router = GoRouter(
      initialLocation: RoutePaths.orderDetails('del_409'),
      routes: [
        GoRoute(
          path: '/orders/:orderId',
          builder: (_, state) =>
              OrderDetailsScreen(orderId: state.pathParameters['orderId']!),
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

    final initialFetches = detailFetchCount;
    await tester.tap(find.widgetWithText(ElevatedButton, 'Mark as Delivered'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '1234');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Delivery'));
    await tester.pumpAndSettle();

    expect(find.text('Verify Delivery OTP'), findsNothing);
    expect(detailFetchCount, greaterThan(initialFetches));
  });
}
