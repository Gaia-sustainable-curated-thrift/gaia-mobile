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
}
