import 'package:flutter/material.dart';

import '../design_system/gaia_design.dart';
import '../design_system/gaia_motion.dart';
import '../design_system/gaia_price_condition_filter.dart';
import '../models/product.dart';
import '../models/product_labels.dart';
import '../services/product_api.dart';
import 'product_page.dart';
import 'product_search_page.dart';
import 'bag_actions.dart';

class ProductCollectionPage extends StatefulWidget {
  const ProductCollectionPage({
    super.key,
    required this.title,
    required this.onWishlist,
    required this.onBag,
    this.department,
    this.initialCategory,
    this.api,
  });

  final String title;
  final String? department;
  final String? initialCategory;
  final VoidCallback onWishlist;
  final VoidCallback onBag;
  final ProductApi? api;

  @override
  State<ProductCollectionPage> createState() => _ProductCollectionPageState();
}

class _ProductCollectionPageState extends State<ProductCollectionPage> {
  static const categories = ['Tops', 'Bottoms', 'Bags', 'Shoes'];
  late final ProductApi _api = widget.api ?? ProductApi();
  late Future<({List<Product> products, bool offline})> _future;
  late int _selected;
  GaiaPriceConditionValue _filters = const GaiaPriceConditionValue();
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final selected = categories.indexOf(widget.initialCategory ?? '');
    _selected = selected < 0 ? 0 : selected;
    _future = _api.fetchCatalog();
  }

  void _reload() {
    setState(() {
      _future = _api.fetchCatalog();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openSearch(String query) async {
    if (query.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (routeContext) => ProductSearchPage(
          api: widget.api,
          initialQuery: query.trim(),
          onWishlist: () {
            Navigator.pop(routeContext);
            widget.onWishlist();
          },
          onBag: () {
            Navigator.pop(routeContext);
            widget.onBag();
          },
        ),
      ),
    );
    if (mounted) _searchController.clear();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      textTheme: Theme.of(context).textTheme
          .apply(fontFamily: 'PlusJakartaSans'),
    ),
    child: Scaffold(
      backgroundColor: GaiaColors.greenLight,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: GaiaNavBar(
                onBack: () => Navigator.pop(context),
                onSearch: () {},
                searchController: _searchController,
                onSearchSubmitted: _openSearch,
                onWishlist: widget.onWishlist,
                onBag: widget.onBag,
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(widget.title, style: GaiaText.heading),
                        if (widget.department != null) ...[
                          const SizedBox(height: 24),
                          GaiaTabs(
                            labels: categories.map(categoryLabel).toList(),
                            selected: _selected,
                            onChanged: (index) =>
                                setState(() => _selected = index),
                          ),
                        ],
                        const SizedBox(height: 24),
                        GaiaPriceConditionFilter(
                          onChanged: (filters) =>
                              setState(() => _filters = filters),
                        ),
                        const SizedBox(height: 24),
                        FutureBuilder<({List<Product> products, bool offline})>(
                          future: _future,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState !=
                                ConnectionState.done) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            if (snapshot.hasError) {
                              return Column(
                                children: [
                                  const Text('Produk belum bisa dimuat.'),
                                  TextButton(
                                    onPressed: _reload,
                                    child: const Text('Coba lagi'),
                                  ),
                                ],
                              );
                            }
                            final catalog = snapshot.requireData;
                            final all = [...catalog.products];
                            all.sort((a, b) {
                              final time = (b.createdAt ?? DateTime(1970))
                                  .compareTo(a.createdAt ?? DateTime(1970));
                              return time != 0 ? time : b.id.compareTo(a.id);
                            });
                            if (widget.department != null &&
                                all.isNotEmpty &&
                                all.every(
                                  (p) =>
                                      p.department == null ||
                                      p.department!.isEmpty,
                                )) {
                              return const Text(
                                'Kategori Women dan Men belum tersedia dari server. Produk tidak dapat dipisahkan dengan akurat.',
                              );
                            }
                            final collection = widget.department == null
                                ? all
                                : all
                                      .where(
                                        (p) =>
                                            p.department?.toLowerCase() ==
                                                widget.department!
                                                    .toLowerCase() &&
                                            p.categoryName.toLowerCase() ==
                                                categories[_selected]
                                                    .toLowerCase(),
                                      )
                                      .toList();
                            final products = collection
                                .where(
                                  (product) =>
                                      (_filters.minimum == null ||
                                          product.price >= _filters.minimum!) &&
                                      (_filters.maximum == null ||
                                          product.price <= _filters.maximum!) &&
                                      (_filters.conditions.isEmpty ||
                                          _filters.conditions.contains(
                                            product.condition.toLowerCase(),
                                          )),
                                )
                                .toList();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (catalog.offline)
                                  ListTile(
                                    leading: const Icon(
                                      Icons.cloud_off_outlined,
                                    ),
                                    title: const Text(
                                      'Offline · Showing last saved catalog',
                                    ),
                                    trailing: TextButton(
                                      onPressed: _reload,
                                      child: const Text('Retry'),
                                    ),
                                  ),
                                if (products.isEmpty)
                                  const Text(
                                    'Belum ada produk untuk kategori ini.',
                                  )
                                else
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        const SliverGridDelegateWithMaxCrossAxisExtent(
                                          maxCrossAxisExtent: 250,
                                          mainAxisExtent: 330,
                                          crossAxisSpacing: 16,
                                          mainAxisSpacing: 24,
                                        ),
                                    itemCount: products.length,
                                    itemBuilder: (context, index) {
                                      final product = products[index];
                                      final price = product.price
                                          .toString()
                                          .replaceAllMapped(
                                            RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                                            (m) => '${m[1]}.',
                                          );
                                      Future<void> openDetail() async {
                                        final changed =
                                            await Navigator.push<bool>(
                                              context,
                                              gaiaPageRoute(
                                                (_) => ProductDetailPage(
                                                  product: product,
                                                  api: widget.api,
                                                  heroTag: productHeroTag(
                                                    product.id,
                                                  ),
                                                ),
                                              ),
                                            );
                                        if (mounted && changed == true) {
                                          _reload();
                                        }
                                      }

                                      return GaiaProductCard(
                                        heroTag: productHeroTag(product.id),
                                        title: product.title,
                                        subtitle: conditionLabel(
                                          product.condition,
                                        ),
                                        price: 'Rp$price',
                                        imageUrl: product.imageUrl,
                                        onTap: openDetail,
                                        actionLabel: 'Add to bag',
                                        onAdd: () =>
                                            addProductToBag(context, product),
                                      );
                                    },
                                  ),
                              ],
                            );
                          },
                        ),
                        const GaiaBottomScrollSpace(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
