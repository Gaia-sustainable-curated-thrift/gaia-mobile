import '../entities/listing_photo.dart';
import '../entities/product.dart';
import '../repositories/product_repository.dart';

// Use case untuk penjual: membuat, mengubah, dan menghapus listing sendiri.

/// Membuat listing baru beserta foto-fotonya.
class CreateListing {
  const CreateListing(this._repository);
  final ProductRepository _repository;

  Future<Product> call({
    required String token,
    required int category,
    required String title,
    required String condition,
    required int price,
    required List<ListingPhoto> photos,
  }) => _repository.createListing(
    token: token,
    category: category,
    title: title,
    condition: condition,
    price: price,
    photos: photos,
  );
}

/// Mengubah judul, kategori, kondisi, dan harga listing yang sudah ada.
class UpdateListing {
  const UpdateListing(this._repository);
  final ProductRepository _repository;

  Future<void> call({
    required int id,
    required String token,
    required String title,
    required int category,
    required String condition,
    required int price,
  }) => _repository.updateListing(
    id: id,
    token: token,
    title: title,
    category: category,
    condition: condition,
    price: price,
  );
}

/// Menghapus listing milik sendiri.
class DeleteListing {
  const DeleteListing(this._repository);
  final ProductRepository _repository;

  Future<void> call(int id, String token) =>
      _repository.deleteListing(id, token);
}
