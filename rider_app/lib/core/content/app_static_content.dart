import 'package:rider_app/data/models/support_message.dart';

/// Static in-app help, FAQ, and legal document content (non-mock).
class AppStaticContent {
  const AppStaticContent._();

  static const List<FaqItem> faqs = [
    FaqItem(
      id: 'faq1',
      question: 'How do I accept or reject an assigned order?',
      answer:
          'Open Assigned Orders from the Orders tab or Dashboard, review the pickup distance and payout details, and tap Accept Order or Reject Order.',
    ),
    FaqItem(
      id: 'faq2',
      question: 'How do stacked (2-order) deliveries work?',
      answer:
          'You may hold up to 2 orders before pickup. Confirm arrival once at the restaurant, verify and pick up each order, then deliver Stop 1 before Stop 2. You can swap the stop order until you arrive at Stop 1.',
    ),
    FaqItem(
      id: 'faq3',
      question: 'What if the customer does not have the 4-digit Delivery OTP?',
      answer:
          'Tap Resend OTP to nudge the customer app. After 5 incorrect attempts the order locks; tap Contact Support so Admin can verify and override.',
    ),
    FaqItem(
      id: 'faq4',
      question: 'How are my delivery earnings calculated?',
      answer:
          'Each delivery earns the configured Base Fare plus Per-Km Rate multiplied by the restaurant-to-customer route distance, plus any Admin payout adjustment.',
    ),
    FaqItem(
      id: 'faq5',
      question: 'What if I have an emergency or vehicle breakdown mid-delivery?',
      answer:
          'Tap Cancel Delivery in the order quick actions to send a cancel request to Admin, or tap SOS in Help & Support to alert Admin and call 112.',
    ),
  ];

  static const String termsAndConditionsText = '''
Vaishnavi Cafe Delivery Partner — Terms & Conditions (v1.0)

1. Partner Engagement
You operate as an authorized delivery partner for Vaishnavi Cafe & Restaurant. Accounts are created and verified solely by the restaurant administrator.

2. Order Acceptance & Fulfillment
Assigned orders may be accepted or rejected prior to acceptance. Once accepted, deliveries must follow the sequential status flow and require a valid 4-digit customer Delivery OTP for completion.

3. Cash on Delivery (COD)
For COD orders, you must collect the exact cash amount shown in the app before completing verification and settle collected cash with the restaurant administrator.

4. Location & Privacy
Location is collected only while your status is Online (and in the background during active deliveries) to support dispatch, live customer tracking after pickup, and safety alerts.

5. Support & Grievances
For assistance or disputes, contact support via the Help & Support hub inside the app.
''';

  static const String privacyPolicyText = '''
Vaishnavi Cafe Delivery Partner — Privacy Policy (v1.0)

Data Collected:
• Rider identity (name, registered +91 mobile number, vehicle details, photo).
• Location pings collected strictly while Online (stored in database only during active deliveries; retained for 1 year).
• Delivery logs, call audit records, COD cash settlement records, and support messages.

Customer Privacy:
• Customer phone numbers are revealed only when initiating an active-delivery call, are never stored locally on your device, and are hidden in Order History.

Contact:
• Support Email: support@vaishnavicafe.com
''';
}
