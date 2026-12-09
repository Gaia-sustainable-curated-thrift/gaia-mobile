import '../domain/entities/transaction.dart';

/// Mengubah JSON dari Django menjadi entitas [Transaction].
class TransactionMapper {
  static Transaction fromJson(Map<String, dynamic> json) {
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
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
      courier: json['courier']?.toString() ?? '',
      trackingNumber: json['tracking_number']?.toString() ?? '',
      statusNote: json['status_note']?.toString() ?? '',
    );
  }
}
