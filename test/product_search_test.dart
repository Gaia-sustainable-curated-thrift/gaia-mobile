import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/models/product.dart';
import 'package:gaia_mobile/pages/product_search_page.dart';
import 'package:gaia_mobile/pages/product_home_page.dart';
import 'package:gaia_mobile/services/product_api.dart';

class _SearchApi extends ProductApi {
  // Newest-first requests are served from the same fixed list in tests.
  @override
  Future<List<Product>> fetchNewest({int limit = 4}) => fetchProducts();

  // The page asks the server to search; this fake serves the same fixed list
  // and lets the page's own re-check do the narrowing.
  @override
  Future<List<Product>> searchProducts({
    String query = '',
    Set<String> departments = const {},
    Set<String> conditions = const {},
    int? minPrice,
    int? maxPrice,
    String? ordering,
  }) => fetchProducts();

  @override
  Future<List<Product>> fetchProducts() async => const [
    Product(
      id: 1,
      title: 'Silk shirt',
      description: '',
      price: 100000,
      condition: 'good',
      categoryName: 'Tops',
      sellerName: 'seller',
      imageUrl: null,
      department: 'Women',
    ),
    Product(
      id: 2,
      title: 'Leather bag',
      description: '',
      price: 300000,
      condition: 'excellent',
      categoryName: 'Bags',
      sellerName: 'seller',
      imageUrl: null,
      department: 'Men',
    ),
  ];
}

void main() {
  testWidgets('home search stays on home until search is submitted', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: Scaffold(
          body: ProductHomePage(
            api: _SearchApi(),
            onWishlist: () {},
            onBag: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search).first);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: 'silk'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ProductSearchPage), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byType(ProductSearchPage), findsOneWidget);
    expect(find.text('Silk shirt'), findsWidgets);
    expect(find.text('Search Results for “silk”'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    final search = tester.widget<TextField>(find.byType(TextField).first);
    expect(search.controller!.text, isEmpty);
  });
  Widget page() => MaterialApp(
    theme: ThemeData(splashFactory: NoSplash.splashFactory),
    home: ProductSearchPage(api: _SearchApi(), onWishlist: () {}, onBag: () {}),
  );

  testWidgets('search displays matching products and empty state', (
    tester,
  ) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'silk');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Silk shirt'), findsOneWidget);
    expect(find.text('Leather bag'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'nonexistent');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.textContaining('No result yet for'), findsOneWidget);
  });

  testWidgets('filter expands and category can be applied and cleared', (
    tester,
  ) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Price Range'), findsOneWidget);
    await tester.ensureVisible(find.text('Bags'));
    await tester.tap(find.text('Bags'));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Price Range'), findsNothing);
    expect(find.text('Leather bag'), findsOneWidget);
    expect(find.text('Silk shirt'), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('Showing results for 2 products.'), findsOneWidget);
  });

  testWidgets('price input formats thousands and filters by numeric value', (
    tester,
  ) async {
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'From'),
      '100000',
    );
    expect(find.text('100.000'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'To'), '200000');
    expect(find.text('200.000'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Silk shirt'), findsOneWidget);
    expect(find.text('Leather bag'), findsNothing);
  });
}
