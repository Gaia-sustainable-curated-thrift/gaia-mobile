import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/models/product.dart';
import 'package:gaia_mobile/pages/product_collection_page.dart';
import 'package:gaia_mobile/services/product_api.dart';

class FakeProducts extends ProductApi {
  @override
  Future<({List<Product> products, bool offline})> fetchCatalog() async => (
    offline: false,
    products: [
      Product(
        id: 1,
        title: 'Old item',
        description: '',
        price: 100,
        condition: 'excellent',
        categoryName: 'Tops',
        sellerName: 'seller',
        imageUrl: null,
        createdAt: DateTime(2024),
      ),
      Product(
        id: 2,
        title: 'New item',
        description: '',
        price: 200,
        condition: 'good',
        categoryName: 'Tops',
        sellerName: 'seller',
        imageUrl: null,
        createdAt: DateTime(2025),
      ),
    ],
  );
}

void main() {
  testWidgets('Picked for you orders products by newest first', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProductCollectionPage(
          title: 'Picked For You',
          api: FakeProducts(),
          onBag: () {},
          onWishlist: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('New item')).dx,
      lessThan(tester.getTopLeft(find.text('Old item')).dx),
    );
  });

  testWidgets('collection filters price', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: ProductCollectionPage(
          title: 'Picked For You',
          api: FakeProducts(),
          onBag: () {},
          onWishlist: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Gender'), findsNothing);
    expect(find.text('Category'), findsNothing);
    await tester.enterText(find.widgetWithText(TextFormField, 'From'), '150');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    expect(find.text('New item'), findsOneWidget);
    expect(find.text('Old item'), findsNothing);
  });

  testWidgets('collection filters condition and resets', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: ProductCollectionPage(
          title: 'Picked For You',
          api: FakeProducts(),
          onBag: () {},
          onWishlist: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excellent').first);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Old item'), findsOneWidget);
    expect(find.text('New item'), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('Old item'), findsOneWidget);
    expect(find.text('New item'), findsOneWidget);
  });

  testWidgets(
    'missing department is shown honestly instead of misclassifying',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ProductCollectionPage(
            title: 'Shop Women’s',
            department: 'Women',
            api: FakeProducts(),
            onBag: () {},
            onWishlist: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('belum tersedia dari server'), findsOneWidget);
      expect(find.text('New item'), findsNothing);
    },
  );
}
