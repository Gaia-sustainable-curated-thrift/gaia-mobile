import 'dart:async';

import 'package:flutter/material.dart';
import '../../../../core/routing/gaia_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/entities/chat.dart';
import '../../data/chat_api.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/usecases/chat_usecases.dart';
import '../../../user/data/user_session.dart';
import '../../../../core/theme/gaia_theme.dart';
import 'chat_page.dart';

/// Ruang chat: isi percakapan, kirim teks/foto, dan tawar-menawar harga.
class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({
    super.key,
    required this.api,
    required this.token,
    required this.conversation,
    this.pollInterval,
    this.imagePicker,
  });

  final ChatRepository api;
  final String token;
  final Conversation conversation;

  /// Jeda polling pesan baru. null = 4 detik.
  final Duration? pollInterval;

  /// Bisa diganti di test.
  final Future<XFile?> Function()? imagePicker;

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final _input = TextEditingController();
  late Conversation _conversation = widget.conversation;
  List<ChatMessage> _messages = const [];
  bool _loading = true, _sending = false;
  final Set<int> _answering = {};
  String? _error;
  Timer? _poll;

  ChatRepository get _api => widget.api;
  String get _token => widget.token;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(
      widget.pollInterval ?? const Duration(seconds: 4),
      (_) => _refresh(),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        GetMessages(_api)(_token, _conversation.id),
        GetConversation(_api)(_token, _conversation.id),
      ]);
      if (!mounted) return;
      setState(() {
        _messages = results[0] as List<ChatMessage>;
        _conversation = results[1] as Conversation;
      });
    } catch (error) {
      if (mounted && !_handleSession(error)) {
        setState(() => _error = '$error');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Polling: ambil ulang semua pesan supaya status Dibaca dan offer ikut terbaru.
  Future<void> _refresh() async {
    if (_loading || _error != null) return;
    try {
      final rows = await GetMessages(_api)(_token, _conversation.id);
      if (mounted) setState(() => _messages = rows);
    } catch (error) {
      if (mounted) _handleSession(error);
    }
  }

  Future<void> _refreshConversation() async {
    try {
      final conversation = await GetConversation(_api)(
        _token,
        _conversation.id,
      );
      if (mounted) setState(() => _conversation = conversation);
    } catch (_) {
      // Info chat lama tetap dipakai.
    }
  }

  /// Token ditolak: logout lokal lalu keluar dari ruang chat.
  bool _handleSession(Object error) {
    if (error is! ChatApiException || !error.sessionExpired) return false;
    _poll?.cancel();
    final session = UserScope.maybeOf(context);
    if (session != null && session.api.token == _token) session.clear();
    _toast(error.message);
    Navigator.of(context).maybePop();
    return true;
  }

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _deliver(Future<ChatMessage> Function() send) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final message = await send();
      if (!mounted) return;
      setState(
        () => _messages = [
          ..._messages.where((m) => m.id != message.id),
          message,
        ],
      );
    } catch (error) {
      if (mounted && !_handleSession(error)) _toast('$error');
      rethrow;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendText() async {
    final body = _input.text.trim();
    if (body.isEmpty) return;
    try {
      await _deliver(
        () => SendTextMessage(_api)(_token, _conversation.id, body),
      );
      _input.clear();
    } catch (_) {
      // Teks dibiarkan di kolom supaya bisa dikirim ulang.
    }
  }

  Future<void> _sendImage() async {
    final picker =
        widget.imagePicker ??
        () => ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          imageQuality: 85,
        );
    final file = await picker();
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      if (mounted) _toast('Foto maksimal 5 MB.');
      return;
    }
    try {
      await _deliver(
        () => SendImage(_api)(_token, _conversation.id, bytes, file.name),
      );
    } catch (_) {}
  }

  Future<void> _makeOffer() async {
    final price = await showDialog<int>(
      context: context,
      builder: (_) => _OfferDialog(listPrice: _conversation.product?.price),
    );
    if (price == null || !mounted) return;
    try {
      await _deliver(() => SendOffer(_api)(_token, _conversation.id, price));
    } catch (_) {}
  }

  Future<void> _answerOffer(ChatMessage offer, bool accept) async {
    if (_answering.contains(offer.id)) return;
    setState(() => _answering.add(offer.id));
    try {
      final updated = await RespondToOffer(_api)(
        _token,
        _conversation.id,
        offer.id,
        accept: accept,
      );
      if (!mounted) return;
      setState(
        () => _messages = [
          for (final m in _messages) m.id == updated.id ? updated : m,
        ],
      );
      _toast(
        accept
            ? 'Penawaran diterima. Buyer bisa checkout dengan harga ini.'
            : 'Penawaran ditolak.',
      );
      _refreshConversation();
    } catch (error) {
      if (mounted && !_handleSession(error)) _toast('$error');
    } finally {
      if (mounted) setState(() => _answering.remove(offer.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final conversation = _conversation;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            ChatAvatar(conversation: conversation, radius: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    conversation.subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          if (conversation.kind == 'product')
            _ProductStrip(product: conversation.product),
          Expanded(child: _buildThread()),
          _Composer(
            controller: _input,
            sending: _sending,
            canOffer: conversation.canOffer,
            onSend: _sendText,
            onImage: _sendImage,
            onOffer: _makeOffer,
          ),
        ],
      ),
    );
  }

  Widget _buildThread() {
    if (_loading && _messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ChatInfoState(
        icon: Icons.cloud_off_outlined,
        title: 'Pesan belum bisa dimuat',
        message: _error!,
        onRetry: _load,
      );
    }
    if (_messages.isEmpty) {
      return ChatInfoState(
        icon: Icons.waving_hand_outlined,
        title: 'Belum ada pesan',
        message: _conversation.canOffer
            ? 'Sapa seller, tanya detail barang, atau ajukan penawaran.'
            : 'Tulis pesan pertama di bawah.',
      );
    }
    // reverse: pesan terbaru menempel di bawah dan list mulai dari bawah.
    final rows = _messages.reversed.toList();
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final message = rows[index];
        return MessageBubble(
          message: message,
          canAnswer:
              _conversation.isSeller && !message.mine && message.isPendingOffer,
          answering: _answering.contains(message.id),
          onAnswer: (accept) => _answerOffer(message, accept),
        );
      },
    );
  }
}

