import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/core/network/delivery_api_client.dart';
import 'package:rider_app/core/router/app_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/services/push_token_service.dart';
import 'package:rider_app/core/storage/secure_token_storage.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/data/repositories/delivery_repository.dart';

class _NoopTokenProvider implements PushTokenProvider {
  @override
  Future<String?> getPushToken() async => null;
}

void main() {
  testWidgets(
      'Back to Login clears accountInactive and token and navigates to /login',
      (tester) async {
    final tokenStorage = InMemoryTokenStorage();
    await tokenStorage.writeAccessToken('stale_inactive_jwt');

    const config = AppConfig(
      apiBaseUrl: 'https://restro-pos.test',
      useLiveApiOverride: true,
    );
    final apiClient = DeliveryApiClient(
      baseUrl: config.apiBaseUrl,
      tokenStorage: tokenStorage,
      httpClient: MockClient((req) async {
        if (req.url.path == '/api/delivery/profile') {
          return http.Response(
            '{"id":"r1","name":"Kartik","phone":"+919999999999","status":"SUSPENDED","isActive":false}',
            200,
          );
        }
        return http.Response('{}', 200);
      }),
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
      ],
    );
    addTearDown(container.dispose);

    // Trigger 403 -> accountInactive = true
    await container.read(riderStateProvider.notifier).restoreSession();
    expect(container.read(riderStateProvider).accountInactive, isTrue);

    final router = container.read(appRouterProvider);
    router.go(RoutePaths.accountInactive);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Account Inactive'), findsOneWidget);
    expect(find.text('Back to Login'), findsOneWidget);

    await tester.tap(find.text('Back to Login'));
    await tester.pumpAndSettle();

    expect(container.read(riderStateProvider).accountInactive, isFalse);
    expect(container.read(riderStateProvider).isAuthenticated, isFalse);
    expect(await tokenStorage.readAccessToken(), isNull);
    expect(router.routeInformationProvider.value.uri.path, RoutePaths.login);
    expect(find.text('Account Inactive'), findsNothing);
  });
}
