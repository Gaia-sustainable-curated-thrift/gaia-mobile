import 'package:flutter/material.dart';

import '../design_system/gaia_design.dart';
import '../design_system/gaia_motion.dart';
import '../models/product.dart';
import '../models/product_labels.dart';
import '../services/product_api.dart';
import 'product_collection_page.dart';
import 'product_page.dart';
import 'product_search_page.dart';
import 'bag_actions.dart';

const _green = GaiaColors.greenDark;
const _light = GaiaColors.greenLight;

class ProductHomePage extends StatefulWidget {
  const ProductHomePage({
    super.key,
    required this.onWishlist,
    required this.onBag,
    this.api,
  });

  final VoidCallback onWishlist;
  final VoidCallback onBag;
  final ProductApi? api;

  @override
  State<ProductHomePage> createState() => _ProductHomePageState();
}

class _ProductHomePageState extends State<ProductHomePage> {
  late Future<List<Product>> _products;
  final _searchController = TextEditingController();
  int _categoryTab = 0;

  @override
  void initState() {
    super.initState();
    _products = (widget.api ?? ProductApi()).fetchNewest();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCollection({String? department, String? category}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => ProductCollectionPage(
          title: department == null ? 'Picked For You' : 'Shop $department',
          department: department,
          initialCategory: category,
          api: widget.api,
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
  }

  Future<void> _openSearch(String query) async {
    if (query.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    await Navigator.of(context).push(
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
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme
            .apply(fontFamily: 'PlusJakartaSans'),
      ),
      child: ColoredBox(
        color: _light,
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: GaiaNavBar(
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
                      padding: const EdgeInsets.fromLTRB(16, 40, 16, 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Hero(onShop: () => _openCollection()),
                          const SizedBox(height: 40),
                          _Categories(
                            selected: _categoryTab,
                            onChanged: (value) =>
                                setState(() => _categoryTab = value),
                            onTap: (category) => _openCollection(
                              department: _categoryTab == 0 ? 'Women' : 'Men',
                              category: category,
                            ),
                          ),
                          const SizedBox(height: 40),
                          _Discover(
                            onTap: (department) =>
                                _openCollection(department: department),
                          ),
                          const SizedBox(height: 40),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const _Heading('Picked For You', size: 24),
                              GaiaButton(
                                label: 'See more',
                                onPressed: () => _openCollection(),
                                trailingIcon: Icons.arrow_forward,
                                backgroundColor: GaiaColors.green,
                                width: 144,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          FutureBuilder<List<Product>>(
                            future: _products,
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
                                      onPressed: () => setState(() {
                                        _products = (widget.api ?? ProductApi())
                                            .fetchNewest();
                                      }),
                                      child: const Text('Coba lagi'),
                                    ),
                                  ],
                                );
                              }
                              final products = [...?snapshot.data]
                                ..sort((a, b) {
                                  final time = (b.createdAt ?? DateTime(1970))
                                      .compareTo(a.createdAt ?? DateTime(1970));
                                  return time != 0
                                      ? time
                                      : b.id.compareTo(a.id);
                                });
                              if (products.length > 4) {
                                products.removeRange(4, products.length);
                              }
                              if (products.isEmpty) {
                                return const Text('Belum ada produk.');
                              }
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 250,
                                      mainAxisExtent: 330,
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 16,
                                    ),
                                itemCount: products.length,
                                itemBuilder: (context, index) =>
                                    _HomeProductCard(
                                      product: products[index],
                                      api: widget.api,
                                      onChanged: () {
                                        if (!mounted) return;
                                        setState(() {
                                          _products =
                                              (widget.api ?? ProductApi())
                                                  .fetchNewest();
                                        });
                                      },
                                    ),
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
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.size = 32});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: 'EBGaramond',
      fontSize: size,
      height: 1.2,
      color: _green,
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onShop});
  final VoidCallback onShop;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: _green,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        const SizedBox(height: 32),
        const Text(
          'Discover your next\nfavourite piece',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'EBGaramond',
            fontSize: 32,
            height: 1.2,
            color: _light,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Thoughtfully chosen for you',
          style: TextStyle(color: _light, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        GaiaButton(
          label: 'Shop Now',
          onPressed: onShop,
          trailingIcon: Icons.arrow_forward,
          width: 144,
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 290,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: width * .28,
                    top: 70,
                    width: width * .54,
                    height: 194,
                    child: Image.asset(
                      'assets/home/wool.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  Positioned(
                    left: width * .58,
                    top: 25,
                    width: width * .37,
                    height: 170,
                    child: Image.asset(
                      'assets/home/pea.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  Positioned(
                    left: width * .06,
                    top: 7,
                    width: width * .44,
                    height: 207,
                    child: Image.asset(
                      'assets/home/parka.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _Categories extends StatelessWidget {
  const _Categories({
    required this.onTap,
    required this.selected,
    required this.onChanged,
  });
  final ValueChanged<String> onTap;
  final int selected;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('Shop By Categories'),
      const SizedBox(height: 24),
      GaiaTabs(
        labels: const ['Women', 'Men'],
        selected: selected,
        onChanged: onChanged,
      ),
      const SizedBox(height: 24),
      GridView.count(
        crossAxisCount: MediaQuery.sizeOf(context).width >= 700 ? 4 : 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: .9,
        children: [
          for (final category in const [
            ('Tops', 'tops'),
            ('Bottoms', 'bottoms'),
            ('Bags', 'bags'),
            ('Shoes', 'shoes'),
          ])
            InkWell(
              onTap: () => onTap(category.$1),
              child: Column(
                children: [
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Color(0xFFE9E9E0),
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Image.asset(
                            'assets/home/${selected == 1 ? 'men_' : ''}${category.$2}.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    categoryLabel(category.$1),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF252710),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ],
  );
}

class _Discover extends StatelessWidget {
  const _Discover({required this.onTap});
  final ValueChanged<String> onTap;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Center(child: _Heading('Discover')),
      const SizedBox(height: 24),
      for (final entry in const [('Women', 'women'), ('Men', 'men')]) ...[
        Container(
          height: 301,
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFE9E9E0),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: SizedBox(
              width: entry.$1 == 'Women' ? 265 : 234,
              height: 277,
              child: Stack(
                children: [
                  Positioned(
                    left: entry.$1 == 'Women' ? 0 : 104,
                    top: entry.$1 == 'Women' ? 0 : 68,
                    width: entry.$1 == 'Women' ? 208 : 130,
                    height: entry.$1 == 'Women' ? 208 : 192,
                    child: Image.asset(
                      'assets/home/${entry.$2}1.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  Positioned(
                    left: entry.$1 == 'Women' ? 97 : 0,
                    top: entry.$1 == 'Women' ? 70 : 0,
                    width: entry.$1 == 'Women' ? 168 : 169,
                    height: entry.$1 == 'Women' ? 207 : 191,
                    child: Image.asset(
                      'assets/home/${entry.$2}2.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  Positioned(
                    left: entry.$1 == 'Women' ? 14 : 11,
                    top: entry.$1 == 'Women' ? 115 : 145,
                    width: entry.$1 == 'Women' ? 157 : 123,
                    height: entry.$1 == 'Women' ? 157 : 132,
                    child: Image.asset(
                      'assets/home/${entry.$2}3.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Shop for',
                          style: TextStyle(
                            color: entry.$1 == 'Women'
                                ? Colors.white
                                : const Color(0xFF252710),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          entry.$1,
                          style: TextStyle(
                            color: entry.$1 == 'Women'
                                ? Colors.white
                                : const Color(0xFF252710),
                            fontFamily: 'EBGaramond',
                            fontSize: 24,
                          ),
                        ),
                        GaiaButton(
                          label: 'Discover',
                          onPressed: () => onTap(entry.$1),
                          trailingIcon: Icons.arrow_forward,
                          width: 144,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class _HomeProductCard extends StatelessWidget {
  const _HomeProductCard({
    required this.product,
    required this.api,
    required this.onChanged,
  });
  final Product product;
  final ProductApi? api;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) {
    final price = product.price.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    Future<void> openDetail() async {
      final changed = await Navigator.push<bool>(
        context,
        gaiaPageRoute(
          (_) => ProductDetailPage(
            product: product,
            api: api,
            heroTag: productHeroTag(product.id),
          ),
        ),
      );
      if (changed == true) onChanged();
    }

    return GaiaProductCard(
      title: product.title,
      subtitle: conditionLabel(product.condition),
      price: 'Rp$price',
      imageUrl: product.imageUrl,
      heroTag: productHeroTag(product.id),
      onTap: openDetail,
      actionLabel: 'Add to bag',
      onAdd: () => addProductToBag(context, product),
    );
  }
}
