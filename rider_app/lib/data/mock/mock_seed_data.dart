import 'package:rider_app/core/config/app_config.dart';
import 'package:rider_app/data/models/notification_item.dart';
import 'package:rider_app/data/models/order.dart';
import 'package:rider_app/data/models/rider.dart';
import 'package:rider_app/data/models/support_message.dart';

// @req FR-PROF-01 @req FR-HIST-01 @req FR-HELP-03
class MockSeedData {
  const MockSeedData._();

  static const RiderProfile rider = RiderProfile(
    id: 'rider-101',
    name: 'Rohit Kumar',
    mobileNumber: '+91 98765 43210',
    vehicleType: 'Scooter',
    vehicleModel: 'Hero Electric Optima CX',
    vehicleRegNumber: 'RJ14 AB 1234',
    isEv: true,
    isVerified: true,
    accountStatus: AccountStatus.active,
  );

  static EarningsBreakdown _calcEarnings(
    AppConfig config,
    double dropDistanceKm, {
    double adjustment = 0.0,
    String? adjustmentReason,
  }) {
    final distancePay =
        ((dropDistanceKm * config.perKmRate) * 100).round() / 100.0;
    return EarningsBreakdown(
      baseFare: config.baseFare,
      distancePay: distancePay,
      adjustment: adjustment,
      adjustmentReason: adjustmentReason,
    );
  }

