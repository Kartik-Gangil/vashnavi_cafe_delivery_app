// @req NFR-NOTIF-01 @req FR-NOTIF-01
enum NotificationType {
  assignment,
  cancelled,
  unassigned,
  supportReply,
  cancelRequestDecision,
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.orderId,
    this.isRead = false,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? orderId;
  final bool isRead;

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      type: type,
      title: title,
      body: body,
      createdAt: createdAt,
      orderId: orderId,
      isRead: isRead ?? this.isRead,
    );
  }
}
