import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/listing_photo.dart';
import '../domain/entities/product.dart';
import '../domain/entities/product_category.dart';
import '../domain/repositories/product_repository.dart';
import 'product_mapper.dart';

export '../domain/entities/product_category.dart';

/// Implementasi [ProductRepository] lewat REST API Django. Katalog, detail
/// produk, dan kategori disimpan di perangkat supaya tetap terbaca saat offline.
class ProductApi implements ProductRepository {
  ProductApi({this.client});

  final http.Client? client;
  Future<http.Response> _get(Uri uri) => client?.get(uri) ?? http.get(uri);

  static const endpoint = String.fromEnvironment(
    'GAIA_API_BASE_URL',
    defaultValue: 'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/products/',
  );
  static const _catalogKey = 'gaia_product_catalog_v1:$endpoint';

  @override
  Future<List<ProductCategory>> fetchCategories() async {
    final base = Uri.parse(endpoint);
    final segments = base.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isNotEmpty) segments.removeLast();
    final uri = base.replace(
      path: '/${[...segments, 'product-categories'].join('/')}/',
    );
    http.Response? response;
    try {
      response = await _get(uri).timeout(const Duration(seconds: 15));
    } on http.ClientException {
      // A missing endpoint on older deployments can be blocked by browser CORS
      // before Dart can inspect its 404 status.
    } on TimeoutException {
      final cached = await _cachedCategories();
      if (cached != null) return cached;
      rethrow;
    }
    if (response != null && response.statusCode >= 500) {
      final cached = await _cachedCategories();
      if (cached != null) return cached;
    }
    if (response == null || response.statusCode == 404) {
      // Older deployments lack the categories endpoint. Use only IDs actually
      // returned by the catalog; categories with no products cannot be inferred.
      final products = await fetchProducts();
      final categories = <int, ProductCategory>{};
      for (final product in products) {
        final id = product.categoryId;
        final department = product.department;
        if (id != null && department != null && department.isNotEmpty) {
          categories[id] = ProductCategory(
            id: id,
            name: product.categoryName,
            department: department,
            fromCatalog: true,
          );
        }
      }
      if (categories.isEmpty) {
        throw Exception('Kategori belum tersedia dari server.');
      }
      return categories.values.toList();
    }
    if (response.statusCode != 200) {
      throw Exception('Kategori belum tersedia (${response.statusCode}).');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! List) throw Exception('Format kategori tidak sesuai.');
    final categories = data
        .map(
          (row) => ProductMapper.categoryFromJson(row as Map<String, dynamic>),
        )
        .toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_categoriesKey, jsonEncode(data));
    } catch (_) {}
    return categories;
  }

  static const _categoriesKey = 'gaia_product_categories_v1:$endpoint';

  Future<List<ProductCategory>?> _cachedCategories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_categoriesKey);
      if (raw == null) return null;
      return (jsonDecode(raw) as List)
          .map(
            (row) =>
                ProductMapper.categoryFromJson(row as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Product> createListing({
    required String token,
    required int category,
    required String title,
    required String condition,
    required int price,
    required List<ListingPhoto> photos,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(endpoint))
      ..headers['Authorization'] = 'Token $token'
      ..headers['Accept'] = 'application/json'
      ..fields.addAll({
        'category': '$category',
        'title': title,
        'condition': condition,
        'price': '$price',
      });
    for (final photo in photos) {
      final bytes = await photo.readBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw Exception('Each photo must be 5 MB or smaller.');
      }
      request.files.add(
        http.MultipartFile.fromBytes('photos', bytes, filename: photo.name),
      );
    }
    final response = await http.Response.fromStream(await request.send())
        .timeout(const Duration(seconds: 30));
    dynamic data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw Exception('API listing belum tersedia di server.');
    }
    if (response.statusCode != 201) {
      throw Exception(
        data is Map && data['detail'] != null
            ? data['detail']
            : 'Listing gagal disimpan (${response.statusCode}).',
      );
    }
    final product = ProductMapper.fromJson(data as Map<String, dynamic>);
    await _discardCatalog();
    return product;
  }

  /// Kalau jaringan gagal, katalog terakhir yang berhasil dimuat ditampilkan.
  @override
  Future<({List<Product> products, bool offline})> fetchCatalog() async {
    final List<Product> products;
    try {
      products = await fetchProducts();
    } catch (error) {
      if (error is! http.ClientException &&
          error is! TimeoutException &&
          error is! _CatalogServerUnavailable) {
        rethrow;
      }
      final cached = await _cachedCatalog();
      if (cached == null) rethrow;
      return (products: cached, offline: true);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _catalogKey,
        jsonEncode(
          products
              .map((product) => ProductMapper.toCatalogJson(product))
              .toList(),
        ),
      );
    } catch (_) {
      // Storage failure does not prevent displaying fresh data.
    }
    return (products: products, offline: false);
  }

  Future<List<Product>?> _cachedCatalog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_catalogKey);
      if (raw == null) return null;
      return (jsonDecode(raw) as List)
          .map((row) => ProductMapper.fromJson(row as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> _discardCatalog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_catalogKey);
    } catch (_) {
      // The server has already applied the change.
    }
  }

  @override
  Future<List<Product>> fetchProducts() => _fetchList(Uri.parse(endpoint));

  /// Minta server yang mencari dan menyaring (`?search=`, `?department=`,
  /// `?condition=`, `?min_price=`, `?max_price=`, `?ordering=`), jadi HP hanya
  /// mengunduh yang cocok. Server lama mengabaikan parameter itu dan mengirim
  /// semuanya, makanya pemanggil tetap mengecek ulang.
  @override
  Future<List<Product>> searchProducts({
    String query = '',
    Set<String> departments = const {},
    Set<String> conditions = const {},
    int? minPrice,
    int? maxPrice,
    String? ordering,
  }) {
    final params = <String, String>{
      if (query.trim().isNotEmpty) 'search': query.trim(),
      // Server hanya menerima satu department; kalau dua-duanya dipilih, tidak difilter.
      if (departments.length == 1) 'department': departments.first,
      if (conditions.isNotEmpty) 'condition': conditions.join(','),
      if (minPrice != null) 'min_price': '$minPrice',
      if (maxPrice != null) 'max_price': '$maxPrice',
      'ordering': ?ordering,
    };
    return _fetchList(Uri.parse(endpoint).replace(queryParameters: params));
  }

  /// Hanya produk terbaru: server mengurutkan dan mengirim satu halaman kecil,
  /// jadi home dan "Also see" tidak mengunduh seluruh katalog. Server lama
  /// mengirim semuanya, makanya pemanggil juga mengurutkan dan memotong sendiri.
  @override
  Future<List<Product>> fetchNewest({int limit = 4}) => _fetchList(
    Uri.parse(endpoint).replace(
      queryParameters: {'ordering': '-created_at', 'page_size': '$limit'},
    ),
    firstPageOnly: true,
  );

  Future<List<Product>> _fetchList(
    Uri uri, {
    bool firstPageOnly = false,
  }) async {
    final response = await _get(uri).timeout(const Duration(seconds: 15));

    if (response.statusCode >= 500) {
      throw _CatalogServerUnavailable(response.statusCode);
    }
    if (response.statusCode != 200) {
      throw Exception('Server mengembalikan status ${response.statusCode}.');
    }

    var decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final rows = <dynamic>[];
    // Kalau server memakai pagination DRF, ikuti terus link `next` (maksimal 20 halaman).
    for (var page = 0; page < 20; page++) {
      if (decoded is List) {
        rows.addAll(decoded);
        break;
      }
      rows.addAll(decoded['results'] as List);
      final next = decoded['next'];
      if (firstPageOnly || next is! String || next.isEmpty) break;
      final nextResponse = await _get(Uri.parse(next))
          .timeout(const Duration(seconds: 15));
      if (nextResponse.statusCode != 200) break;
      decoded = jsonDecode(utf8.decode(nextResponse.bodyBytes));
    }
    return rows
        .map((row) => ProductMapper.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  /// Ambil detail satu produk. Berhasil: salinannya disimpan. Gagal karena
  /// jaringan (atau server error 5xx): pakai salinan yang pernah tersimpan,
  /// dan kalau belum ada, lempar pesan "tidak ada koneksi".
  @override
  Future<Product> fetchProduct(int id) async {
    final http.Response response;
    try {
      response = await _get(_productUri(id))
          .timeout(const Duration(seconds: 15));
    } on http.ClientException {
      return await _cachedProduct(id) ?? (throw _offlineError());
    } on TimeoutException {
      return await _cachedProduct(id) ?? (throw _offlineError());
    }
    if (response.statusCode >= 500) {
      final cached = await _cachedProduct(id);
      if (cached != null) return cached;
    }
    if (response.statusCode != 200) {
      throw Exception('Server mengembalikan status ${response.statusCode}.');
    }
    final json =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    await _storeProduct(id, json);
    return ProductMapper.fromJson(json);
  }

  Exception _offlineError() =>
      Exception('Tidak ada koneksi dan produk belum tersimpan di perangkat.');

  String _productKey(int id) => 'gaia_product_detail_v1:$endpoint:$id';

  Future<void> _storeProduct(int id, Map<String, dynamic> json) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_productKey(id), jsonEncode(json));
    } catch (_) {
      // Storage failure does not prevent displaying fresh data.
    }
  }

  Future<Product?> _cachedProduct(int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_productKey(id));
      if (raw == null) return null;
      return ProductMapper.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> _discardProduct(int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_productKey(id));
    } catch (_) {}
  }

  Uri _productUri(int id) {
    final base = Uri.parse(endpoint);
    final path = base.path.endsWith('/') ? base.path : '${base.path}/';
    return base.replace(path: '$path$id/');
  }

  @override
  Future<void> updateListing({
    required int id,
    required String token,
    required String title,
    required int category,
    required String condition,
    required int price,
  }) => _writeListing('PATCH', id, token, 200, {
    'title': title,
    'category': category,
    'condition': condition,
    'price': price,
  });

  @override
  Future<void> deleteListing(int id, String token) =>
      _writeListing('DELETE', id, token, 204);

  Future<void> _writeListing(
    String method,
    int id,
    String token,
    int expectedStatus, [
    Map<String, Object>? fields,
  ]) async {
    final request = http.Request(method, _productUri(id))
      ..headers['Authorization'] = 'Token $token'
      ..headers['Accept'] = 'application/json';
    if (fields != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(fields);
    }
    final response = await (() async {
      final stream = await (client?.send(request) ?? request.send());
      return http.Response.fromStream(stream);
    })().timeout(const Duration(seconds: 20));
    if (response.statusCode == expectedStatus) {
      await _discardCatalog();
      await _discardProduct(id);
      return;
    }
    final fallback = 'Perubahan listing gagal (${response.statusCode}).';
    Object? error;
    try {
      error = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw Exception(fallback);
    }
    throw Exception(error is Map ? error['detail'] ?? error : fallback);
  }
}

class _CatalogServerUnavailable implements Exception {
  const _CatalogServerUnavailable(this.status);
  final int status;

  @override
  String toString() => 'Katalog belum tersedia ($status).';
}
