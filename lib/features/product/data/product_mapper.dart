import '../domain/entities/product.dart';
import '../domain/entities/product_category.dart';

/// Penerjemah antara JSON (dari API Django atau cache di perangkat) dan
/// entitas domain. Letaknya di lapisan data supaya entitas tidak perlu tahu
/// format JSON apa pun.
abstract final class ProductMapper {
  /// JSON dari API (atau cache) -> [Product]. Field yang kosong diberi nilai
  /// bawaan supaya satu data yang cacat tidak merusak seluruh daftar.
  static Product fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as int,
    title: json['title'] as String? ?? 'Untitled product',
    description: json['description'] as String? ?? '',
    price: (json['price'] as num?)?.toInt() ?? 0,
    checkoutPrice: (json['checkout_price'] as num?)?.toInt(),
    condition: json['condition'] as String? ?? 'good',
    categoryName: json['category_name'] as String? ?? 'Uncategorized',
    sellerName: json['seller_name'] as String? ?? 'GAIA seller',
    sellerId: (json['seller_id'] as num?)?.toInt(),
    imageUrl: json['image_url'] as String?,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    department: json['department'] as String?,
    sellerAverageRating: (json['seller_average_rating'] as num?)?.toDouble(),
    sellerReviewCount: (json['seller_review_count'] as num?)?.toInt(),
    wishlistCount: (json['wishlist_count'] as num?)?.toInt(),
    categoryId: (json['category'] as num?)?.toInt(),
    slug: json['slug'] as String?,
    status: json['status'] as String? ?? 'available',
  );

  /// [Product] -> JSON untuk cache katalog. Bentuknya sama dengan JSON API,
  /// jadi bisa dibaca lagi dengan [fromJson].
  static Map<String, dynamic> toCatalogJson(Product product) => {
    'id': product.id,
    'title': product.title,
    'description': product.description,
    'price': product.price,
    'condition': product.condition,
    'category': product.categoryId,
    'category_name': product.categoryName,
    'seller_name': product.sellerName,
    'image_url': product.imageUrl,
    'created_at': product.createdAt?.toIso8601String(),
    'department': product.department,
    'slug': product.slug,
    'status': product.status,
  };

  static ProductCategory categoryFromJson(Map<String, dynamic> json) =>
      ProductCategory(
        id: json['id'] as int,
        name: json['name'] as String,
        department: json['department'] as String,
      );
}
