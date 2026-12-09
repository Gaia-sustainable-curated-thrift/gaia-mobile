import '../entities/review.dart';

/// Kontrak sumber data review. Domain hanya mengenal ini, bukan HTTP.
abstract class ReviewRepository {
  Future<ReviewList> fetchReviews({
    bool mine = false,
    int page = 1,
    String? token,
  });

  Future<ReviewOrderList> fetchOrders({required String token, int page = 1});

  Future<void> save({
    required String token,
    required int rating,
    required String title,
    required String comment,
    int? order,
    int? id,
  });

  Future<void> delete(int id, {required String token});

  void close();
}
