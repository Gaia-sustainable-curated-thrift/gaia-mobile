import '../entities/chat.dart';
import '../repositories/chat_repository.dart';

/// Satu kelas = satu kemampuan chat. Halaman memanggilnya seperti fungsi.

class GetConversations {
  const GetConversations(this._repository);
  final ChatRepository _repository;

  Future<List<Conversation>> call(
    String token, {
    String query = '',
    bool unreadOnly = false,
  }) => _repository.fetchConversations(
    token,
    query: query,
    unreadOnly: unreadOnly,
  );
}

class GetConversation {
  const GetConversation(this._repository);
  final ChatRepository _repository;

  Future<Conversation> call(String token, int id) =>
      _repository.fetchConversation(token, id);
}

class StartConversation {
  const StartConversation(this._repository);
  final ChatRepository _repository;

  Future<Conversation> call(String token, {int? productId, int? orderId}) =>
      _repository.start(token, productId: productId, orderId: orderId);
}

class GetMessages {
  const GetMessages(this._repository);
  final ChatRepository _repository;

  Future<List<ChatMessage>> call(String token, int conversationId) =>
      _repository.fetchMessages(token, conversationId);
}

class SendTextMessage {
  const SendTextMessage(this._repository);
  final ChatRepository _repository;

  Future<ChatMessage> call(String token, int conversationId, String body) =>
      _repository.sendText(token, conversationId, body);
}

class SendOffer {
  const SendOffer(this._repository);
  final ChatRepository _repository;

  Future<ChatMessage> call(String token, int conversationId, int price) =>
      _repository.sendOffer(token, conversationId, price);
}

class SendImage {
  const SendImage(this._repository);
  final ChatRepository _repository;

  Future<ChatMessage> call(
    String token,
    int conversationId,
    List<int> bytes,
    String filename,
  ) => _repository.sendImage(token, conversationId, bytes, filename);
}

class RespondToOffer {
  const RespondToOffer(this._repository);
  final ChatRepository _repository;

  Future<ChatMessage> call(
    String token,
    int conversationId,
    int messageId, {
    required bool accept,
  }) => _repository.respondOffer(
    token,
    conversationId,
    messageId,
    accept: accept,
  );
}