class _ProductStrip extends StatelessWidget {
  const _ProductStrip({required this.product});
  final ChatProduct? product;

  @override
  Widget build(BuildContext context) {
    final item = product;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: GaiaTheme.line)),
      ),
      child: item == null
          ? Text(
              'Listing ini sudah tidak tersedia.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          : Row(
              children: [
                _Thumb(url: item.imageUrl, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        formatRupiah(item.price),
                        style: const TextStyle(
                          color: GaiaTheme.olive,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.canOffer,
    required this.onSend,
    required this.onImage,
    required this.onOffer,
  });

  final TextEditingController controller;
  final bool sending, canOffer;
  final VoidCallback onSend, onImage, onOffer;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: GaiaTheme.line)),
        ),
        padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Kirim foto',
              onPressed: sending ? null : onImage,
              icon: const Icon(Icons.photo_outlined),
            ),
            if (canOffer)
              IconButton(
                tooltip: 'Ajukan penawaran',
                onPressed: sending ? null : onOffer,
                icon: const Icon(Icons.local_offer_outlined),
              ),
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: const InputDecoration(
                  hintText: 'Tulis pesan...',
                  isDense: true,
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              tooltip: 'Kirim',
              onPressed: sending ? null : onSend,
              icon: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    ),
  );
}

class _OfferDialog extends StatefulWidget {
  const _OfferDialog({this.listPrice});
  final int? listPrice;

  @override
  State<_OfferDialog> createState() => _OfferDialogState();
}

