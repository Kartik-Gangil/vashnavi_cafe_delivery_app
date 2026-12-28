// @req SRS-8.5 @req FR-AUTH-03 @req FR-OTP-01 @req FR-RCANCEL-02
class OrderConstants {
  const OrderConstants._();

  static const int loginOtpLength = 6;
  static const int deliveryOtpLength = 4;
  static const int mobileDigitsLength = 10;
  static const String indiaCountryCode = '+91';
  static const int cancelNoteMaxLength = 300;
  static const int chatMessageMaxLength = 1000;
  static const int pollingFallbackSec = 15;
}
