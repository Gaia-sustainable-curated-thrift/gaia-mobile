import 'package:image_picker/image_picker.dart';

import '../models/product.dart';
import '../models/product_category.dart';

/// What the Product screens need from "the data layer", with no mention of
/// HTTP, caching or JSON. Pages and controllers depend on this interface;
/// [ProductApi] is the real implementation, and tests can supply a simple
/// in-memory one.
abstract interface class ProductRepository {
  /// Every available product.
  Future<List<Product>> fetchProducts();

  /// The newest few products (one small page from the server).
  Future<List<Product>> fetchNewest({int limit = 4});

  /// Server-side search and filtering.
  Future<List<Product>> searchProducts({
    String query,
    Set<String> departments,
    Set<String> conditions,
    int? minPrice,
    int? maxPrice,
    String? ordering,
  });

  /// The full catalog, falling back to the last saved copy when offline.
  Future<({List<Product> products, bool offline})> fetchCatalog();

  Future<Product> fetchProduct(int id);

  Future<List<ProductCategory>> fetchCategories();

  Future<Product> createListing({
    required String token,
    required int category,
    required String title,
    required String condition,
    required int price,
    required List<XFile> photos,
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
