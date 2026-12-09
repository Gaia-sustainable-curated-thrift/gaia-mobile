import 'dart:async';

import 'package:flutter/material.dart';

import '../models/product.dart';
import '../models/product_labels.dart';
import '../design_system/gaia_design.dart';
import '../design_system/gaia_motion.dart';
import '../services/product_api.dart';
import '../services/user_session.dart';
import 'product_search_page.dart';
import 'product_listing_page.dart';
import 'bag_actions.dart';
import 'chat_room_page.dart';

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
    setState(() {
      _productsFuture = request;
    });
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
                            (context, index) => _ProductCard(
                              product: filtered[index],
                              api: _api,
                              onChanged: _retry,
                            ),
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
                const SliverToBoxAdapter(child: GaiaBottomScrollSpace()),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.api,
    required this.onChanged,
  });

  final Product product;
  final ProductApi api;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFF9F8F5),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final changed = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => ProductDetailPage(product: product, api: api),
            ),
          );
          if (context.mounted && changed == true) onChanged();
        },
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
  const ProductDetailPage({
    super.key,
    required this.product,
    this.api,
    this.heroTag,
  });

  final Product product;
  final ProductApi? api;
  final Object? heroTag;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  final _searchController = TextEditingController();
  late final Future<List<Product>> _recommendations;
  late Future<Product> _details;
  bool _deleting = false;

  Future<void> _edit(Product product) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          body: ProductListingPage(product: product, api: widget.api),
        ),
      ),
    );
    if (mounted && changed == true) Navigator.of(context).pop(true);
  }

  Future<void> _delete(String token) async {
    if (_deleting) return;
    setState(() => _deleting = true);
    try {
      final confirmed = await showGaiaConfirmation(
        context,
        title: 'Delete listing?',
        message: 'This item will no longer appear in the shop.',
        confirmLabel: 'Delete',
      );
      if (!mounted || !confirmed) return;
      if (UserScope.maybeOf(context)?.api.token != token) {
        throw Exception('Sesi berubah. Silakan masuk lagi.');
      }
      await (widget.api ?? ProductApi()).deleteListing(
        widget.product.id,
        token,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Listing deleted.')));
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _recommendations = (widget.api ?? ProductApi()).fetchNewest(limit: 3);
    _details = (widget.api ?? ProductApi()).fetchProduct(widget.product.id);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final session = UserScope.maybeOf(context);
    final token = session?.api.token;
    final isOwner =
        token != null && session?.user?.text('username') == product.sellerName;
    void unavailable() {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Buka tab Akun atau Transaksi dari halaman utama.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: GaiaColors.greenLight,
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
              onBag: () => openShoppingBag(context),
              wishlistButton: UserScope.maybeOf(context) == null
                  ? null
                  : _SaveProductButton(
                      productId: product.id,
                      onSaved: () => setState(() {
                        _details = (widget.api ?? ProductApi()).fetchProduct(
                          product.id,
                        );
                      }),
                    ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final wide = box.maxWidth >= 720;
                      final gallery = <Widget>[
                        Semantics(
                          label: 'Detail Produk',
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: gaiaHero(
                              widget.heroTag,
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: _ProductImage(url: product.imageUrl),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: GaiaColors.greenDark,
                                width: 2,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: _ProductImage(url: product.imageUrl),
                            ),
                          ),
                        ),
                      ];
                      final info = <Widget>[
                        Text(product.title, style: GaiaText.heading),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _rupiah(product.price),
                              style: GaiaText.body.copyWith(
                                fontWeight: FontWeight.w600,
                                color: GaiaColors.green,
                              ),
                            ),
                            Text(
                              conditionLabel(product.condition),
                              style: GaiaText.body.copyWith(
                                color: GaiaColors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (isOwner) ...[
                          GaiaButton(
                            label: 'Edit listing',
                            onPressed: _deleting ? null : () => _edit(product),
                          ),
                          TextButton(
                            onPressed: _deleting ? null : () => _delete(token),
                            child: const Text('Delete listing'),
                          ),
                        ] else ...[
                          GaiaAddButton(
                            leadingIcon: Icons.shopping_bag_outlined,
                            onAdd: () => addProductToBag(context, product),
                          ),
                          const SizedBox(height: 8),
                          _SaveProductButton(
                            productId: product.id,
                            fullWidth: true,
                            onSaved: () => setState(() {
                              _details = (widget.api ?? ProductApi())
                                  .fetchProduct(product.id);
                            }),
                          ),
                          const SizedBox(height: 4),
                          FutureBuilder<Product>(
                            future: _details,
                            builder: (context, snapshot) => Text(
                              snapshot.data?.wishlistCount == null
                                  ? '— people have saved this'
                                  : '${snapshot.data!.wishlistCount} people have saved this',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 12,
                                height: 1.5,
                                color: GaiaColors.green,
                              ),
                            ),
                          ),
                        ],
                      ];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: gallery,
                                  ),
                                ),
                                const SizedBox(width: 32),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: info,
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            ...gallery,
                            const SizedBox(height: 24),
                            ...info,
                          ],
                          const SizedBox(height: 24),
                          Text(
                            'Listed by',
                            style: GaiaText.body.copyWith(
                              fontWeight: FontWeight.w600,
                              color: GaiaColors.green,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    const CircleAvatar(
                                      radius: 24,
                                      backgroundColor: GaiaColors.greenHover,
                                      child: Icon(
                                        Icons.person_outline,
                                        color: GaiaColors.greenDark,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '@${product.sellerName.replaceFirst(RegExp(r'^@'), '')}',
                                            style: GaiaText.body.copyWith(
                                              color: GaiaColors.green,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          FutureBuilder<Product>(
                                            future: _details,
                                            builder: (context, snapshot) {
                                              final rating = snapshot
                                                  .data
                                                  ?.sellerAverageRating;
                                              final count = snapshot
                                                  .data
                                                  ?.sellerReviewCount;
                                              return Wrap(
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                spacing: 4,
                                                children: [
                                                  Text(
                                                    rating?.toStringAsFixed(
                                                          1,
                                                        ) ??
                                                        '—',
                                                    style: const TextStyle(
                                                      fontFamily:
                                                          'PlusJakartaSans',
                                                      fontSize: 12,
                                                      color: GaiaColors.green,
                                                    ),
                                                  ),
                                                  for (var i = 1; i <= 5; i++)
                                                    Icon(
                                                      rating != null &&
                                                              rating >= i - 0.25
                                                          ? Icons.star
                                                          : Icons.star_border,
                                                      size: 16,
                                                      color: GaiaColors.green,
                                                    ),
                                                  Text(
                                                    count == null
                                                        ? '(—)'
                                                        : '($count)',
                                                    style: const TextStyle(
                                                      fontFamily:
                                                          'PlusJakartaSans',
                                                      fontSize: 12,
                                                      color: GaiaColors.green,
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (!isOwner) ...[
                                  const SizedBox(height: 16),
                                  ChatStartButton(productId: product.id),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Also see',
                            style: GaiaText.heading.copyWith(fontSize: 24),
                          ),
                          const SizedBox(height: 24),
                          FutureBuilder<List<Product>>(
                            future: _recommendations,
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const SizedBox.shrink();
                              }
                              final others = snapshot.data!
                                  .where((p) => p.id != product.id)
                                  .take(2)
                                  .toList();
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 250,
                                      mainAxisExtent: 330,
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 24,
                                    ),
                                itemCount: others.length,
                                itemBuilder: (context, index) {
                                  final other = others[index];
                                  return GaiaProductCard(
                                    heroTag: productHeroTag(other.id),
                                    title: other.title,
                                    subtitle: conditionLabel(other.condition),
                                    price: _rupiah(other.price),
                                    imageUrl: other.imageUrl,
                                    onTap: () async {
                                      final changed =
                                          await Navigator.push<bool>(
                                            context,
                                            gaiaPageRoute(
                                              (_) => ProductDetailPage(
                                                product: other,
                                                api: widget.api,
                                                heroTag: productHeroTag(
                                                  other.id,
                                                ),
                                              ),
                                            ),
                                          );
                                      if (mounted && changed == true) {
                                        Navigator.of(this.context).pop(true);
                                      }
                                    },
                                    actionLabel: 'Add to bag',
                                    onAdd: () =>
                                        addProductToBag(context, other),
                                  );
                                },
                              );
                            },
                          ),
                          const GaiaBottomScrollSpace(),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveProductButton extends StatefulWidget {
  const _SaveProductButton({
    required this.productId,
    this.fullWidth = false,
    this.onSaved,
  });
  final int productId;
  final bool fullWidth;
  final VoidCallback? onSaved;

  @override
  State<_SaveProductButton> createState() => _SaveProductButtonState();
}

class _SaveProductButtonState extends State<_SaveProductButton> {
  bool _busy = false;
  bool _saved = false;

  Future<void> _save() async {
    final session = UserScope.maybeOf(context);
    if (session?.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masuk melalui tab Akun untuk menyimpan produk.'),
        ),
      );
      return;
    }
    // Optimistic: the heart fills immediately and is rolled back on failure.
    setState(() {
      _busy = true;
      _saved = true;
    });
    try {
      await session!.api.request(
        'POST',
        'wishlist/products/${widget.productId}/',
      );
      if (!mounted) return;
      widget.onSaved?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Produk disimpan ke wishlist.')),
      );
    } catch (error) {
      if (mounted) {
        setState(() => _saved = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _heart({double size = 24, Color? color}) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 250),
    switchInCurve: Curves.elasticOut,
    transitionBuilder: (child, animation) =>
        ScaleTransition(scale: animation, child: child),
    child: Icon(
      _saved ? Icons.favorite : Icons.favorite_border,
      key: ValueKey(_saved),
      size: size,
      color: _saved ? GaiaColors.red : color,
    ),
  );

  @override
  Widget build(BuildContext context) => widget.fullWidth
      ? GaiaButton(
          label: _busy ? 'Saving...' : (_saved ? 'Saved' : 'Save to wishlist'),
          leadingIcon: _saved ? Icons.favorite : Icons.favorite_border,
          onPressed: _busy ? null : _save,
          backgroundColor: GaiaColors.green,
        )
      : IconButton(
          tooltip: 'Simpan ke wishlist',
          onPressed: _busy ? null : _save,
          icon: _heart(),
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
