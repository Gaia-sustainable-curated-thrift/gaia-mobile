import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../design_system/gaia_design.dart';
import '../design_system/gaia_format.dart';
import '../design_system/gaia_motion.dart';
import '../models/product.dart';
import '../models/product_labels.dart';
import '../repositories/product_repository.dart';
import '../services/product_api.dart';
import '../services/user_session.dart';
import 'user/account_forms.dart';
import 'listing_form_parts.dart';
import 'product_search_page.dart';
import 'user/account_sections.dart';
import 'bag_actions.dart';

class ProductListingPage extends StatefulWidget {
  const ProductListingPage({super.key, this.api, this.onBack, this.product});
  final ProductRepository? api;
  final VoidCallback? onBack;
  final Product? product;

  @override
  State<ProductListingPage> createState() => ProductListingPageState();
}

class ProductListingPageState extends State<ProductListingPage> {
  /// Halaman listing yang sedang aktif. main.dart memakainya untuk bertanya
  /// "yakin keluar?" sebelum pindah tab, tanpa GlobalKey (yang bisa bentrok
  /// saat animasi pindah tab masih berjalan).
  static ProductListingPageState? current;

  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _price = TextEditingController();
  final _search = TextEditingController();
  final _picker = ImagePicker();
  final List<XFile> _photos = [];
  late final ProductRepository _api;
  Future<List<ProductCategory>>? _categories;
  ProductCategory? _category;
  String _condition = 'good';
  bool _showCategories = false;
  bool _busy = false;
  int _step = 0;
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
    current = this;
    _api = widget.api ?? ProductApi();
    final product = widget.product;
    if (product != null) {
      _title.text = product.title;
      _price.text = ThousandsFormatter()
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
    if (identical(current, this)) current = null;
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
          gaiaPageRoute<void>((_) => const LoginPage(returnToPrevious: true)),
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
        _step = 0;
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
              child: Column(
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
                        gaiaPageRoute<void>(
                          (routeContext) => ProductSearchPage(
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
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      // Dragging the form closes the keyboard so it never hides a field.
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      children: [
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
                              ListingStepHeader(steps: _steps, current: _step),
                              const SizedBox(height: 16),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 250),
                                alignment: Alignment.topCenter,
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 250),
                                  transitionBuilder: (child, animation) =>
                                      FadeTransition(
                                        opacity: animation,
                                        child: SlideTransition(
                                          position: Tween(
                                            begin: const Offset(.06, 0),
                                            end: Offset.zero,
                                          ).animate(animation),
                                          child: child,
                                        ),
                                      ),
                                  child: KeyedSubtree(
                                    key: ValueKey(_steps[_step]),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: switch (_steps[_step]) {
                                        'Photos' => _photosStep(),
                                        'Details' => _detailsStep(),
                                        _ => _reviewStep(),
                                      },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              _stepButtons(),
                              const GaiaBottomScrollSpace(),
                            ],
                          ),
                        ),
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

  List<String> get _steps => [if (!_editing) 'Photos', 'Details', 'Review'];

  List<Widget> _photosStep() => [
    if (!_editing) FormLabel('Select maximum 5 photos'),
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
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisExtent: 173,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: _photos.length,
        itemBuilder: (context, index) => _draggablePhoto(index),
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
            border: Border.all(color: Colors.white, width: 4),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(Icons.add, color: GaiaColors.green, size: 32),
        ),
      ),
  ];

  List<Widget> _detailsStep() => [
    FormLabel('Select category'),
    const SizedBox(height: 8),
    CategoryPicker(
      selected: _category,
      expanded: _showCategories,
      categories: _categories,
      onToggle: _toggleCategories,
      onSelect: (category) => setState(() {
        _category = category;
        _showCategories = false;
      }),
      onRetry: () => setState(() => _categories = _api.fetchCategories()),
    ),
    const SizedBox(height: 24),
    FormLabel('Listing title'),
    const SizedBox(height: 8),
    TextFormField(
      controller: _title,
      maxLength: 200,
      textInputAction: TextInputAction.next,
      decoration: listingInputDecoration('Listing title'),
      validator: (value) => value == null || value.trim().isEmpty
          ? 'Enter a listing title.'
          : null,
    ),
    const SizedBox(height: 24),
    FormLabel('Condition'),
    const SizedBox(height: 8),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final condition in ['excellent', 'good', 'signs_of_wear'])
          ChoiceChip(
            label: Text(
              conditionLabel(condition),
              style: GaiaText.button.copyWith(color: GaiaColors.greenDark),
            ),
            selected: _condition == condition,
            onSelected: (_) => setState(() => _condition = condition),
            selectedColor: GaiaColors.greenActive,
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: GaiaColors.greenDark, width: 2),
              borderRadius: BorderRadius.circular(24),
            ),
          ),
      ],
    ),
    const SizedBox(height: 24),
    FormLabel('Price'),
    const SizedBox(height: 8),
    TextFormField(
      controller: _price,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      inputFormatters: [ThousandsFormatter()],
      decoration: listingInputDecoration('Price'),
      validator: (value) {
        final price = int.tryParse((value ?? '').replaceAll('.', ''));
        return price == null || price < 1 || price > 2147483647
            ? 'Enter a valid price.'
            : null;
      },
    ),
  ];

  List<Widget> _reviewStep() => [
    FormLabel('Review your listing'),
    const SizedBox(height: 8),
    Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_photos.isNotEmpty)
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(width: 72, child: LocalPhoto(_photos[i])),
                ),
              ),
            ),
          if (_photos.isNotEmpty) const SizedBox(height: 12),
          ListingSummaryRow('Title', _title.text.trim()),
          ListingSummaryRow('Category', categoryDisplayName(_category)),
          ListingSummaryRow('Condition', conditionLabel(_condition)),
          ListingSummaryRow('Price', 'Rp${_price.text}'),
          if (!_editing)
            ListingSummaryRow('Photos', '${_photos.length} selected'),
        ],
      ),
    ),
  ];

  // Cek isian langkah ini dulu sebelum pindah ke langkah berikutnya.
  void _next() {
    if (_steps[_step] == 'Details') {
      if (!_form.currentState!.validate()) return;
      if (_category == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Select a category.')));
        return;
      }
    }
    FocusScope.of(context).unfocus();
    setState(() => _step++);
  }

  void _previous() {
    FocusScope.of(context).unfocus();
    setState(() => _step--);
  }

  Widget _stepButtons() {
    final last = _step == _steps.length - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GaiaButton(
          label: last
              ? (_busy
                    ? 'Saving...'
                    : (_editing ? 'Save changes' : 'List item'))
              : 'Next',
          onPressed: _busy ? null : (last ? _submit : _next),
        ),
        if (_step > 0)
          TextButton(
            onPressed: _busy ? null : _previous,
            child: const Text('Back'),
          ),
      ],
    );
  }

  void _toggleCategories() {
    setState(() {
      _showCategories = !_showCategories;
      // Kategori baru diminta ke server saat kotak pertama kali dibuka.
      if (_showCategories) _categories ??= _api.fetchCategories();
    });
  }

  Widget _photoTile(int index) => ListingPhotoTile(
    photo: _photos[index],
    isCover: index == 0,
    busy: _busy,
    onRemove: () => setState(() => _photos.removeAt(index)),
    onSetCover: () => _movePhoto(_photos[index], 0),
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
          child: SizedBox(width: 160, height: 173, child: _photoTile(index)),
        ),
        childWhenDragging: Opacity(opacity: .4, child: _photoTile(index)),
        child: AnimatedOpacity(
          opacity: candidates.isEmpty ? 1 : .6,
          duration: const Duration(milliseconds: 150),
          child: _photoTile(index),
        ),
      ),
    );
  }
}
