class WishlistItem {
  WishlistItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      title = json['title'] as String,
      productKey = json['product_key'] as String?,
      productId = (json['product_id'] as num?)?.toInt(),
      hasProductReference = json.containsKey('product_id'),
      price = json['price'] as int,
      condition = json['condition'] as String,
      imageUrl = json['image_url'] as String?;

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
  WishlistResult.fromJson(Map<String, dynamic> json)
    : items = (json['results'] as List)
          .map((item) => WishlistItem.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      total =
          (json['count'] as num?)?.toInt() ?? (json['results'] as List).length,
      hasPrevious = json['previous'] != null,
      hasNext = json['next'] != null;

  final List<WishlistItem> items;
  final int total;
  final bool hasPrevious;
  final bool hasNext;
}
