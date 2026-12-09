import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../../../../core/design_system/gaia_format.dart';
import '../../../../core/routing/gaia_routes.dart';
import '../../../bag/presentation/widgets/bag_actions.dart';
import '../../../chat/presentation/pages/chat_room_page.dart';
import '../../domain/entities/product.dart';
import '../product_labels.dart';
import 'save_product_button.dart';

// Bagian-bagian halaman detail produk. Logikanya (ambil data, edit, hapus)
// tetap di ProductDetailPage, di sini cuma tampilan.

/// Foto utama, dengan thumbnail kecil di bawahnya.
class ProductGallery extends StatelessWidget {
  const ProductGallery({super.key, required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        label: 'Detail Produk',
        child: AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: _ProductImage(url: imageUrl),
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
            border: Border.all(color: GaiaColors.greenDark, width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: _ProductImage(url: imageUrl),
          ),
        ),
      ),
    ],
  );
}

/// Judul, harga, kondisi, dan tombol aksi. Penjual melihat Edit/Delete,
/// pembeli melihat Add to bag dan Save to wishlist.
class ProductSummary extends StatelessWidget {
  const ProductSummary({
    super.key,
    required this.product,
    required this.details,
    required this.isOwner,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
    required this.onSaved,
  });

  final Product product;
  final Future<Product> details;
  final bool isOwner;

  /// True selama proses hapus berjalan, supaya tombol tidak ditekan dua kali.
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(product.title, style: GaiaText.heading),
      const SizedBox(height: 16),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            formatRupiah(product.price),
            style: GaiaText.body.copyWith(
              fontWeight: FontWeight.w600,
              color: GaiaColors.green,
            ),
          ),
          Text(
            conditionLabel(product.condition),
            style: GaiaText.body.copyWith(color: GaiaColors.green),
          ),
        ],
      ),
      const SizedBox(height: 16),
      if (isOwner) ..._ownerActions() else ..._buyerActions(context),
    ],
  );

  List<Widget> _ownerActions() => [
    GaiaButton(label: 'Edit listing', onPressed: busy ? null : onEdit),
    TextButton(
      onPressed: busy ? null : onDelete,
      child: const Text('Delete listing'),
    ),
  ];

  List<Widget> _buyerActions(BuildContext context) => [
    BagToggleButton(product: product, leadingIcon: Icons.shopping_bag_outlined),
    const SizedBox(height: 8),
    SaveProductButton(productId: product.id, fullWidth: true, onSaved: onSaved),
    const SizedBox(height: 4),
    // Jumlah penyimpan datang dari endpoint detail, jadi nunggu dulu.
    FutureBuilder<Product>(
      future: details,
      builder: (context, snapshot) {
        final count = snapshot.data?.wishlistCount;
        return Text(
          count == null
              ? '— people have saved this'
              : '$count people have saved this',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'PlusJakartaSans',
            fontSize: 12,
            height: 1.5,
            color: GaiaColors.green,
          ),
        );
      },
    ),
  ];
}

/// Kartu "Listed by": nama penjual, rating, dan tombol chat.
class SellerCard extends StatelessWidget {
  const SellerCard({
    super.key,
    required this.product,
    required this.details,
    required this.isOwner,
  });

  final Product product;
  final Future<Product> details;
  final bool isOwner;

  static const _small = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 12,
    color: GaiaColors.green,
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        // Server kadang sudah mengirim nama dengan "@".
                        '@${product.sellerName.replaceFirst(RegExp(r'^@'), '')}',
                        style: GaiaText.body.copyWith(color: GaiaColors.green),
                      ),
                      const SizedBox(height: 4),
                      _rating(),
                    ],
                  ),
                ),
              ],
            ),
            // Tidak ada gunanya chat dengan diri sendiri.
            if (!isOwner) ...[
              const SizedBox(height: 16),
              ChatStartButton(productId: product.id),
            ],
          ],
        ),
      ),
    ],
  );

  /// Rating seller datang dari endpoint detail, jadi ditampilkan "—" dulu.
  Widget _rating() => FutureBuilder<Product>(
    future: details,
    builder: (context, snapshot) {
      final rating = snapshot.data?.sellerAverageRating;
      final count = snapshot.data?.sellerReviewCount;
      final sellerId = snapshot.data?.sellerId ?? product.sellerId;
      final stars = Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          Text(rating?.toStringAsFixed(1) ?? '—', style: _small),
          for (var star = 1; star <= 5; star++)
            Icon(
              // Selisih 0.25 supaya 4.8 tetap terhitung bintang penuh.
              rating != null && rating >= star - 0.25
                  ? Icons.star
                  : Icons.star_border,
              size: 16,
              color: GaiaColors.green,
            ),
          Text(count == null ? '(—)' : '($count)', style: _small),
        ],
      );
      if (sellerId == null) return stars;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          stars,
          TextButton(
            onPressed: () => context.push<void>(
              GaiaRoutes.sellerReviews(sellerId),
              extra: '@${product.sellerName.replaceFirst(RegExp(r'^@'), '')}',
            ),
            child: const Text('Lihat review seller'),
          ),
        ],
      );
    },
  );
}

/// Produk lain di bagian bawah. [onOpen] dipanggil saat kartu ditekan.
class AlsoSeeSection extends StatelessWidget {
  /// Jumlah produk yang ditampilkan.
  static const count = 6;

  const AlsoSeeSection({
    super.key,
    required this.recommendations,
    required this.currentId,
    required this.onOpen,
  });

  final Future<List<Product>> recommendations;
  final int currentId;
  final void Function(Product product) onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Also see', style: GaiaText.heading.copyWith(fontSize: 24)),
      const SizedBox(height: 24),
      FutureBuilder<List<Product>>(
        future: recommendations,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox.shrink();
          // Produk yang sedang dibuka tidak ikut direkomendasikan.
          final others = snapshot.data!
              .where((p) => p.id != currentId)
              .take(count)
              .toList();
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: gaiaProductGridDelegate(),
            itemCount: others.length,
            itemBuilder: (context, index) {
              final other = others[index];
              return GaiaProductCard(
                title: other.title,
                subtitle: conditionLabel(other.condition),
                price: formatRupiah(other.price),
                imageUrl: other.imageUrl,
                onTap: () => onOpen(other),
                actionLabel: 'Add to bag',
                action: BagToggleButton(product: other),
              );
            },
          );
        },
      ),
    ],
  );
}

/// Foto produk, dengan ikon pengganti kalau tidak ada atau gagal dimuat.
class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final placeholder = Theme.of(context).colorScheme.surfaceContainerHighest;
    if (url == null || url!.isEmpty) {
      return Container(
        color: placeholder,
        child: const Icon(Icons.checkroom_outlined, size: 56),
      );
    }
    return Image.network(
      url!,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        color: placeholder,
        child: const Icon(Icons.broken_image_outlined, size: 48),
      ),
    );
  }
}
