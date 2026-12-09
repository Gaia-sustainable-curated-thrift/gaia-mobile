import '../entities/chat.dart';

/// Kontrak sumber data chat. Domain hanya mengenal ini, bukan HTTP.
abstract class ChatRepository {
  Future<List<Conversation>> fetchConversations(
    String token, {
    String query = '',
    bool unreadOnly = false,
  });

  Future<Conversation> fetchConversation(String token, int id);

  Future<int> unreadCount(String token);

  /// Buka chat produk ([productId]), chat pesanan ([orderId]), atau Gaia Care.
  Future<Conversation> start(String token, {int? productId, int? orderId});

  Future<List<ChatMessage>> fetchMessages(
    String token,
    int conversationId, {
    int after = 0,
  });

  Future<ChatMessage> sendText(String token, int conversationId, String body);

  Future<ChatMessage> sendOffer(String token, int conversationId, int price);

  Future<ChatMessage> sendImage(
    String token,
    int conversationId,
    List<int> bytes,
    String filename,
  );

  /// Seller menerima ([accept] true) atau menolak penawaran.
  Future<ChatMessage> respondOffer(
    String token,
    int conversationId,
    int messageId, {
    required bool accept,
  });

  void close();
}
