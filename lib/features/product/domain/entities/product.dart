class Product {
  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.condition,
    required this.categoryName,
    required this.sellerName,
    required this.imageUrl,
    this.createdAt,
    this.department,
    this.sellerAverageRating,
    this.sellerReviewCount,
    this.wishlistCount,
    this.categoryId,
    this.slug,
    this.status = 'available',
  });

  final int id;
  final String title;
  final String description;
  final int price;
  final String condition;
  final String categoryName;
  final String sellerName;
  final String? imageUrl;
  final DateTime? createdAt;
  final String? department;
  final double? sellerAverageRating;
  final int? sellerReviewCount;
  final int? wishlistCount;
  final int? categoryId;
  final String? slug;
  final String status;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as int,
    title: json['title'] as String? ?? 'Untitled product',
    description: json['description'] as String? ?? '',
    price: (json['price'] as num?)?.toInt() ?? 0,
    condition: json['condition'] as String? ?? 'good',
    categoryName: json['category_name'] as String? ?? 'Uncategorized',
    sellerName: json['seller_name'] as String? ?? 'GAIA seller',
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

  Map<String, dynamic> toCatalogJson() => {
    'id': id,
    'title': title,
    'description': description,
    'price': price,
    'condition': condition,
    'category': categoryId,
    'category_name': categoryName,
    'seller_name': sellerName,
    'image_url': imageUrl,
    'created_at': createdAt?.toIso8601String(),
    'department': department,
    'slug': slug,
    'status': status,
  };
}
