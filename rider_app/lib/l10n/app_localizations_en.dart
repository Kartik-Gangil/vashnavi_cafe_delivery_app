// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Vaishnavi Cafe Delivery Partner';

  @override
  String get splashTagline => 'Delivering happiness to our customers';

  @override
  String get welcomeBack => 'Welcome Back!';

  @override
  String get loginSubtitle => 'Login to continue';

  @override
  String get mobileNumberLabel => 'Mobile Number';

  @override
  String get mobileNumberHint => '98765 43210';

  @override
  String get continueAction => 'Continue';

  @override
  String get termsAgreementPrefix => 'By continuing, you agree to our ';

  @override
  String get termsLinkText => 'Terms & Conditions';

  @override
  String get numberNotRegisteredError =>
      'This number is not registered. Contact the restaurant admin.';

  @override
  String get accountInactiveMessage =>
      'Your account is inactive. Contact the restaurant admin.';

  @override
  String get verifyOtpTitle => 'Verify OTP';

  @override
  String get verifyOtpPrompt => 'Enter the 6 digit code sent to';

  @override
  String get verifyOtpButton => 'Verify OTP';

  @override
  String get invalidLoginOtpError =>
      'Invalid OTP code entered. Please try again.';

  @override
  String get resendOtpAction => 'Resend OTP';

  @override
  String get changeMobileNumber => 'Change Mobile Number';

  @override
  String helloGreeting(String firstName) {
    return 'Hello, $firstName';
  }

  @override
  String get readyToDeliver => 'Ready to deliver!';

  @override
  String get activeDeliveryTitle => 'Active Delivery';

  @override
  String get noActiveDeliveryTitle => 'No active delivery';

  @override
  String get noActiveDeliverySubtitle => 'Go online to start receiving orders';

  @override
  String get assignedOrdersTitle => 'Assigned Orders';

  @override
  String get completedTodayTitle => 'Completed Today';

  @override
  String get todaysSummaryTitle => 'Today\'s Summary';

  @override
  String get deliveriesLabel => 'Deliveries';

  @override
  String get earningsLabel => 'Earnings';

  @override
  String get viewAction => 'View';

  @override
  String get viewDetailsAction => 'View Details';

  @override
  String get youAreOfflineTitle => 'You are offline';

  @override
  String get goOnlineToStartSubtitle => 'Go online to start receiving orders';

  @override
  String get goOnlineButton => 'Go Online';

  @override
  String get goOfflineDialogTitle => 'Go offline?';

  @override
  String get goOfflineDialogBody => 'You will stop receiving new orders.';

  @override
  String get goOfflineAction => 'Go Offline';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get completeActiveDeliveryFirst =>
      'Complete your active delivery first.';

  @override
  String get completeActiveDeliveryBeforeLogout =>
      'Complete your active delivery before logging out';

  @override
  String get offlineBannerTitle => 'No internet connection';

  @override
  String get connectToInternetMessage => 'Connect to the internet to continue.';

  @override
  String get navHome => 'Home';

  @override
  String get navOrders => 'Orders';

  @override
  String get navHistory => 'History';

  @override
  String get navProfile => 'Profile';

  @override
  String get noAssignedOrdersTitle => 'No assigned orders';

  @override
  String get noAssignedOrdersSubtitle => 'You will get new orders here';

  @override
  String get acceptOrderButton => 'Accept Order';

  @override
  String get rejectOrderButton => 'Reject Order';

  @override
  String get rejectOrderDialogTitle => 'Reject Order';

  @override
  String get rejectOrderDialogBody =>
      'Are you sure you want to reject this order?';

  @override
  String get yesRejectButton => 'Yes, Reject';

  @override
  String get orderAcceptedTitle => 'Order Accepted!';

  @override
  String get orderAcceptedSubtitle =>
      'Head to the restaurant and confirm pickup.';

  @override
  String get startNavigationButton => 'Start Navigation';

  @override
  String get viewOrderDetailsAction => 'View Order Details';

  @override
  String get goToDashboardAction => 'Go to Dashboard';

  @override
  String get navigateToRestaurantButton => 'Navigate to Restaurant';

  @override
  String get openInMapsButton => 'Open in Maps';

  @override
  String get iHaveReachedButton => 'I Have Reached';

  @override
  String get reachedRestaurantTitle => 'Reached Restaurant';

  @override
  String get confirmArrivalButton => 'Confirm Arrival';

  @override
  String get needHelpAction => 'Need Help?';

  @override
  String get pickupConfirmationTitle => 'Pickup Confirmation';

  @override
  String get orderPickedUpTitle => 'Order Picked Up!';

  @override
  String get orderPickedUpSubtitle =>
      'Please confirm that you have picked up the order.';

  @override
  String get confirmPickupButton => 'Confirm Pickup';

  @override
  String get deliveryVerificationTitle => 'Delivery Verification';

  @override
  String get enterOtpTitle => 'Enter OTP';

  @override
  String get enterOtpSubtitle =>
      'Ask customer for the OTP to complete delivery';

  @override
  String get didntGetOtp => 'Didn\'t get OTP?';

  @override
  String get verifyDeliveryOtpButton => 'Verify OTP';

  @override
  String get cancelDeliveryAction => 'Cancel Delivery';

  @override
  String get otpLockedMessage => 'Too many wrong attempts. Contact support.';

  @override
  String get contactSupportButton => 'Contact Support';

  @override
  String get deliverySuccessfulTitle => 'Delivery Successful';

  @override
  String get orderDeliveredHeading => 'Order Delivered!';

  @override
  String get orderDeliveredSubtitle => 'Thank you for completing the delivery.';

  @override
  String get earnedLabel => 'Earned';

  @override
  String get backToDashboardButton => 'Back to Dashboard';

  @override
  String get orderHistoryTitle => 'Order History';

  @override
  String get profileTitle => 'Profile';

  @override
  String get helpAndSupportTitle => 'Help & Support';

  @override
  String get logOutAction => 'Log Out';

  @override
  String get logOutConfirmBody =>
      'Are you sure you want to log out from the app?';

  @override
  String get yesLogOutButton => 'Yes, Log Out';

  @override
  String get safetyBannerText =>
      'Your safety is our priority. Please follow traffic rules and deliver safely.';
}
