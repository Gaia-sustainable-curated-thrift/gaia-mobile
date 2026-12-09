import 'package:flutter/foundation.dart';

import '../models/product.dart';

enum CatalogStatus { loading, ready, error }

typedef CatalogLoader =
    Future<({List<Product> products, bool offline})> Function();

/// Holds the state of one product list (loading, ready, error) and tells the
/// UI when it changes. Pages listen to it instead of keeping their own
/// Future and calling setState.
class ProductCatalogController extends ChangeNotifier {
  ProductCatalogController(this._loader);

  final CatalogLoader _loader;

  CatalogStatus status = CatalogStatus.loading;
  List<Product> products = const [];

  /// True when [products] is the last saved copy because the network failed.
  bool offline = false;
  Object? error;

  bool _disposed = false;
  int _run = 0;

  /// Loads (or reloads) the list. A newer call wins over an older one that is
  /// still running, so a slow response never overwrites fresh data.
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
