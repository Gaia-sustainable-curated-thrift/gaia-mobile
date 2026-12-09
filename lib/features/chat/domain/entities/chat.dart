/// Kartu produk yang menempel di chat atau pesan.
class ChatProduct {
  const ChatProduct({
    required this.id,
    required this.title,
    required this.price,
    this.imageUrl,
  });

  final int id;
  final String title;
  final int price;
  final String? imageUrl;

  static ChatProduct? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return ChatProduct(
      id: json['id'] as int,
      title: json['title'] as String? ?? 'Produk',
      price: (json['price'] as num?)?.toInt() ?? 0,
      imageUrl: json['image'] as String?,
    );
  }
}

/// Satu baris inbox dari `GET /api/chat/conversations/`.
class Conversation {
  const Conversation({
    required this.id,
    required this.kind,
    required this.title,
    required this.initials,
    required this.preview,
    required this.lastAt,
    required this.unread,
    this.role = 'buyer',
    this.canOffer = false,
    this.product,
    this.orderNumber,
  });

  final int id;

  /// `product`, `order`, atau `support` (Gaia Care).
  final String kind;
  final String title;
  final String initials;
  final String preview;
  final DateTime lastAt;
  final int unread;

  /// Peran user yang login di chat ini: `buyer` atau `seller`.
  final String role;

  /// Boleh mengajukan penawaran harga (buyer di chat produk yang masih dijual).
  final bool canOffer;
  final ChatProduct? product;
  final String? orderNumber;

  bool get isSeller => role == 'seller';

  /// Label kecil di bawah judul: nama produk, nomor pesanan, atau bantuan.
  String get subject => switch (kind) {
        'order' => 'Pesanan #${orderNumber ?? ''}',
        'support' => 'Bantuan Gaia Care',
        _ => product?.title ?? 'Produk tidak tersedia',
      };

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
        id: json['id'] as int,
        kind: json['kind'] as String? ?? 'product',
        title: json['title'] as String? ?? 'Chat',
        initials: json['initials'] as String? ?? '?',
        preview: json['preview'] as String? ?? '',
        lastAt: _parseTime(json['last_at']),
        unread: (json['unread'] as num?)?.toInt() ?? 0,
        role: json['role'] as String? ?? 'buyer',
        canOffer: json['can_offer'] as bool? ?? false,
        product: ChatProduct.fromJson(json['product']),
        orderNumber: json['order_number'] as String?,
      );
}

/// Satu pesan dari `GET /api/chat/conversations/<id>/messages/`.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.kind,
    required this.body,
    required this.mine,
    required this.read,
    required this.createdAt,
    this.sender,
    this.imageUrl,
    this.offerPrice,
    this.offerStatus,
    this.product,
  });

  final int id;

  /// `text`, `image`, `offer`, `product`, atau `system`.
  final String kind;
  final String body;
  final bool mine;
  final bool read;
  final DateTime createdAt;
  final String? sender;
  final String? imageUrl;
  final int? offerPrice;

  /// `pending`, `accepted`, atau `declined` (khusus pesan offer).
  final String? offerStatus;
  final ChatProduct? product;

  bool get isPendingOffer => kind == 'offer' && offerStatus == 'pending';

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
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
        product: ChatProduct.fromJson(json['product']),
      );
}

DateTime _parseTime(Object? value) =>
    DateTime.tryParse(value as String? ?? '')?.toLocal() ?? DateTime.now();
