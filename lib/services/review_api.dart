import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/review.dart';

class ReviewApiException implements Exception {
  const ReviewApiException(
    this.message, {
    this.statusCode,
    this.sessionExpired = false,
  });
  final String message;
  final int? statusCode;
  final bool sessionExpired;
  @override
  String toString() => message;
}

/// Uses the existing UserSession token. No separate login or stored credentials.
class ReviewApi {
  ReviewApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _base = Uri.parse(baseUrl ?? endpoint);

  static const endpoint = String.fromEnvironment(
    'GAIA_REVIEW_API_BASE_URL',
    defaultValue: 'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/reviews/',
  );
  final http.Client _client;
  final Uri _base;

  Future<ReviewResults<ReviewSeller>> sellers({
    int page = 1,
    String search = '',
    String? token,
  }) async => ReviewResults.fromJson(
    await _request(
      'GET',
      'sellers/',
      token: token,
      query: {
        'page': '$page',
        if (search.trim().isNotEmpty) 'search': search.trim(),
      },
    ),
    ReviewSeller.fromJson,
  );

  Future<ReviewResults<Review>> reviews({
    int? seller,
    bool mine = false,
    int page = 1,
    int? rating,
    String sort = 'newest',
    String? token,
  }) async => ReviewResults.fromJson(
    await _request(
      'GET',
      mine ? 'mine/' : (seller == null ? '' : 'seller/$seller/'),
      token: token,
      query: {
        'page': '$page',
        'sort': sort,
        if (rating != null) 'rating': '$rating',
      },
    ),
    Review.fromJson,
  );

  Future<ReviewSummary> summary(int seller, {String? token}) async =>
      ReviewSummary.fromJson(
        await _request('GET', 'seller/$seller/summary/', token: token),
      );

  Future<ReviewResults<ReviewOrder>> eligibleOrders({
    required String token,
    int? seller,
    int page = 1,
  }) async => ReviewResults.fromJson(
    await _request(
      'GET',
      seller == null ? 'eligible-orders/' : 'seller/$seller/eligible-orders/',
      token: token,
      query: {'page': '$page'},
    ),
    ReviewOrder.fromJson,
  );

  Future<void> save({
    required String token,
    required Map<String, dynamic> data,
    int? id,
  }) async {
    await _request(
      id == null ? 'POST' : 'PATCH',
      id == null ? '' : '$id/',
      token: token,
      data: data,
    );
  }

  Future<void> delete(int id, {required String token}) async {
    await _request('DELETE', '$id/', token: token);
  }

  Future<void> helpful(int id, {required String token}) async {
    await _request('POST', '$id/helpful/', token: token);
  }

  Future<void> reply(int id, String? text, {required String token}) async {
    await _request(
      text == null ? 'DELETE' : 'POST',
      '$id/reply/',
      token: token,
      data: text == null ? null : {'reply': text.trim()},
    );
  }

  Future<void> report(
    int id, {
    required String token,
    required String reason,
    required String details,
  }) async {
    await _request(
      'POST',
      '$id/report/',
      token: token,
      data: {'reason': reason, 'details': details.trim()},
    );
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    String? token,
    Map<String, String>? query,
    Map<String, dynamic>? data,
  }) async {
    final uri = _base.resolve(path).replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Token $token';
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    try {
      final response = await (() async => http.Response.fromStream(
        await _client.send(request),
      ))().timeout(const Duration(seconds: 20));
      final dynamic body = response.bodyBytes.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = body is Map ? '${body['detail'] ?? ''}' : '';
        final expired =
            response.statusCode == 401 ||
            (response.statusCode == 403 &&
                detail.toLowerCase().contains('token'));
        final message = expired
            ? 'Sesi berakhir. Silakan masuk kembali melalui Akun.'
            : body is Map
            ? body.entries
                  .map((entry) {
                    final value = entry.value;
                    final text = value is List ? value.join(' ') : '$value';
                    return entry.key == 'detail' ? text : '${entry.key}: $text';
                  })
                  .join('\n')
            : 'Permintaan review gagal (${response.statusCode}).';
        throw ReviewApiException(
          message,
          statusCode: response.statusCode,
          sessionExpired: expired,
        );
      }
      if (body is! Map<String, dynamic>) throw const FormatException();
      return body;
    } on TimeoutException {
      throw const ReviewApiException(
        'Server terlalu lama merespons. Coba lagi.',
      );
    } on http.ClientException {
      throw const ReviewApiException(
        'Tidak dapat terhubung. Periksa koneksi internet.',
      );
    } on FormatException {
      throw const ReviewApiException(
        'Respons server tidak sesuai. Coba lagi nanti.',
      );
    }
  }

  void close() => _client.close();
}
