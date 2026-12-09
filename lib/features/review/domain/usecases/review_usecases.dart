import '../entities/review.dart';
import '../repositories/review_repository.dart';

/// Daftar review (semua, atau milik sendiri kalau [mine] true).
class GetReviews {
  const GetReviews(this._repository);
  final ReviewRepository _repository;

  Future<ReviewList> call({
    bool mine = false,
    int page = 1,
    String? token,
    int? sellerId,
  }) => _repository.fetchReviews(
    mine: mine,
    page: page,
    token: token,
    sellerId: sellerId,
  );
}

/// Pesanan yang sudah boleh diberi review.
class GetReviewableOrders {
  const GetReviewableOrders(this._repository);
  final ReviewRepository _repository;

  Future<ReviewOrderList> call({required String token, int page = 1}) =>
      _repository.fetchOrders(token: token, page: page);
}

/// Membuat review baru, atau mengubah review lama kalau [id] diisi.
class SaveReview {
  const SaveReview(this._repository);
  final ReviewRepository _repository;

  Future<void> call({
    required String token,
    required int rating,
    required String title,
    required String comment,
    int? order,
    int? id,
  }) => _repository.save(
    token: token,
    rating: rating,
    title: title,
    comment: comment,
    order: order,
    id: id,
  );
}

class DeleteReview {
  const DeleteReview(this._repository);
  final ReviewRepository _repository;

  Future<void> call(int id, {required String token}) =>
      _repository.delete(id, token: token);
}
