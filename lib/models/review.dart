class Review {
  const Review({
    required this.id,
    required this.seller,
    required this.reviewerName,
    required this.rating,
    required this.title,
    required this.comment,
    this.isOwner = false,
    this.canReply = false,
    this.isVerified = false,
    this.isAnonymous = false,
    this.isFriendly = false,
    this.isResponsive = false,
    this.isTrustworthy = false,
    this.helpfulCount = 0,
    this.hasVoted = false,
    this.hasReported = false,
    this.sellerReply = '',
    this.createdAt,
  });

  final int id, seller, rating, helpfulCount;
  final String reviewerName, title, comment, sellerReply;
  final bool isOwner, canReply, isVerified, isAnonymous;
  final bool isFriendly, isResponsive, isTrustworthy, hasVoted, hasReported;
  final DateTime? createdAt;

  factory Review.fromJson(Map<String, dynamic> json) => Review(
    id: json['id'] as int,
    seller: json['seller'] as int,
    reviewerName: json['reviewer_name'] as String,
    rating: json['rating'] as int,
    title: json['title'] as String,
    comment: json['comment'] as String,
    isOwner: json['is_owner'] == true,
    canReply: json['can_reply'] == true,
    isVerified: json['is_verified_purchase'] == true,
    isAnonymous: json['is_anonymous'] == true,
    isFriendly: json['is_friendly'] == true,
    isResponsive: json['is_responsive'] == true,
    isTrustworthy: json['is_trustworthy'] == true,
    helpfulCount: json['helpful_count'] as int? ?? 0,
    hasVoted: json['has_voted'] == true,
    hasReported: json['has_reported'] == true,
    sellerReply: json['seller_reply'] as String? ?? '',
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
  );
}

class ReviewSeller {
  const ReviewSeller({
    required this.id,
    required this.username,
    required this.displayName,
    required this.totalReviews,
    this.averageRating,
  });
  final int id, totalReviews;
  final String username, displayName;
  final double? averageRating;

  factory ReviewSeller.fromJson(Map<String, dynamic> json) => ReviewSeller(
    id: json['id'] as int,
    username: json['username'] as String,
    displayName: json['display_name'] as String,
    totalReviews: json['total_reviews'] as int,
    averageRating: (json['average_rating'] as num?)?.toDouble(),
  );
}

class ReviewOrder {
  const ReviewOrder({
    required this.id,
    required this.seller,
    required this.number,
    required this.title,
    required this.sellerName,
  });
  final int id, seller;
  final String number, title, sellerName;

  factory ReviewOrder.fromJson(Map<String, dynamic> json) => ReviewOrder(
    id: json['id'] as int,
    seller: json['seller'] as int,
    number: json['number'] as String,
    title: json['title'] as String,
    sellerName: json['seller_name'] as String,
  );
}

class ReviewSummary {
  const ReviewSummary(this.total, this.average, this.breakdown);
  final int total;
  final double? average;
  final Map<int, int> breakdown;

  factory ReviewSummary.fromJson(Map<String, dynamic> json) => ReviewSummary(
    json['total_reviews'] as int,
    (json['average_rating'] as num?)?.toDouble(),
    {
      for (final row in json['rating_breakdown'] as List)
        row['rating'] as int: row['count'] as int,
    },
  );
}

class ReviewResults<T> {
  const ReviewResults(this.items, this.count, this.hasNext);
  final List<T> items;
  final int count;
  final bool hasNext;

  factory ReviewResults.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) parse,
  ) => ReviewResults(
    (json['results'] as List)
        .map((row) => parse(row as Map<String, dynamic>))
        .toList(),
    json['count'] as int,
    json['next'] != null,
  );
}
