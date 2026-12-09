import '../entities/product.dart';
import '../entities/product_category.dart';
import '../repositories/product_repository.dart';

// Use case = satu hal yang bisa dilakukan pengguna terhadap katalog. Halaman
// memanggil use case ini, bukan repository langsung, jadi daftar kemampuan
// aplikasi bisa dibaca dari satu tempat.

/// Memuat seluruh katalog (memakai salinan terakhir kalau sedang offline).
class GetCatalog {
  const GetCatalog(this._repository);
  final ProductRepository _repository;

  Future<({List<Product> products, bool offline})> call() =>
      _repository.fetchCatalog();
}

/// Memuat beberapa produk terbaru saja (untuk beranda dan "Also see").
class GetNewestProducts {
  const GetNewestProducts(this._repository);
  final ProductRepository _repository;

  Future<List<Product>> call({int limit = 4}) =>
      _repository.fetchNewest(limit: limit);
}

/// Mencari dan menyaring produk di server.
class SearchProducts {
  const SearchProducts(this._repository);
  final ProductRepository _repository;

  Future<List<Product>> call({
    String query = '',
    Set<String> departments = const {},
    Set<String> conditions = const {},
    int? minPrice,
    int? maxPrice,
    String? ordering,
  }) => _repository.searchProducts(
    query: query,
    departments: departments,
    conditions: conditions,
    minPrice: minPrice,
    maxPrice: maxPrice,
    ordering: ordering,
  );
}

/// Memuat detail satu produk (termasuk rating seller dan jumlah wishlist).
class GetProduct {
  const GetProduct(this._repository);
  final ProductRepository _repository;

  Future<Product> call(int id) => _repository.fetchProduct(id);
}

/// Memuat daftar kategori untuk form listing.
class GetCategories {
  const GetCategories(this._repository);
  final ProductRepository _repository;

  Future<List<ProductCategory>> call() => _repository.fetchCategories();
}
