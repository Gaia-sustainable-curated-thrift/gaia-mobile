import 'package:flutter/material.dart';
import '../../../../core/routing/gaia_routes.dart';
import 'package:go_router/go_router.dart';

import '../../domain/usecases/listing_usecases.dart';
import '../../domain/usecases/catalog_usecases.dart';
import '../../../../core/design_system/gaia_design.dart';
import '../../../bag/presentation/widgets/bag_actions.dart';
import '../../../user/data/user_session.dart';
import '../../data/product_api.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../widgets/product_detail_sections.dart';

/// Membuka halaman detail dan menunggu sampai ditutup. Hasilnya true kalau
/// produk diedit atau dihapus di sana, artinya daftar pemanggil perlu dimuat ulang.
Future<bool> openProductDetail(
  BuildContext context,
  Product product, {
  ProductRepository? api,
}) async {
  final changed = await context.push<bool>(
    GaiaRoutes.product(product.id),
    extra: (product: product, api: api),
  );
  return changed == true;
}

/// Halaman detail satu produk. Halaman ini mengurus data dan aksi (edit,
/// hapus, buka produk lain); tampilannya ada di product_detail_sections.dart.
class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.product, this.api});

  final Product product;
  final ProductRepository? api;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late final ProductRepository _repository = widget.api ?? ProductApi();
  final _searchController = TextEditingController();
  late final _getNewest = GetNewestProducts(_repository);
  late final _getProduct = GetProduct(_repository);
  late final _deleteListing = DeleteListing(_repository);
  late final Future<List<Product>> _recommendations;

  // Data lengkap (rating seller, jumlah wishlist) ada di endpoint detail,
  // beda dengan data ringkas dari daftar produk.
  late Future<Product> _details;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _recommendations = _getNewest(limit: AlsoSeeSection.count + 1);
    _details = _getProduct(widget.product.id);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reloadDetails() {
    setState(() => _details = _getProduct(widget.product.id));
  }

  void _showMessage(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _edit() async {
    final changed = await context.push<bool>(
      GaiaRoutes.listing,
      extra: (product: widget.product, api: widget.api),
    );
    // Setelah berhasil diedit, kembali ke daftar supaya datanya dimuat ulang.
    if (mounted && changed == true) Navigator.of(context).pop(true);
  }

  Future<void> _delete(String token) async {
    if (_deleting) return;
    setState(() => _deleting = true);
    try {
      final confirmed = await showGaiaConfirmation(
        context,
        title: 'Delete listing?',
        message: 'This item will no longer appear in the shop.',
        confirmLabel: 'Delete',
      );
      if (!mounted || !confirmed) return;

      // Token bisa saja berganti (logout atau login akun lain) saat dialog terbuka.
      if (UserScope.maybeOf(context)?.api.token != token) {
        throw Exception('Sesi berubah. Silakan masuk lagi.');
      }
      await _deleteListing(widget.product.id, token);
      if (!mounted) return;
      _showMessage('Listing deleted.');
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) _showMessage('$error');
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  /// Membuka produk lain dari "Also see".
  Future<void> _openOther(Product other) async {
    final changed = await openProductDetail(context, other, api: widget.api);
    // Kalau produk itu diedit atau dihapus, tutup juga halaman ini supaya
    // daftar di belakangnya dimuat ulang.
    if (mounted && changed) Navigator.of(context).pop(true);
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    await context.push<void>(
      GaiaRoutes.search,
      extra: (query: query.trim(), api: null, onBag: _backToMainTabs),
    );
    if (mounted) _searchController.clear();
  }

  // Wishlist dan Transaksi ada di tab halaman utama, bukan di halaman ini.
  void _backToMainTabs() =>
      _showMessage('Buka tab Akun atau Transaksi dari halaman utama.');

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final session = UserScope.maybeOf(context);
    final token = session?.api.token;
    // Pemilik = sudah login dan username-nya sama dengan nama penjual.
    final isOwner =
        token != null && session?.user?.text('username') == product.sellerName;

    return Scaffold(
      backgroundColor: GaiaColors.greenLight,
      body: SafeArea(
        child: Column(
          children: [
            GaiaNavBar(
              onBack: () => Navigator.pop(context),
              onSearch: () {},
              searchController: _searchController,
              onSearchSubmitted: _search,
              onBag: () => openShoppingBag(context),
            ),
            Expanded(
              child: ListView(
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                        child: _content(product, isOwner, token),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(Product product, bool isOwner, String? token) {
    final gallery = ProductGallery(imageUrl: product.imageUrl);
    final summary = ProductSummary(
      product: product,
      details: _details,
      isOwner: isOwner,
      busy: _deleting,
      onEdit: _edit,
      onDelete: () => _delete(token!),
      onSaved: _reloadDetails,
    );

    return LayoutBuilder(
      builder: (context, box) {
        // Di layar lebar (tablet) foto dan info berdampingan, di HP bertumpuk.
        final sideBySide = box.maxWidth >= 720;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (sideBySide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: gallery),
                  const SizedBox(width: 32),
                  Expanded(child: summary),
                ],
              )
            else ...[
              gallery,
              const SizedBox(height: 24),
              summary,
            ],
            const SizedBox(height: 24),
            SellerCard(product: product, details: _details, isOwner: isOwner),
            const SizedBox(height: 24),
            AlsoSeeSection(
              recommendations: _recommendations,
              currentId: product.id,
              onOpen: _openOther,
            ),
            const GaiaBottomScrollSpace(),
          ],
        );
      },
    );
  }
}
