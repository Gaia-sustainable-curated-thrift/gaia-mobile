import 'package:flutter/material.dart';

import '../../../../core/routing/gaia_routes.dart';

import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/usecases/listing_usecases.dart';
import '../../domain/usecases/catalog_usecases.dart';
import '../../../../core/design_system/gaia_design.dart';
import '../../../../core/design_system/gaia_format.dart';
import '../../../bag/presentation/widgets/bag_actions.dart';
import '../../../user/data/user_session.dart';
import '../../data/product_api.dart';
import '../../domain/entities/listing_photo.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../product_labels.dart';
import '../widgets/listing_form_parts.dart';

/// Form menjual barang dalam 3 langkah (Photos, Details, Review). Kalau
/// [product] diisi, form dipakai untuk mengedit listing itu.
class ProductListingPage extends StatefulWidget {
  const ProductListingPage({super.key, this.api, this.onBack, this.product});
  final ProductRepository? api;
  final VoidCallback? onBack;
  final Product? product;

  @override
  State<ProductListingPage> createState() => ProductListingPageState();
}

/// State form listing. Dibuat publik supaya `confirmLeave` bisa dipanggil
/// dari main.dart saat pengguna pindah tab.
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
  late final _getCategories = GetCategories(_api);
  late final _createListingUseCase = CreateListing(_api);
  late final _updateListingUseCase = UpdateListing(_api);
  Future<List<ProductCategory>>? _categories;
  ProductCategory? _category;
  String _condition = 'good';
  bool _showCategories = false;
  bool _busy = false;
  int _step = 0;
  bool get _editing => widget.product != null;

  // Selama dialog "Leave listing?" terbuka, ketukan berikutnya diabaikan
  // supaya dialog tidak menumpuk.
  bool _confirmingLeave = false;

  Future<bool> confirmLeave() async {
    if (_busy || _confirmingLeave) return false;
    _confirmingLeave = true;
    try {
      return await showGaiaConfirmation(
        context,
        title: 'Leave listing?',
        message: 'Your listing details and photos will not be saved.',
        confirmLabel: 'Leave',
        cancelLabel: 'Stay',
      );
    } finally {
      _confirmingLeave = false;
    }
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
    // Mode edit: isi form dengan data listing yang ada. Mode buat baru: kosong.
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

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  /// Harga sebagai angka: "1.250.000" di kolom -> 1250000.
  int get _priceValue => int.parse(_price.text.replaceAll('.', ''));

  Future<void> _addPhotos() async {
    const maxPhotos = 5;
    const maxBytes = 5 * 1024 * 1024;
    try {
      final selected = await _picker.pickMultiImage();
      if (!mounted) return;
      if (selected.length + _photos.length > maxPhotos) {
        _snack('Select maximum $maxPhotos photos.');
        return;
      }
      // Cek ukuran dulu di sini; kalau dibiarkan, server baru menolaknya
      // setelah semua foto selesai diunggah.
      for (final photo in selected) {
        if (await photo.length() > maxBytes) {
          if (mounted) _snack('Each photo must be 5 MB or smaller.');
          return;
        }
      }
      if (mounted) setState(() => _photos.addAll(selected));
    } catch (_) {
      if (mounted) _snack('Unable to open your photos.');
    }
  }

  /// Tombol terakhir: "List item" (buat baru) atau "Save changes" (edit).
  Future<void> _submit() async {
    if (_busy) return;
    if (!_editing && _photos.isEmpty) {
      _snack('Add at least one photo to list your item.');
      return;
    }
    if (!_form.currentState!.validate()) return;
    if (_category == null) {
      _snack('Select a category.');
      return;
    }
    final session = UserScope.maybeOf(context);
    setState(() => _busy = true);
    try {
      // Belum login: buka halaman login dulu, lanjut hanya kalau berhasil masuk.
      if (session?.api.token == null) {
        await context.push<void>(GaiaRoutes.login, extra: true);
        if (!mounted || session?.api.token == null) return;
      }
      final token = session!.api.token!;
      if (_editing) {
        await _saveChanges(token);
      } else {
        await _createListing(token);
      }
    } catch (error) {
      if (mounted) _snack('$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveChanges(String token) async {
    await _updateListingUseCase(
      id: widget.product!.id,
      token: token,
      category: _category!.id,
      title: _title.text.trim(),
      condition: _condition,
      price: _priceValue,
    );
    // Kembali ke detail; pemanggil memuat ulang datanya (hasil true).
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _createListing(String token) async {
    await _createListingUseCase(
      token: token,
      category: _category!.id,
      title: _title.text.trim(),
      condition: _condition,
      price: _priceValue,
      // XFile (dari galeri) dibungkus jadi ListingPhoto, tipe milik domain.
      photos: [
        for (final photo in _photos)
          ListingPhoto(name: photo.name, readBytes: photo.readAsBytes),
      ],
    );
    if (!mounted) return;
    // Kosongkan form dan kembali ke langkah pertama, siap membuat listing lain.
    setState(() {
      _title.clear();
      _price.clear();
      _photos.clear();
      _category = null;
      _condition = 'good';
      _step = 0;
    });
    _snack('Your item has been listed.');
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
                await context.push<void>(
                  GaiaRoutes.search,
                  extra: (
                    query: query.trim(),
                    api: _api,
                    onBag: () => openShoppingBag(context),
                  ),
                );
                if (mounted) _search.clear();
              },
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Form(
                    key: _form,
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
                                  // Langkah lama langsung hilang, hanya langkah
                                  // baru yang beranimasi masuk, jadi teks keduanya
                                  // tidak bertumpuk.
                                  reverseDuration: Duration.zero,
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: Alignment.topCenter,
                                    children: [?current],
                                  ),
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
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  List<String> get _steps => [if (!_editing) 'Photos', 'Details', 'Review'];

  List<Widget> _photosStep() => [
    if (!_editing && _photos.isEmpty)
      const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text('Add at least one photo to continue.'),
      ),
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
      onRetry: () => setState(() => _categories = _getCategories()),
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

  bool get _needsPhoto => _steps[_step] == 'Photos' && _photos.isEmpty;

  void _next() {
    if (_needsPhoto) return;
    if (_steps[_step] == 'Details') {
      if (!_form.currentState!.validate()) return;
      if (_category == null) {
        _snack('Select a category.');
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
          onPressed: _busy || _needsPhoto ? null : (last ? _submit : _next),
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
      if (_showCategories) _categories ??= _getCategories();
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
