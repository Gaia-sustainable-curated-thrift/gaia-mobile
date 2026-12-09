class WishlistItem {
  const WishlistItem({
    required this.id,
    required this.title,
    required this.price,
    required this.condition,
    this.productKey,
    this.productId,
    this.hasProductReference = false,
    this.imageUrl,
  });

  final int id;
  final String title;
  final String? productKey;
  final int? productId;
  final bool hasProductReference;
  final int price;
  final String condition;
  final String? imageUrl;

  String get formattedPrice =>
      'Rp${price.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (match) => '${match[1]}.')}';
}

class WishlistResult {
  const WishlistResult({
    required this.items,
    required this.total,
    required this.hasPrevious,
    required this.hasNext,
  });

  final List<WishlistItem> items;
  final int total;
  final bool hasPrevious;
  final bool hasNext;
}
