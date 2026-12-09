import 'package:flutter/material.dart';

import '../../domain/entities/review.dart';
import '../../data/review_api.dart';
import '../../domain/repositories/review_repository.dart';
import '../../domain/usecases/review_usecases.dart';
import '../../../user/data/user_session.dart';
import '../../../../core/theme/gaia_theme.dart';

/// Satu form untuk tambah dan edit. Saat edit, pesanan tidak dapat diganti.
class ReviewFormPage extends StatefulWidget {
  const ReviewFormPage({super.key, required this.api, this.review, this.order});
  final ReviewRepository api;
  final Review? review;
  final ReviewOrder? order;
  @override
  State<ReviewFormPage> createState() => _ReviewFormPageState();
}

class _ReviewFormPageState extends State<ReviewFormPage> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.review?.title ?? '');
  late final _comment = TextEditingController(
    text: widget.review?.comment ?? '',
  );
  late int? _rating = widget.review?.rating;
  late UserSession _session;
  String? _token, _error;
  bool _initialized = false,
      _loading = false,
      _saving = false,
      _hasNext = false;
  int _orderPage = 0;
  int? _orderId;
  final List<ReviewOrder> _orders = [];

  bool get _sameSession => _token != null && _session.api.token == _token;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = UserScope.of(context);
    if (!_initialized) {
      _initialized = true;
      _token = _session.api.token;
      if (widget.order case final order?) {
        _orders.add(order);
        _orderId = order.id;
      } else if (widget.review == null && _sameSession) {
        _loadOrders();
      }
    }
  }

  void _showError(Object error) {
    if (error is ReviewApiException && error.sessionExpired && _sameSession) {
      _session.clear();
    }
    setState(() => _error = '$error');
  }

  Future<void> _loadOrders({bool loadMore = false}) async {
    if (!_sameSession || _loading || (loadMore && !_hasNext)) return;
    final page = loadMore ? _orderPage + 1 : 1;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await GetReviewableOrders(widget.api)(
        token: _token!,
        page: page,
      );
      if (!mounted || !_sameSession) return;
      setState(() {
        if (!loadMore) {
          _orders.clear();
          _orderId = null;
        }
        _orders.addAll(result.items);
        _orderPage = page;
        _hasNext = result.hasNext;
      });
    } catch (error) {
      if (mounted && _sameSession) _showError(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving || !_sameSession || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await SaveReview(widget.api)(
        token: _token!,
        id: widget.review?.id,
        order: _orderId,
        rating: _rating!,
        title: _title.text,
        comment: _comment.text,
      );
      if (mounted && _sameSession) Navigator.pop(context, true);
    } catch (error) {
      if (mounted && _sameSession) _showError(error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.review == null ? 'Tulis review' : 'Edit review'),
    ),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          // ListView dapat digulir saat keyboard terbuka di layar kecil.
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            children: [
              if (!_sameSession) ...[
                const Text(
                  'Sesi berubah atau berakhir. Masuk kembali melalui menu Account.',
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Kembali'),
                ),
              ] else ...[
                Text(
                  widget.review == null
                      ? 'Ceritakan pengalamanmu'
                      : 'Perbarui reviewmu',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Nilai pelayanan seller. Satu pesanan selesai dapat diberi satu review.',
                  style: TextStyle(color: GaiaTheme.muted, height: 1.6),
                ),
                const SizedBox(height: 24),
                if (_loading) const LinearProgressIndicator(),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (widget.review == null && _orders.isEmpty) ...[
                  if (!_loading && _error == null)
                    const Text(
                      'Belum ada pesanan yang bisa direview. Cek pesanan selesai melalui Account → Transaksi.',
                    ),
                  TextButton(
                    onPressed: _loading ? null : _loadOrders,
                    child: const Text('Coba lagi'),
                  ),
                ] else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Detail review',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 20),
                            if (widget.review == null) ...[
                              DropdownButtonFormField<int>(
                                key: ValueKey(_orders.length),
                                initialValue: _orderId,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Pesanan selesai',
                                  border: OutlineInputBorder(),
                                ),
                                items: [
                                  for (final order in _orders)
                                    DropdownMenuItem(
                                      value: order.id,
                                      child: Text(
                                        order.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: _saving || widget.order != null
                                    ? null
                                    : (value) =>
                                          setState(() => _orderId = value),
                                validator: (value) => value == null
                                    ? 'Pilih pesanan terlebih dahulu.'
                                    : null,
                              ),
                              if (_hasNext)
                                TextButton(
                                  onPressed: _loading || _saving
                                      ? null
                                      : () => _loadOrders(loadMore: true),
                                  child: const Text('Muat pesanan lainnya'),
                                ),
                              const SizedBox(height: 16),
                            ],
                            DropdownButtonFormField<int>(
                              initialValue: _rating,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Rating',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                for (var i = 1; i <= 5; i++)
                                  DropdownMenuItem(
                                    value: i,
                                    child: Text('$i bintang'),
                                  ),
                              ],
                              onChanged: _saving
                                  ? null
                                  : (value) => _rating = value,
                              validator: (value) => value == null
                                  ? 'Pilih rating 1 sampai 5.'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _title,
                              enabled: !_saving,
                              maxLength: 100,
                              decoration: const InputDecoration(
                                labelText: 'Judul review',
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Judul wajib diisi.'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _comment,
                              enabled: !_saving,
                              maxLength: 2000,
                              minLines: 3,
                              maxLines: 6,
                              decoration: const InputDecoration(
                                labelText: 'Komentar',
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Komentar wajib diisi.'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: GaiaTheme.wine,
                              ),
                              onPressed: _saving || _loading ? null : _save,
                              child: Text(
                                _saving ? 'Menyimpan...' : 'Simpan review',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (widget.review != null || _orders.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: GaiaTheme.olive,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tulis ulasan yang jujur dan sopan. Kamu bisa mengeditnya kembali.',
                          style: TextStyle(
                            fontSize: 12,
                            color: GaiaTheme.muted,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
