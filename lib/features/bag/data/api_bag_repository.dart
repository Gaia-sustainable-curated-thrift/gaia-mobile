import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../product/data/product_api.dart';
import '../../product/data/product_mapper.dart';
import '../../product/domain/entities/product.dart';
import '../../product/domain/repositories/product_repository.dart';
import '../../user/data/user_session.dart';
import '../domain/bag_exception.dart';
import '../domain/repositories/bag_repository.dart';

/// Bag lewat REST API Django (akun login) dan penyimpanan perangkat (tamu).
///
/// Semua perubahan dijalankan satu per satu lewat antrian `_serial`, supaya
/// dua penekanan beruntun tidak saling menimpa.
class ApiBagRepository implements BagRepository {
  ApiBagRepository({
    required this.session,
    http.Client? client,
    ProductRepository? products,
  }) : _client = client ?? http.Client(),
       _products = products ?? ProductApi();

  static const endpoint = String.fromEnvironment(
    'GAIA_BAG_API_BASE_URL',
    defaultValue: 'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/bag/',
  );
  static const _guestKey = 'gaia_guest_bag_ids';
  static const _guestLimit = 100;

  final UserSession session;
  final http.Client _client;
  final ProductRepository _products;
  Future<void> _queue = Future.value();

  @override
  String? mergeWarning;

  @override
  Future<List<int>> guestProductIds() => _guestIds();

  /// Menjalankan [action] setelah semua aksi sebelumnya selesai. Kegagalan
  /// satu aksi tidak menghentikan antrian.
  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace stack) {},
    );
    return result;
  }

  // ---- bag tamu: disimpan di perangkat sebagai daftar ID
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

  // ---- bag akun: HTTP ke server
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
    // Pengguna logout atau ganti akun selagi request berjalan: jawabannya
    // milik sesi lama, jangan dipakai.
    if (session.api.token != token) {
      throw Exception('Sesi berubah. Silakan coba lagi.');
    }
    return data;
  }

  /// Memindahkan bag tamu ke akun yang baru login. Kalau server sedang
  /// tidak terjangkau, bag tamu dibiarkan dan dicoba lagi di kesempatan berikut.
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
    mergeWarning = merged.length != ids.length
        ? 'Beberapa produk guest tidak tersedia atau merupakan produk milikmu, sehingga tidak digabungkan.'
        : null;
  }

  @override
  Future<List<Product>> load() => _serial(() async {
    final token = session.api.token;
    if (token == null) {
      // Tamu: bag hanya berupa daftar ID, jadi datanya diambil dari katalog.
      final ids = (await _guestIds()).toSet();
      if (ids.isEmpty) return <Product>[];
      final all = await _products.fetchProducts();
      return all.where((p) => ids.contains(p.id)).toList();
    }
    await _mergeGuest(token);
    final data = await _request('GET', '', token);
    if (data is! Map || data['items'] is! List) {
      throw Exception('Format keranjang tidak valid.');
    }
    return (data['items'] as List)
        .map((row) => ProductMapper.fromJson(row as Map<String, dynamic>))
        .toList();
  });

  @override
  Future<void> add(Product product) => _serial(() async {
    final token = session.api.token;
    if (token == null) {
      final ids = await _guestIds();
      if (ids.contains(product.id)) return;
      if (ids.length >= _guestLimit) {
        throw Exception('Keranjang guest maksimal $_guestLimit produk.');
      }
      await _writeGuestIds([...ids, product.id]);
    } else {
      await _mergeGuest(token);
      await _request('POST', '', token, {'product_id': product.id});
    }
  });

  @override
  Future<void> remove(Product product) => _serial(() async {
    final token = session.api.token;
    if (token == null) {
      final ids = await _guestIds();
      await _writeGuestIds(ids.where((id) => id != product.id).toList());
    } else {
      await _request('DELETE', '', token, {'product_id': product.id});
    }
  });

  @override
  void close() => _client.close();
}
