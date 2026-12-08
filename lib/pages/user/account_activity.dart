import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../services/product_api.dart';
import '../../services/user_session.dart';
import '../product_page.dart';
import '../transaction_page.dart';
import 'user_page.dart';

class AccountOrdersPage extends StatelessWidget {
  const AccountOrdersPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Transaksi GAIA')),
    body: const TransactionPage(),
  );
}

class MyListingsPage extends StatefulWidget {
  const MyListingsPage({super.key, this.api});
  final ProductApi? api;

  @override
  State<MyListingsPage> createState() => _MyListingsPageState();
}

class _MyListingsPageState extends State<MyListingsPage> {
  late final _api = widget.api ?? ProductApi();
  String? _username;
  Future<List<Product>>? _listings;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final username = UserScope.of(context).user?.text('username');
    if (username != _username) {
      _username = username;
      _listings = username == null || username.isEmpty ? null : _load(username);
    }
  }

  Future<List<Product>> _load(String username) async =>
      (await _api.fetchProducts())
          .where((product) => product.sellerName == username)
          .toList(growable: false);

  void _refresh() {
    final username = _username;
    if (username != null && username.isNotEmpty) {
      setState(() => _listings = _load(username));
    }
  }

  @override
  Widget build(BuildContext context) => UserPage(
    title: 'Produk saya',
    requiresLogin: true,
    children: [
      AccountPanel(
        title: 'Listing aktif',
        children: [
          const SizedBox(height: 12),
          FutureBuilder<List<Product>>(
            future: _listings,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Column(
                  children: [
                    const Text('Listing belum bisa dimuat.'),
                    TextButton(
                      onPressed: _refresh,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                );
              }
              final products = snapshot.data ?? [];
              if (products.isEmpty) {
                return const Text('Belum ada listing aktif.');
              }
              return Column(
                children: [
                  for (final product in products)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.checkroom_outlined),
                      title: Text(product.title),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        final changed = await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) =>
                                ProductDetailPage(product: product, api: _api),
                          ),
                        );
                        if (mounted && changed == true) _refresh();
                      },
                    ),
                ],
              );
            },
          ),
        ],
      ),
      const SizedBox(height: 12),
      const GaiaWebButton(
        path: '/accounts/products/',
        label: 'Lihat semua status di web',
      ),
    ],
  );
}
