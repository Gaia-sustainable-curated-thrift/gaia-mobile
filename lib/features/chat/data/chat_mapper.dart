import '../domain/entities/chat.dart';

/// Mengubah JSON dari Django menjadi entitas chat.
class ChatMapper {
  static ChatProduct? product(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return ChatProduct(
      id: json['id'] as int,
      title: json['title'] as String? ?? 'Produk',
      price: (json['price'] as num?)?.toInt() ?? 0,
      imageUrl: json['image'] as String?,
    );
  }

  static Conversation conversation(Map<String, dynamic> json) => Conversation(
    id: json['id'] as int,
    kind: json['kind'] as String? ?? 'product',
    title: json['title'] as String? ?? 'Chat',
    initials: json['initials'] as String? ?? '?',
    preview: json['preview'] as String? ?? '',
    lastAt: _parseTime(json['last_at']),
    unread: (json['unread'] as num?)?.toInt() ?? 0,
    role: json['role'] as String? ?? 'buyer',
    canOffer: json['can_offer'] as bool? ?? false,
    product: product(json['product']),
    orderNumber: json['order_number'] as String?,
  );

  static ChatMessage message(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] as int,
    kind: json['kind'] as String? ?? 'text',
    body: json['body'] as String? ?? '',
    mine: json['mine'] as bool? ?? false,
    read: json['read'] as bool? ?? false,
    createdAt: _parseTime(json['created_at']),
    sender: json['sender'] as String?,
    imageUrl: json['image'] as String?,
    offerPrice: (json['offer_price'] as num?)?.toInt(),
    offerStatus: json['offer_status'] as String?,
    product: product(json['product']),
  );

  static DateTime _parseTime(Object? value) =>
      DateTime.tryParse(value as String? ?? '')?.toLocal() ?? DateTime.now();
}
