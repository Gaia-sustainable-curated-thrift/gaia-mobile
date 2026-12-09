import 'package:gaia_mobile/features/product/domain/entities/listing_photo.dart';
import 'package:gaia_mobile/features/product/domain/entities/product.dart';
import 'package:gaia_mobile/features/product/domain/entities/product_category.dart';
import 'package:gaia_mobile/features/product/domain/repositories/product_repository.dart';

/// A ProductRepository that keeps everything in memory. It does not extend
/// ProductApi, which proves the screens depend only on the interface.
class InMemoryProductRepository implements ProductRepository {
  InMemoryProductRepository(List<Product> products)
    : _products = List.of(products);

  final List<Product> _products;
  int fetchNewestCalls = 0;

  @override
  Future<List<Product>> fetchProducts() async => List.of(_products);

  @override
  Future<List<Product>> fetchNewest({int limit = 4}) async {
    fetchNewestCalls++;
    return _products.take(limit).toList();
  }

  @override
  Future<List<Product>> searchProducts({
    String query = '',
    Set<String> departments = const {},
    Set<String> conditions = const {},
    int? minPrice,
    int? maxPrice,
    String? ordering,
  }) async => _products
      .where(
        (p) =>
            p.title.toLowerCase().contains(query.toLowerCase()) &&
            (conditions.isEmpty || conditions.contains(p.condition)) &&
            (minPrice == null || p.price >= minPrice) &&
            (maxPrice == null || p.price <= maxPrice),
      )
      .toList();

  @override
  Future<({List<Product> products, bool offline})> fetchCatalog() async =>
      (products: List.of(_products), offline: false);

  @override
  Future<Product> fetchProduct(int id) async =>
      _products.firstWhere((p) => p.id == id);

  @override
  Future<List<ProductCategory>> fetchCategories() async => const [
    ProductCategory(id: 1, name: 'Tops', department: 'Women'),
  ];

  @override
  Future<Product> createListing({
    required String token,
    required int category,
    required String title,
    required String condition,
    required int price,
    required List<ListingPhoto> photos,
  }) async {
    final product = Product(
      id: _products.length + 1,
      title: title,
      description: '',
      price: price,
      condition: condition,
      categoryName: 'Tops',
      sellerName: 'me',
      imageUrl: null,
      categoryId: category,
    );
    _products.insert(0, product);
    return product;
  }

  @override
  Future<void> updateListing({
    required int id,
    required String token,
    required String title,
    required int category,
    required String condition,
    required int price,
  }) async {}

  @override
  Future<void> deleteListing(int id, String token) async =>
      _products.removeWhere((p) => p.id == id);
}
