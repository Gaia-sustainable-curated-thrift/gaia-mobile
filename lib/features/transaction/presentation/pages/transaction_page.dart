import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/transaction.dart';
import '../../data/transaction_api.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/usecases/get_transactions.dart';
import '../../../user/data/user_session.dart';
import '../../../../core/design_system/gaia_design.dart';
import '../../../../core/design_system/gaia_format.dart';
import '../../../../core/routing/gaia_routes.dart';

import 'package:flutter/services.dart';

class TransactionPage extends StatefulWidget {
  const TransactionPage({super.key});

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  final TransactionRepository _api = TransactionApi();
  late final _getTransactions = GetTransactions(_api);

  List<Transaction> _transactions = [];
  bool _isLoading = true;
  String? _error;
  String? _loadedToken;
  bool _hasCheckedToken = false;

  Timer? _countdownTimer;
  bool _refreshingExpired = false;
  DateTime? _lastExpiredRefresh;

  @override
  void initState() {
    super.initState();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;

      setState(() {});

      final now = DateTime.now();

      final hasExpiredPayment = _transactions.any(
        (transaction) =>
            transaction.status == 'awaiting_payment' &&
            transaction.expiresAt != null &&
            !transaction.expiresAt!.isAfter(now),
      );

      final canRefresh =
          _lastExpiredRefresh == null ||
          now.difference(_lastExpiredRefresh!) >= const Duration(seconds: 30);

      if (hasExpiredPayment && !_refreshingExpired && canRefresh) {
        _refreshingExpired = true;
        _lastExpiredRefresh = now;

        _loadTransactions(_loadedToken).whenComplete(() {
          if (mounted) {
            _refreshingExpired = false;
          }
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final session = UserScope.of(context);
    final token = session.api.token;

    if (!_hasCheckedToken || token != _loadedToken) {
      _hasCheckedToken = true;
      _loadedToken = token;

      debugPrint('TransactionPage: token changed');
      debugPrint(
        'TransactionPage: token exists = '
        '${token != null && token.isNotEmpty}',
      );

      _loadTransactions(token);
    }
  }

  Future<void> _loadTransactions(String? token) async {
    debugPrint('TransactionPage: load started');

    if (token == null || token.isEmpty) {
      debugPrint('TransactionPage: user is not logged in');

      if (!mounted) return;

      setState(() {
        _transactions = [];
        _isLoading = false;
        _error = 'Silakan login untuk melihat transaksi.';
      });

      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      debugPrint('TransactionPage: calling transaction API');

      final transactions = await _getTransactions(token);

      debugPrint(
        'TransactionPage: API success, '
        '${transactions.length} transactions',
      );

      if (!mounted || token != _loadedToken) return;

      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('TransactionPage: API error = $e');

      if (!mounted || token != _loadedToken) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _api.close();
    super.dispose();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Widget _buildCountdown(Transaction transaction) {
    if (transaction.status != 'awaiting_payment' ||
        transaction.expiresAt == null) {
      return const SizedBox.shrink();
    }

    final remaining = transaction.expiresAt!.difference(DateTime.now());

    if (remaining <= Duration.zero) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: Text(
          'Waktu pembayaran habis. Memperbarui status...',
          style: TextStyle(color: GaiaColors.red, fontWeight: FontWeight.w600),
        ),
      );
    }

    final hours = remaining.inHours.toString().padLeft(2, '0');
    final minutes = (remaining.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (remaining.inSeconds % 60).toString().padLeft(2, '0');

    final countdown = remaining.inHours > 0
        ? '$hours:$minutes:$seconds'
        : '$minutes:$seconds';

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: GaiaColors.redLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: GaiaColors.red, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Selesaikan pembayaran dalam $countdown',
              style: const TextStyle(
                color: GaiaColors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'awaiting_payment':
        return 'Menunggu pembayaran';
      case 'in_transit':
        return 'Dikirim';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
      case 'expired':
        return 'Dibatalkan';
      case 'paid':
        return 'Pembayaran dikonfirmasi';
      default:
        return status;
    }
  }

  List<Transaction> _filterTransactions(String status) {
    if (status == 'all') return _transactions;

    if (status == 'cancelled') {
      return _transactions
          .where(
            (transaction) =>
                transaction.status == 'cancelled' ||
                transaction.status == 'expired',
          )
          .toList();
    }

    return _transactions
        .where((transaction) => transaction.status == status)
        .toList();
  }

  Widget _buildTransactionList(String status) {
    final transactions = _filterTransactions(status);

    if (transactions.isEmpty) {
      return _emptyTransactions();
    }

    return RefreshIndicator(
      onRefresh: () => _loadTransactions(_loadedToken),
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          112 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        itemCount: transactions.length,
        itemBuilder: (context, index) {
          final transaction = transactions[index];

          return Card(
            margin: const EdgeInsets.only(bottom: 14),
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: GaiaColors.greenHover),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.receipt_long_outlined,
                        color: GaiaColors.greenDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          transaction.number,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        _formatDate(transaction.date),
                        style: const TextStyle(
                          color: GaiaColors.greenDark,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (transaction.image.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            transaction.image,
                            width: 76,
                            height: 76,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _imagePlaceholder(),
                          ),
                        )
                      else
                        _imagePlaceholder(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              transaction.title,
                              style: GaiaText.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (transaction.condition.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                transaction.condition,
                                style: const TextStyle(
                                  color: GaiaColors.greenDark,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: GaiaColors.greenLight,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                child: Text(
                                  _statusLabel(transaction.status),
                                  style: GaiaText.body.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            _buildCountdown(transaction),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Text('Subtotal: ${formatRupiah(transaction.subtotal)}'),
                  Text('Pengiriman: ${formatRupiah(transaction.shipping)}'),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        formatRupiah(transaction.total),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: GaiaColors.greenDark,
                        ),
                      ),
                    ],
                  ),
                  if (transaction.paymentMethod.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Pembayaran: ${transaction.paymentMethod}',
                      style: const TextStyle(color: GaiaColors.greenDark),
                    ),
                  ],

                  if (transaction.status == 'in_transit' ||
                      transaction.status == 'completed') ...[
                    const Divider(height: 24),
                    const Text(
                      'Informasi Pengiriman',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    if (transaction.courier.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('Kurir: ${transaction.courier}'),
                    ],
                    if (transaction.trackingNumber.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Nomor Resi: ${transaction.trackingNumber}',
                            ),
                          ),
                          IconButton(
                            tooltip: 'Salin nomor resi',
                            icon: const Icon(Icons.copy, size: 18),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(text: transaction.trackingNumber),
                              );

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Nomor resi berhasil disalin'),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                    if (transaction.statusNote.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Keterangan: ${transaction.statusNote}'),
                    ],
                  ],
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () async {
                      await context.push<void>(
                        GaiaRoutes.transaction(transaction.id),
                      );
                      if (mounted) await _loadTransactions(_loadedToken);
                    },
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Detail pesanan'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: GaiaColors.greenLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(
        Icons.shopping_bag_outlined,
        color: GaiaColors.greenDark,
      ),
    );
  }

  Widget _emptyTransactions() {
    return ListView(
      children: [
        SizedBox(
          height: 350,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 72,
                  color: GaiaColors.green,
                ),
                const SizedBox(height: 16),
                const Text('Belum ada transaksi', style: GaiaText.heading),
                const SizedBox(height: 8),
                const Text(
                  'Transaksi kamu akan muncul di sini.',
                  style: TextStyle(color: GaiaColors.greenDark),
                ),
              ],
            ),
          ),
        ),
        const GaiaBottomScrollSpace(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelStyle: GaiaText.button,
            indicatorColor: GaiaColors.greenDark,
            labelColor: GaiaColors.greenDark,
            unselectedLabelColor: GaiaColors.green,
            tabs: [
              Tab(text: 'Semua'),
              Tab(text: 'Menunggu'),
              Tab(text: 'Dikirim'),
              Tab(text: 'Selesai'),
              Tab(text: 'Dibatalkan'),
            ],
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 48,
                            color: GaiaColors.greenDark,
                          ),
                          const SizedBox(height: 12),
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          GaiaButton(
                            label: _loadedToken == null ? 'Masuk' : 'Coba lagi',
                            onPressed: _loadedToken == null
                                ? () => context.push<void>(
                                    GaiaRoutes.login,
                                    extra: true,
                                  )
                                : () => _loadTransactions(_loadedToken),
                          ),
                        ],
                      ),
                    ),
                  )
                : TabBarView(
                    children: [
                      _buildTransactionList('all'),
                      _buildTransactionList('awaiting_payment'),
                      _buildTransactionList('in_transit'),
                      _buildTransactionList('completed'),
                      _buildTransactionList('cancelled'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
