import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/features/product/domain/entities/product.dart';
import 'package:gaia_mobile/features/product/presentation/state/product_catalog_controller.dart';
import 'package:gaia_mobile/features/product/presentation/widgets/product_catalog_view.dart';

const _coat = Product(
  id: 1,
  title: 'Coat',
  description: '',
  price: 100,
  condition: 'good',
  categoryName: 'Tops',
  sellerName: 'seller',
  imageUrl: null,
);

void main() {
  test('moves from loading to ready and then reloads', () async {
    var calls = 0;
    final controller = ProductCatalogController(() async {
      calls++;
      return (products: const [_coat], offline: calls > 1);
    });
    final seen = <CatalogStatus>[];
    controller.addListener(() => seen.add(controller.status));
    expect(controller.status, CatalogStatus.loading);

    await controller.load();
    expect(controller.status, CatalogStatus.ready);
    expect(controller.products, [_coat]);
    expect(controller.offline, isFalse);

    await controller.load();
    expect(controller.offline, isTrue);
    expect(seen, [
      CatalogStatus.loading,
      CatalogStatus.ready,
      CatalogStatus.loading,
      CatalogStatus.ready,
    ]);
    controller.dispose();
  });

  test('reports an error and recovers on retry', () async {
    var fail = true;
    final controller = ProductCatalogController(() async {
      if (fail) throw Exception('offline');
      return (products: const [_coat], offline: false);
    });
    await controller.load();
    expect(controller.status, CatalogStatus.error);
    expect(controller.error, isNotNull);

    fail = false;
    await controller.load();
    expect(controller.status, CatalogStatus.ready);
    expect(controller.error, isNull);
    controller.dispose();
  });

  test('a slow older response never overwrites a newer one', () async {
    final first = Completer<({List<Product> products, bool offline})>();
    var call = 0;
    final controller = ProductCatalogController(() {
      call++;
      return call == 1
          ? first.future
          : Future.value((products: const [_coat], offline: false));
    });
    final older = controller.load();
    await controller.load();
    expect(controller.products, [_coat]);

    first.complete((products: const <Product>[], offline: true));
    await older;
    expect(controller.products, [_coat]);
    expect(controller.offline, isFalse);
    controller.dispose();
  });

  testWidgets('view shows spinner, retry and content for each state', (
    tester,
  ) async {
    var fail = true;
    final controller = ProductCatalogController(() async {
      if (fail) throw Exception('boom');
      return (products: const [_coat], offline: false);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductCatalogView(
            controller: controller,
            builder: (context, catalog) =>
                Text('ready ${catalog.products.length}'),
          ),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await controller.load();
    await tester.pump();
    expect(find.text('Produk belum bisa dimuat.'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump();
    expect(find.text('ready 1'), findsOneWidget);
    controller.dispose();
  });
}
