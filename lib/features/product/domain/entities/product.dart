/// Satu produk (listing) dari katalog. Entitas ini murni data: cara membacanya
/// dari JSON ada di `data/product_mapper.dart`.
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
    this.checkoutPrice,
    this.createdAt,
    this.department,
    this.sellerAverageRating,
    this.sellerId,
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
  final int? checkoutPrice;
  final String condition;
  final String categoryName;
  final String sellerName;
  final int? sellerId;
  final String? imageUrl;
  final DateTime? createdAt;
  final String? department;
  final double? sellerAverageRating;
  final int? sellerReviewCount;
  final int? wishlistCount;
  final int? categoryId;
  final String? slug;
  final String status;
}

extension ProductOrdering on Iterable<Product> {
  /// Urutan "terbaru dulu". Kalau tanggal dibuat sama (atau kosong), ID yang
  /// lebih besar dianggap lebih baru. Mengembalikan salinan, daftar asli tidak berubah.
  List<Product> newestFirst() {
    final epoch = DateTime(1970);
    return [...this]..sort((a, b) {
      final byDate = (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
  }
}