class _OfferDialogState extends State<_OfferDialog> {
  final _price = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _submit() {
    final value = int.tryParse(_price.text);
    if (value == null || value <= 0) {
      setState(() => _error = 'Masukkan harga yang valid.');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ajukan penawaran'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.listPrice != null)
          Text('Harga listing ${formatRupiah(widget.listPrice!)}'),
        const SizedBox(height: 12),
        TextField(
          controller: _price,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            prefixText: 'Rp ',
            labelText: 'Harga tawaran',
            errorText: _error,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Kalau seller menerima, harga ini dipakai saat checkout.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Batal'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Kirim')),
    ],
  );
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.canAnswer = false,
    this.answering = false,
    this.onAnswer,
  });

  final ChatMessage message;

  /// Tampilkan tombol Terima/Tolak (seller, offer pending).
  final bool canAnswer, answering;
  final void Function(bool accept)? onAnswer;

  @override
  Widget build(BuildContext context) {
    if (message.kind == 'system') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: GaiaTheme.soft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              message.body,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      );
    }
    final mine = message.mine;
    final fg = mine ? Colors.white : GaiaTheme.ink;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: mine ? GaiaTheme.olive : Colors.white,
          border: mine ? null : Border.all(color: GaiaTheme.line),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(mine ? 14 : 4),
            bottomRight: Radius.circular(mine ? 4 : 14),
          ),
        ),
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _content(context, fg),
            const SizedBox(height: 4),
            Text(
              '${formatChatTime(message.createdAt)}${mine && message.read ? ' · Dibaca' : ''}',
              style: TextStyle(
                fontSize: 11,
                color: mine ? Colors.white70 : GaiaTheme.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, Color fg) {
    switch (message.kind) {
      case 'image':
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: message.imageUrl == null
              ? Text('Foto tidak tersedia', style: TextStyle(color: fg))
              : Image.network(
                  message.imageUrl!,
                  width: 220,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      Text('Foto gagal dimuat', style: TextStyle(color: fg)),
                ),
        );
      case 'product':
        final product = message.product;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Thumb(url: product?.imageUrl, size: 48),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product?.title ?? 'Produk sudah tidak tersedia',
                    style: TextStyle(color: fg, fontWeight: FontWeight.w600),
                  ),
                  if (product != null)
                    Text(
                      formatRupiah(product.price),
                      style: TextStyle(color: fg),
                    ),
                ],
              ),
            ),
          ],
        );
      case 'offer':
        return _offer(context, fg);
      default:
        return Text(message.body, style: TextStyle(color: fg));
    }
  }

  Widget _offer(BuildContext context, Color fg) {
    final (label, color) = switch (message.offerStatus) {
      'accepted' => ('Diterima', const Color(0xFF2E7D32)),
      'declined' => ('Ditolak', GaiaTheme.wine),
      _ => ('Menunggu jawaban', GaiaTheme.muted),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_offer_outlined, size: 16, color: fg),
            const SizedBox(width: 6),
            Text('Penawaran harga', style: TextStyle(color: fg)),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          formatRupiah(message.offerPrice ?? 0),
          style: TextStyle(
            color: fg,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (canAnswer) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: answering ? null : () => onAnswer?.call(false),
                child: const Text('Tolak'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: answering ? null : () => onAnswer?.call(true),
                child: const Text('Terima'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.url, required this.size});
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: GaiaTheme.soft,
      child: const Icon(Icons.checkroom_outlined, color: GaiaTheme.muted),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: url == null
          ? placeholder
          : Image.network(
              url!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

/// Tombol untuk membuka chat dari modul lain:
/// `ChatStartButton(productId: id)` di detail produk (chat seller), atau
/// `ChatStartButton(orderId: id)` di detail pesanan (chat Gaia Care).
class ChatStartButton extends StatefulWidget {
  const ChatStartButton({super.key, this.productId, this.orderId, this.api});

  final int? productId;
  final int? orderId;
  final ChatRepository? api;

  @override
  State<ChatStartButton> createState() => _ChatStartButtonState();
}

class _ChatStartButtonState extends State<ChatStartButton> {
  late final ChatRepository _api = widget.api ?? ChatApi();
  bool _busy = false;

  @override
  void dispose() {
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _start() async {
    final session = UserScope.maybeOf(context);
    final token = session?.api.token;
    final messenger = ScaffoldMessenger.of(context);
    if (token == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Masuk melalui tab Akun untuk memulai chat.'),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final conversation = await StartConversation(_api)(
        token,
        productId: widget.productId,
        orderId: widget.orderId,
      );
      if (!mounted) return;
      await context.push<void>(
        GaiaRoutes.chatRoom(conversation.id),
        extra: (api: _api, token: token, conversation: conversation),
      );
    } catch (error) {
      if (error is ChatApiException &&
          error.sessionExpired &&
          session?.api.token == token) {
        session?.clear();
      }
      messenger.showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _busy ? null : _start,
    icon: _busy
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.chat_bubble_outline),
    label: Text(widget.orderId != null ? 'Tanya Gaia Care' : 'Chat Seller'),
  );
}
