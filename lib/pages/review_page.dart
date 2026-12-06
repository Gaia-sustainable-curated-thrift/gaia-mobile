import 'package:flutter/material.dart';

import '../models/review.dart';
import '../services/review_api.dart';
import '../services/user_session.dart';
import 'reviews/review_form.dart';

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, this.api});
  final ReviewApi? api;
  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  late final _api = widget.api ?? ReviewApi();
  late UserSession _session;
  Future<ReviewList>? _future;
  String? _token;
  bool _mine = false, _deleting = false;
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
      return await _api.fetchReviews(mine: _mine, page: _page, token: token);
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
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ReviewFormPage(api: _api, review: review),
      ),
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
      await _api.delete(review.id, token: token);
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

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Review & Rating',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text('Bagikan pengalaman belanja setelah pesanan selesai.'),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Semua review'),
                  selected: !_mine,
                  onSelected: (_) {
                    _mine = false;
                    _page = 1;
                    _reload();
                  },
                ),
                ChoiceChip(
                  label: const Text('Review saya'),
                  selected: _mine,
                  onSelected: (_) {
                    _mine = true;
                    _page = 1;
                    _reload();
                  },
                ),
                if (_token != null)
                  FilledButton.icon(
                    onPressed: _deleting ? null : () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Tulis review'),
                  ),
              ],
            ),
            if (_token == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Masuk melalui tab Akun untuk menulis atau mengelola review.',
                ),
              ),
            const SizedBox(height: 16),
            // FutureBuilder menampilkan loading, error, atau data dari request terbaru.
            FutureBuilder<ReviewList>(
              future: _future,
              builder: (context, snapshot) {
                if (_mine && _token == null) return const SizedBox.shrink();
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      Text('${snapshot.error}'),
                      TextButton(
                        onPressed: _reload,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  );
                }
                final result = snapshot.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (result.items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Belum ada review.',
                          textAlign: TextAlign.center,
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            review.sellerName,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text('Oleh ${review.reviewerName}'),
          const SizedBox(height: 8),
          Text(
            '★ ${review.rating}/5',
            style: TextStyle(color: Colors.amber.shade900),
          ),
          Text(review.title, style: Theme.of(context).textTheme.titleSmall),
          Text(review.comment),
          if (_token != null && review.isOwner)
            Wrap(
              children: [
                TextButton(
                  onPressed: _deleting ? null : () => _openForm(review),
                  child: const Text('Edit'),
                ),
                TextButton(
                  onPressed: _deleting ? null : () => _delete(review),
                  child: const Text('Hapus'),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}
