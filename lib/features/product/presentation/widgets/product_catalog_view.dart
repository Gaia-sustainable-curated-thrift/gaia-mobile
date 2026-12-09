import 'package:flutter/material.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../state/product_catalog_controller.dart';

/// Menampilkan spinner, pesan gagal + tombol coba lagi, atau isinya,
/// tergantung status controller. Dipakai semua daftar produk.
class ProductCatalogView extends StatelessWidget {
  const ProductCatalogView({
    super.key,
    required this.controller,
    required this.builder,
  });

  final ProductCatalogController controller;
  final Widget Function(BuildContext context, ProductCatalogController catalog)
  builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => switch (controller.status) {
      CatalogStatus.loading => const GaiaLoading(),
      CatalogStatus.error => Column(
        children: [
          const Text('Produk belum bisa dimuat.'),
          TextButton(
            onPressed: controller.load,
            child: const Text('Coba lagi'),
          ),
        ],
      ),
      CatalogStatus.ready => builder(context, controller),
    },
  );
}
