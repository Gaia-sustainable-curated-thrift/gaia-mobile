import 'dart:async';

import 'package:flutter/material.dart';

import '../design_system/gaia_design.dart';
import '../design_system/gaia_format.dart';
import '../design_system/gaia_motion.dart';
import '../models/product.dart';
import '../models/product_labels.dart';
import '../repositories/product_repository.dart';
import '../services/product_api.dart';
import 'product_page.dart';
import 'bag_actions.dart';

class ProductSearchPage extends StatefulWidget {
  const ProductSearchPage({
    super.key,
    required this.onWishlist,
    required this.onBag,
    this.api,
    this.initialQuery = '',
  });

  final VoidCallback onWishlist;
  final VoidCallback onBag;
  final ProductRepository? api;
  final String initialQuery;

  @override
  State<ProductSearchPage> createState() => _ProductSearchPageState();
}

class _ProductSearchPageState extends State<ProductSearchPage> {
  final _search = TextEditingController();
  final _minPrice = TextEditingController();
  final _maxPrice = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late final ProductRepository _api = widget.api ?? ProductApi();
  late Future<List<Product>> _products;
  List<Product>? _lastProducts;
  bool _supportsDepartment = false;
  Timer? _debounce;
  String _queryText = '';
  bool _expanded = false;

  // Pilihan yang sedang dicentang di panel filter. Baru berlaku setelah
  // tombol "Apply Filters" ditekan, lalu disalin ke _applied* di bawah.
  final Set<String> _categories = {};
  final Set<String> _conditions = {};
  final Set<String> _departments = {};
  Set<String> _appliedCategories = {};
  Set<String> _appliedConditions = {};
  Set<String> _appliedDepartments = {};
  int? _appliedMin;
  int? _appliedMax;

  @override
  void initState() {
    super.initState();
    _queryText = widget.initialQuery.trim();
    _search.text = _queryText;
    _products = _fetch();
  }

  // Teks, harga, kondisi, dan gender disaring oleh server.
  Future<List<Product>> _fetch() => _api.searchProducts(
    query: _queryText,
    departments: _appliedDepartments,
    conditions: _appliedConditions,
    minPrice: _appliedMin,
    maxPrice: _appliedMax,
  );

