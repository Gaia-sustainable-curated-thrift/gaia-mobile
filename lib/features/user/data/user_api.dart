import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../product/data/product_mapper.dart';
import '../../product/domain/entities/product.dart';
import '../domain/entities/wishlist_item.dart';
import 'wishlist_mapper.dart';

class UserApiException implements Exception {
  const UserApiException(
    this.message, [
    this.statusCode,
    this.errors = const {},
    this.retryAfter,
  ]);
  final String message;
  final int? statusCode;
  final Map<String, String> errors;
  final int? retryAfter;
  @override
  String toString() => message;
}

/// Uses the same Django accounts and data as Gaia web.
class UserApi {
  UserApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _base = Uri.parse(baseUrl ?? endpoint);

  static const endpoint = String.fromEnvironment(
    'GAIA_USER_API_BASE_URL',
    defaultValue: 'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/accounts/',
  );
  final http.Client _client;
  final Uri _base;
  String? token;
  void Function()? onUnauthorized;
  String get sessionStorageKey => 'gaia.mobile.session.$_base';

  Future<WishlistResult> fetchWishlist(int page) async =>
      WishlistMapper.result(await request('GET', 'wishlist/?page=$page'));

  Future<Map<String, dynamic>> restoreProfile(String storedToken) => _send(
    http.Request('GET', _base.resolve('me/')),
    authorization: storedToken,
  );

  Future<
    ({
      List<Product> items,
      bool hasNext,
      bool hasPrevious,
      Map<String, int> totals,
    })
  >
  fetchMyProducts(int page, String status) async {
    final query = Uri(
      queryParameters: {
        'page': '$page',
        if (status.isNotEmpty) 'status': status,
      },
    ).query;
    final data = await request('GET', 'products/?$query');
    final rows = data['results'];
    if (rows is! List) {
      throw const UserApiException('Format daftar produk tidak sesuai.');
    }
    final totals = data['totals'];
    return (
      items: [
        for (final row in rows) ProductMapper.fromJson(row as Map<String, dynamic>),
      ],
      hasNext: data['next'] != null,
      hasPrevious: data['previous'] != null,
      totals: {
        if (totals is Map<String, dynamic>)
          for (final key in ['all', 'available', 'sold'])
            if (totals[key] is int) key: totals[key] as int,
      },
    );
  }

  Future<WishlistItem?> findFavorite(int productId, String productKey) async {
    try {
      final result = await request('GET', 'wishlist/products/$productId/');
      final item = result['item'];
      return item is Map<String, dynamic> ? WishlistMapper.item(item) : null;
    } on UserApiException catch (error) {
      // Installations on the previous API can still read their existing wishlist.
      if (error.statusCode != 404 && error.statusCode != 405) rethrow;
    }
    final requestToken = token;
    for (var page = 1; token == requestToken && requestToken != null; page++) {
      final result = await fetchWishlist(page);
      if (token != requestToken) return null;
      for (final item in result.items) {
        if (item.productKey == productKey) return item;
      }
      if (!result.hasNext) return null;
    }
    return null;
  }

  Future<WishlistItem> addFavorite(int productId) async =>
      WishlistMapper.item(
        await request('POST', 'wishlist/products/$productId/'),
      );

  Future<void> removeFavorite(int itemId) async {
    await request('DELETE', 'wishlist/$itemId/');
  }

  Future<void> restoreFavorite(int itemId) async {
    await request('POST', 'wishlist/$itemId/restore/');
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, [
    Map<String, dynamic>? data,
  ]) async {
    final request = http.Request(method, _base.resolve(path));
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    return _send(request);
  }

  Future<Map<String, dynamic>> uploadProfile(
    Map<String, dynamic> fields,
    http.MultipartFile avatar,
  ) {
    final request = http.MultipartRequest('PATCH', _base.resolve('me/'))
      ..fields.addAll(
        fields.map((key, value) => MapEntry(key, value as String)),
      )
      ..files.add(avatar);
    return _send(request);
  }

  Future<Map<String, dynamic>> _send(
    http.BaseRequest request, {
    String? authorization,
  }) async {
    final requestToken = authorization ?? token;
    request.followRedirects = false;
    request.headers['Accept'] = 'application/json';
    if (requestToken != null) {
      request.headers['Authorization'] = 'Token $requestToken';
    }
    try {
      final response = await (() async {
        return http.Response.fromStream(await _client.send(request));
      })().timeout(const Duration(seconds: 20));
      if (response.statusCode == 401 &&
          authorization == null &&
          requestToken != null &&
          token == requestToken) {
        onUnauthorized?.call();
      }
      dynamic body;
      try {
        body = response.bodyBytes.isEmpty
            ? <String, dynamic>{}
            : jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw UserApiException(
          'API User belum tersedia atau server tidak mengirim JSON. Coba lagi nanti.',
          response.statusCode,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final errors = <String, String>{
          if (body is Map)
            for (final entry in body.entries)
              if (entry.value is String || entry.value is List)
                entry.key.toString(): entry.value is List
                    ? (entry.value as List).join(' ')
                    : entry.value as String,
        };
        final message =
            errors['detail'] ??
            errors['__all__'] ??
            errors['non_field_errors'] ??
            (errors.isEmpty
                ? 'Permintaan gagal (${response.statusCode}).'
                : errors.values.join('\n'));
        throw UserApiException(
          message,
          response.statusCode,
          errors,
          int.tryParse(response.headers['retry-after'] ?? ''),
        );
      }
      if (body is! Map<String, dynamic>) {
        throw const UserApiException('Format respons akun tidak sesuai.');
      }
      return body;
    } on TimeoutException {
      throw const UserApiException(
        'Server terlalu lama merespons. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const UserApiException(
        'Tidak dapat terhubung ke Gaia. Periksa koneksi internet.',
      );
    }
  }

  void close() => _client.close();
}
