
class Transaction {
  const Transaction({
    required this.id,
    required this.number,
    required this.date,
    required this.status,
    required this.title,
    required this.condition,
    required this.image,
    required this.subtotal,
    required this.shipping,
    required this.total,
    required this.paymentMethod,
    this.expiresAt,
  });

  final int id;
  final String number;
  final DateTime? date;
  final String status;
  final String title;
  final String condition;
  final String image;
  final int subtotal;
  final int shipping;
  final int total;
  final String paymentMethod;
  final DateTime? expiresAt;

  factory Transaction.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic value) {
      if (value is num) return value.toInt();
      return int.tryParse('$value') ?? 0;
    }

    return Transaction(
      id: toInt(json['id']),
      number: json['number']?.toString() ?? '',
      date: DateTime.tryParse(json['date']?.toString() ?? ''),
      status: json['status']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Produk',
      condition: json['condition']?.toString() ?? '',
      image: json['image']?.toString() ?? '',
      subtotal: toInt(json['subtotal']),
      shipping: toInt(json['shipping']),
      total: toInt(json['total']),
      paymentMethod: json['payment_method']?.toString() ?? '',
      expiresAt: DateTime.tryParse(
        json['expires_at']?.toString() ?? '',
      ),
    );
  }
}
