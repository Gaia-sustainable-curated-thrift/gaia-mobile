import '../../../product/domain/entities/product.dart';
import '../repositories/bag_repository.dart';

// Use case bag: apa saja yang bisa dilakukan pengguna terhadap shopping bag.

/// Memuat isi bag (bag tamu digabung ke akun kalau pengguna sudah login).
class LoadBag {
  const LoadBag(this._repository);
  final BagRepository _repository;

  Future<List<Product>> call() => _repository.load();
}

/// Membaca ID produk di bag tamu yang tersimpan di perangkat.
class LoadGuestBagIds {
  const LoadGuestBagIds(this._repository);
  final BagRepository _repository;

  Future<List<int>> call() => _repository.guestProductIds();
}

/// Memasukkan satu produk ke bag.
class AddToBag {
  const AddToBag(this._repository);
  final BagRepository _repository;

  Future<void> call(Product product) => _repository.add(product);
}

/// Mengeluarkan satu produk dari bag.
class RemoveFromBag {
  const RemoveFromBag(this._repository);
  final BagRepository _repository;

  Future<void> call(Product product) => _repository.remove(product);
}
