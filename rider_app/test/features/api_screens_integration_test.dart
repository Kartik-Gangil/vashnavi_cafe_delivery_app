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
import 'package:rider_app/core/services/phone_auth_service.dart';
import 'package:rider_app/core/storage/secure_token_storage.dart';
import 'package:rider_app/core/theme/app_theme.dart';
import 'package:rider_app/core/utils/clock.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/models/rider.dart';
import 'package:rider_app/features/auth/screens/login_screen.dart';
import 'package:rider_app/features/auth/screens/otp_verification_screen.dart';
import 'package:rider_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:rider_app/features/dashboard/screens/location_disclosure_screen.dart';
import 'package:rider_app/features/orders/screens/assigned_orders_screen.dart';
import 'package:rider_app/features/orders/screens/navigate_customer_screen.dart';
import 'package:rider_app/features/orders/screens/order_accepted_screen.dart';
import 'package:rider_app/features/orders/screens/order_details_screen.dart';
import 'package:rider_app/features/orders/screens/pickup_confirmation_screen.dart';
import 'package:rider_app/features/otp/screens/delivery_otp_screen.dart';
import 'package:rider_app/features/otp/screens/delivery_success_screen.dart';
import 'package:rider_app/features/profile/screens/profile_screen.dart';

class _TestLocationPermissionService implements LocationPermissionService {
  _TestLocationPermissionService({
    this.result = LocationPermissionResult.granted,
  });

  final LocationPermissionResult result;

  @override
  Future<LocationPermissionResult> checkPermission() async => result;

  @override
  Future<LocationPermissionResult> requestAlwaysPermission() async => result;

  @override
  Future<void> openAppSettings() async {}
}

