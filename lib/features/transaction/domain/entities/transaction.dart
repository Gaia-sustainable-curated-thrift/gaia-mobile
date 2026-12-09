class Transaction {
  const Transaction({
    required this.id,
    required this.number,
    required this.date,
    required this.status,
    required this.title,
    required this.condition,
    required this.image,
    required this.subtotal,
    required this.shipping,
    required this.total,
    required this.paymentMethod,
    this.expiresAt,
    this.courier = '',
    this.trackingNumber = '',
    this.statusNote = '',
    this.productId,
    this.recipient = '',
    this.phone = '',
    this.address = '',
    this.canChatSeller = false,
    this.canReview = false,
    this.canCancel = false,
    this.canComplete = false,
  });

  final int id;
  final String number;
  final DateTime? date;
  final String status;
  final String title;
  final String condition;
  final String image;
  final int subtotal;
  final int shipping;
  final int total;
  final String paymentMethod;
  final DateTime? expiresAt;
  final String courier;
  final String trackingNumber;
  final String statusNote;
  final int? productId;
  final String recipient, phone, address;
  final bool canChatSeller, canReview;
  final bool canCancel, canComplete;
}

enum BuyerOrderAction { cancel, complete }
