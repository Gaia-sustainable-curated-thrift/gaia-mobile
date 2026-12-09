import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../domain/usecases/bag_usecases.dart';
import '../../../product/domain/entities/product.dart';
import '../../../product/domain/repositories/product_repository.dart';
import '../../../user/data/user_session.dart';
import '../../data/api_bag_repository.dart';
import '../../domain/repositories/bag_repository.dart';

/// State bag yang dilihat UI: ID produk yang sedang di bag, jumlahnya (untuk
/// badge), dan perubahan yang langsung terasa (optimistic). Pekerjaan ke
/// server atau penyimpanan perangkat diserahkan ke [BagRepository].
class BagService extends ChangeNotifier {
  BagService(
    this.session, {
    http.Client? client,
    ProductRepository? products,
    BagRepository? repository,
  }) : _repository =
           repository ??
           ApiBagRepository(
             session: session,
             client: client,
             products: products,
           ) {
    session.addListener(_sessionChanged);
    _initGuestIds();
  }

  final UserSession session;
  final BagRepository _repository;

  // Hal-hal yang bisa dilakukan terhadap bag (use case).
  late final _loadBag = LoadBag(_repository);
  late final _loadGuestIds = LoadGuestBagIds(_repository);
  late final _addToBag = AddToBag(_repository);
  late final _removeFromBag = RemoveFromBag(_repository);

  // ID produk yang sudah ada di bag, dipakai tombol "Add to bag" di semua halaman.
  final Set<int> _bagIds = {};
  bool _disposed = false;

  bool contains(int productId) => _bagIds.contains(productId);

  /// Jumlah barang di bag (untuk badge).
  int get count => _bagIds.length;

  String? get mergeWarning => _repository.mergeWarning;

  // Bag tamu disimpan di perangkat, jadi bisa langsung dibaca saat app dibuka.
  Future<void> _initGuestIds() async {
    if (session.api.token != null) return;
    _bagIds.addAll(await _loadGuestIds());
    _notify();
  }

  void _sessionChanged() {
    // Login: muat bag akun (dan gabungkan bag tamu). Kalau server sedang mati,
    // penggabungan dicoba lagi saat bag dibuka berikutnya.
    if (session.api.token != null) {
      refresh().catchError((_) => <Product>[]);
    } else {
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Memuat isi bag dari sumbernya dan menyamakan penanda "sudah di bag".
  Future<List<Product>> refresh() async {
    final items = await _loadBag();
    _bagIds
      ..clear()
      ..addAll(items.map((p) => p.id));
    _notify();
    return items;
  }

  Future<void> add(Product product) async {
    // Sudah ada di bag (atau sedang ditambahkan): tidak perlu dua kali.
    // Tiap listing hanya satu barang, jadi jumlahnya tidak bisa bertambah.
    if (!_bagIds.add(product.id)) return;
    // Tombol langsung berubah jadi "In bag" tanpa nunggu server.
    _notify();
    try {
      await _addToBag(product);
    } catch (_) {
      // Ditolak: kembalikan tombol seperti semula.
      _bagIds.remove(product.id);
      _notify();
      rethrow;
    }
  }

  Future<void> remove(Product product) async {
    // Hilang dari penanda dulu supaya tombol langsung berubah; dikembalikan
    // kalau server menolak.
    _bagIds.remove(product.id);
    _notify();
    try {
      await _removeFromBag(product);
    } catch (_) {
      _bagIds.add(product.id);
      _notify();
      rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    session.removeListener(_sessionChanged);
    _repository.close();
    super.dispose();
  }
}

/// Membagikan BagService ke seluruh app. Widget yang memanggil
/// `BagScope.maybeOf(context)` otomatis dibangun ulang saat isi bag berubah.
class BagScope extends InheritedNotifier<BagService> {
  const BagScope({super.key, required BagService bag, required super.child})
    : super(notifier: bag);
  static BagService? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BagScope>()?.notifier;
}
