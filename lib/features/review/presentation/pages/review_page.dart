import 'package:flutter/material.dart';

import '../../../../core/routing/gaia_routes.dart';

import 'package:go_router/go_router.dart';

import '../../domain/entities/review.dart';
import '../../data/review_api.dart';
import '../../domain/repositories/review_repository.dart';
import '../../domain/usecases/review_usecases.dart';
import '../../../user/data/user_session.dart';
import '../../../../core/design_system/gaia_design.dart';
import 'review_action_dialogs.dart';
import '../../../../core/theme/gaia_theme.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, this.api, this.sellerId, this.sellerName});
  final ReviewRepository? api;
  final int? sellerId;
  final String? sellerName;
  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  late final ReviewRepository _api = widget.api ?? ReviewApi();
  late final _getReviews = GetReviews(_api);
  late final _deleteReview = DeleteReview(_api);
  late UserSession _session;
  Future<ReviewList>? _future;
  String? _token;
  bool _mine = false, _deleting = false;
  final _pendingActions = <int>{};
  int _page = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = UserScope.of(context);
    // Muat ulang saat login/logout agar data akun sebelumnya tidak tertinggal.
    if (_future == null || _token != _session.api.token) {
      _token = _session.api.token;
      _page = 1;
      _reload();
    }
  }

  void _reload() {
    final request = _fetch();
    setState(() {
      _future = request;
    });
  }

  Future<ReviewList> _fetch() async {
    final token = _token;
    if (_mine && token == null) return const ReviewList([], false);
    try {
      return await _getReviews(
        mine: _mine,
        page: _page,
        token: token,
        sellerId: widget.sellerId,
      );
    } catch (error) {
      _checkSession(error, token);
      rethrow;
    }
  }

  void _checkSession(Object error, String? token) {
    if (mounted &&
        error is ReviewApiException &&
        error.sessionExpired &&
        token != null &&
        _session.api.token == token) {
      _session.clear();
    }
  }

  Future<void> _openForm([Review? review]) async {
    final saved = await context.push<bool>(
      GaiaRoutes.reviewForm,
      extra: (api: _api, review: review, order: null as ReviewOrder?),
    );
    if (saved == true && mounted) {
      _page = 1;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review berhasil disimpan.')),
      );
    }
  }

  Future<void> _delete(Review review) async {
    final token = _token;
    if (token == null || _deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus review?'),
        content: const Text(
          'Review ini akan dihapus. Pesanan dapat direview kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus review'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _session.api.token != token) return;
    setState(() => _deleting = true);
    try {
      await _deleteReview(review.id, token: token);
      if (!mounted || _session.api.token != token) return;
      _page = 1;
      _reload();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Review berhasil dihapus.')));
    } catch (error) {
      if (!mounted || _session.api.token != token) return;
      _checkSession(error, token);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  void dispose() {
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _runAction(
    Review review,
    Future<void> Function(String token) action, {
    String? confirmation,
  }) async {
    final token = _token;
    if (token == null || _pendingActions.contains(review.id)) return;
    setState(() => _pendingActions.add(review.id));
    try {
      await action(token);
      if (!mounted || _session.api.token != token) return;
      _reload();
      if (confirmation != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(confirmation)));
      }
    } catch (error) {
      if (!mounted || _session.api.token != token) return;
      _checkSession(error, token);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _pendingActions.remove(review.id));
    }
  }

  Future<void> _editReply(Review review) async {
    final token = _token;
    final reply = await showReviewReplyDialog(context, review.sellerReply);
    if (!mounted || reply == null || token != _token) return;
    await _runAction(
      review,
      (token) => _api.reply(review.id, token: token, text: reply),
    );
  }

  Future<void> _deleteReply(Review review) async {
    final token = _token;
    final confirmed = await showGaiaConfirmation(
      context,
      title: 'Hapus balasan?',
      message: 'Balasan seller akan dihapus dari review ini.',
      confirmLabel: 'Hapus',
      cancelLabel: 'Batal',
    );
    if (!mounted || !confirmed || token != _token) return;
    await _runAction(
      review,
      (token) => _api.reply(review.id, token: token, text: null),
    );
  }

  Future<void> _report(Review review) async {
    final token = _token;
    final report = await showReviewReportDialog(context);
    if (!mounted || report == null || token != _token) return;
    await _runAction(
      review,
      (token) => _api.report(
        review.id,
        token: token,
        reason: report.reason,
        details: report.details,
      ),
      confirmation: 'Laporan review terkirim.',
    );
  }

  Widget _reviewActions(Review review) {
    final pending = _pendingActions.contains(review.id);
    return Wrap(
      spacing: 8,
      children: [
        TextButton.icon(
          onPressed:
              _token == null || review.isOwner || review.canReply || pending
              ? null
              : () => _runAction(
                  review,
                  (token) => _api.toggleHelpful(review.id, token: token),
                ),
          icon: Icon(
            review.hasVoted ? Icons.thumb_up : Icons.thumb_up_outlined,
            size: 16,
          ),
          label: Text('Membantu (${review.helpfulCount})'),
        ),
        if (_token != null && !review.isOwner)
          TextButton(
            onPressed: review.hasReported || pending
                ? null
                : () => _report(review),
            child: Text(review.hasReported ? 'Sudah dilaporkan' : 'Laporkan'),
          ),
        if (_token != null && review.canReply) ...[
          TextButton(
            onPressed: pending ? null : () => _editReply(review),
            child: Text(review.sellerReply.isEmpty ? 'Balas' : 'Edit balasan'),
          ),
          if (review.sellerReply.isNotEmpty)
            TextButton(
              onPressed: pending ? null : () => _deleteReply(review),
              child: const Text('Hapus balasan'),
            ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          children: [
            const Text(
              'PENGALAMAN BELANJA',
              style: TextStyle(
                color: GaiaTheme.wine,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.6,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              widget.sellerId == null
                  ? 'Review & Rating'
                  : (widget.sellerName ?? 'Review seller'),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            if (widget.sellerId == null)
              const Text(
                'Bagikan pengalaman belanja setelah pesanan selesai.',
                style: TextStyle(color: GaiaTheme.muted, height: 1.6),
              ),
            const SizedBox(height: 24),
            if (widget.sellerId == null)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Semua review'),
                    selected: !_mine,
                    labelStyle: TextStyle(
                      color: !_mine ? Colors.white : GaiaTheme.ink,
                    ),
                    onSelected: (_) {
                      _mine = false;
                      _page = 1;
                      _reload();
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Review saya'),
                    selected: _mine,
                    labelStyle: TextStyle(
                      color: _mine ? Colors.white : GaiaTheme.ink,
                    ),
                    onSelected: (_) {
                      _mine = true;
                      _page = 1;
                      _reload();
                    },
                  ),
                ],
              ),
            if (_token != null && widget.sellerId == null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: GaiaTheme.wine),
                onPressed: _deleting ? null : () => _openForm(),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Tulis review'),
              ),
            ],
            if (_token == null && widget.sellerId == null)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: GaiaTheme.soft,
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.person_outline,
                          color: GaiaTheme.olive,
                          size: 22,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Masuk melalui menu Account untuk menulis atau mengelola review.',
                            style: TextStyle(
                              color: GaiaTheme.oliveDark,
                              fontSize: 12,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            // FutureBuilder menampilkan loading, error, atau data dari request terbaru.
            FutureBuilder<ReviewList>(
              future: _future,
              builder: (context, snapshot) {
                if (_mine && _token == null) return const SizedBox.shrink();
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.wifi_off_outlined,
                            color: GaiaTheme.olive,
                            size: 32,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: _reload,
                            child: const Text('Coba lagi'),
                          ),
                          if (_page > 1)
                            TextButton(
                              onPressed: () {
                                _page = 1;
                                _reload();
                              },
                              child: const Text('Kembali ke halaman pertama'),
                            ),
                        ],
                      ),
                    ),
                  );
                }
                final result = snapshot.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (result.items.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Column(
                            children: [
                              Icon(
                                Icons.rate_review_outlined,
                                color: GaiaTheme.olive,
                                size: 36,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'Belum ada review.',
                                textAlign: TextAlign.center,
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Pengalaman belanjamu bisa membantu pembeli lain.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: GaiaTheme.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (final review in result.items) _reviewCard(review),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton(
                          onPressed: _page > 1
                              ? () {
                                  _page--;
                                  _reload();
                                }
                              : null,
                          child: const Text('Sebelumnya'),
                        ),
                        Text('Halaman $_page'),
                        TextButton(
                          onPressed: result.hasNext
                              ? () {
                                  _page++;
                                  _reload();
                                }
                              : null,
                          child: const Text('Berikutnya'),
                        ),
                        IconButton(
                          tooltip: 'Muat ulang',
                          onPressed: _reload,
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );

  Widget _reviewCard(Review review) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: GaiaTheme.soft,
                child: Text(
                  review.sellerName.isEmpty
                      ? 'G'
                      : review.sellerName.characters.first.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: 'CormorantGaramond',
                    fontSize: 24,
                    color: GaiaTheme.oliveDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.sellerName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Oleh ${review.reviewerName}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: GaiaTheme.soft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '★ ${review.rating}/5',
              style: const TextStyle(
                color: GaiaTheme.oliveDark,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(review.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            review.comment,
            style: const TextStyle(color: GaiaTheme.muted, height: 1.7),
          ),
          if (review.sellerReply.isNotEmpty) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: GaiaColors.greenLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Balasan seller',
                      style: GaiaText.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(review.sellerReply),
                  ],
                ),
              ),
            ),
          ],
          _reviewActions(review),
          if (_token != null && review.isOwner)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: _deleting ? null : () => _openForm(review),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                  ),
                  TextButton.icon(
                    onPressed: _deleting ? null : () => _delete(review),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Hapus'),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