void main() {
  const baseUrl = 'https://restro.example.vercel.app';
  const liveConfig = AppConfig(
    apiBaseUrl: baseUrl,
    useLiveApiOverride: true,
  );

  testWidgets('UI screens drive verify-otp, status, accept, pickup, out-for-delivery, deliver, and logout endpoints', (tester) async {
    final tokenStorage = InMemoryTokenStorage(initialDeviceId: 'dev-ui-1');
    var deliveryStatus = 'ASSIGNED';
    var riderStatus = 'OFFLINE';
    final requests = <String>[];

    final mockHttp = MockClient((req) async {
      requests.add('${req.method} ${req.url.path}');
      if (req.url.path == '/api/delivery/auth/verify-otp') {
        return http.Response(
          jsonEncode({
            'accessToken': 'jwt_ui_tok',
            'expiresIn': 2592000,
            'rider': {
              'id': 'r1',
              'restaurantId': 'rest1',
              'phone': '+919811122233',
              'name': 'Amit Kumar',
              'status': riderStatus,
              'isVerified': true,
            },
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/profile') {
        return http.Response(
          jsonEncode({
            'id': 'r1',
            'restaurantId': 'rest1',
            'phone': '+919811122233',
            'name': 'Amit Kumar',
            'vehicleType': 'BIKE',
            'vehicleNumber': 'RJ20AB1234',
            'status': riderStatus,
            'isVerified': true,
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
                'id': 'del_100',
                'orderId': 'ord_100',
                'restaurantId': 'rest1',
                'status': deliveryStatus,
                'estimatedMinutes': 10,
                'distanceKm': 2.0,
                'assignedAt': '2026-12-25T11:20:00.000Z',
              },
            ],
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_100') {
        return http.Response(
          jsonEncode({
            'id': 'del_100',
            'orderId': 'ord_100',
            'status': deliveryStatus,
            'assignedAt': '2026-12-25T11:20:00.000Z',
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/status') {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        riderStatus = body['status'] as String;
        return http.Response(
          jsonEncode({'id': 'r1', 'status': riderStatus}),
          200,
        );
      }
      if (req.url.path == '/api/delivery/location') {
        return http.Response(
          jsonEncode({'ok': true, 'latitude': 25.19, 'longitude': 75.84}),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_100/accept') {
        deliveryStatus = 'ACCEPTED';
        return http.Response(
          jsonEncode({'id': 'del_100', 'status': 'ACCEPTED'}),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_100/pickup') {
        deliveryStatus = 'PICKED_UP';
        return http.Response(
          jsonEncode({'id': 'del_100', 'status': 'PICKED_UP'}),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_100/out-for-delivery') {
        deliveryStatus = 'OUT_FOR_DELIVERY';
        return http.Response(
          jsonEncode({'id': 'del_100', 'status': 'OUT_FOR_DELIVERY'}),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_100/deliver') {
        deliveryStatus = 'DELIVERED';
        return http.Response(
          jsonEncode({'id': 'del_100', 'status': 'DELIVERED'}),
          200,
        );
      }
      if (req.url.path == '/api/delivery/auth/logout') {
        return http.Response(jsonEncode({'ok': true}), 200);
      }
      return http.Response('{}', 200);
    });

    final router = GoRouter(
      initialLocation: RoutePaths.login,
      routes: [
        GoRoute(path: RoutePaths.login, builder: (_, _) => const LoginScreen()),
        GoRoute(path: RoutePaths.otp, builder: (_, _) => const OtpVerificationScreen()),
        GoRoute(path: RoutePaths.batteryGuide, builder: (_, _) => const DashboardScreen()),
        GoRoute(path: RoutePaths.home, builder: (_, _) => const DashboardScreen()),
        GoRoute(
          path: RoutePaths.pickupConfirmation,
          builder: (_, _) => const PickupConfirmationScreen(),
        ),
        GoRoute(
          path: RoutePaths.navigateCustomer,
          builder: (_, _) => const NavigateCustomerScreen(),
        ),
        GoRoute(
          path: '/orders/:orderId',
          builder: (_, s) => OrderDetailsScreen(orderId: s.pathParameters['orderId']!),
        ),
        GoRoute(
          path: '/orders/:orderId/accepted',
          builder: (_, s) => OrderAcceptedScreen(orderId: s.pathParameters['orderId']!),
        ),
        GoRoute(
          path: '/orders/:orderId/otp',
          builder: (_, s) => DeliveryOtpScreen(orderId: s.pathParameters['orderId']!),
        ),
        GoRoute(
          path: '/orders/:orderId/success',
          builder: (_, s) => DeliverySuccessScreen(orderId: s.pathParameters['orderId']!),
        ),
        GoRoute(path: RoutePaths.profile, builder: (_, _) => const ProfileScreen()),
      ],
    );

    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(liveConfig),
        appClockProvider.overrideWithValue(FakeClock(DateTime.utc(2026, 12, 25, 11, 20))),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        httpClientProvider.overrideWithValue(mockHttp),
        // Keep the live-API UI test off real Firebase (not initialized in tests).
        phoneAuthServiceProvider.overrideWithValue(DevPhoneAuthService()),
        locationProvider.overrideWithValue(
          const FallbackLocationProvider(
            defaultCoordinates: GeoCoordinates(latitude: 25.19, longitude: 75.84),
          ),
        ),
        locationPermissionServiceProvider.overrideWithValue(
          _TestLocationPermissionService(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );

    // 1. Login screen -> enter phone -> Continue
    await tester.enterText(find.byType(TextField), '9811122233');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Continue'));
    await tester.pumpAndSettle();

    // 2. OTP screen -> enter 6 digits -> Verify OTP
    final otpFields = find.byType(TextField);
    for (var i = 0; i < 6; i++) {
      await tester.enterText(otpFields.at(i), '${i + 1}');
    }
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
    await tester.pumpAndSettle();

    expect(await tokenStorage.readAccessToken(), 'jwt_ui_tok');
    expect(find.text('Go Online'), findsOneWidget);

    // 3. Go Online (grant permission then tap Go Online)
    await container
        .read(riderStateProvider.notifier)
        .setLocationPermission(LocationPermissionLevel.alwaysGranted);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Go Online'));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Amit'), findsOneWidget);

    // 4. Open order details -> Accept Order
    router.go(RoutePaths.orderDetails('del_100'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Accept Order'));
    await tester.pumpAndSettle();
    expect(find.text('Order Accepted!'), findsOneWidget);

    // 5. Reached restaurant -> Confirm Pickup
    container.read(riderStateProvider.notifier).markAllReachedRestaurant();
    router.go(RoutePaths.pickupConfirmation);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Pickup'));
    await tester.pumpAndSettle();
    expect(find.text('I Have Reached'), findsOneWidget);

    // 6. Navigate Customer -> I Have Reached (calls out-for-delivery) -> Delivery OTP
    await tester.tap(find.widgetWithText(ElevatedButton, 'I Have Reached'));
    await tester.pumpAndSettle();
    expect(find.text('Enter OTP'), findsOneWidget);

    // 7. Enter 4-digit delivery OTP -> Verify OTP -> Delivery Success
    final delOtpFields = find.byType(TextField);
    await tester.enterText(delOtpFields.at(0), '8');
    await tester.enterText(delOtpFields.at(1), '4');
    await tester.enterText(delOtpFields.at(2), '2');
    await tester.enterText(delOtpFields.at(3), '1');
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Order Delivered!'), findsOneWidget);

    // 8. Profile -> Log Out
    router.go(RoutePaths.profile);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Log Out'), 200);
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Yes, Log Out'));
    await tester.pumpAndSettle();

    expect(await tokenStorage.readAccessToken(), isNull);
    expect(
      requests,
      containsAll([
        'POST /api/delivery/auth/verify-otp',
        'GET /api/delivery/profile',
        'GET /api/delivery/orders',
        'PATCH /api/delivery/status',
        'POST /api/delivery/location',
        'GET /api/delivery/orders/del_100',
        'POST /api/delivery/orders/del_100/accept',
        'POST /api/delivery/orders/del_100/pickup',
        'POST /api/delivery/orders/del_100/out-for-delivery',
        'POST /api/delivery/orders/del_100/deliver',
        'POST /api/delivery/auth/logout',
      ]),
    );
  });

  testWidgets('LocationDisclosure goes online on while-in-use grant and AssignedOrders/OrderDetails show accepted & rich data', (tester) async {
    final tokenStorage = InMemoryTokenStorage(
      initialToken: 'jwt_tok_2',
      initialDeviceId: 'dev-ui-2',
    );
    var riderStatus = 'OFFLINE';

    final mockHttp = MockClient((req) async {
      if (req.url.path == '/api/delivery/profile') {
        return http.Response(
          jsonEncode({
            'id': 'r1',
            'restaurantId': 'rest1',
            'phone': '+919811122233',
            'name': 'Amit Kumar',
            'status': riderStatus,
            'isVerified': true,
            'isActive': true,
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/status') {
        riderStatus = 'AVAILABLE';
        return http.Response(
          jsonEncode({'id': 'r1', 'status': 'AVAILABLE'}),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders') {
        return http.Response(
          jsonEncode({
            'deliveries': [
              {
                'id': 'del_200',
                'orderId': 'ord_200',
                'restaurantId': 'rest1',
                'status': 'ACCEPTED',
                'order': {
                  'orderNumber': 204,
                  'customerName': 'Neha Verma',
                  'customerAddress': '42 Park Street, Jaipur',
                  'subtotal': '250.00',
                  'deliveryFee': '25.00',
                  'grandTotal': '275.00',
                  'paymentMethod': 'COD',
                  'restaurant': {'name': 'Vaishnavi Cafe'},
                  'items': [
                    {
                      'id': 'item1',
                      'name': 'Masala Dosa',
                      'quantity': 2,
                      'unitPrice': '125.00',
                    },
                  ],
                },
              },
            ],
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/orders/del_200') {
        return http.Response(
          jsonEncode({
            'id': 'del_200',
            'orderId': 'ord_200',
            'status': 'ACCEPTED',
            'acceptedAt': '2026-12-25T11:22:00.000Z',
          }),
          200,
        );
      }
      if (req.url.path == '/api/delivery/location') {
        return http.Response(
          jsonEncode({'ok': true, 'latitude': 25.19, 'longitude': 75.84}),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    final router = GoRouter(
      initialLocation: RoutePaths.home,
      routes: [
        GoRoute(path: RoutePaths.home, builder: (_, _) => const DashboardScreen()),
        GoRoute(
          path: RoutePaths.locationDisclosure,
          builder: (_, _) => const LocationDisclosureScreen(),
        ),
        GoRoute(
          path: RoutePaths.orders,
          builder: (_, _) => const AssignedOrdersScreen(),
        ),
        GoRoute(
          path: '/orders/:orderId',
          builder: (_, s) => OrderDetailsScreen(orderId: s.pathParameters['orderId']!),
        ),
      ],
    );

    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(liveConfig),
        appClockProvider.overrideWithValue(FakeClock(DateTime.utc(2026, 12, 25, 11, 20))),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        httpClientProvider.overrideWithValue(mockHttp),
        phoneAuthServiceProvider.overrideWithValue(DevPhoneAuthService()),
        locationProvider.overrideWithValue(
          const FallbackLocationProvider(
            defaultCoordinates: GeoCoordinates(latitude: 25.19, longitude: 75.84),
          ),
        ),
        locationPermissionServiceProvider.overrideWithValue(
          _TestLocationPermissionService(
            result: LocationPermissionResult.whileInUseGranted,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Dashboard starts Offline -> tap Go Online -> syncs whileInUse permission & goes Online
    expect(find.text('You are offline'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Go Online'));
    await tester.pumpAndSettle();
    expect(find.text('Hello, Amit'), findsOneWidget);
    expect(find.text('Accepted / Active'), findsOneWidget);

    // Navigate to AssignedOrdersScreen -> shows Accepted chip and rich order summary
    router.go(RoutePaths.orders);
    await tester.pumpAndSettle();
    expect(find.text('Accepted (1)'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('#204'), findsOneWidget);
    expect(find.text('Neha Verma'), findsOneWidget);
    expect(find.text('42 Park Street, Jaipur'), findsOneWidget);
    expect(find.textContaining('2 items • 2× Masala Dosa'), findsOneWidget);

    // Tap order card -> OrderDetailsScreen shows Pickup From, items, totals, and timeline
    await tester.tap(find.text('#204'));
    await tester.pumpAndSettle();
    expect(find.text('Pickup From'), findsOneWidget);
    expect(find.text('Vaishnavi Cafe'), findsOneWidget);
    expect(find.text('2 x Masala Dosa'), findsOneWidget);
    expect(find.text('₹275'), findsOneWidget);
    expect(find.text('Navigate to Restaurant'), findsOneWidget);
  });
}
