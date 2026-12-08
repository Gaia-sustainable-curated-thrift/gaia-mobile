import 'package:flutter/material.dart';

import '../design_system/gaia_design.dart';
import '../models/product.dart';
import '../models/product_labels.dart';
import '../services/bag_service.dart';
import '../services/user_session.dart';
import 'user/account_forms.dart';

class ShoppingBagPage extends StatefulWidget {
  const ShoppingBagPage({super.key});

  @override
  State<ShoppingBagPage> createState() => _ShoppingBagPageState();
}

class _ShoppingBagPageState extends State<ShoppingBagPage> {
  Future<List<Product>>? _items;
  bool _busy = false;
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bag = BagScope.maybeOf(context);
    if (bag != null) _items ??= bag.refresh();
  }

  void _reload() {
    final bag = BagScope.maybeOf(context);
    if (bag != null) {
      setState(() {
        _items = bag.refresh();
      });
    }
  }

  Future<void> _remove(Product product) async {
    setState(() => _busy = true);
    try {
      await BagScope.maybeOf(context)!.remove(product);
      if (mounted) {
        _reload();
        showGaiaBagToast(context, 'Removed “${product.title}” from bag');
      }
    } catch (error) {
      if (mounted) {
        _messengerKey.currentState?.showSnackBar(
          SnackBar(content: Text('$error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkout() async {
    final session = UserScope.maybeOf(context);
    if (session?.user == null) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => const LoginPage(returnToPrevious: true),
        ),
      );
      if (!mounted) return;
      _reload();
      if (session?.user == null) return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Checkout mobile belum terhubung. Keranjangmu tetap tersimpan.',
        ),
      ),
    );
  }

  String _rupiah(int value) =>
      'Rp ${value.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';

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
                  final items = snapshot.data ?? [];
                  final warning = BagScope.maybeOf(context)?.mergeWarning;
                  final total = items.fold<int>(0, (sum, p) => sum + p.price);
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
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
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
                                return _itemRow(item);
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
                            _rupiah(total),
                            style: GaiaText.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      GaiaButton(
                        label: 'Checkout',
                        onPressed: _busy || items.isEmpty ? null : _checkout,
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
            Text(
              _rupiah(item.price),
              style: GaiaText.body.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                InkWell(
                  onTap: _busy ? null : () => _remove(item),
                  child: const SizedBox(
                    width: 32,
                    height: 32,
                    child: Icon(
                      Icons.remove,
                      size: 20,
                      color: GaiaColors.greenDark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text('1', style: GaiaText.body),
                const SizedBox(width: 8),
                const Tooltip(
                  message: 'Each listing is available only once.',
                  child: SizedBox(
                    width: 32,
                    height: 32,
                    child: Icon(
                      Icons.add,
                      size: 20,
                      color: GaiaColors.greenActive,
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
