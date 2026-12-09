import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/entities/review.dart';
import '../domain/repositories/review_repository.dart';
import 'review_mapper.dart';

class ReviewApiException implements Exception {
  const ReviewApiException(this.message, {this.sessionExpired = false});
  final String message;
  final bool sessionExpired;
  @override
  String toString() => message;
}

/// Semua HTTP ada di sini; widget cukup memanggil fetch, save, atau delete.
class ReviewApi implements ReviewRepository {
  ReviewApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _base = Uri.parse(baseUrl ?? endpoint);

  static const endpoint = String.fromEnvironment(
    'GAIA_REVIEW_API_BASE_URL',
    defaultValue: 'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/reviews/',
  );
  final http.Client _client;
  final Uri _base;

  @override
  Future<ReviewList> fetchReviews({
    bool mine = false,
    int page = 1,
    String? token,
    int? sellerId,
  }) async => ReviewMapper.reviews(
    await _request(
      'GET',
      sellerId != null ? 'seller/$sellerId/' : (mine ? 'mine/' : ''),
      token: token,
      page: page,
    ),
  );

  @override
  Future<ReviewOrderList> fetchOrders({
    required String token,
    int page = 1,
  }) async => ReviewMapper.orders(
    await _request('GET', 'eligible-orders/', token: token, page: page),
  );

  @override
  Future<void> save({
    required String token,
    required int rating,
    required String title,
    required String comment,
    int? order,
    int? id,
  }) async {
    await _request(
      id == null ? 'POST' : 'PATCH',
      id == null ? '' : '$id/',
      token: token,
      data: {
        if (id == null) 'order': order,
        'rating': rating,
        'title': title.trim(),
        'comment': comment.trim(),
      },
    );
  }

  @override
  Future<void> delete(int id, {required String token}) async {
    await _request('DELETE', '$id/', token: token);
  }

  @override
  Future<void> toggleHelpful(int id, {required String token}) async {
    await _request('POST', '$id/helpful/', token: token);
  }

  @override
  Future<void> reply(
    int id, {
    required String token,
    required String? text,
  }) async {
    await _request(
      text == null ? 'DELETE' : 'POST',
      '$id/reply/',
      token: token,
      data: text == null ? null : {'reply': text.trim()},
    );
  }

  @override
  Future<void> report(
    int id, {
    required String token,
    required ReviewReportReason reason,
    required String details,
  }) async {
    await _request(
      'POST',
      '$id/report/',
      token: token,
      data: {'reason': reason.name, 'details': details.trim()},
    );
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    String? token,
    int? page,
    Map<String, dynamic>? data,
  }) async {
    final uri = _base
        .resolve(path)
        .replace(queryParameters: page == null ? null : {'page': '$page'});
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
        final authDetail = detail.trim().toLowerCase();
        final expired =
            response.statusCode == 401 ||
            (response.statusCode == 403 &&
                (authDetail.contains('token') ||
                    authDetail.startsWith('sesi berakhir.')));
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
        throw ReviewApiException(message, sessionExpired: expired);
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

  @override
  void close() => _client.close();
}
