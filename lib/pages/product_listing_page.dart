import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../design_system/gaia_design.dart';
import '../models/product.dart';
import '../models/product_labels.dart';
import '../services/product_api.dart';
import '../services/user_session.dart';
import 'user/account_forms.dart';
import 'product_search_page.dart';
import 'user/account_sections.dart';
import 'bag_actions.dart';

class ProductListingPage extends StatefulWidget {
  const ProductListingPage({super.key, this.api, this.onBack, this.product});
  final ProductApi? api;
  final VoidCallback? onBack;
  final Product? product;

  @override
  State<ProductListingPage> createState() => ProductListingPageState();
}

class ProductListingPageState extends State<ProductListingPage> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _search = TextEditingController();
  final _picker = ImagePicker();
  final List<XFile> _photos = [];
  late final ProductApi _api;
  Future<List<ProductCategory>>? _categories;
  ProductCategory? _category;
  String _condition = 'good';
  bool _showCategories = false;
  bool _busy = false;
  bool get _editing => widget.product != null;

  Future<bool> confirmLeave() async {
    if (_busy) return false;
    return showGaiaConfirmation(
      context,
      title: 'Leave listing?',
      message: 'Your listing details and photos will not be saved.',
      confirmLabel: 'Leave',
      cancelLabel: 'Stay',
    );
  }

  Future<void> _goBack() async {
    final leave = await confirmLeave();
    if (!leave || !mounted) return;
    final onBack = widget.onBack;
    if (onBack != null) {
      onBack();
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ProductApi();
    final product = widget.product;
    if (product != null) {
      _title.text = product.title;
      _price.text = _PriceFormatter()
          .formatEditUpdate(
            TextEditingValue.empty,
            TextEditingValue(text: '${product.price}'),
          )
          .text;
      _condition = product.condition;
      final categoryId = product.categoryId;
      if (categoryId != null) {
        _category = ProductCategory(
          id: categoryId,
          name: product.categoryName,
          department: product.department ?? '',
        );
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    try {
      final selected = await _picker.pickMultiImage();
      if (!mounted) return;
      if (selected.length + _photos.length > 5) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select maximum 5 photos.')),
        );
        return;
      }
      for (final photo in selected) {
        if (await photo.length() > 5 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Each photo must be 5 MB or smaller.'),
              ),
            );
          }
          return;
        }
      }
      if (mounted) setState(() => _photos.addAll(selected));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to open your photos.')),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) return;
    if (_category == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Select a category.')));
      return;
    }
    final session = UserScope.maybeOf(context);
    setState(() => _busy = true);
    try {
      if (session?.api.token == null) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => const LoginPage(returnToPrevious: true),
          ),
        );
        if (!mounted || session?.api.token == null) return;
      }
      final product = widget.product;
      if (product != null) {
        await _api.updateListing(
          id: product.id,
          token: session!.api.token!,
          category: _category!.id,
          title: _title.text.trim(),
          condition: _condition,
          price: int.parse(_price.text.replaceAll('.', '')),
        );
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      await _api.createListing(
        token: session!.api.token!,
        category: _category!.id,
        title: _title.text.trim(),
        condition: _condition,
        price: int.parse(_price.text.replaceAll('.', '')),
        photos: List.of(_photos),
      );
      if (!mounted) return;
      setState(() {
        _title.clear();
        _price.clear();
        _photos.clear();
        _category = null;
        _condition = 'good';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your item has been listed.')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _goBack();
    },
    child: ColoredBox(
      color: GaiaColors.greenLight,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Form(
              key: _form,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  GaiaNavBar(
                    onBack: _goBack,
                    onSearch: () {},
                    onBag: () => openShoppingBag(context),
                    searchController: _search,
                    onSearchSubmitted: (query) async {
                      if (query.trim().isEmpty) return;
                      FocusScope.of(context).unfocus();
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (routeContext) => ProductSearchPage(
                            initialQuery: query.trim(),
                            api: _api,
                            onWishlist: () => openWishlist(routeContext),
                            onBag: () => openShoppingBag(context),
                          ),
                        ),
                      );
                      if (mounted) _search.clear();
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _editing ? 'Edit listing' : 'List an item',
                          style: GaiaText.heading.copyWith(
                            color: GaiaColors.green,
                          ),
                        ),
                        const SizedBox(height: 24),
                        if (!_editing) _label('Select maximum 5 photos'),
                        if (_photos.length > 1)
                          const Text(
                            'Hold and drag to reorder, or tap Set cover.',
                            style: TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 12,
                              color: GaiaColors.greenDark,
                            ),
                          ),
                        const SizedBox(height: 12),
                        if (_photos.isNotEmpty) ...[
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisExtent: 173,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                            itemCount: _photos.length,
                            itemBuilder: (context, index) =>
                                _draggablePhoto(index),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (!_editing && _photos.length < 5)
                          InkWell(
                            onTap: _busy ? null : _addPhotos,
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              height: 64,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white,
                                  width: 4,
                                ),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: const Icon(
                                Icons.add,
                                color: GaiaColors.green,
                                size: 32,
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),
                        _label('Select category'),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => setState(() {
                            _showCategories = !_showCategories;
                            if (_showCategories) {
                              _categories ??= _api.fetchCategories();
                            }
                          }),
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: GaiaColors.red),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _category == null
                                        ? 'Select category'
                                        : [
                                            if (_category!
                                                .department
                                                .isNotEmpty)
                                              _category!.department,
                                            categoryLabel(_category!.name),
                                          ].join(' · '),
                                    style: GaiaText.body,
                                  ),
                                ),
                                Icon(
                                  _showCategories
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                  color: GaiaColors.green,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_showCategories) ...[
                          const SizedBox(height: 8),
                          FutureBuilder<List<ProductCategory>>(
                            future: _categories,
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
                                    const Text(
                                      'Categories could not be loaded.',
                                    ),
                                    TextButton(
                                      onPressed: () => setState(() {
                                        _categories = _api.fetchCategories();
                                      }),
                                      child: const Text('Try again'),
                                    ),
                                  ],
                                );
                              }
                              final values = snapshot.data ?? [];
                              if (values.isEmpty) {
                                return const Text(
                                  'No categories are available.',
                                );
                              }
                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (values.any(
                                      (category) => category.fromCatalog,
                                    ))
                                      const Padding(
                                        padding: EdgeInsets.only(bottom: 12),
                                        child: Text(
                                          'Showing categories found in the current catalog.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: GaiaColors.greenDark,
                                          ),
                                        ),
                                      ),
                                    for (final department in [
                                      'Women',
                                      'Men',
                                    ]) ...[
                                      _label(department),
                                      const SizedBox(height: 8),
                                      for (final category in values.where(
                                        (c) =>
                                            c.department.toLowerCase() ==
                                            department.toLowerCase(),
                                      ))
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                          ),
                                          child: InkWell(
                                            onTap: () => setState(() {
                                              _category = category;
                                              _showCategories = false;
                                            }),
                                            child: Container(
                                              height: 44,
                                              alignment: Alignment.centerLeft,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: GaiaColors.greenLight,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                categoryLabel(category.name),
                                                style: GaiaText.body.copyWith(
                                                  color: GaiaColors.green,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 24),
                        _label('Listing title'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _title,
                          maxLength: 200,
                          decoration: _decoration('Listing title'),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Enter a listing title.'
                              : null,
                        ),
                        const SizedBox(height: 24),
                        _label('Condition'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final condition in [
                              'excellent',
                              'good',
                              'signs_of_wear',
                            ])
                              ChoiceChip(
                                label: Text(
                                  conditionLabel(condition),
                                  style: GaiaText.button.copyWith(
                                    color: GaiaColors.greenDark,
                                  ),
                                ),
                                selected: _condition == condition,
                                onSelected: (_) =>
                                    setState(() => _condition = condition),
                                selectedColor: GaiaColors.greenActive,
                                showCheckmark: false,
                                shape: RoundedRectangleBorder(
                                  side: const BorderSide(
                                    color: GaiaColors.greenDark,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _label('Price'),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _price,
                          keyboardType: TextInputType.number,
                          inputFormatters: [_PriceFormatter()],
                          decoration: _decoration('Price'),
                          validator: (value) {
                            final price = int.tryParse(
                              (value ?? '').replaceAll('.', ''),
                            );
                            return price == null ||
                                    price < 1 ||
                                    price > 2147483647
                                ? 'Enter a valid price.'
                                : null;
                          },
                        ),
                        const SizedBox(height: 24),
                        GaiaButton(
                          label: _busy
                              ? 'Saving...'
                              : (_editing ? 'Save changes' : 'List item'),
                          onPressed: _busy ? null : _submit,
                        ),
                        const GaiaBottomScrollSpace(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _label(String text) => Text(
    text,
    style: GaiaText.body.copyWith(
      fontWeight: FontWeight.w600,
      height: 2,
      color: GaiaColors.green,
    ),
  );

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: GaiaColors.greenHover,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: GaiaColors.red, width: 2),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: GaiaColors.red, width: 2),
    ),
  );

  void _movePhoto(XFile photo, int to) {
    final from = _photos.indexOf(photo);
    if (from < 0 || from == to || _busy) return;
    setState(() {
      _photos.removeAt(from);
      _photos.insert(to, photo);
    });
  }

  Widget _draggablePhoto(int index) {
    final photo = _photos[index];
    return DragTarget<XFile>(
      onWillAcceptWithDetails: (details) => !_busy && details.data != photo,
      onAcceptWithDetails: (details) => _movePhoto(details.data, index),
      builder: (context, candidates, _) => LongPressDraggable<XFile>(
        data: photo,
        maxSimultaneousDrags: _busy ? 0 : 1,
        feedback: Material(
          color: Colors.transparent,
          child: SizedBox(width: 160, height: 173, child: _photo(index)),
        ),
        childWhenDragging: Opacity(opacity: .4, child: _photo(index)),
        child: AnimatedOpacity(
          opacity: candidates.isEmpty ? 1 : .6,
          duration: const Duration(milliseconds: 150),
          child: _photo(index),
        ),
      ),
    );
  }

  Widget _photo(int index) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: FutureBuilder<Uint8List>(
            future: _photos[index].readAsBytes(),
            builder: (_, snapshot) => snapshot.hasData
                ? Image.memory(snapshot.data!, fit: BoxFit.cover)
                : const ColoredBox(color: GaiaColors.greenHover),
          ),
        ),
        Positioned(
          right: 6,
          top: 6,
          child: Material(
            color: GaiaColors.greenLight,
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Remove photo',
              icon: const Icon(Icons.delete_outline, size: 18),
              onPressed: _busy
                  ? null
                  : () => setState(() => _photos.removeAt(index)),
            ),
          ),
        ),
        Positioned(
          left: 8,
          bottom: 8,
          child: InkWell(
            onTap: index == 0 || _busy
                ? null
                : () => _movePhoto(_photos[index], 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                index == 0 ? 'Cover' : 'Set cover',
                style: GaiaText.button.copyWith(color: GaiaColors.green),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _PriceFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final formatted = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    final end = newValue.selection.end.clamp(0, newValue.text.length);
    final before = newValue.text
        .substring(0, end)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;
    var index = 0;
    var seen = 0;
    while (index < formatted.length && seen < before) {
      if (formatted[index] != '.') seen++;
      index++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: index),
    );
  }
}