  static List<Order> initialHeldOrders(DateTime nowUtc, AppConfig config) {
    return [
      Order(
        id: 'ord-1035',
        displayNumber: '#1035',
        status: OrderStatus.assigned,
        customerName: 'Rahul Sharma',
        locality: 'Vaishali Nagar, Jaipur',
        deliveryAddress:
            'Building A-12, 2nd Floor, Vaishali Nagar, Jaipur, Rajasthan 302021',
        items: const [
          OrderItem(id: 'i1', name: 'Veg Momos', quantity: 2, unitPrice: 50),
          OrderItem(id: 'i2', name: 'Paneer Momos', quantity: 1, unitPrice: 80),
          OrderItem(
            id: 'i3',
            name: 'Schezwan Momos',
            quantity: 1,
            unitPrice: 70,
          ),
        ],
        subtotal: 250,
        deliveryCharge: 20,
        totalAmount: 270,
        paymentType: PaymentType.online,
        pickupDistanceKm: 2.4,
        pickupEtaMin: 8,
        dropDistanceKm: 2.6,
        dropEtaMin: 10,
        earnings: _calcEarnings(config, 2.6),
        createdAt: nowUtc.subtract(const Duration(minutes: 10)),
        assignedAt: nowUtc.subtract(const Duration(minutes: 2)),
        riderSlot: 1,
      ),
      Order(
        id: 'ord-1036',
        displayNumber: '#1036',
        status: OrderStatus.assigned,
        customerName: 'Neha Gupta',
        locality: 'Nirman Nagar, Jaipur',
        deliveryAddress:
            'Plot 42, Lane 3, Nirman Nagar, Jaipur, Rajasthan 302019',
        items: const [
          OrderItem(
            id: 'i4',
            name: 'Paneer Tikka Roll',
            quantity: 1,
            unitPrice: 140,
          ),
          OrderItem(id: 'i5', name: 'Cold Coffee', quantity: 1, unitPrice: 70),
        ],
        subtotal: 210,
        deliveryCharge: 20,
        totalAmount: 230,
        paymentType: PaymentType.cod,
        codAmount: 230,
        pickupDistanceKm: 2.4,
        pickupEtaMin: 8,
        dropDistanceKm: 3.1,
        dropEtaMin: 12,
        earnings: _calcEarnings(config, 3.1),
        createdAt: nowUtc.subtract(const Duration(minutes: 7)),
        assignedAt: nowUtc.subtract(const Duration(minutes: 1)),
        riderSlot: 2,
      ),
      // ord-1037: Accepted — Slot 1 (ready to navigate to restaurant)
      Order(
        id: 'ord-1037',
        displayNumber: '#1037',
        status: OrderStatus.accepted,
        customerName: 'Amit Singh',
        locality: 'Malviya Nagar, Jaipur',
        deliveryAddress:
            'House 88, Main Road, Malviya Nagar, Jaipur, Rajasthan 302017',
        items: const [
          OrderItem(id: 'i6', name: 'Butter Chicken', quantity: 1, unitPrice: 220),
          OrderItem(id: 'i7', name: 'Garlic Naan', quantity: 2, unitPrice: 40),
        ],
        subtotal: 300,
        deliveryCharge: 20,
        totalAmount: 320,
        paymentType: PaymentType.online,
        pickupDistanceKm: 1.8,
        pickupEtaMin: 6,
        dropDistanceKm: 2.9,
        dropEtaMin: 11,
        earnings: _calcEarnings(config, 2.9),
        createdAt: nowUtc.subtract(const Duration(minutes: 25)),
        assignedAt: nowUtc.subtract(const Duration(minutes: 20)),
        acceptedAt: nowUtc.subtract(const Duration(minutes: 15)),
        riderSlot: 1,
      ),
      // ord-1038: Reached Restaurant — Slot 2 (ready to confirm pickup)
      Order(
        id: 'ord-1038',
        displayNumber: '#1038',
        status: OrderStatus.reachedRestaurant,
        customerName: 'Sneha Reddy',
        locality: 'Jagatpura, Jaipur',
        deliveryAddress:
            'Flat 201, Rose Apartment, Jagatpura, Jaipur, Rajasthan 302017',
        items: const [
          OrderItem(id: 'i8', name: 'Paneer Butter Masala', quantity: 1, unitPrice: 180),
          OrderItem(id: 'i9', name: 'Jeera Rice', quantity: 1, unitPrice: 90),
        ],
        subtotal: 270,
        deliveryCharge: 25,
        totalAmount: 295,
        paymentType: PaymentType.cod,
        codAmount: 295,
        pickupDistanceKm: 2.1,
        pickupEtaMin: 7,
        dropDistanceKm: 3.4,
        dropEtaMin: 14,
        earnings: _calcEarnings(config, 3.4),
        createdAt: nowUtc.subtract(const Duration(minutes: 18)),
        assignedAt: nowUtc.subtract(const Duration(minutes: 15)),
        acceptedAt: nowUtc.subtract(const Duration(minutes: 10)),
        reachedRestaurantAt: nowUtc.subtract(const Duration(minutes: 5)),
        riderSlot: 2,
      ),
      // ord-1039: Picked Up — Slot 1 (ready to navigate to customer)
      Order(
        id: 'ord-1039',
        displayNumber: '#1039',
        status: OrderStatus.pickedUp,
        customerName: 'Rajesh Verma',
        locality: 'Mansarovar, Jaipur',
        deliveryAddress:
            'Plot 15, Sector 10, Mansarovar, Jaipur, Rajasthan 302020',
        items: const [
          OrderItem(id: 'i10', name: 'Veg Burger', quantity: 2, unitPrice: 90),
          OrderItem(id: 'i11', name: 'French Fries', quantity: 1, unitPrice: 60),
          OrderItem(id: 'i12', name: 'Cold Drink', quantity: 2, unitPrice: 40),
        ],
        subtotal: 320,
        deliveryCharge: 20,
        totalAmount: 340,
        paymentType: PaymentType.online,
        pickupDistanceKm: 1.5,
        pickupEtaMin: 5,
        dropDistanceKm: 2.2,
        dropEtaMin: 9,
        earnings: _calcEarnings(config, 2.2),
        createdAt: nowUtc.subtract(const Duration(minutes: 12)),
        assignedAt: nowUtc.subtract(const Duration(minutes: 10)),
        acceptedAt: nowUtc.subtract(const Duration(minutes: 8)),
        reachedRestaurantAt: nowUtc.subtract(const Duration(minutes: 6)),
        pickedUpAt: nowUtc.subtract(const Duration(minutes: 4)),
        riderSlot: 1,
        deliverySeq: 1,
      ),
      // ord-1040: Reached Customer — Slot 2 (ready to enter delivery OTP)
      Order(
        id: 'ord-1040',
        displayNumber: '#1040',
        status: OrderStatus.reachedCustomer,
        customerName: 'Pooja Agarwal',
        locality: 'C-Scheme, Jaipur',
        deliveryAddress:
            'Shop 7, Ashok Marg, C-Scheme, Jaipur, Rajasthan 302001',
        items: const [
          OrderItem(id: 'i13', name: 'Masala Dosa', quantity: 1, unitPrice: 120),
          OrderItem(id: 'i14', name: 'Filter Coffee', quantity: 2, unitPrice: 35),
        ],
        subtotal: 190,
        deliveryCharge: 20,
        totalAmount: 210,
        paymentType: PaymentType.cod,
        codAmount: 210,
        pickupDistanceKm: 1.3,
        pickupEtaMin: 4,
        dropDistanceKm: 1.8,
        dropEtaMin: 7,
        earnings: _calcEarnings(config, 1.8),
        createdAt: nowUtc.subtract(const Duration(minutes: 9)),
        assignedAt: nowUtc.subtract(const Duration(minutes: 8)),
        acceptedAt: nowUtc.subtract(const Duration(minutes: 6)),
        reachedRestaurantAt: nowUtc.subtract(const Duration(minutes: 5)),
        pickedUpAt: nowUtc.subtract(const Duration(minutes: 3)),
        reachedCustomerAt: nowUtc.subtract(const Duration(minutes: 1)),
        riderSlot: 2,
        deliverySeq: 2,
      ),
    ];
  }