  void _reload() {
    setState(() {
      _products = _fetch();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _minPrice.dispose();
    _maxPrice.dispose();
    super.dispose();
  }

  void _apply() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _appliedCategories = {..._categories};
      _appliedConditions = {..._conditions};
      _appliedDepartments = {..._departments};
      _appliedMin = _parsePrice(_minPrice.text);
      _appliedMax = _parsePrice(_maxPrice.text);
      _expanded = false;
      _products = _fetch();
    });
  }

  void _clear() {
    _minPrice.clear();
    _maxPrice.clear();
    setState(() {
      _categories.clear();
      _conditions.clear();
      _departments.clear();
      _appliedCategories.clear();
      _appliedConditions.clear();
      _appliedDepartments.clear();
      _appliedMin = null;
      _appliedMax = null;
      _products = _fetch();
    });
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
        child: Column(
          children: [
            GaiaNavBar(
              onBack: () => Navigator.pop(context),
              onSearch: () {},
              onWishlist: widget.onWishlist,
              onBag: widget.onBag,
              searchController: _search,
              onSearchChanged: (value) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 300), () {
                  if (!mounted) return;
                  _queryText = value.trim();
                  _reload();
                });
              },
            ),
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 800),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
                          child: FutureBuilder<List<Product>>(
                            future: _products,
                            builder: (context, snapshot) => _body(snapshot),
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

  /// Isi halaman: loading, error, atau filter + hasil pencarian.
  Widget _body(AsyncSnapshot<List<Product>> snapshot) {
    final waiting = snapshot.connectionState != ConnectionState.done;
    if (waiting && _lastProducts == null) {
      return const GaiaLoading();
    }
    if (!waiting && snapshot.hasError) {
      return Column(
        children: [
          const Text('Produk belum bisa dimuat.'),
          TextButton(onPressed: _reload, child: const Text('Coba lagi')),
        ],
      );
    }

    // Saat query baru berjalan, hasil lama tetap tampil biar layar tidak kosong.
    final all = waiting ? _lastProducts! : (snapshot.data ?? <Product>[]);
    if (!waiting) _lastProducts = all;
    // Filter gender hanya ditampilkan kalau server mengirim data department.
    // Disimpan terus supaya tidak hilang saat satu pencarian hasilnya kosong.
    _supportsDepartment =
        _supportsDepartment ||
        all.any((p) => p.department != null && p.department!.isNotEmpty);

    final results = _matching(all);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (waiting)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(color: GaiaColors.green),
          ),
        if (results.isNotEmpty) ...[
          Text(
            _queryText.isEmpty
                ? 'Search Results'
                : 'Search Results for “$_queryText”',
            style: GaiaText.heading,
          ),
          const SizedBox(height: 12),
          Text(
            'Showing results for ${results.length} products.',
            style: GaiaText.body,
          ),
          const SizedBox(height: 24),
        ],
        _filters(_supportsDepartment),
        const SizedBox(height: 24),
        if (results.isEmpty) _emptyState() else _resultsGrid(results),
        const GaiaBottomScrollSpace(),
      ],
    );
  }

  /// Server sudah menyaring, tapi dicek lagi di sini. Server lama
  /// mengabaikan parameter dan mengirim semua produk, dan kategori hanya
  /// bisa disaring lewat nama.
  List<Product> _matching(List<Product> all) {
    final query = _queryText.toLowerCase();
    return all.where((p) {
      final matchesQuery =
          p.title.toLowerCase().contains(query) ||
          p.categoryName.toLowerCase().contains(query) ||
          p.description.toLowerCase().contains(query);
      return matchesQuery &&
          (_appliedCategories.isEmpty ||
              _appliedCategories.contains(p.categoryName.toLowerCase())) &&
          (_appliedConditions.isEmpty ||
              _appliedConditions.contains(p.condition.toLowerCase())) &&
          (_appliedDepartments.isEmpty ||
              _appliedDepartments.contains(p.department?.toLowerCase())) &&
          (_appliedMin == null || p.price >= _appliedMin!) &&
          (_appliedMax == null || p.price <= _appliedMax!);
    }).toList();
  }

  Widget _resultsGrid(List<Product> results) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    gridDelegate: gaiaProductGridDelegate(),
    itemCount: results.length,
    itemBuilder: (context, index) {
      final product = results[index];
      return GaiaProductCard(
        title: product.title,
        subtitle: conditionLabel(product.condition),
        price: formatRupiah(product.price),
        imageUrl: product.imageUrl,
        onTap: () => _openProduct(product),
        actionLabel: 'Add to bag',
        action: BagToggleButton(product: product),
      );
    },
  );

  Future<void> _openProduct(Product product) async {
    final changed = await Navigator.push<bool>(
      context,
      gaiaPageRoute(
        (_) => ProductDetailPage(product: product, api: widget.api),
      ),
    );
    // Produk diedit atau dihapus di halaman detail, jadi muat ulang hasilnya.
    if (mounted && changed == true) _reload();
  }

  Widget _filters(bool supportsDepartment) => Form(
    key: _formKey,
    child: GaiaCollapsiblePanel(
      title: 'Filters',
      expanded: _expanded,
      onToggle: () => setState(() => _expanded = !_expanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          Text('Price Range', style: GaiaText.body),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _priceField(_minPrice, 'From')),
              const SizedBox(width: 12),
              Expanded(child: _priceField(_maxPrice, 'To')),
            ],
          ),
          const SizedBox(height: 20),
          _options(
            'Gender',
            const {'Women': 'women', 'Men': 'men'},
            _departments,
            enabled: supportsDepartment,
          ),
          if (!supportsDepartment)
            const Text(
              'Filter gender belum tersedia dari server.',
              style: TextStyle(fontSize: 12, color: GaiaColors.greenDark),
            ),
          const SizedBox(height: 20),
          _options('Category', const {
            'Top': 'tops',
            'Bottoms': 'bottoms',
            'Bags': 'bags',
            'Shoes': 'shoes',
          }, _categories),
          const SizedBox(height: 20),
          _options('Condition', const {
            'Excellent': 'excellent',
            'Good': 'good',
            'Signs of wear': 'signs_of_wear',
          }, _conditions),
          const SizedBox(height: 20),
          GaiaButton(label: 'Apply Filters', onPressed: _apply),
          TextButton(
            onPressed: _clear,
            child: const Text(
              'Clear all',
              style: TextStyle(color: GaiaColors.dark),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _priceField(
    TextEditingController controller,
    String hint,
  ) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [ThousandsFormatter()],
    validator: (value) {
      if (value != null && value.isNotEmpty && _parsePrice(value) == null) {
        return 'Invalid price';
      }
      final min = _parsePrice(_minPrice.text);
      final max = _parsePrice(_maxPrice.text);
      if (controller == _maxPrice && min != null && max != null && min > max) {
        return 'Must be ≥ From';
      }
      return null;
    },
    decoration: InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: GaiaColors.greenHover,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );

  Widget _options(
    String label,
    Map<String, String> options,
    Set<String> selected, {
    bool enabled = true,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: GaiaText.body),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final entry in options.entries)
            SizedBox(
              width: 145,
              child: InkWell(
                onTap: enabled
                    ? () => setState(() {
                        if (!selected.add(entry.value)) {
                          selected.remove(entry.value);
                        }
                      })
                    : null,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: selected.contains(entry.value),
                      onChanged: enabled
                          ? (value) => setState(() {
                              if (value == true) {
                                selected.add(entry.value);
                              } else {
                                selected.remove(entry.value);
                              }
                            })
                          : null,
                      activeColor: GaiaColors.greenDark,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    Expanded(
                      child: Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 12,
                          color: GaiaColors.greenDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ],
  );

  Widget _emptyState() => Padding(
    padding: const EdgeInsets.fromLTRB(8, 24, 8, 32),
    child: Column(
      children: [
        Image.asset('assets/home/search_empty.png', width: 158, height: 151),
        const SizedBox(height: 32),
        Text(
          _queryText.isEmpty
              ? 'No results found'
              : 'No result yet for\n“$_queryText”',
          textAlign: TextAlign.center,
          style: GaiaText.heading.copyWith(color: GaiaColors.green),
        ),
      ],
    ),
  );
}

int? _parsePrice(String value) => int.tryParse(value.replaceAll('.', ''));
