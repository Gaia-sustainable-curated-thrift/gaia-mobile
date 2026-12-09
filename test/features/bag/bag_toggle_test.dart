import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/features/bag/presentation/state/bag_service.dart';
import 'package:gaia_mobile/features/bag/presentation/pages/shopping_bag_page.dart';
import 'package:gaia_mobile/features/bag/presentation/widgets/bag_actions.dart';
import 'package:gaia_mobile/features/product/data/product_api.dart';
import 'package:gaia_mobile/features/product/domain/entities/product.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_page.dart';
import 'package:gaia_mobile/features/user/data/user_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/routed_app.dart';

class _Products extends ProductApi {
  @override
  Future<List<Product>> fetchProducts() async => const [
    Product(
      id: 7,
      title: 'Coat',
      description: '',
      price: 100,
      condition: 'good',
      categoryName: 'Tops',
      sellerName: 'seller',
      imageUrl: null,
    ),
  ];
}

void main() {
  testWidgets('tapping a bag item opens its product detail', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final session = UserSession();
    final products = _Products();
    final bag = BagService(session, products: products);
    final product = (await products.fetchProducts()).single;
    await bag.add(product);
    await tester.pumpWidget(
      UserScope(
        session: session,
        child: BagScope(
          bag: bag,
          child: routedApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => openShoppingBag(context),
                  child: const Text('Open bag'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open bag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(product.title));
    await tester.pumpAndSettle();
    expect(find.byType(ShoppingBagPage), findsNothing);
    expect(
      tester.widget<ProductDetailPage>(find.byType(ProductDetailPage)).product,
      product,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    bag.dispose();
    session.dispose();
  });

  testWidgets('bag control toggles the current sheet', (tester) async {
    late BuildContext pageContext;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              pageContext = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    openShoppingBag(pageContext);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ShoppingBagPage), findsOneWidget);

    openShoppingBag(pageContext);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ShoppingBagPage), findsNothing);
  });

  testWidgets('removing an item shows confirmation in the sheet', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final session = UserSession();
    final bag = BagService(session, products: _Products());
    await bag.add((await _Products().fetchProducts()).single);
    late BuildContext pageContext;
    await tester.pumpWidget(
      BagScope(
        bag: bag,
        child: MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                pageContext = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    openShoppingBag(pageContext);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.text('Removed “Coat” from bag'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    bag.dispose();
    session.dispose();
  });

  testWidgets('server error is shown without a success toast', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final session = UserSession();
    session.api.token = 'test';
    final bag = BagService(
      session,
      products: _Products(),
      client: MockClient(
        (_) async =>
            http.Response('{"detail":"You cannot buy your own listing."}', 400),
      ),
    );
    final product = (await _Products().fetchProducts()).single;
    await tester.pumpWidget(
      BagScope(
        bag: bag,
        child: MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => addProductToBag(context, product),
                child: const Text('Add'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.text('You cannot buy your own listing.'), findsOneWidget);
    expect(find.textContaining('Added “Coat”'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    bag.dispose();
    session.dispose();
  });

  testWidgets('adding as guest shows confirmation above the page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final session = UserSession();
    final bag = BagService(session, products: _Products());
    final product = (await _Products().fetchProducts()).single;
    await tester.pumpWidget(
      BagScope(
        bag: bag,
        child: MaterialApp(
          theme: ThemeData(splashFactory: NoSplash.splashFactory),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => addProductToBag(context, product),
                child: const Text('Add'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.text('Added “Coat” to bag'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Added “Coat” to bag')).dy,
      greaterThanOrEqualTo(72),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    bag.dispose();
    session.dispose();
  });
}