  static List<Order> initialHistoryOrders(DateTime nowUtc, AppConfig config) {
    final todayMorning = nowUtc.subtract(const Duration(hours: 2));
    final todayEarly = nowUtc.subtract(const Duration(hours: 4));
    final yesterday1 = nowUtc.subtract(const Duration(days: 1, hours: 2));
    final yesterday2 = nowUtc.subtract(const Duration(days: 1, hours: 4));
    final threeDaysAgo = nowUtc.subtract(const Duration(days: 3, hours: 3));
    final tenDaysAgo = nowUtc.subtract(const Duration(days: 10, hours: 5));

    return [
      Order(
        id: 'ord-1034',
        displayNumber: '#1034',
        status: OrderStatus.delivered,
        customerName: 'Ankit Verma',
        locality: 'Nirman Nagar, Jaipur',
        deliveryAddress: '18, Kings Road, Nirman Nagar, Jaipur, Rajasthan 302019',
        items: const [
          OrderItem(id: 'h1', name: 'Masala Chai', quantity: 2, unitPrice: 30),
          OrderItem(id: 'h2', name: 'Cheese Maggi', quantity: 1, unitPrice: 80),
        ],
        subtotal: 140,
        deliveryCharge: 20,
        totalAmount: 160,
        paymentType: PaymentType.online,
        pickupDistanceKm: 1.5,
        pickupEtaMin: 6,
        dropDistanceKm: 3.1,
        dropEtaMin: 15,
        earnings: _calcEarnings(config, 3.1),
        createdAt: todayMorning.subtract(const Duration(minutes: 30)),
        assignedAt: todayMorning.subtract(const Duration(minutes: 25)),
        pickedUpAt: todayMorning.subtract(const Duration(minutes: 15)),
        deliveredAt: todayMorning,
      ),
      Order(
        id: 'ord-1031',
        displayNumber: '#1031',
        status: OrderStatus.delivered,
        customerName: 'Priya Mehta',
        locality: 'Vaishali Nagar, Jaipur',
        deliveryAddress: 'B-44, Amrapali Marg, Vaishali Nagar, Jaipur 302021',
        items: const [
          OrderItem(id: 'h3', name: 'Club Sandwich', quantity: 2, unitPrice: 110),
        ],
        subtotal: 220,
        deliveryCharge: 20,
        totalAmount: 240,
        paymentType: PaymentType.cod,
        codAmount: 240,
        cashCollected: true,
        pickupDistanceKm: 1.2,
        pickupEtaMin: 5,
        dropDistanceKm: 2.0,
        dropEtaMin: 10,
        earnings: _calcEarnings(config, 2.0),
        createdAt: todayEarly.subtract(const Duration(minutes: 25)),
        assignedAt: todayEarly.subtract(const Duration(minutes: 20)),
        pickedUpAt: todayEarly.subtract(const Duration(minutes: 10)),
        deliveredAt: todayEarly,
      ),
      Order(
        id: 'ord-1033',
        displayNumber: '#1033',
        status: OrderStatus.delivered,
        customerName: 'Vikram Singh',
        locality: 'Jagatpura, Jaipur',
        deliveryAddress: 'Sector 7, Jagatpura, Jaipur, Rajasthan 302017',
        items: const [
          OrderItem(id: 'h4', name: 'Veg Thali', quantity: 1, unitPrice: 180),
        ],
        subtotal: 180,
        deliveryCharge: 25,
        totalAmount: 205,
        paymentType: PaymentType.online,
        pickupDistanceKm: 1.8,
        pickupEtaMin: 7,
        dropDistanceKm: 4.2,
        dropEtaMin: 18,
        earnings: _calcEarnings(config, 4.2),
        createdAt: yesterday1.subtract(const Duration(minutes: 35)),
        assignedAt: yesterday1.subtract(const Duration(minutes: 30)),
        pickedUpAt: yesterday1.subtract(const Duration(minutes: 18)),
        deliveredAt: yesterday1,
      ),
      Order(
        id: 'ord-1032',
        displayNumber: '#1032',
        status: OrderStatus.cancelled,
        customerName: 'Sonal Jain',
        locality: 'Mansarovar, Jaipur',
        deliveryAddress: 'Sector 5, Mansarovar, Jaipur, Rajasthan 302020',
        items: const [
          OrderItem(id: 'h5', name: 'Hakka Noodles', quantity: 1, unitPrice: 130),
        ],
        subtotal: 130,
        deliveryCharge: 20,
        totalAmount: 150,
        paymentType: PaymentType.online,
        pickupDistanceKm: 2.0,
        pickupEtaMin: 8,
        dropDistanceKm: 3.4,
        dropEtaMin: 14,
        earnings: const EarningsBreakdown(
          baseFare: 0,
          distancePay: 0,
          adjustment: 15,
          adjustmentReason: 'Wait payout: cancelled after reaching restaurant',
        ),
        createdAt: yesterday2.subtract(const Duration(minutes: 20)),
        assignedAt: yesterday2.subtract(const Duration(minutes: 15)),
        cancelledAt: yesterday2,
        cancelOrFailReason: 'Cancelled by customer after rider reached restaurant',
      ),
      Order(
        id: 'ord-1030',
        displayNumber: '#1030',
        status: OrderStatus.failed,
        customerName: 'Deepak Joshi',
        locality: 'Sodala, Jaipur',
        deliveryAddress: 'Hawa Sadak, Sodala, Jaipur, Rajasthan 302006',
        items: const [
          OrderItem(id: 'h6', name: 'Paneer Wrap', quantity: 2, unitPrice: 120),
        ],
        subtotal: 240,
        deliveryCharge: 20,
        totalAmount: 260,
        paymentType: PaymentType.cod,
        codAmount: 260,
        pickupDistanceKm: 1.6,
        pickupEtaMin: 6,
        dropDistanceKm: 2.8,
        dropEtaMin: 12,
        earnings: const EarningsBreakdown(
          baseFare: 0,
          distancePay: 0,
          adjustment: 25,
          adjustmentReason: 'Returned to restaurant (customer unreachable)',
        ),
        createdAt: threeDaysAgo.subtract(const Duration(minutes: 40)),
        assignedAt: threeDaysAgo.subtract(const Duration(minutes: 35)),
        pickedUpAt: threeDaysAgo.subtract(const Duration(minutes: 20)),
        failedAt: threeDaysAgo,
        cancelOrFailReason: 'Customer unreachable — returned to restaurant',
      ),
      Order(
        id: 'ord-1028',
        displayNumber: '#1028',
        status: OrderStatus.delivered,
        customerName: 'Karan Malhotra',
        locality: 'C-Scheme, Jaipur',
        deliveryAddress: 'Ashok Marg, C-Scheme, Jaipur 302001',
        items: const [
          OrderItem(id: 'h7', name: 'Chole Bhature', quantity: 2, unitPrice: 110),
        ],
        subtotal: 220,
        deliveryCharge: 20,
        totalAmount: 240,
        paymentType: PaymentType.online,
        pickupDistanceKm: 1.9,
        pickupEtaMin: 8,
        dropDistanceKm: 3.6,
        dropEtaMin: 16,
        earnings: _calcEarnings(config, 3.6),
        createdAt: tenDaysAgo.subtract(const Duration(minutes: 30)),
        assignedAt: tenDaysAgo.subtract(const Duration(minutes: 25)),
        pickedUpAt: tenDaysAgo.subtract(const Duration(minutes: 16)),
        deliveredAt: tenDaysAgo,
      ),
    ];
  }

