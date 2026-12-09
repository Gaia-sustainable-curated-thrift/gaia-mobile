import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';
import '../repositories/product_repository.dart';
import 'product_api.dart';
import 'user_session.dart';

class BagException implements Exception {
  const BagException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Guest IDs stay on this device. Account items are authoritative on the server.
class BagService extends ChangeNotifier {
  BagService(this.session, {http.Client? client, ProductRepository? products})
    : _client = client ?? http.Client(),
      _products = products ?? ProductApi() {
    session.addListener(_sessionChanged);
    _loadGuestIds();
  }

  bool contains(int productId) => _bagIds.contains(productId);

  /// Jumlah barang di bag (untuk badge).
  int get count => _bagIds.length;

  // Bag tamu disimpan di perangkat, jadi bisa langsung dibaca saat app dibuka.
  Future<void> _loadGuestIds() async {
    if (session.api.token != null) return;
    _bagIds.addAll(await _guestIds());
    if (!_disposed) notifyListeners();
  }

  static const endpoint = String.fromEnvironment(
    'GAIA_BAG_API_BASE_URL',
    defaultValue: 'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/bag/',
  );
  static const _guestKey = 'gaia_guest_bag_ids';
  final UserSession session;
  final http.Client _client;
  final ProductRepository _products;
  Future<void> _queue = Future.value();

  // ID produk yang sudah ada di bag, buat tombol "Add to bag" di semua halaman.
  final Set<int> _bagIds = {};
  bool _disposed = false;
  String? mergeWarning;

  void _sessionChanged() {
    // Merge is retried whenever the bag is next opened if the server is offline.
    if (session.api.token != null) {
      refresh().catchError((_) => <Product>[]);
    } else if (!_disposed) {
      notifyListeners();
    }
  }

  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace stack) {},
    );
    return result;
  }

  Future<List<int>> _guestIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_guestKey) ?? [])
        .map(int.tryParse)
        .whereType<int>()
        .where((id) => id > 0)
        .toSet()
        .toList();
  }

  Future<void> _writeGuestIds(List<int> ids) async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setStringList(
      _guestKey,
      ids.map((id) => '$id').toList(),
    );
    if (!ok) throw Exception('Keranjang belum bisa disimpan di perangkat.');
  }

  Future<dynamic> _request(
    String method,
    String path,
    String token, [
    Object? body,
  ]) async {
    final request = http.Request(method, Uri.parse(endpoint).resolve(path))
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Token $token',
      });
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    late http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request))
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const BagException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const BagException(
        'Tidak bisa terhubung ke keranjang. Periksa koneksi internet.',
      );
    }
    dynamic data;
    try {
      data = response.bodyBytes.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const BagException('API keranjang belum tersedia di server.');
    }
    if (response.statusCode == 401) {
      throw const BagException(
        'Sesi login tidak berlaku. Silakan login kembali.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw BagException(
        data is Map && data['detail'] != null
            ? '${data['detail']}'
            : 'Keranjang gagal diperbarui (${response.statusCode}).',
      );
    }
    if (session.api.token != token) {
      throw Exception('Sesi berubah. Silakan coba lagi.');
    }
    return data;
  }

  Future<void> _mergeGuest(String token) async {
    final ids = await _guestIds();
    if (ids.isEmpty) return;
    final result = await _request('POST', 'merge/', token, {
      'product_ids': ids,
    });
    if (result is! Map || result['merged_ids'] is! List) {
      throw Exception('Respons sinkronisasi keranjang tidak valid.');
    }
    final merged = (result['merged_ids'] as List).whereType<int>().toSet();
    await _writeGuestIds([]);
    if (merged.length != ids.length) {
      mergeWarning = 'Beberapa produk guest tidak tersedia atau merupakan produk milikmu, sehingga tidak digabungkan.';
    } else {
      mergeWarning = null;
    }
  }

  Future<List<Product>> refresh() => _serial(() async {
    final token = session.api.token;
    if (token == null) {
      final ids = (await _guestIds()).toSet();
      if (ids.isEmpty) return <Product>[];
      final all = await _products.fetchProducts();
      final inBag = all.where((p) => ids.contains(p.id)).toList();
      _rememberIds(inBag);
      return inBag;
    }
    await _mergeGuest(token);
    final data = await _request('GET', '', token);
    if (data is! Map || data['items'] is! List) {
      throw Exception('Format keranjang tidak valid.');
    }
    final products = (data['items'] as List)
        .map((row) => Product.fromJson(row as Map<String, dynamic>))
        .toList();
    _rememberIds(products);
    if (!_disposed) notifyListeners();
    return products;
  });

  void _rememberIds(List<Product> products) {
    _bagIds
      ..clear()
      ..addAll(products.map((p) => p.id));
  }

  Future<void> add(Product product) async {
    // Sudah ada di bag (atau sedang ditambahkan): tidak perlu dua kali.
    // Tiap listing hanya satu barang, jadi jumlahnya tidak bisa bertambah.
    if (!_bagIds.add(product.id)) return;
    // Tombol langsung berubah jadi "In bag" tanpa nunggu server.
    if (!_disposed) notifyListeners();
    try {
      await _serial(() async {
        final token = session.api.token;
        if (token == null) {
          final ids = await _guestIds();
          if (!ids.contains(product.id)) {
            if (ids.length >= 100) {
              throw Exception('Keranjang guest maksimal 100 produk.');
            }
            ids.add(product.id);
            await _writeGuestIds(ids);
          }
        } else {
          await _mergeGuest(token);
          await _request('POST', '', token, {'product_id': product.id});
        }
      });
    } catch (_) {
      _bagIds.remove(product.id);
      if (!_disposed) notifyListeners();
      rethrow;
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> remove(Product product) async {
    // Hilang dari penanda dulu supaya tombol langsung berubah; dikembalikan
    // kalau server menolak.
    _bagIds.remove(product.id);
    if (!_disposed) notifyListeners();
    try {
      await _serial(() async {
        final token = session.api.token;
        if (token == null) {
          final ids = await _guestIds();
          ids.remove(product.id);
          await _writeGuestIds(ids);
        } else {
          await _request('DELETE', '', token, {'product_id': product.id});
        }
      });
    } catch (_) {
      _bagIds.add(product.id);
      if (!_disposed) notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    session.removeListener(_sessionChanged);
    _client.close();
    super.dispose();
  }
}

class BagScope extends InheritedNotifier<BagService> {
  const BagScope({super.key, required BagService bag, required super.child})
    : super(notifier: bag);
  static BagService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BagScope>()?.notifier;
}
