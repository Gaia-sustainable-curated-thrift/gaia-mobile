import 'package:flutter/material.dart';

import '../../../../core/routing/gaia_routes.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../../../../core/design_system/gaia_format.dart';
import '../../../product/domain/entities/product.dart';
import '../../../product/presentation/product_labels.dart';
import '../../../transaction/data/transaction_api.dart';
import '../../../user/data/user_session.dart';
import '../state/bag_service.dart';

/// Isi shopping bag (bottom sheet): daftar barang, tombol Remove dengan Undo,
/// dan Checkout.
class ShoppingBagPage extends StatefulWidget {
  const ShoppingBagPage({super.key});

  @override
  State<ShoppingBagPage> createState() => _ShoppingBagPageState();
}

class _ShoppingBagPageState extends State<ShoppingBagPage> {
  Future<List<Product>>? _items;
  bool _checkingOut = false;
  String? _loadedToken;
  // Salinan lokal isi bag supaya barang yang dihapus langsung hilang dari layar.
  List<Product>? _local;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bag = BagScope.maybeOf(context);
    final token = UserScope.maybeOf(context)?.api.token;
    if (bag != null && (_items == null || token != _loadedToken)) {
      _loadedToken = token;
      _load(bag);
    }
  }

  void _load(BagService bag) {
    _local = null;
    final future = bag.refresh();
    _items = future;

    future.then<void>((list) {
      if (mounted && identical(_items, future)) {
        setState(() => _local = List.of(list));
      }
    }, onError: (Object _) {});
  }

  void _reload() {
    final bag = BagScope.maybeOf(context);
    if (bag != null) setState(() => _load(bag));
  }

  /// Barang dihapus dari layar dulu, baru dikonfirmasi ke server. Kalau gagal
  /// barangnya dikembalikan; tombol Undo menambahkannya lagi.
  Future<void> _remove(Product product) async {
    final bag = BagScope.maybeOf(context);
    final current = _local;

    if (bag == null || current == null) return;

    final index = current.indexWhere((p) => p.id == product.id);
    if (index < 0) return;

    setState(() => _local = List.of(current)..removeAt(index));

    showGaiaBagToast(
      context,
      'Removed “${product.title}” from bag',
      actionLabel: 'Undo',
      onAction: () => _undo(product, index),
    );

    try {
      await bag.remove(product);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        final list = List.of(_local ?? <Product>[]);
        if (!list.any((p) => p.id == product.id)) {
          list.insert(index.clamp(0, list.length), product);
        }
        _local = list;
      });

      _messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  /// Undo setelah Remove: barang dikembalikan ke posisi semula di layar dulu
  /// (optimistic), baru ditambahkan lagi ke bag di server.
  Future<void> _undo(Product product, int index) async {
    final bag = BagScope.maybeOf(context);
    if (bag == null) return;

    setState(() {
      final list = List.of(_local ?? <Product>[]);
      if (!list.any((p) => p.id == product.id)) {
        list.insert(index.clamp(0, list.length), product);
      }
      _local = list;
    });

    try {
      await bag.add(product);
    } catch (error) {
      if (!mounted) return;

      // Server menolak: barang yang tadi dikembalikan ke layar dicabut lagi.
      setState(
        () =>
            _local = List.of(_local ?? <Product>[])
              ..removeWhere((p) => p.id == product.id),
      );

      _messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  Future<void> _checkout() async {
    if (_checkingOut) return;
    setState(() => _checkingOut = true);
    try {
      await _confirmCheckout();
    } finally {
      if (mounted) setState(() => _checkingOut = false);
    }
  }

  Future<void> _confirmCheckout() async {
    final pageMessenger = _messengerKey.currentState;
    final session = UserScope.maybeOf(context);

    if (session == null) return;

    if (session.user == null) {
      await context.push<void>(GaiaRoutes.login, extra: true);

      if (!mounted) return;

      _reload();

      if (session.user == null) return;
    }

    final currentSession = UserScope.maybeOf(context);
    final token = currentSession?.api.token;

    if (currentSession?.user == null || token == null || token.isEmpty) {
      if (!mounted) return;

      pageMessenger?.showSnackBar(
        const SnackBar(content: Text('Silakan login kembali.')),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final recipientController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final cityController = TextEditingController();
    final postalCodeController = TextEditingController();
    final countryController = TextEditingController(text: 'Indonesia');

    String paymentMethod = 'bank_transfer';

    try {
      final values = await showDialog<Map<String, String>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Alamat Pengiriman'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: recipientController,
                      decoration: const InputDecoration(
                        labelText: 'Nama penerima',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nama penerima wajib diisi'
                          : null,
                    ),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Nomor HP'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Nomor HP wajib diisi'
                          : null,
                    ),
                    TextFormField(
                      controller: addressController,
                      decoration: const InputDecoration(
                        labelText: 'Alamat lengkap',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Alamat wajib diisi'
                          : null,
                    ),
                    TextFormField(
                      controller: cityController,
                      decoration: const InputDecoration(labelText: 'Kota'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Kota wajib diisi'
                          : null,
                    ),
                    TextFormField(
                      controller: postalCodeController,
                      decoration: const InputDecoration(labelText: 'Kode pos'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Kode pos wajib diisi'
                          : null,
                    ),
                    TextFormField(
                      controller: countryController,
                      decoration: const InputDecoration(labelText: 'Negara'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Negara wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: paymentMethod,
                      decoration: const InputDecoration(
                        labelText: 'Metode pembayaran',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'bank_transfer',
                          child: Text('Bank Transfer'),
                        ),
                        DropdownMenuItem(
                          value: 'e_wallet',
                          child: Text('E-Wallet'),
                        ),
                        DropdownMenuItem(
                          value: 'cod',
                          child: Text('Cash on Delivery (COD)'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            paymentMethod = value;
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;

                  Navigator.pop(dialogContext, {
                    'recipient': recipientController.text.trim(),
                    'phone': phoneController.text.trim(),
                    'address': addressController.text.trim(),
                    'city': cityController.text.trim(),
                    'postal_code': postalCodeController.text.trim(),
                    'country': countryController.text.trim(),
                    'payment_method': paymentMethod,
                  });
                },
                child: const Text('Lanjutkan Checkout'),
              ),
            ],
          ),
        ),
      );

      if (!mounted || values == null) return;

      final bag = BagScope.maybeOf(context);
      if (bag == null || currentSession?.api.token != token) return;
      final checkoutItems = await bag.refresh();
      if (!mounted || currentSession?.api.token != token) return;
      setState(() => _local = List.of(checkoutItems));

      if (checkoutItems.isEmpty) {
        pageMessenger?.showSnackBar(
          const SnackBar(content: Text('Keranjang masih kosong.')),
        );
        return;
      }
      if (checkoutItems.any((product) => product.checkoutPrice == null)) {
        pageMessenger?.showSnackBar(
          const SnackBar(
            content: Text('Harga checkout belum tersedia. Coba lagi nanti.'),
          ),
        );
        return;
      }
      final prices = {
        for (final product in checkoutItems) product.id: product.checkoutPrice!,
      };
      final checkoutTotal = prices.values.fold(0, (sum, price) => sum + price);

      final paymentLabel = switch (values['payment_method']) {
        'bank_transfer' => 'Bank Transfer',
        'e_wallet' => 'E-Wallet',
        'cod' => 'Cash on Delivery (COD)',
        _ => values['payment_method'] ?? '-',
      };

      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Konfirmasi Pesanan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Periksa kembali semua barang sebelum membuat pesanan:',
                ),
                const SizedBox(height: 12),
                ...checkoutItems.map(
                  (product) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(product.title)),
                        const SizedBox(width: 12),
                        Text(formatRupiah(prices[product.id]!, space: true)),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total pembayaran'),
                    Text(
                      formatRupiah(checkoutTotal, space: true),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Metode pembayaran: $paymentLabel'),
                const SizedBox(height: 8),
                Text('Penerima: ${values['recipient']}'),
                Text('Alamat: ${values['address']}, ${values['city']}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Kembali'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Konfirmasi Pesanan'),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true || currentSession?.api.token != token) {
        return;
      }

      final api = TransactionApi();
      try {
        await api.checkout(token, values, prices);
        if (!mounted || currentSession?.api.token != token) return;
        _reload();
        pageMessenger?.showSnackBar(
          const SnackBar(
            content: Text('Checkout berhasil! Pesananmu sudah dibuat.'),
          ),
        );
      } on TransactionApiException catch (error) {
        if (mounted && error.refreshBag) _reload();
        rethrow;
      } finally {
        api.close();
      }
    } catch (error) {
      if (!mounted) return;

      pageMessenger?.showSnackBar(
        SnackBar(content: Text('Gagal melakukan checkout: $error')),
      );
    } finally {
      recipientController.dispose();
      phoneController.dispose();
      addressController.dispose();
      cityController.dispose();
      postalCodeController.dispose();
      countryController.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: 0.73,
    child: Material(
      color: GaiaColors.greenLight,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ScaffoldMessenger(
        key: _messengerKey,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: FutureBuilder<List<Product>>(
                future: _items,
                builder: (context, snapshot) {
                  final items = _local ?? snapshot.data ?? <Product>[];
                  final warning = BagScope.maybeOf(context)?.mergeWarning;
                  final total = items.fold<int>(
                    0,
                    (sum, p) => sum + (p.checkoutPrice ?? p.price),
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: GaiaColors.greenActive,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 50,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Shopping Bag (${items.length})',
                                style: GaiaText.heading,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              tooltip: 'Close bag',
                              icon: const Icon(
                                Icons.close,
                                color: GaiaColors.greenDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: Builder(
                          builder: (context) {
                            if (snapshot.connectionState !=
                                ConnectionState.done) {
                              return const GaiaLoading();
                            }

                            if (snapshot.hasError) {
                              return Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '${snapshot.error}',
                                      textAlign: TextAlign.center,
                                    ),
                                    TextButton(
                                      onPressed: _reload,
                                      child: const Text('Coba lagi'),
                                    ),
                                  ],
                                ),
                              );
                            }

                            if (items.isEmpty) {
                              return Center(
                                child: Text(
                                  warning == null
                                      ? 'Your bag is empty.'
                                      : '$warning\n\nYour bag is empty.',
                                  textAlign: TextAlign.center,
                                ),
                              );
                            }

                            return ListView.separated(
                              padding: EdgeInsets.zero,
                              itemCount:
                                  items.length + (warning == null ? 0 : 1),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 24),
                              itemBuilder: (context, index) {
                                if (warning != null && index == 0) {
                                  return Text(
                                    warning,
                                    style: const TextStyle(
                                      color: GaiaColors.red,
                                    ),
                                  );
                                }

                                final item =
                                    items[index - (warning == null ? 0 : 1)];

                                return Dismissible(
                                  key: ValueKey('bag-item-${item.id}'),
                                  direction: DismissDirection.endToStart,
                                  onDismissed: (_) => _remove(item),
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 20),
                                    decoration: BoxDecoration(
                                      color: GaiaColors.red,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.white,
                                    ),
                                  ),
                                  child: _itemRow(item),
                                );
                              },
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Subtotal',
                                  style: GaiaText.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Text(
                                  'Shipping and taxes calculated at checkout.',
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 8,
                                    color: GaiaColors.greenDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatRupiah(total, space: true),
                            style: GaiaText.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      GaiaButton(
                        label: 'Checkout',
                        onPressed: items.isEmpty || _checkingOut
                            ? null
                            : _checkout,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _itemRow(Product item) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 88,
          height: 100,
          child: item.imageUrl == null || item.imageUrl!.isEmpty
              ? const ColoredBox(
                  color: GaiaColors.greenHover,
                  child: Icon(Icons.checkroom_outlined),
                )
              : Image.network(
                  item.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const ColoredBox(
                    color: GaiaColors.greenHover,
                    child: Icon(Icons.broken_image_outlined),
                  ),
                ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.title,
              style: GaiaText.body.copyWith(color: GaiaColors.dark),
            ),
            const SizedBox(height: 4),
            Text(
              conditionLabel(item.condition),
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 12,
                color: GaiaColors.greenDark,
              ),
            ),
            const SizedBox(height: 4),
            if (item.checkoutPrice != null && item.checkoutPrice! < item.price)
              Text('Harga nego', style: GaiaText.body.copyWith(fontSize: 12)),
            // Harga di kiri, tombol Remove di kanannya. Tiap listing hanya satu
            // barang, jadi tidak ada jumlah.
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatRupiah(item.checkoutPrice ?? item.price, space: true),
                    style: GaiaText.body.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _remove(item),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Remove'),
                  style: TextButton.styleFrom(
                    // Merah pudar: terlihat sebagai aksi hapus tapi tidak mencolok.
                    foregroundColor: GaiaColors.red.withValues(alpha: 0.7),
                    backgroundColor: GaiaColors.redLight,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ],
  );
}
