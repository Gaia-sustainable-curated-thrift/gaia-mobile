import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design_system/gaia_design.dart';
import '../design_system/gaia_motion.dart';
import '../models/product.dart';
import '../models/product_labels.dart';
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
  final ProductApi? api;
  final String initialQuery;

  @override
  State<ProductSearchPage> createState() => _ProductSearchPageState();
}

class _ProductSearchPageState extends State<ProductSearchPage> {
  final _search = TextEditingController();
  final _minPrice = TextEditingController();
  final _maxPrice = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late Future<List<Product>> _products;
  late final ProductApi _api = widget.api ?? ProductApi();
  // Last loaded results stay on screen while a new server query is running,
  // and gender support is remembered even when a query returns nothing.
  List<Product>? _lastProducts;
  bool _supportsDepartment = false;
  Timer? _debounce;
  String _queryText = '';
  bool _expanded = false;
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

  /// Search text, price, condition and gender are filtered by the server.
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
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: GaiaNavBar(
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
            ),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
                    child: FutureBuilder<List<Product>>(
                      future: _products,
                      builder: (context, snapshot) {
                        final waiting =
                            snapshot.connectionState != ConnectionState.done;
                        if (waiting && _lastProducts == null) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (!waiting && snapshot.hasError) {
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
                        final all = waiting
                            ? _lastProducts!
                            : (snapshot.data ?? <Product>[]);
                        if (!waiting) _lastProducts = all;
                        _supportsDepartment =
                            _supportsDepartment ||
                            all.any(
                              (p) =>
                                  p.department != null &&
                                  p.department!.isNotEmpty,
                            );
                        final supportsDepartment = _supportsDepartment;
                        final query = _queryText.toLowerCase();
                        final results = all.where((p) {
                          final matchesQuery =
                              p.title.toLowerCase().contains(query) ||
                              p.categoryName.toLowerCase().contains(query) ||
                              p.description.toLowerCase().contains(query);
                          return matchesQuery &&
                              (_appliedCategories.isEmpty ||
                                  _appliedCategories.contains(
                                    p.categoryName.toLowerCase(),
                                  )) &&
                              (_appliedConditions.isEmpty ||
                                  _appliedConditions.contains(
                                    p.condition.toLowerCase(),
                                  )) &&
                              (_appliedDepartments.isEmpty ||
                                  _appliedDepartments.contains(
                                    p.department?.toLowerCase(),
                                  )) &&
                              (_appliedMin == null ||
                                  p.price >= _appliedMin!) &&
                              (_appliedMax == null || p.price <= _appliedMax!);
                        }).toList();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (waiting)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 12),
                                child: LinearProgressIndicator(
                                  color: GaiaColors.green,
                                ),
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
                            _filters(supportsDepartment),
                            const SizedBox(height: 24),
                            if (results.isEmpty)
                              _emptyState()
                            else
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 250,
                                      mainAxisExtent: 330,
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 24,
                                    ),
                                itemCount: results.length,
                                itemBuilder: (context, index) {
                                  final product = results[index];
                                  final price = product.price
                                      .toString()
                                      .replaceAllMapped(
                                        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
                                        (m) => '${m[1]}.',
                                      );
                                  Future<void> open() async {
                                    final changed = await Navigator.push<bool>(
                                      context,
                                      gaiaPageRoute(
                                        (_) => ProductDetailPage(
                                          product: product,
                                          api: widget.api,
                                          heroTag: productHeroTag(product.id),
                                        ),
                                      ),
                                    );
                                    if (mounted && changed == true) {
                                      setState(() {
                                        _products = (widget.api ?? ProductApi())
                                            .fetchProducts();
                                      });
                                    }
                                  }

                                  return GaiaProductCard(
                                    heroTag: productHeroTag(product.id),
                                    title: product.title,
                                    subtitle: conditionLabel(product.condition),
                                    price: 'Rp$price',
                                    imageUrl: product.imageUrl,
                                    onTap: open,
                                    actionLabel: 'Add to bag',
                                    onAdd: () =>
                                        addProductToBag(context, product),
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
            ),
          ],
        ),
      ),
    ),
  );

  Widget _filters(bool supportsDepartment) => Container(
    padding: _expanded
        ? const EdgeInsets.all(20)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    decoration: BoxDecoration(
      color: const Color(0xFFF9F8F5),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: SizedBox(
              height: _expanded ? null : 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filters',
                    style: GaiaText.body.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: GaiaColors.greenDark,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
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
    inputFormatters: [_ThousandsFormatter()],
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

class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final formatted = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    final end = newValue.selection.end.clamp(0, newValue.text.length);
    final beforeCursor = newValue.text
        .substring(0, end)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;
    var offset = 0;
    var count = 0;
    while (offset < formatted.length && count < beforeCursor) {
      if (formatted.codeUnitAt(offset) != 46) count++;
      offset++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
