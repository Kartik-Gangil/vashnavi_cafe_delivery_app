import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:rider_app/core/router/route_paths.dart';
import 'package:rider_app/core/widgets/app_shell.dart';
import 'package:rider_app/data/mock/rider_state_notifier.dart';
import 'package:rider_app/features/auth/screens/account_inactive_screen.dart';
import 'package:rider_app/features/auth/screens/force_update_screen.dart';
import 'package:rider_app/features/auth/screens/login_screen.dart';
import 'package:rider_app/features/auth/screens/otp_verification_screen.dart';
import 'package:rider_app/features/auth/screens/splash_screen.dart';
import 'package:rider_app/features/dashboard/screens/battery_guide_screen.dart';
import 'package:rider_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:rider_app/features/dashboard/screens/location_disclosure_screen.dart';
import 'package:rider_app/features/dashboard/screens/notifications_screen.dart';
import 'package:rider_app/features/history/screens/history_detail_screen.dart';
import 'package:rider_app/features/history/screens/order_history_screen.dart';
import 'package:rider_app/features/orders/screens/assigned_orders_screen.dart';
import 'package:rider_app/features/orders/screens/navigate_customer_screen.dart';
import 'package:rider_app/features/orders/screens/navigate_restaurant_screen.dart';
import 'package:rider_app/features/orders/screens/order_accepted_screen.dart';
import 'package:rider_app/features/orders/screens/order_details_screen.dart';
import 'package:rider_app/features/orders/screens/pickup_confirmation_screen.dart';
import 'package:rider_app/features/orders/screens/reached_restaurant_screen.dart';
import 'package:rider_app/features/otp/screens/delivery_otp_screen.dart';
import 'package:rider_app/features/otp/screens/delivery_success_screen.dart';
import 'package:rider_app/features/profile/screens/app_settings_screen.dart';
import 'package:rider_app/features/profile/screens/earnings_summary_screen.dart';
import 'package:rider_app/features/profile/screens/personal_info_screen.dart';
import 'package:rider_app/features/profile/screens/profile_screen.dart';
import 'package:rider_app/features/support/screens/faq_screen.dart';
import 'package:rider_app/features/support/screens/help_support_screen.dart';
import 'package:rider_app/features/support/screens/legal_doc_screen.dart';
import 'package:rider_app/features/support/screens/support_chat_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Shared post-auth destination helper so SplashScreen and OtpVerificationScreen
/// apply the exact same onboarding/battery-guide rule.
String homeOrOnboardingRoute(RiderAppState state) =>
    state.batteryGuideDismissed ? RoutePaths.home : RoutePaths.batteryGuide;

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<RiderAppState>(riderStateProvider, (prev, next) {
    if (prev?.isAuthenticated != next.isAuthenticated ||
        prev?.accountInactive != next.accountInactive ||
        prev?.forceUpdateRequired != next.forceUpdateRequired) {
      refreshNotifier.refresh();
    }
  });
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RoutePaths.splash,
    refreshListenable: refreshNotifier,
    redirect: (_, state) {
      final appState = ref.read(riderStateProvider);
      final loc = state.matchedLocation;

      if (appState.forceUpdateRequired && loc != RoutePaths.forceUpdate) {
        return RoutePaths.forceUpdate;
      }
      if (appState.accountInactive && loc != RoutePaths.accountInactive) {
        return RoutePaths.accountInactive;
      }

      const publicRoutes = {
        RoutePaths.splash,
        RoutePaths.login,
        RoutePaths.otp,
        RoutePaths.accountInactive,
        RoutePaths.forceUpdate,
      };
      final isPublic =
          publicRoutes.contains(loc) || loc.startsWith('/legal/');

      if (!appState.isAuthenticated && !isPublic) {
        return RoutePaths.login;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: RoutePaths.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: RoutePaths.otp,
        builder: (_, _) => const OtpVerificationScreen(),
      ),
      GoRoute(
        path: RoutePaths.accountInactive,
        builder: (_, _) => const AccountInactiveScreen(),
      ),
      GoRoute(
        path: RoutePaths.forceUpdate,
        builder: (_, _) => const ForceUpdateScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                builder: (_, _) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.orders,
                builder: (_, _) => const AssignedOrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.history,
                builder: (_, _) => const OrderHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RoutePaths.notifications,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: RoutePaths.locationDisclosure,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const LocationDisclosureScreen(),
      ),
      GoRoute(
        path: RoutePaths.batteryGuide,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const BatteryGuideScreen(),
      ),
      GoRoute(
        path: RoutePaths.reachedRestaurant,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const ReachedRestaurantScreen(),
      ),
      GoRoute(
        path: RoutePaths.pickupConfirmation,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const PickupConfirmationScreen(),
      ),
      GoRoute(
        path: RoutePaths.navigateCustomer,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const NavigateCustomerScreen(),
      ),
      GoRoute(
        path: '/orders/:orderId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            OrderDetailsScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: '/orders/:orderId/accepted',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            OrderAcceptedScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: '/orders/:orderId/navigate-restaurant',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => NavigateRestaurantScreen(
          orderId: state.pathParameters['orderId']!,
        ),
      ),
      GoRoute(
        path: '/orders/:orderId/reached-restaurant',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => ReachedRestaurantScreen(
          orderId: state.pathParameters['orderId'],
        ),
      ),
      GoRoute(
        path: '/orders/:orderId/pickup-confirmation',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => PickupConfirmationScreen(
          orderId: state.pathParameters['orderId'],
        ),
      ),
      GoRoute(
        path: '/orders/:orderId/navigate-customer',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => NavigateCustomerScreen(
          orderId: state.pathParameters['orderId'],
        ),
      ),
      GoRoute(
        path: '/orders/:orderId/otp',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            DeliveryOtpScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: '/orders/:orderId/success',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            DeliverySuccessScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: '/history/:orderId',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            HistoryDetailScreen(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: RoutePaths.personalInfo,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const PersonalInfoScreen(),
      ),
      GoRoute(
        path: RoutePaths.earningsSummary,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const EarningsSummaryScreen(),
      ),
      GoRoute(
        path: RoutePaths.appSettings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const AppSettingsScreen(),
      ),
      GoRoute(
        path: RoutePaths.helpSupport,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const HelpSupportScreen(),
      ),
      GoRoute(
        path: RoutePaths.supportChat,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const SupportChatScreen(),
      ),
      GoRoute(
        path: RoutePaths.faqs,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const FaqScreen(),
      ),
      GoRoute(
        path: '/legal/:docType',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            LegalDocScreen(docType: state.pathParameters['docType']!),
      ),
    ],
  );
});
