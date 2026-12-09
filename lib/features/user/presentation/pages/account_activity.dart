import 'package:flutter/material.dart';
import '../../../../core/routing/gaia_routes.dart';
import 'package:go_router/go_router.dart';

import '../../../product/domain/entities/product.dart';
import '../../../product/presentation/product_labels.dart';
import '../../../product/data/product_api.dart';
import '../../data/user_session.dart';
import '../../../../core/theme/gaia_theme.dart';
import '../../../../core/design_system/gaia_design.dart';
import '../../../transaction/presentation/pages/transaction_page.dart';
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

typedef _Listings = ({
  List<Product> items,
  bool hasNext,
  bool hasPrevious,
  Map<String, int> totals,
});

String _listingPrice(int price) =>
    'Rp${price.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (match) => '${match[1]}.')}';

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
    final changed = product.status == 'sold'
        ? await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => _SoldListingPage(product: product),
            ),
          )
        : await context.push<bool>(
            GaiaRoutes.product(product.id),
            extra: (product: product, api: _api),
          );
    if (mounted && changed == true) _load(page: 1);
  }

  Future<void> _sell() async {
    await context.push<void>(
      GaiaRoutes.listing,
      extra: (product: null, api: _api),
    );
    if (mounted) _load(filter: '', page: 1);
  }

  @override
  Widget build(BuildContext context) => UserPage(
    title: 'Produk saya',
    requiresLogin: true,
    children: [
      FutureBuilder<_Listings>(
        future: _listings,
        builder: (context, snapshot) {
          final totals = snapshot.data?.totals ?? const {};
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: _sell,
                icon: const Icon(Icons.add),
                label: const Text('Jual produk'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in _filters.entries)
                    ChoiceChip(
                      label: Text(switch (totals[item.key.isEmpty
                          ? 'all'
                          : item.key]) {
                        final int count => '${item.value} ($count)',
                        _ => item.value,
                      }),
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
              _listingContent(snapshot),
            ],
          );
        },
      ),
    ],
  );

  Widget _listingContent(AsyncSnapshot<_Listings> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return AccountPanel(
        children: [
          Text(snapshot.error.toString()),
          TextButton(onPressed: () => _load(), child: const Text('Coba lagi')),
        ],
      );
    }
    final listings = snapshot.data;
    if (listings == null || listings.items.isEmpty) {
      return AccountPanel(
        title: switch (_filter) {
          'sold' => 'Belum ada produk terjual',
          'available' => 'Belum ada produk tersedia',
          _ => 'Belum ada produk',
        },
        children: [
          if (_filter.isNotEmpty && (listings?.totals['all'] ?? 0) > 0)
            TextButton(
              onPressed: () => _load(filter: '', page: 1),
              child: const Text('Lihat semua produk'),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final product in listings.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _open(product),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      _ListingPhoto(product.imageUrl),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.status == 'sold' ? 'Terjual' : 'Tersedia',
                              style: const TextStyle(
                                color: GaiaTheme.oliveDark,
                              ),
                            ),
                            Text(
                              product.title,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(conditionLabel(product.condition)),
                            Text(_listingPrice(product.price)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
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
  }
}

class _ListingPhoto extends StatelessWidget {
  const _ListingPhoto(this.url);
  final String? url;

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: GaiaColors.greenLight,
      child: Center(child: Icon(Icons.checkroom_outlined)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox.square(
        dimension: 70,
        child: url?.isNotEmpty == true
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              )
            : placeholder,
      ),
    );
  }
}

class _SoldListingPage extends StatelessWidget {
  const _SoldListingPage({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final url = product.imageUrl;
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
            Text(_listingPrice(product.price)),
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
