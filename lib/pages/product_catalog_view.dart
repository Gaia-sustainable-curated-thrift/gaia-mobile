import 'package:flutter/material.dart';

import '../services/product_catalog_controller.dart';

/// Shows the loading spinner, the retry message or the content, depending on
/// the controller's status, so every product list handles the three states the
/// same way.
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
      CatalogStatus.loading => const Center(child: CircularProgressIndicator()),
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
