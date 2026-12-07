import 'dart:async';

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../models/product_labels.dart';
import '../design_system/gaia_design.dart';
import '../services/product_api.dart';
import '../services/user_session.dart';
import 'product_search_page.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({super.key, this.api, this.initialCategory});

  final ProductApi? api;
  final String? initialCategory;

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  late final ProductApi _api;
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Product>> _productsFuture;
  String _query = '';
  String _category = 'All';
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory ?? 'All';
    _api = widget.api ?? ProductApi();
    _productsFuture = _api.fetchProducts();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    final request = _api.fetchProducts();
    setState(() => _productsFuture = request);
    try {
      await request;
    } catch (_) {
      // FutureBuilder presents the error state.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Product>>(
      future: _productsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Memuat produk Gaia...'),
              ],
            ),
          );
        }
        if (snapshot.hasError) {
          return _ErrorState(
            message: snapshot.error.toString(),
            onRetry: _retry,
          );
        }

        final products = snapshot.data ?? [];
        final query = _query.toLowerCase();
        final filtered = products.where((product) {
          final matchesQuery =
              product.title.toLowerCase().contains(query) ||
              product.categoryName.toLowerCase().contains(query);
          return matchesQuery &&
              (_category == 'All' || product.categoryName == _category);
        }).toList();
        final categories =
            products.map((product) => product.categoryName).toSet().toList()
              ..sort();

        return ColoredBox(
          color: const Color(0xFFF0F1EA),
          child: RefreshIndicator(
            onRefresh: _retry,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Discover your next favourite',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontFamily: 'serif',
                                color: const Color(0xFF505322),
                              ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Preloved pieces, thoughtfully chosen for you.',
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _searchController,
                          onChanged: (value) {
                            _searchTimer?.cancel();
                            _searchTimer = Timer(
                              const Duration(milliseconds: 300),
                              () {
                                if (mounted) {
                                  setState(() => _query = value.trim());
                                }
                              },
                            );
                          },
                          decoration: InputDecoration(
                            hintText: 'Search products or categories...',
                            filled: true,
                            fillColor: const Color(0xFFE9E9E0),
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Hapus pencarian',
                                    onPressed: () {
                                      _searchTimer?.cancel();
                                      _searchController.clear();
                                      setState(() => _query = '');
                                    },
                                    icon: const Icon(Icons.close),
                                  ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Shop by categories',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontFamily: 'serif',
                                color: const Color(0xFF505322),
                              ),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: ['All', ...categories]
                                .map(
                                  (category) => Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(categoryLabel(category)),
                                      selected: _category == category,
                                      selectedColor: const Color(0xFFD1D2BE),
                                      onSelected: (_) =>
                                          setState(() => _category = category),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _query.isEmpty ? 'Picked for you' : 'Search results',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontFamily: 'serif',
                                color: const Color(0xFF505322),
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text('${filtered.length} products'),
                      ],
                    ),
                  ),
                ),
                if (filtered.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        'No products found. Try another search or category.',
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    sliver: SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.crossAxisExtent >= 1000
                            ? 4
                            : constraints.crossAxisExtent >= 700
                            ? 3
                            : 2;
                        return SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) =>
                                _ProductCard(product: filtered[index]),
                            childCount: filtered.length,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.66,
                              ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFF9F8F5),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProductDetailPage(product: product),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: _ProductImage(url: product.imageUrl),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    categoryLabel(product.categoryName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: const Color(0xFF505322)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _rupiah(product.price),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    conditionLabel(product.condition),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.product});

  final Product product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    void unavailable() {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Buka tab Akun atau Transaksi dari halaman utama.'),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          children: [
            GaiaNavBar(
              onBack: () => Navigator.pop(context),
              onSearch: () {},
              searchController: _searchController,
              onSearchSubmitted: (value) async {
                if (value.trim().isEmpty) return;
                FocusScope.of(context).unfocus();
                await Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ProductSearchPage(
                      initialQuery: value.trim(),
                      onWishlist: unavailable,
                      onBag: unavailable,
                    ),
                  ),
                );
                if (mounted) _searchController.clear();
              },
              onWishlist: unavailable,
              onBag: unavailable,
              wishlistButton: UserScope.maybeOf(context) == null
                  ? null
                  : _SaveProductButton(productId: product.id),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('Detail Produk', style: GaiaText.heading),
            ),
            AspectRatio(
              aspectRatio: 1,
              child: _ProductImage(url: product.imageUrl),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    categoryLabel(product.categoryName),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.title,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _rupiah(product.price),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 32),
                  Text('Kondisi: ${conditionLabel(product.condition)}'),
                  const SizedBox(height: 16),
                  Text(
                    'Deskripsi',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    product.description.isEmpty
                        ? 'Belum ada deskripsi.'
                        : product.description,
                  ),
                  const SizedBox(height: 20),
                  Text('Dijual oleh ${product.sellerName}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveProductButton extends StatefulWidget {
  const _SaveProductButton({required this.productId});
  final int productId;

  @override
  State<_SaveProductButton> createState() => _SaveProductButtonState();
}

class _SaveProductButtonState extends State<_SaveProductButton> {
  bool _busy = false;

  Future<void> _save() async {
    final session = UserScope.of(context);
    if (session.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masuk melalui tab Akun untuk menyimpan produk.'),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await session.api.request(
        'POST',
        'wishlist/products/${widget.productId}/',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Produk disimpan ke wishlist.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Simpan ke wishlist',
    onPressed: _busy ? null : _save,
    icon: const Icon(Icons.favorite_border),
  );
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.checkroom_outlined, size: 56),
      );
    }
    return Image.network(
      url!,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.broken_image_outlined, size: 48),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 48),
          const SizedBox(height: 12),
          const Text(
            'Produk belum bisa dimuat',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    ),
  );
}

String _rupiah(int value) {
  final digits = value.toString();
  final grouped = digits.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (match) => '${match[1]}.',
  );
  return 'Rp$grouped';
}
