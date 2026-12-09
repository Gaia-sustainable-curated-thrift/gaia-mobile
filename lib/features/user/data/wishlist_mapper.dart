import '../domain/entities/wishlist_item.dart';

/// Mengubah JSON wishlist dari Django menjadi entitas.
class WishlistMapper {
  static WishlistItem item(Map<String, dynamic> json) => WishlistItem(
    id: json['id'] as int,
    title: json['title'] as String,
    productKey: json['product_key'] as String?,
    productId: (json['product_id'] as num?)?.toInt(),
    hasProductReference: json.containsKey('product_id'),
    price: json['price'] as int,
    condition: json['condition'] as String,
    imageUrl: json['image_url'] as String?,
  );

  static WishlistResult result(Map<String, dynamic> json) {
    final rows = json['results'] as List;
    return WishlistResult(
      items: rows
          .map((row) => item(row as Map<String, dynamic>))
          .toList(growable: false),
      total: (json['count'] as num?)?.toInt() ?? rows.length,
      hasPrevious: json['previous'] != null,
      hasNext: json['next'] != null,
    );
  }
}
