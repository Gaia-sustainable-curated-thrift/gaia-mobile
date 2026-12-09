import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/entities/transaction.dart';
import '../domain/repositories/transaction_repository.dart';
import 'transaction_mapper.dart';

class TransactionApi implements TransactionRepository {
  TransactionApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? endpoint;

  static const endpoint = String.fromEnvironment(
    'GAIA_TRANSACTION_API_BASE_URL',
    defaultValue: 'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/transactions/',
  );

  final http.Client _client;
  final String _baseUrl;

  Future<dynamic> _request(
    String token,
    String path, {
    Map<String, Object>? data,
  }) async {
    final request = http.Request(
      data == null ? 'GET' : 'POST',
      Uri.parse(_baseUrl).resolve(path),
    )..followRedirects = false;
    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Token $token',
    });
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    final response = await (() async => http.Response.fromStream(
      await _client.send(request),
    ))().timeout(const Duration(seconds: 20));
    if (response.statusCode == 401) {
      throw const TransactionApiException(
        'Sesi login habis. Silakan masuk kembali.',
      );
    }
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const TransactionApiException('Respons transaksi tidak sesuai.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = body is Map ? body['detail'] ?? body['error'] : null;
      final fieldErrors = <String, String>{};
      if (body is Map) {
        for (final group in ['address_errors', 'payment_errors']) {
          final fields = body[group];
          if (fields is! Map) continue;
          for (final entry in fields.entries) {
            final errors = entry.value;
            if (errors is List && errors.isNotEmpty) {
              fieldErrors['${entry.key}'] = errors.join(' ');
            }
          }
        }
      }
      throw TransactionApiException(
        detail?.toString() ??
            'Permintaan transaksi gagal (${response.statusCode}).',
        refreshBag: response.statusCode == 409,
        fieldErrors: fieldErrors,
      );
    }
    return body;
  }

  Future<List<Transaction>> checkout(
    String token,
    Map<String, String> shippingAndPayment,
    Map<int, int> expectedPrices,
  ) async {
    final result = await _request(
      token,
      'checkout/',
      data: {
        ...shippingAndPayment,
        'product_ids': expectedPrices.keys.toList(),
        'expected_prices': {
          for (final entry in expectedPrices.entries)
            '${entry.key}': entry.value,
        },
      },
    );
    if (result is! Map || result['orders'] is! List) {
      throw const TransactionApiException('Respons checkout tidak sesuai.');
    }
    return (result['orders'] as List)
        .map((row) => TransactionMapper.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Transaction> fetchTransaction(String token, int id) async {
    return _order(await _request(token, '$id/'));
  }

  @override
  Future<Transaction> actOnOrder(
    String token,
    int id,
    BuyerOrderAction action,
  ) async {
    return _order(await _request(token, '$id/${action.name}/', data: {}));
  }

  Transaction _order(dynamic result) {
    if (result is! Map<String, dynamic>) {
      throw const TransactionApiException(
        'Format detail pesanan tidak sesuai.',
      );
    }
    return TransactionMapper.fromJson(result);
  }

  @override
  Future<List<Transaction>> fetchTransactions(String token) async {
    final decoded = await _request(token, '');

    final List rows;
    if (decoded is List) {
      rows = decoded;
    } else if (decoded is Map && decoded['results'] is List) {
      rows = decoded['results'] as List;
    } else {
      throw Exception('Format respons transaksi tidak sesuai.');
    }

    return rows
        .map((row) => TransactionMapper.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  @override
  void close() => _client.close();
}

class TransactionApiException implements Exception {
  const TransactionApiException(
    this.message, {
    this.refreshBag = false,
    this.fieldErrors = const {},
  });
  final String message;
  final bool refreshBag;
  final Map<String, String> fieldErrors;
  @override
  String toString() => message;
}
