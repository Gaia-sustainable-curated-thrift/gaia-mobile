import '../domain/entities/review.dart';

/// Mengubah JSON dari Django menjadi entitas review.
class ReviewMapper {
  static Review review(Map<String, dynamic> json) => Review(
    id: json['id'] as int,
    sellerName: json['seller_name'] as String? ?? 'Seller GAIA',
    reviewerName: json['reviewer_name'] as String,
    rating: json['rating'] as int,
    title: json['title'] as String,
    comment: json['comment'] as String,
    isOwner: json['is_owner'] == true,
    helpfulCount: (json['helpful_count'] as num?)?.toInt() ?? 0,
    hasVoted: json['has_voted'] == true,
    hasReported: json['has_reported'] == true,
    canReply: json['can_reply'] == true,
    sellerReply: json['seller_reply'] as String? ?? '',
  );

  static ReviewOrder order(Map<String, dynamic> json) => ReviewOrder(
    id: json['id'] as int,
    label: '${json['number']} · ${json['title']} · @${json['seller_name']}',
  );

  static ReviewList reviews(Map<String, dynamic> json) => ReviewList(
    (json['results'] as List)
        .map((item) => review(item as Map<String, dynamic>))
        .toList(),
    json['next'] != null,
  );

  static ReviewOrderList orders(Map<String, dynamic> json) => ReviewOrderList(
    (json['results'] as List)
        .map((item) => order(item as Map<String, dynamic>))
        .toList(),
    json['next'] != null,
  );
}
