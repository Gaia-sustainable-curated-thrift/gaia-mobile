import 'package:flutter/material.dart';
import '../../../../core/routing/gaia_routes.dart';
import 'package:go_router/go_router.dart';

import '../../domain/usecases/catalog_usecases.dart';
import '../../../../core/design_system/gaia_design.dart';
import '../../../../core/design_system/gaia_format.dart';
import '../../../bag/presentation/widgets/bag_actions.dart';
import '../../data/product_api.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../product_labels.dart';
import '../state/product_catalog_controller.dart';
import '../widgets/gaia_price_condition_filter.dart';
import '../widgets/no_results.dart';
import '../widgets/product_catalog_view.dart';
import 'product_page.dart';

/// Daftar produk satu departemen (atau semua produk untuk "Picked For You")
/// dengan tab kategori dan filter harga/kondisi.
class ProductCollectionPage extends StatefulWidget {
  const ProductCollectionPage({
    super.key,
    required this.title,
    required this.onBag,
    this.department,
    this.initialCategory,
    this.api,
  });

  final String title;
  final String? department;
  final String? initialCategory;
  final VoidCallback onBag;
  final ProductRepository? api;

  @override
  State<ProductCollectionPage> createState() => _ProductCollectionPageState();
}

class _ProductCollectionPageState extends State<ProductCollectionPage> {
  static const categories = ['Tops', 'Bottoms', 'Bags', 'Shoes'];
  late final ProductRepository _api = widget.api ?? ProductApi();
  late final ProductCatalogController _catalog = ProductCatalogController(
    GetCatalog(_api).call,
  );
  late int _selected;
  GaiaPriceConditionValue _filters = const GaiaPriceConditionValue();
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final selected = categories.indexOf(widget.initialCategory ?? '');
    _selected = selected < 0 ? 0 : selected;
    _catalog.load();
  }

  void _reload() => _catalog.load();

  @override
  void dispose() {
    _catalog.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Membuka halaman hasil pencarian. Dari sana, tombol wishlist dan bag
  /// menutup pencarian dulu, lalu menjalankan aksinya di halaman ini.
  Future<void> _openSearch(String query) async {
    if (query.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    final navigator = Navigator.of(context);
    await context.push<void>(
      GaiaRoutes.search,
      extra: (
        query: query.trim(),
        api: widget.api,
        onBag: () {
          navigator.pop();
          widget.onBag();
        },
      ),
    );
    // Kolom cari dikosongkan setelah kembali, supaya tidak menyisakan kata lama.
    if (mounted) _searchController.clear();
  }

  /// Produk yang tampil: milik departemen halaman ini, kategori tab yang dipilih,
  /// dan lolos filter harga/kondisi. Halaman "Picked For You" (tanpa departemen)
  /// menampilkan semua produk.
  List<Product> _visibleProducts(List<Product> all) {
    final department = widget.department?.toLowerCase();
    final category = categories[_selected].toLowerCase();
    return all
        .where(
          (p) =>
              (department == null ||
                  (p.department?.toLowerCase() == department &&
                      p.categoryName.toLowerCase() == category)) &&
              _filters.allows(p),
        )
        .toList();
  }

  /// Isi daftar untuk tab yang dipilih: peringatan offline, atau grid produk.
  Widget _collectionBody(
    BuildContext context,
    ProductCatalogController catalog,
  ) {
    final all = catalog.products;
    // Server lama belum mengirim department, jadi Women/Men tidak bisa dipisah
    // dengan benar. Lebih jujur menampilkan pesan daripada salah mengelompokkan.
    final departmentUnknown =
        widget.department != null &&
        all.isNotEmpty &&
        all.every((p) => p.department == null || p.department!.isEmpty);
    if (departmentUnknown) {
      return const Text(
        'Kategori Women dan Men belum tersedia dari server. Produk tidak dapat dipisahkan dengan akurat.',
      );
    }

    final products = _visibleProducts(all.newestFirst());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (catalog.offline)
          ListTile(
            leading: const Icon(Icons.cloud_off_outlined),
            title: const Text('Offline · Showing last saved catalog'),
            trailing: TextButton(
              onPressed: _reload,
              child: const Text('Retry'),
            ),
          ),
        if (products.isEmpty)
          // Tidak ada yang cocok (kategori kosong atau filter terlalu ketat).
          const NoResults(message: 'No results found')
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: gaiaProductGridDelegate(),
            itemCount: products.length,
            itemBuilder: (context, index) => _card(products[index]),
          ),
      ],
    );
  }

  Widget _card(Product product) => GaiaProductCard(
    title: product.title,
    subtitle: conditionLabel(product.condition),
    price: formatRupiah(product.price),
    imageUrl: product.imageUrl,
    onTap: () async {
      // Diedit atau dihapus di halaman detail: muat ulang daftar.
      final changed = await openProductDetail(
        context,
        product,
        api: widget.api,
      );
      if (mounted && changed) _reload();
    },
    actionLabel: 'Add to bag',
    action: BagToggleButton(product: product),
  );

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      textTheme: Theme.of(context).textTheme
          .apply(fontFamily: 'PlusJakartaSans'),
    ),
    child: Scaffold(
      backgroundColor: GaiaColors.greenLight,
      body: SafeArea(
        child: Column(
          children: [
            GaiaNavBar(
              onBack: () => Navigator.pop(context),
              onSearch: () {},
              searchController: _searchController,
              onSearchSubmitted: _openSearch,
              onBag: widget.onBag,
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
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
                                  labels: categories
                                      .map(categoryLabel)
                                      .toList(),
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
                              ProductCatalogView(
                                controller: _catalog,
                                builder: (context, catalog) => AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 240),
                                  // Daftar lama dan baru sama-sama rata atas
                                  // selama berganti.
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: Alignment.topCenter,
                                    children: [...previous, ?current],
                                  ),
                                  child: KeyedSubtree(
                                    key: ValueKey(_selected),
                                    child: _collectionBody(context, catalog),
                                  ),
                                ),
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
          ],
        ),
      ),
    ),
  );
}
