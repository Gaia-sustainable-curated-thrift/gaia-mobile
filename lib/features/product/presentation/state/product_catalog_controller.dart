import 'package:flutter/foundation.dart';

import '../../domain/entities/product.dart';

enum CatalogStatus { loading, ready, error }

typedef CatalogLoader =
    Future<({List<Product> products, bool offline})> Function();

/// Menyimpan keadaan satu daftar produk (loading, ready, error) dan memberi
/// tahu UI kalau berubah. Halaman cukup mendengarkan ini, tidak perlu
/// mengurus Future dan setState sendiri.
class ProductCatalogController extends ChangeNotifier {
  ProductCatalogController(this._loader);

  final CatalogLoader _loader;

  CatalogStatus status = CatalogStatus.loading;
  List<Product> products = const [];

  /// True kalau [products] adalah salinan terakhir yang tersimpan (jaringan gagal).
  bool offline = false;
  Object? error;

  bool _disposed = false;
  int _run = 0;

  /// Memuat (atau memuat ulang) daftar. Kalau dipanggil lagi saat yang lama
  /// belum selesai, hanya hasil yang terbaru yang dipakai.
  Future<void> load() async {
    final run = ++_run;
    status = CatalogStatus.loading;
    error = null;
    _notify();
    try {
      final result = await _loader();
      if (_disposed || run != _run) return;
      products = result.products;
      offline = result.offline;
      status = CatalogStatus.ready;
    } catch (e) {
      if (_disposed || run != _run) return;
      error = e;
      status = CatalogStatus.error;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