  static List<NotificationItem> initialNotifications(DateTime nowUtc) {
    return [
      NotificationItem(
        id: 'n1',
        type: NotificationType.assignment,
        title: 'New order assigned (#1035)',
        body: 'Pickup at Vaishnavi Cafe & Restaurant (2.4 km away).',
        createdAt: nowUtc.subtract(const Duration(minutes: 2)),
        orderId: 'ord-1035',
        isRead: false,
      ),
      NotificationItem(
        id: 'n2',
        type: NotificationType.supportReply,
        title: 'Support replied',
        body: 'Hi Rohit, your payout adjustment for #1032 has been approved.',
        createdAt: nowUtc.subtract(const Duration(hours: 1)),
        isRead: false,
      ),
      NotificationItem(
        id: 'n3',
        type: NotificationType.cancelRequestDecision,
        title: 'Cancel request approved (#1030)',
        body: 'Admin marked order #1030 as Failed with ₹25 adjustment.',
        createdAt: nowUtc.subtract(const Duration(days: 3)),
        orderId: 'ord-1030',
        isRead: true,
      ),
      NotificationItem(
        id: 'n4',
        type: NotificationType.cancelled,
        title: 'Order #1032 cancelled',
        body: 'Cancelled by customer. Admin added a ₹15 payout adjustment.',
        createdAt: nowUtc.subtract(const Duration(days: 1)),
        orderId: 'ord-1032',
        isRead: true,
      ),
      NotificationItem(
        id: 'n5',
        type: NotificationType.unassigned,
        title: 'Order #1027 reassigned',
        body: 'Admin reassigned #1027 to another delivery partner.',
        createdAt: nowUtc.subtract(const Duration(days: 4)),
        isRead: true,
      ),
    ];
  }

  static List<SupportMessage> initialMessages(DateTime nowUtc) {
    return [
      SupportMessage(
        id: 'm1',
        sender: MessageSender.admin,
        body:
            'Hello Rohit! Welcome to Vaishnavi Cafe Partner Support. Let us know if you need help with an order.',
        createdAt: nowUtc.subtract(const Duration(hours: 2)),
      ),
      SupportMessage(
        id: 'm2',
        sender: MessageSender.rider,
        body: 'Customer for #1032 cancelled after I reached the restaurant.',
        createdAt: nowUtc.subtract(const Duration(hours: 1, minutes: 10)),
        orderId: 'ord-1032',
      ),
      SupportMessage(
        id: 'm3',
        sender: MessageSender.admin,
        body:
            'Thanks for reporting. We have added a ₹15 wait payout adjustment to #1032.',
        createdAt: nowUtc.subtract(const Duration(hours: 1)),
        orderId: 'ord-1032',
      ),
    ];
  }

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
