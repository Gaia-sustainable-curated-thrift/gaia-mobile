import 'dart:convert';
import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';

class ProductApi {
  ProductApi({this.client});

  final http.Client? client;
  Future<http.Response> _get(Uri uri) => client?.get(uri) ?? http.get(uri);

  static const endpoint = String.fromEnvironment(
    'GAIA_API_BASE_URL',
    defaultValue: 'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/products/',
  );
  static const _catalogKey = 'gaia_product_catalog_v1:$endpoint';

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
    return data
        .map((row) => ProductCategory.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<Product> createListing({
    required String token,
    required int category,
    required String title,
    required String condition,
    required int price,
    required List<XFile> photos,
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
      final bytes = await photo.readAsBytes();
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
    final product = Product.fromJson(data as Map<String, dynamic>);
    await _discardCatalog();
    return product;
  }

  /// The public catalog can show its last successful snapshot when offline.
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
        jsonEncode(products.map((product) => product.toCatalogJson()).toList()),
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
          .map((row) => Product.fromJson(row as Map<String, dynamic>))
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

  Future<List<Product>> fetchProducts() async {
    final response = await _get(Uri.parse(endpoint))
        .timeout(const Duration(seconds: 15));

    if (response.statusCode >= 500) {
      throw _CatalogServerUnavailable(response.statusCode);
    }
    if (response.statusCode != 200) {
      throw Exception('Server mengembalikan status ${response.statusCode}.');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final rows = decoded is List ? decoded : (decoded['results'] as List);
    return rows
        .map((row) => Product.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<Product> fetchProduct(int id) async {
    final response = await _get(_productUri(id))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw Exception('Server mengembalikan status ${response.statusCode}.');
    }
    return Product.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Uri _productUri(int id) {
    final base = Uri.parse(endpoint);
    final path = base.path.endsWith('/') ? base.path : '${base.path}/';
    return base.replace(path: '$path$id/');
  }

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

class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    required this.department,
    this.fromCatalog = false,
  });
  final int id;
  final String name;
  final String department;
  final bool fromCatalog;

  factory ProductCategory.fromJson(Map<String, dynamic> json) =>
      ProductCategory(
        id: json['id'] as int,
        name: json['name'] as String,
        department: json['department'] as String,
      );
}
