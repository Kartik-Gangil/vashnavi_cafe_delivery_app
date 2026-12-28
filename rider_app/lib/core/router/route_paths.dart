class RoutePaths {
  const RoutePaths._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String otp = '/otp';
  static const String accountInactive = '/account-inactive';
  static const String forceUpdate = '/force-update';

  static const String home = '/home';
  static const String orders = '/orders';
  static const String history = '/history';
  static const String profile = '/profile';

  static const String notifications = '/notifications';
  static const String locationDisclosure = '/location-disclosure';
  static const String batteryGuide = '/battery-guide';

  static String orderDetails(String id) => '/orders/$id';
  static String orderAccepted(String id) => '/orders/$id/accepted';
  static String navigateRestaurant(String id) => '/orders/$id/navigate-restaurant';
  static const String reachedRestaurant = '/orders/reached-restaurant';
  static const String pickupConfirmation = '/orders/pickup-confirmation';
  static const String navigateCustomer = '/orders/navigate-customer';
  static String reachedRestaurantFor(String id) =>
      '/orders/$id/reached-restaurant';
  static String pickupConfirmationFor(String id) =>
      '/orders/$id/pickup-confirmation';
  static String navigateCustomerFor(String id) =>
      '/orders/$id/navigate-customer';
  static String deliveryOtp(String id) => '/orders/$id/otp';
  static String deliverySuccess(String id) => '/orders/$id/success';

  static String historyDetail(String id) => '/history/$id';

  static const String personalInfo = '/profile/personal-info';
  static const String earningsSummary = '/profile/earnings';
  static const String appSettings = '/profile/settings';

  static const String helpSupport = '/support';
  static const String supportChat = '/support/chat';
  static const String faqs = '/support/faqs';
  static String legalDoc(String docType) => '/legal/$docType';
}
