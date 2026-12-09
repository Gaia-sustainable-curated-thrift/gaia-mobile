import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/features/product/data/product_api.dart';
import 'package:gaia_mobile/features/product/domain/entities/product.dart';
import 'package:gaia_mobile/features/product/domain/repositories/product_repository.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_collection_page.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_home_page.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_product_repository.dart';

const _coat = Product(
  id: 1,
  title: 'Wool coat',
  description: 'Warm',
  price: 250000,
  condition: 'good',
  categoryName: 'Tops',
  sellerName: 'seller',
  imageUrl: null,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'ProductApi is one implementation of the ProductRepository interface',
    () {
      expect(ProductApi(), isA<ProductRepository>());
      expect(InMemoryProductRepository(const []), isA<ProductRepository>());
    },
  );

  testWidgets('home screen runs on an in-memory repository (no HTTP)', (
    tester,
  ) async {
    final repository = InMemoryProductRepository(const [_coat]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductHomePage(api: repository, onBag: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.fetchNewestCalls, 1);
    await tester.scrollUntilVisible(
      find.text('Wool coat'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Wool coat'), findsOneWidget);
  });

  testWidgets('collection and detail screens accept the interface too', (
    tester,
  ) async {
    final repository = InMemoryProductRepository(const [_coat]);
    await tester.pumpWidget(
      MaterialApp(
        home: ProductCollectionPage(
          title: 'Picked For You',
          api: repository,
          onBag: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Wool coat'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: ProductDetailPage(product: _coat, api: repository),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Wool coat'), findsWidgets);
  });
}
