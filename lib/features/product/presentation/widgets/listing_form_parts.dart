import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../../domain/entities/product_category.dart';
import '../product_labels.dart';

// Potongan-potongan tampilan untuk form listing. State-nya (foto, kategori,
// langkah yang aktif) tetap dipegang ProductListingPage.

/// "Women · Top", atau "—" kalau belum ada kategori yang dipilih.
String categoryDisplayName(ProductCategory? category) => category == null
    ? '—'
    : [
        if (category.department.isNotEmpty) category.department,
        categoryLabel(category.name),
      ].join(' · ');

InputDecoration listingInputDecoration(String hint) {
  const border = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
    borderSide: BorderSide(color: GaiaColors.red, width: 2),
  );
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: GaiaColors.greenHover,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    border: border,
    enabledBorder: border,
  );
}

/// Judul kecil di atas tiap kolom form listing.
class FormLabel extends StatelessWidget {
  const FormLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: GaiaText.body.copyWith(
      fontWeight: FontWeight.w600,
      height: 2,
      color: GaiaColors.green,
    ),
  );
}

/// Penanda "1. Photos — 2. Details — 3. Review" di atas form.
class ListingStepHeader extends StatelessWidget {
  const ListingStepHeader({
    super.key,
    required this.steps,
    required this.current,
  });

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < steps.length; i++) ...[
        if (i > 0)
          SizedBox(
            width: 10,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 2,
              color: i <= current ? GaiaColors.green : GaiaColors.greenActive,
            ),
          ),
        // Tiap langkah berbagi lebar sama rata, jadi header memenuhi layar.
        // FittedBox menjaga teks tetap satu baris di HP sempit atau saat
        // ukuran teks sistem dibesarkan.
        Expanded(child: _pill(i)),
      ],
    ],
  );

  Widget _pill(int i) => Semantics(
    label: 'Step ${i + 1}: ${steps[i]}',
    selected: i == current,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: i == current ? GaiaColors.green : Colors.white,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: i <= current ? GaiaColors.green : GaiaColors.greenActive,
          width: 2,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Text(
          '${i + 1}. ${steps[i]}',
          style: GaiaText.button.copyWith(
            color: i == current ? Colors.white : GaiaColors.greenDark,
          ),
        ),
      ),
    ),
  );
}

/// Foto dari galeri. Dibaca sebagai bytes, dengan kotak abu-abu selama menunggu.
class LocalPhoto extends StatelessWidget {
  const LocalPhoto(this.photo, {super.key});

  final XFile photo;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: photo.readAsBytes(),
    builder: (_, snapshot) => snapshot.hasData
        ? Image.memory(snapshot.data!, fit: BoxFit.cover)
        : const ColoredBox(color: GaiaColors.greenHover),
  );
}

/// Satu foto di langkah Photos, dengan tombol hapus dan "Set cover".
class ListingPhotoTile extends StatelessWidget {
  const ListingPhotoTile({
    super.key,
    required this.photo,
    required this.isCover,
    required this.busy,
    required this.onRemove,
    required this.onSetCover,
  });

  final XFile photo;
  final bool isCover;
  final bool busy;
  final VoidCallback onRemove;
  final VoidCallback onSetCover;

  @override
  Widget build(BuildContext context) => Container(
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
          child: LocalPhoto(photo),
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
              onPressed: busy ? null : onRemove,
            ),
          ),
        ),
        Positioned(
          left: 8,
          bottom: 8,
          child: InkWell(
            // Foto yang sudah jadi cover tidak perlu ditekan lagi.
            onTap: isCover || busy ? null : onSetCover,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                isCover ? 'Cover' : 'Set cover',
                style: GaiaText.button.copyWith(color: GaiaColors.green),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Baris "Label: nilai" di langkah Review.
class ListingSummaryRow extends StatelessWidget {
  const ListingSummaryRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: GaiaText.body.copyWith(color: GaiaColors.greenDark),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GaiaText.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

/// Kotak pilih kategori yang bisa dibuka-tutup. Daftar kategorinya baru
/// diminta ke server saat kotak pertama kali dibuka ([categories]).
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.selected,
    required this.expanded,
    required this.categories,
    required this.onToggle,
    required this.onSelect,
    required this.onRetry,
  });

  final ProductCategory? selected;
  final bool expanded;
  final Future<List<ProductCategory>>? categories;
  final VoidCallback onToggle;
  final ValueChanged<ProductCategory> onSelect;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InkWell(
        onTap: onToggle,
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
                  selected == null
                      ? 'Select category'
                      : categoryDisplayName(selected),
                  style: GaiaText.body,
                ),
              ),
              Icon(
                expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                color: GaiaColors.green,
              ),
            ],
          ),
        ),
      ),
      if (expanded) ...[const SizedBox(height: 8), _options()],
    ],
  );

  Widget _options() => FutureBuilder<List<ProductCategory>>(
    future: categories,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const GaiaLoading();
      }
      if (snapshot.hasError) {
        return Column(
          children: [
            const Text('Categories could not be loaded.'),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        );
      }
      final values = snapshot.data ?? [];
      if (values.isEmpty) return const Text('No categories are available.');
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Server lama tidak punya endpoint kategori, jadi daftarnya
            // disusun dari produk yang ada. Penggunanya perlu tahu itu.
            if (values.any((category) => category.fromCatalog))
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Showing categories found in the current catalog.',
                  style: TextStyle(fontSize: 12, color: GaiaColors.greenDark),
                ),
              ),
            for (final department in ['Women', 'Men']) ...[
              FormLabel(department),
              const SizedBox(height: 8),
              for (final category in values.where(
                (c) => c.department.toLowerCase() == department.toLowerCase(),
              ))
                _option(category),
            ],
          ],
        ),
      );
    },
  );

  Widget _option(ProductCategory category) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: InkWell(
      onTap: () => onSelect(category),
      child: Container(
        height: 44,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: GaiaColors.greenLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          categoryLabel(category.name),
          style: GaiaText.body.copyWith(color: GaiaColors.green),
        ),
      ),
    ),
  );
}
