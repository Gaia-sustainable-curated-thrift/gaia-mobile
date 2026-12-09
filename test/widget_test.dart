import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/models/product.dart';
import 'package:gaia_mobile/pages/product_page.dart';
import 'package:gaia_mobile/services/product_api.dart';

class _FakeProductApi extends ProductApi {
  // Newest-first requests are served from the same fixed list in tests.
  @override
  Future<List<Product>> fetchNewest({int limit = 4}) => fetchProducts();

  @override
  Future<List<Product>> fetchProducts() async => const [
    Product(
      id: 1,
      title: 'Vintage jacket',
      description: 'A lovely second-hand jacket.',
      price: 150000,
      condition: 'good',
      categoryName: 'Outerwear',
      sellerName: 'gaia-seller',
      imageUrl: null,
    ),
  ];
}

void main() {
  testWidgets('catalog loads API products and opens product detail', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(body: ProductPage(api: _FakeProductApi())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vintage jacket'), findsOneWidget);
    expect(find.text('Rp150.000'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vintage jacket'));
    await tester.pumpAndSettle();

    expect(find.byType(ProductDetailPage), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.text('@gaia-seller'), findsOneWidget);
  });

  testWidgets('catalog search filters products', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProductPage(api: _FakeProductApi())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'not found');
    await tester.pumpAndSettle();

    expect(
      find.text('No products found. Try another search or category.'),
      findsOneWidget,
    );
  });
}
