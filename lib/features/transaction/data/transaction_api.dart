import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/transaction.dart';

class TransactionApi {
  TransactionApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? endpoint;

  static const endpoint = String.fromEnvironment(
    'GAIA_TRANSACTION_API_BASE_URL',
    defaultValue:
        'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/transactions/',
  );

  final http.Client _client;
  final String _baseUrl;

  Future<List<Transaction>> fetchTransactions(String token) async {
    final response = await _client
        .get(
          Uri.parse(_baseUrl),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Token $token',
          },
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 401) {
      throw Exception('Sesi login habis. Silakan login kembali.');
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Gagal mengambil transaksi (${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));

    final List rows;
    if (decoded is List) {
      rows = decoded;
    } else if (decoded is Map && decoded['results'] is List) {
      rows = decoded['results'] as List;
    } else {
      throw Exception('Format respons transaksi tidak sesuai.');
    }

    return rows
        .map(
          (row) => Transaction.fromJson(
            row as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  void close() => _client.close();
}