import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Vaishnavi Cafe Delivery Partner'**
  String get appTitle;

  /// No description provided for @splashTagline.
  ///
  /// In en, this message translates to:
  /// **'Delivering happiness to our customers'**
  String get splashTagline;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back!'**
  String get welcomeBack;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Login to continue'**
  String get loginSubtitle;

  /// No description provided for @mobileNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get mobileNumberLabel;

  /// No description provided for @mobileNumberHint.
  ///
  /// In en, this message translates to:
  /// **'98765 43210'**
  String get mobileNumberHint;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @termsAgreementPrefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our '**
  String get termsAgreementPrefix;

  /// No description provided for @termsLinkText.
  ///
  /// In en, this message translates to:
  /// **'Terms & Conditions'**
  String get termsLinkText;

  /// No description provided for @numberNotRegisteredError.
  ///
  /// In en, this message translates to:
  /// **'This number is not registered. Contact the restaurant admin.'**
  String get numberNotRegisteredError;

  /// No description provided for @accountInactiveMessage.
  ///
  /// In en, this message translates to:
  /// **'Your account is inactive. Contact the restaurant admin.'**
  String get accountInactiveMessage;

  /// No description provided for @verifyOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify OTP'**
  String get verifyOtpTitle;

  /// No description provided for @verifyOtpPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6 digit code sent to'**
  String get verifyOtpPrompt;

  /// No description provided for @verifyOtpButton.
  ///
  /// In en, this message translates to:
  /// **'Verify OTP'**
  String get verifyOtpButton;

  /// No description provided for @invalidLoginOtpError.
  ///
  /// In en, this message translates to:
  /// **'Invalid OTP code entered. Please try again.'**
  String get invalidLoginOtpError;

  /// No description provided for @resendOtpAction.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP'**
  String get resendOtpAction;

  /// No description provided for @changeMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Change Mobile Number'**
  String get changeMobileNumber;

  /// No description provided for @helloGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {firstName}'**
  String helloGreeting(String firstName);

  /// No description provided for @readyToDeliver.
  ///
  /// In en, this message translates to:
  /// **'Ready to deliver!'**
  String get readyToDeliver;

  /// No description provided for @activeDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Active Delivery'**
  String get activeDeliveryTitle;

  /// No description provided for @noActiveDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'No active delivery'**
  String get noActiveDeliveryTitle;

  /// No description provided for @noActiveDeliverySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Go online to start receiving orders'**
  String get noActiveDeliverySubtitle;

  /// No description provided for @assignedOrdersTitle.
  ///
  /// In en, this message translates to:
  /// **'Assigned Orders'**
  String get assignedOrdersTitle;

  /// No description provided for @completedTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Completed Today'**
  String get completedTodayTitle;

  /// No description provided for @todaysSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Summary'**
  String get todaysSummaryTitle;

  /// No description provided for @deliveriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Deliveries'**
  String get deliveriesLabel;

  /// No description provided for @earningsLabel.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get earningsLabel;

  /// No description provided for @viewAction.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewAction;

  /// No description provided for @viewDetailsAction.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetailsAction;

  /// No description provided for @youAreOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You are offline'**
  String get youAreOfflineTitle;

  /// No description provided for @goOnlineToStartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Go online to start receiving orders'**
  String get goOnlineToStartSubtitle;

  /// No description provided for @goOnlineButton.
  ///
  /// In en, this message translates to:
  /// **'Go Online'**
  String get goOnlineButton;

  /// No description provided for @goOfflineDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Go offline?'**
  String get goOfflineDialogTitle;

  /// No description provided for @goOfflineDialogBody.
  ///
  /// In en, this message translates to:
  /// **'You will stop receiving new orders.'**
  String get goOfflineDialogBody;

  /// No description provided for @goOfflineAction.
  ///
  /// In en, this message translates to:
  /// **'Go Offline'**
  String get goOfflineAction;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @completeActiveDeliveryFirst.
  ///
  /// In en, this message translates to:
  /// **'Complete your active delivery first.'**
  String get completeActiveDeliveryFirst;

  /// No description provided for @completeActiveDeliveryBeforeLogout.
  ///
  /// In en, this message translates to:
  /// **'Complete your active delivery before logging out'**
  String get completeActiveDeliveryBeforeLogout;

  /// No description provided for @offlineBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get offlineBannerTitle;

  /// No description provided for @connectToInternetMessage.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to continue.'**
  String get connectToInternetMessage;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get navOrders;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @noAssignedOrdersTitle.
  ///
  /// In en, this message translates to:
  /// **'No assigned orders'**
  String get noAssignedOrdersTitle;

  /// No description provided for @noAssignedOrdersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You will get new orders here'**
  String get noAssignedOrdersSubtitle;

  /// No description provided for @acceptOrderButton.
  ///
  /// In en, this message translates to:
  /// **'Accept Order'**
  String get acceptOrderButton;

  /// No description provided for @rejectOrderButton.
  ///
  /// In en, this message translates to:
  /// **'Reject Order'**
  String get rejectOrderButton;

  /// No description provided for @rejectOrderDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject Order'**
  String get rejectOrderDialogTitle;

  /// No description provided for @rejectOrderDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reject this order?'**
  String get rejectOrderDialogBody;

  /// No description provided for @yesRejectButton.
  ///
  /// In en, this message translates to:
  /// **'Yes, Reject'**
  String get yesRejectButton;

  /// No description provided for @orderAcceptedTitle.
  ///
  /// In en, this message translates to:
  /// **'Order Accepted!'**
  String get orderAcceptedTitle;

  /// No description provided for @orderAcceptedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Head to the restaurant and confirm pickup.'**
  String get orderAcceptedSubtitle;

  /// No description provided for @startNavigationButton.
  ///
  /// In en, this message translates to:
  /// **'Start Navigation'**
  String get startNavigationButton;

  /// No description provided for @viewOrderDetailsAction.
  ///
  /// In en, this message translates to:
  /// **'View Order Details'**
  String get viewOrderDetailsAction;

  /// No description provided for @goToDashboardAction.
  ///
  /// In en, this message translates to:
  /// **'Go to Dashboard'**
  String get goToDashboardAction;

  /// No description provided for @navigateToRestaurantButton.
  ///
  /// In en, this message translates to:
  /// **'Navigate to Restaurant'**
  String get navigateToRestaurantButton;

  /// No description provided for @openInMapsButton.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get openInMapsButton;

  /// No description provided for @iHaveReachedButton.
  ///
  /// In en, this message translates to:
  /// **'I Have Reached'**
  String get iHaveReachedButton;

  /// No description provided for @reachedRestaurantTitle.
  ///
  /// In en, this message translates to:
  /// **'Reached Restaurant'**
  String get reachedRestaurantTitle;

  /// No description provided for @confirmArrivalButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm Arrival'**
  String get confirmArrivalButton;

  /// No description provided for @needHelpAction.
  ///
  /// In en, this message translates to:
  /// **'Need Help?'**
  String get needHelpAction;

  /// No description provided for @pickupConfirmationTitle.
  ///
  /// In en, this message translates to:
  /// **'Pickup Confirmation'**
  String get pickupConfirmationTitle;

  /// No description provided for @orderPickedUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Order Picked Up!'**
  String get orderPickedUpTitle;

  /// No description provided for @orderPickedUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Please confirm that you have picked up the order.'**
  String get orderPickedUpSubtitle;

  /// No description provided for @confirmPickupButton.
  ///
  /// In en, this message translates to:
  /// **'Confirm Pickup'**
  String get confirmPickupButton;

  /// No description provided for @deliveryVerificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery Verification'**
  String get deliveryVerificationTitle;

  /// No description provided for @enterOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter OTP'**
  String get enterOtpTitle;

  /// No description provided for @enterOtpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask customer for the OTP to complete delivery'**
  String get enterOtpSubtitle;

  /// No description provided for @didntGetOtp.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get OTP?'**
  String get didntGetOtp;

  /// No description provided for @verifyDeliveryOtpButton.
  ///
  /// In en, this message translates to:
  /// **'Verify OTP'**
  String get verifyDeliveryOtpButton;

  /// No description provided for @cancelDeliveryAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel Delivery'**
  String get cancelDeliveryAction;

  /// No description provided for @otpLockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong attempts. Contact support.'**
  String get otpLockedMessage;

  /// No description provided for @contactSupportButton.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get contactSupportButton;

  /// No description provided for @deliverySuccessfulTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery Successful'**
  String get deliverySuccessfulTitle;

  /// No description provided for @orderDeliveredHeading.
  ///
  /// In en, this message translates to:
  /// **'Order Delivered!'**
  String get orderDeliveredHeading;

  /// No description provided for @orderDeliveredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Thank you for completing the delivery.'**
  String get orderDeliveredSubtitle;

  /// No description provided for @earnedLabel.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get earnedLabel;

  /// No description provided for @backToDashboardButton.
  ///
  /// In en, this message translates to:
  /// **'Back to Dashboard'**
  String get backToDashboardButton;

  /// No description provided for @orderHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Order History'**
  String get orderHistoryTitle;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @helpAndSupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpAndSupportTitle;

  /// No description provided for @logOutAction.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logOutAction;

  /// No description provided for @logOutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out from the app?'**
  String get logOutConfirmBody;

  /// No description provided for @yesLogOutButton.
  ///
  /// In en, this message translates to:
  /// **'Yes, Log Out'**
  String get yesLogOutButton;

  /// No description provided for @safetyBannerText.
  ///
  /// In en, this message translates to:
  /// **'Your safety is our priority. Please follow traffic rules and deliver safely.'**
  String get safetyBannerText;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
