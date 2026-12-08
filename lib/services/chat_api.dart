import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/chat.dart';

class ChatApiException implements Exception {
  const ChatApiException(this.message, {this.sessionExpired = false});
  final String message;

  /// true kalau token ditolak server, jadi user perlu login ulang.
  final bool sessionExpired;

  @override
  String toString() => message;
}

/// Semua HTTP modul Chat (`/api/chat/`). Token diambil dari `UserSession`.
class ChatApi {
  ChatApi({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _base = Uri.parse(baseUrl ?? endpoint);

  static const endpoint = String.fromEnvironment(
    'GAIA_CHAT_API_URL',
    defaultValue: 'https://danar-iqbal-gaia.pws.cs.ui.ac.id/api/chat/',
  );

  final http.Client _client;
  final Uri _base;

  // Inbox dan chat

  Future<List<Conversation>> fetchConversations(
    String token, {
    String query = '',
    bool unreadOnly = false,
  }) async {
    final rows = await _json('GET', 'conversations/', token, query: {
      if (query.isNotEmpty) 'q': query,
      if (unreadOnly) 'filter': 'unread',
    }) as List;
    return rows
        .map((row) => Conversation.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<Conversation> fetchConversation(String token, int id) async =>
      Conversation.fromJson(
        await _json('GET', 'conversations/$id/', token)
            as Map<String, dynamic>,
      );

  Future<int> unreadCount(String token) async {
    final body = await _json('GET', 'conversations/unread-count/', token)
        as Map<String, dynamic>;
    return (body['unread'] as num?)?.toInt() ?? 0;
  }

  /// Buka chat produk ([productId]), chat pesanan ([orderId]), atau Gaia Care.
  Future<Conversation> start(String token, {int? productId, int? orderId}) async =>
      Conversation.fromJson(
        await _json('POST', 'conversations/start/', token, data: {
          'product_id': ?productId,
          'order_id': ?orderId,
        }) as Map<String, dynamic>,
      );

  // Pesan

  Future<List<ChatMessage>> fetchMessages(
    String token,
    int conversationId, {
    int after = 0,
  }) async {
    final rows = await _json(
      'GET',
      'conversations/$conversationId/messages/',
      token,
      query: after > 0 ? {'after': '$after'} : null,
    ) as List;
    return rows
        .map((row) => ChatMessage.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<ChatMessage> sendText(String token, int conversationId, String body) =>
      _sendMessage(token, conversationId, {'kind': 'text', 'body': body});

  Future<ChatMessage> sendOffer(String token, int conversationId, int price) =>
      _sendMessage(
          token, conversationId, {'kind': 'offer', 'offer_price': price});

  Future<ChatMessage> sendImage(
    String token,
    int conversationId,
    List<int> bytes,
    String filename,
  ) async {
    final request = http.MultipartRequest(
      'POST',
      _base.resolve('conversations/$conversationId/messages/'),
    )
      ..fields['kind'] = 'image'
      ..files.add(
          http.MultipartFile.fromBytes('image', bytes, filename: filename));
    return ChatMessage.fromJson(
      await _send(request, token) as Map<String, dynamic>,
    );
  }

  /// Seller menerima ([accept] true) atau menolak penawaran.
  Future<ChatMessage> respondOffer(
    String token,
    int conversationId,
    int messageId, {
    required bool accept,
  }) async =>
      ChatMessage.fromJson(
        await _json(
          'POST',
          'conversations/$conversationId/offers/$messageId/',
          token,
          data: {'action': accept ? 'accept' : 'decline'},
        ) as Map<String, dynamic>,
      );

  Future<ChatMessage> _sendMessage(
    String token,
    int conversationId,
    Map<String, dynamic> data,
  ) async =>
      ChatMessage.fromJson(
        await _json(
          'POST',
          'conversations/$conversationId/messages/',
          token,
          data: data,
        ) as Map<String, dynamic>,
      );

  // HTTP

  Future<Object?> _json(
    String method,
    String path,
    String token, {
    Map<String, String>? query,
    Map<String, dynamic>? data,
  }) {
    var uri = _base.resolve(path);
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }
    final request = http.Request(method, uri);
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    return _send(request, token);
  }

  Future<Object?> _send(http.BaseRequest request, String token) async {
    request
      ..followRedirects = false
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Token $token';
    try {
      final response = await (() async => http.Response.fromStream(
            await _client.send(request),
          ))()
          .timeout(const Duration(seconds: 20));
      final Object? body = response.bodyBytes.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return body;
      }
      final detail = body is Map ? '${body['detail'] ?? ''}' : '';
      final expired = response.statusCode == 401 ||
          (response.statusCode == 403 &&
              detail.toLowerCase().contains('credentials'));
      if (expired) {
        throw const ChatApiException(
          'Sesi berakhir. Silakan masuk kembali melalui Akun.',
          sessionExpired: true,
        );
      }
      if (response.statusCode == 404) {
        throw const ChatApiException('Chat tidak ditemukan.');
      }
      throw ChatApiException(
        body is Map
            ? body.values
                .map((value) => value is List ? value.join(' ') : '$value')
                .join('\n')
            : 'Permintaan chat gagal (${response.statusCode}).',
      );
    } on TimeoutException {
      throw const ChatApiException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const ChatApiException(
          'Tidak dapat terhubung. Periksa koneksi internet.');
    } on FormatException {
      throw const ChatApiException(
          'Respons server tidak sesuai. Coba lagi nanti.');
    }
  }

  void close() => _client.close();
}
