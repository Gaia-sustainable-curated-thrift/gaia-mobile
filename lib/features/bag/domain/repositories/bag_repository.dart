import '../../../product/domain/entities/product.dart';

/// Yang dibutuhkan fitur bag dari "lapisan data", tanpa tahu soal HTTP atau
/// penyimpanan di perangkat. Bag tamu tersimpan di perangkat; bag akun
/// tersimpan di server dan server yang menentukan isinya.
abstract interface class BagRepository {
  /// Isi bag sekarang. Kalau pengguna sudah login dan masih punya bag tamu,
  /// bag tamu digabung ke akun lebih dulu.
  Future<List<Product>> load();

  /// ID produk di bag tamu yang tersimpan di perangkat (kosong kalau login).
  Future<List<int>> guestProductIds();

  Future<void> add(Product product);

  Future<void> remove(Product product);

  /// Pesan peringatan bila sebagian bag tamu tidak bisa digabung ke akun.
  String? get mergeWarning;

  /// Melepas sumber daya (misalnya koneksi HTTP).
  void close();
}
