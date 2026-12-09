import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../../../../core/design_system/gaia_format.dart';
import '../../../../core/routing/gaia_routes.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../../review/data/review_api.dart';
import '../../../review/domain/entities/review.dart';
import '../../../user/data/user_session.dart';
import '../../data/transaction_api.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/repositories/transaction_repository.dart';

class TransactionDetailPage extends StatefulWidget {
  const TransactionDetailPage({super.key, required this.id, this.api});
  final int id;
  final TransactionRepository? api;

  @override
  State<TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  late final _api = widget.api ?? TransactionApi();
  final _reviewApi = ReviewApi();
  Future<Transaction>? _detail;
  String? _token;
  bool _acting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = UserScope.of(context).api.token;
    if (token != _token) {
      _token = token;
      _load();
    }
  }

  void _load() {
    final token = _token;
    _detail = token == null ? null : _api.fetchTransaction(token, widget.id);
  }

  @override
  void dispose() {
    if (widget.api == null) _api.close();
    _reviewApi.close();
    super.dispose();
  }

  Future<void> _review(Transaction order) async {
    final saved = await context.push<bool>(
      GaiaRoutes.reviewForm,
      extra: (
        api: _reviewApi,
        review: null,
        order: ReviewOrder(
          id: order.id,
          label: '${order.number} · ${order.title}',
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(_load);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review berhasil disimpan.')),
      );
    }
  }

  Future<void> _act(Transaction order, BuyerOrderAction action) async {
    final token = _token;
    if (token == null || _acting) return;
    final cancelling = action == BuyerOrderAction.cancel;
    final confirmed = await showGaiaConfirmation(
      context,
      title: cancelling ? 'Batalkan pesanan?' : 'Barang sudah diterima?',
      message: cancelling
          ? 'Pesanan akan dibatalkan. Kalau sudah transfer, hubungi Gaia Care dulu.'
          : 'Konfirmasi setelah barang sampai dan kondisinya sudah kamu periksa.',
      confirmLabel: cancelling ? 'Batalkan pesanan' : 'Barang diterima',
      cancelLabel: 'Kembali',
    );
    if (!mounted || !confirmed || token != _token || _acting) return;
    setState(() => _acting = true);
    try {
      final updated = await _api.actOnOrder(token, order.id, action);
      if (!mounted || token != _token) return;
      setState(() => _detail = Future.value(updated));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cancelling ? 'Pesanan dibatalkan.' : 'Pesanan selesai.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted || token != _token) return;
      setState(_load);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _acting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detail pesanan')),
    body: SafeArea(
      child: _token == null
          ? Center(
              child: GaiaButton(
                label: 'Masuk untuk melihat pesanan',
                onPressed: () =>
                    context.push<void>(GaiaRoutes.login, extra: true),
              ),
            )
          : FutureBuilder<Transaction>(
              key: ValueKey(_detail),
              future: _detail,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: GaiaLoading());
                }
                final order = snapshot.data;
                if (order == null) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${snapshot.error ?? 'Pesanan tidak ditemukan.'}'),
                        TextButton(
                          onPressed: () => setState(_load),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    ),
                  );
                }
                return _orderDetails(order);
              },
            ),
    ),
  );

  Widget _orderDetails(Transaction order) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(order.number, style: GaiaText.heading),
      Text(order.title, style: GaiaText.body),
      if (order.date case final date?)
        Text('${date.day}/${date.month}/${date.year}', style: GaiaText.body),
      Text(switch (order.status) {
        'awaiting_payment' => 'Menunggu pembayaran',
        'paid' => 'Pembayaran dikonfirmasi',
        'in_transit' => 'Dikirim',
        'completed' => 'Selesai',
        'cancelled' => 'Dibatalkan',
        'expired' => 'Batas pembayaran habis',
        _ => order.status,
      }, style: GaiaText.body.copyWith(fontWeight: FontWeight.w600)),
      if (order.expiresAt case final expiresAt?) ...[
        const SizedBox(height: 8),
        Text(
          'Batas bayar ${MaterialLocalizations.of(context).formatFullDate(expiresAt.toLocal())}, '
          '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(expiresAt.toLocal()))}',
        ),
      ],
      const Divider(height: 32),
      Text('Pembayaran', style: GaiaText.heading.copyWith(fontSize: 24)),
      if (order.paymentMethod.isNotEmpty) Text(order.paymentMethod),
      Text('Subtotal  ${formatRupiah(order.subtotal)}'),
      Text('Pengiriman  ${formatRupiah(order.shipping)}'),
      Text(
        'Total  ${formatRupiah(order.total)}',
        style: GaiaText.body.copyWith(fontWeight: FontWeight.w700),
      ),
      const Divider(height: 32),
      Text('Pengiriman', style: GaiaText.heading.copyWith(fontSize: 24)),
      for (final value in [
        order.recipient,
        order.phone,
        order.address,
        order.courier,
      ])
        if (value.isNotEmpty) Text(value),
      if (order.trackingNumber.isNotEmpty)
        Text('Resi  ${order.trackingNumber}'),
      if (order.statusNote.isNotEmpty) Text(order.statusNote),
      const SizedBox(height: 20),
      if (order.canCancel)
        GaiaButton(
          label: 'Batalkan pesanan',
          onPressed: _acting
              ? null
              : () => _act(order, BuyerOrderAction.cancel),
        ),
      if (order.canComplete)
        GaiaButton(
          label: 'Konfirmasi barang diterima',
          onPressed: _acting
              ? null
              : () => _act(order, BuyerOrderAction.complete),
        ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (order.canChatSeller && order.productId != null)
            ChatStartButton(productId: order.productId),
          ChatStartButton(orderId: order.id),
          if (order.canReview)
            OutlinedButton.icon(
              onPressed: () => _review(order),
              icon: const Icon(Icons.star_border),
              label: const Text('Tulis review'),
            ),
        ],
      ),
    ],
  );
}
