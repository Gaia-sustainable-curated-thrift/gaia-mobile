/// Data JSON dari Django diubah menjadi objek yang dipakai widget Flutter.
class Review {
  const Review({
    required this.id,
    required this.sellerName,
    required this.reviewerName,
    required this.rating,
    required this.title,
    required this.comment,
    required this.isOwner,
  });

  final int id, rating;
  final String sellerName, reviewerName, title, comment;
  final bool isOwner;

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: json['id'] as int,
    sellerName: json['seller_name'] as String? ?? 'Seller GAIA',
    reviewerName: json['reviewer_name'] as String,
    rating: json['rating'] as int,
    title: json['title'] as String,
    comment: json['comment'] as String,
    isOwner: json['is_owner'] == true,
  );
}

class ReviewOrder {
  const ReviewOrder({required this.id, required this.label});
  final int id;
  final String label;

  factory ReviewOrder.fromJson(Map<String, dynamic> json) => ReviewOrder(
    id: json['id'] as int,
    label: '${json['number']} · ${json['title']} · @${json['seller_name']}',
  );
}

/// Backend membatasi jumlah data per halaman. hasNext mengaktifkan tombol lanjut.
class ReviewList {
  const ReviewList(this.items, this.hasNext);
  final List<Review> items;
  final bool hasNext;

  factory ReviewList.fromJson(Map<String, dynamic> json) => ReviewList(
    (json['results'] as List)
        .map((item) => Review.fromJson(item as Map<String, dynamic>))
        .toList(),
    json['next'] != null,
  );
}

class ReviewOrderList {
  const ReviewOrderList(this.items, this.hasNext);
  final List<ReviewOrder> items;
  final bool hasNext;

  factory ReviewOrderList.fromJson(Map<String, dynamic> json) =>
      ReviewOrderList(
        (json['results'] as List)
            .map((item) => ReviewOrder.fromJson(item as Map<String, dynamic>))
            .toList(),
        json['next'] != null,
      );
}
