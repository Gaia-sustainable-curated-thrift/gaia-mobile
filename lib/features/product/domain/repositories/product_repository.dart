import '../entities/listing_photo.dart';
import '../entities/product.dart';
import '../entities/product_category.dart';

/// Yang dibutuhkan layar Product dari lapisan data, tanpa tahu soal HTTP,
/// cache, atau JSON. Halaman dan controller bergantung pada interface ini;
/// [ProductApi] adalah implementasi aslinya dan tes bisa memakai versi sederhana.
abstract interface class ProductRepository {
  /// Semua produk yang tersedia.
  Future<List<Product>> fetchProducts();

  /// Beberapa produk terbaru (satu halaman kecil dari server).
  Future<List<Product>> fetchNewest({int limit = 4});

  /// Pencarian dan filter yang dikerjakan server.
  Future<List<Product>> searchProducts({
    String query,
    Set<String> departments,
    Set<String> conditions,
    int? minPrice,
    int? maxPrice,
    String? ordering,
  });

  /// Seluruh katalog; kalau offline, memakai salinan terakhir yang tersimpan.
  Future<({List<Product> products, bool offline})> fetchCatalog();

  Future<Product> fetchProduct(int id);

  Future<List<ProductCategory>> fetchCategories();

  Future<Product> createListing({
    required String token,
    required int category,
    required String title,
    required String condition,
    required int price,
    required List<ListingPhoto> photos,
  });

  Future<void> updateListing({
    required int id,
    required String token,
    required String title,
    required int category,
    required String condition,
    required int price,
  });

  Future<void> deleteListing(int id, String token);
}
