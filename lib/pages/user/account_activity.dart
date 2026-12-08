import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../models/product_labels.dart';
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

typedef _Listings = ({List<Product> items, bool hasNext, bool hasPrevious});

class _MyListingsPageState extends State<MyListingsPage> {
  late final _api = widget.api ?? ProductApi();
  static const _filters = {
    '': 'Semua',
    'available': 'Tersedia',
    'sold': 'Terjual',
  };
  String? _token;
  String _filter = '';
  int _page = 1;
  Future<_Listings>? _listings;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = UserScope.of(context);
    if (session.api.token != _token) {
      _token = session.api.token;
      _filter = '';
      _page = 1;
      _listings = _token == null ? null : session.api.fetchMyProducts(1, '');
    }
  }

  void _load({int? page, String? filter}) {
    final session = UserScope.of(context);
    if (session.api.token == null) return;
    setState(() {
      _page = page ?? _page;
      _filter = filter ?? _filter;
      _listings = session.api.fetchMyProducts(_page, _filter);
    });
  }

  Future<void> _open(Product product) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => product.status == 'sold'
            ? _SoldListingPage(product: product)
            : ProductDetailPage(product: product, api: _api),
      ),
    );
    if (mounted && changed == true) _load(page: 1);
  }

  @override
  Widget build(BuildContext context) => UserPage(
    title: 'Produk saya',
    requiresLogin: true,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final item in _filters.entries)
            ChoiceChip(
              label: Text(item.value),
              selected: _filter == item.key,
              onSelected: (selected) {
                if (selected && _filter != item.key) {
                  _load(page: 1, filter: item.key);
                }
              },
            ),
        ],
      ),
      const SizedBox(height: 16),
      FutureBuilder<_Listings>(
        future: _listings,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return AccountPanel(
              children: [
                Text(snapshot.error.toString()),
                TextButton(
                  onPressed: () => _load(),
                  child: const Text('Coba lagi'),
                ),
              ],
            );
          }
          final listings = snapshot.data;
          if (listings == null || listings.items.isEmpty) {
            return AccountPanel(
              title: 'Belum ada produk',
              children: [
                if (_filter == 'sold')
                  const Text('Produk yang terjual akan tampil di sini.'),
              ],
            );
          }
          return Column(
            children: [
              AccountPanel(
                children: [
                  for (final product in listings.items)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.checkroom_outlined),
                      title: Text(product.title),
                      subtitle: Text(
                        product.status == 'sold' ? 'Terjual' : 'Tersedia',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _open(product),
                    ),
                ],
              ),
              if (listings.hasPrevious || listings.hasNext)
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: listings.hasPrevious
                          ? () => _load(page: _page - 1)
                          : null,
                      child: const Text('Sebelumnya'),
                    ),
                    Text('Halaman $_page'),
                    TextButton(
                      onPressed: listings.hasNext
                          ? () => _load(page: _page + 1)
                          : null,
                      child: const Text('Berikutnya'),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _SoldListingPage extends StatelessWidget {
  const _SoldListingPage({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final url = product.imageUrl;
    final price = product.price.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (match) => '${match[1]}.',
    );
    return UserPage(
      title: 'Produk terjual',
      requiresLogin: true,
      children: [
        AccountPanel(
          children: [
            if (url != null && url.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Center(child: Icon(Icons.checkroom_outlined)),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            AccountHeading(product.title),
            Text('Rp$price'),
            Text(conditionLabel(product.condition)),
            if (product.description.trim().isNotEmpty) ...[
              const Divider(height: 24),
              Text(product.description),
            ],
          ],
        ),
      ],
    );
  }
}
