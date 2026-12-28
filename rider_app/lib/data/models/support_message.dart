// @req FR-SUP-01 @req FR-HELP-03
enum MessageSender { rider, admin }

class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.sender,
    required this.body,
    required this.createdAt,
    this.orderId,
    this.isPending = false,
  });

  final String id;
  final MessageSender sender;
  final String body;
  final DateTime createdAt;
  final String? orderId;
  final bool isPending;
}

class FaqItem {
  const FaqItem({
    required this.id,
    required this.question,
    required this.answer,
  });

  final String id;
  final String question;
  final String answer;
}
