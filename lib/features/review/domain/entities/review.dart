/// Data review yang dipakai widget. Pembacaan JSON ada di data/review_mapper.dart.
class Review {
  const Review({
    required this.id,
    required this.sellerName,
    required this.reviewerName,
    required this.rating,
    required this.title,
    required this.comment,
    required this.isOwner,
    this.helpfulCount = 0,
    this.hasVoted = false,
    this.hasReported = false,
    this.canReply = false,
    this.sellerReply = '',
  });

  final int id, rating;
  final String sellerName, reviewerName, title, comment;
  final bool isOwner;
  final int helpfulCount;
  final bool hasVoted, hasReported, canReply;
  final String sellerReply;
}

enum ReviewReportReason { spam, offensive, privacy, other }

class ReviewOrder {
  const ReviewOrder({required this.id, required this.label});
  final int id;
  final String label;
}

/// Backend membatasi jumlah data per halaman. hasNext mengaktifkan tombol lanjut.
class ReviewList {
  const ReviewList(this.items, this.hasNext);
  final List<Review> items;
  final bool hasNext;
}

class ReviewOrderList {
  const ReviewOrderList(this.items, this.hasNext);
  final List<ReviewOrder> items;
  final bool hasNext;
}
