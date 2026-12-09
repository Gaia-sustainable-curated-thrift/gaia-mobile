import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/routing/gaia_routes.dart';

import 'package:go_router/go_router.dart';

import '../../domain/entities/chat.dart';
import '../../data/chat_api.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/usecases/chat_usecases.dart';
import '../../../user/data/user_session.dart';
import '../../../../core/theme/gaia_theme.dart';

/// Inbox modul Chat: daftar percakapan user dengan seller, buyer, dan Gaia Care.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key, this.api, this.pollInterval});

  final ChatRepository? api;

  /// Jeda refresh otomatis inbox. null = 15 detik.
  final Duration? pollInterval;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final ChatRepository _api = widget.api ?? ChatApi();
  final _search = TextEditingController();
  late UserSession _session;
  String? _token;
  List<Conversation> _rows = const [];
  bool _started = false,
      _loading = false,
      _unreadOnly = false,
      _starting = false;
  String? _error;
  Timer? _poll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = UserScope.of(context);
    // Login/logout: buang data akun sebelumnya lalu muat ulang.
    if (!_started || _token != _session.api.token) {
      _started = true;
      _token = _session.api.token;
      _rows = const [];
      _error = null;
      _poll?.cancel();
      if (_token != null) {
        _load();
        _poll = Timer.periodic(
          widget.pollInterval ?? const Duration(seconds: 15),
          (_) => _load(silent: true),
        );
      }
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _search.dispose();
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final token = _token;
    if (token == null) return;
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final rows = await GetConversations(_api)(
        token,
        query: _search.text.trim(),
        unreadOnly: _unreadOnly,
      );
      if (!mounted || token != _token) return;
      setState(() {
        _rows = rows;
        _error = null;
      });
    } catch (error) {
      if (!mounted || token != _token) return;
      if (_sessionExpired(error, token)) return;
      if (!silent) setState(() => _error = error.toString());
    } finally {
      if (mounted && !silent) setState(() => _loading = false);
    }
  }

  bool _sessionExpired(Object error, String token) {
    if (error is ChatApiException &&
        error.sessionExpired &&
        _session.api.token == token) {
      _session.clear();
      return true;
    }
    return false;
  }

  Future<void> _open(Conversation conversation) async {
    final token = _token;
    if (token == null) return;
    await context.push<void>(
      GaiaRoutes.chatRoom(conversation.id),
      extra: (api: _api, token: token, conversation: conversation),
    );
    if (mounted) _load(silent: true);
  }

  Future<void> _startSupport() async {
    final token = _token;
    if (token == null || _starting) return;
    setState(() => _starting = true);
    try {
      final conversation = await StartConversation(_api)(token);
      if (mounted) await _open(conversation);
    } catch (error) {
      if (mounted && !_sessionExpired(error, token)) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _setFilter(bool unreadOnly) {
    if (_unreadOnly == unreadOnly) return;
    setState(() => _unreadOnly = unreadOnly);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_token == null) {
      return const ChatInfoState(
        icon: Icons.lock_outline,
        title: 'Masuk untuk membuka chat',
        message: 'Masuk lewat tab Akun untuk ngobrol dengan seller, menawar harga, dan menghubungi Gaia Care.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Pesan',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _starting ? null : _startSupport,
                icon: const Icon(Icons.support_agent_outlined, size: 18),
                label: const Text('Gaia Care'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Cari nama, produk, atau nomor pesanan',
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              suffixIcon: ValueListenableBuilder(
                valueListenable: _search,
                builder: (context, value, _) => value.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          _load();
                        },
                      ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(
                  'Semua',
                  style: TextStyle(
                    color: _unreadOnly ? GaiaTheme.oliveDark : Colors.white,
                  ),
                ),
                selected: !_unreadOnly,
                onSelected: (_) => _setFilter(false),
              ),
              ChoiceChip(
                label: Text(
                  'Belum dibaca',
                  style: TextStyle(
                    color: _unreadOnly ? Colors.white : GaiaTheme.oliveDark,
                  ),
                ),
                selected: _unreadOnly,
                onSelected: (_) => _setFilter(true),
              ),
            ],
          ),
        ),
        Expanded(child: _buildList()),
      ],
    );
  }

  Widget _buildList() {
    if (_loading && _rows.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _rows.isEmpty) {
      return ChatInfoState(
        icon: Icons.cloud_off_outlined,
        title: 'Chat belum bisa dimuat',
        message: _error!,
        onRetry: _load,
      );
    }
    if (_rows.isEmpty) {
      final searching = _search.text.trim().isNotEmpty;
      return ChatInfoState(
        icon: Icons.chat_bubble_outline,
        title: searching
            ? 'Tidak ada chat yang cocok'
            : _unreadOnly
            ? 'Semua pesan sudah dibaca'
            : 'Belum ada percakapan',
        message: searching || _unreadOnly
            ? 'Coba kata kunci atau filter lain.'
            : 'Tekan "Chat Seller" di detail produk, atau hubungi Gaia Care.',
        onRetry: _load,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _rows.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, indent: 76, color: GaiaTheme.line),
        itemBuilder: (context, index) => ConversationTile(
          conversation: _rows[index],
          onTap: () => _open(_rows[index]),
        ),
      ),
    );
  }
}

class ConversationTile extends StatelessWidget {
  const ConversationTile({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  final Conversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = conversation.unread > 0;
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: ChatAvatar(conversation: conversation),
      title: Text(
        conversation.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.titleSmall?.copyWith(
          fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            conversation.subject,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: GaiaTheme.olive),
          ),
          Text(
            conversation.preview.isEmpty
                ? 'Belum ada pesan'
                : conversation.preview,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: unread ? GaiaTheme.ink : GaiaTheme.muted,
              fontWeight: unread ? FontWeight.w600 : null,
            ),
          ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(formatChatTime(conversation.lastAt), style: textTheme.bodySmall),
          if (unread) ...[
            const SizedBox(height: 4),
            Badge(
              backgroundColor: GaiaTheme.wine,
              label: Text('${conversation.unread}'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Avatar chat: logo bantuan untuk Gaia Care, inisial untuk yang lain.
class ChatAvatar extends StatelessWidget {
  const ChatAvatar({super.key, required this.conversation, this.radius = 24});

  final Conversation conversation;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: GaiaTheme.soft,
    foregroundColor: GaiaTheme.oliveDark,
    child: conversation.kind == 'product'
        ? Text(
            conversation.initials,
            style: const TextStyle(fontWeight: FontWeight.w700),
          )
        : const Icon(Icons.support_agent_outlined),
  );
}

class ChatInfoState extends StatelessWidget {
  const ChatInfoState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: GaiaTheme.olive),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Muat ulang'),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Jam (HH:mm) kalau hari ini, selain itu tanggal (dd/mm).
String formatChatTime(DateTime time) {
  final now = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  if (time.year == now.year && time.month == now.month && time.day == now.day) {
    return '${two(time.hour)}:${two(time.minute)}';
  }
  return '${two(time.day)}/${two(time.month)}';
}

/// Rp150.000
String formatRupiah(int value) =>
    'Rp${value.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
