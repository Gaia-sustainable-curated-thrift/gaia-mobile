import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/design_system/gaia_design.dart';
import 'package:gaia_mobile/models/product.dart';
import 'package:gaia_mobile/pages/bag_actions.dart';
import 'package:gaia_mobile/pages/product_listing_page.dart';
import 'package:gaia_mobile/pages/product_page.dart';
import 'package:gaia_mobile/pages/shopping_bag_page.dart';
import 'package:gaia_mobile/services/bag_service.dart';
import 'package:gaia_mobile/services/product_api.dart';
import 'package:gaia_mobile/services/user_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _coat = Product(
  id: 7,
  title: 'Coat',
  description: 'Warm coat',
  price: 100000,
  condition: 'good',
  categoryName: 'Tops',
  sellerName: 'seller',
  imageUrl: null,
);

const _tote = Product(
  id: 8,
  title: 'Tote',
  description: '',
  price: 90000,
  condition: 'good',
  categoryName: 'Bags',
  sellerName: 'seller',
  imageUrl: null,
);

class _Api extends ProductApi {
  // Newest-first requests are served from the same fixed list in tests.
  @override
  Future<List<Product>> fetchNewest({int limit = 4}) => fetchProducts();

  @override
  Future<List<Product>> fetchProducts() async => [_coat];

  @override
  Future<Product> fetchProduct(int id) async => _coat;

  @override
  Future<List<ProductCategory>> fetchCategories() async => const [
    ProductCategory(id: 1, name: 'tops', department: 'Women'),
  ];
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('detail page uses two columns on a tablet', (tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ProductDetailPage(product: _coat, api: _Api()),
      ),
    );
    await tester.pumpAndSettle();
    final image = tester.getTopLeft(find.byType(AspectRatio).first);
    final title = tester.getTopLeft(find.text('Coat').first);
    expect(title.dx, greaterThan(image.dx + 300));
  });

  testWidgets('listing form validates each step before continuing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProductListingPage(api: _Api())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1. Photos'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    // Details step: empty title blocks the next step.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a listing title.'), findsOneWidget);
    expect(find.text('Review your listing'), findsNothing);

    await tester.enterText(find.byType(TextFormField).first, 'Wool coat');
    await tester.enterText(find.byType(TextFormField).last, '125000');
    await tester.tap(find.text('Select category').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Review your listing'), findsOneWidget);
    expect(find.text('Wool coat'), findsOneWidget);
    expect(find.text('Rp125.000'), findsOneWidget);
    expect(find.text('List item'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Review your listing'), findsNothing);
  });

  testWidgets('listing form stays usable when the keyboard is open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProductListingPage(api: _Api())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    final price = find.byType(TextFormField).last;
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(price);
    await tester.pumpAndSettle();
    // No overflow error, and the focused field sits above the keyboard.
    expect(tester.takeException(), isNull);
    expect(tester.getRect(price).bottom, lessThanOrEqualTo(800 - 300));
  });

  testWidgets('swiping a bag item removes it at once and Undo restores it', (
    tester,
  ) async {
    final session = UserSession();
    session.api.token = 'test';
    var deleted = 0;
    var posted = 0;
    final bag = BagService(
      session,
      products: _Api(),
      client: MockClient((request) async {
        if (request.method == 'DELETE') deleted++;
        if (request.method == 'POST') posted++;
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 7,
                'title': 'Coat',
                'price': 100000,
                'condition': 'good',
                'category_name': 'Tops',
                'seller_name': 'seller',
              },
            ],
          }),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      BagScope(
        bag: bag,
        child: const MaterialApp(home: Scaffold(body: ShoppingBagPage())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Coat'), findsOneWidget);

    await tester.drag(find.text('Coat'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Coat'), findsNothing);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Coat'), findsOneWidget);
    expect(deleted, 1);
    expect(posted, greaterThanOrEqualTo(1));
    await tester.pumpWidget(const SizedBox.shrink());
    bag.dispose();
    session.dispose();
  });

  testWidgets(
    'add to bag confirms before the server answers and reverts on error',
    (tester) async {
      final session = UserSession();
      session.api.token = 'test';
      final reply = Completer<http.Response>();
      var fail = false;
      var current = _coat;
      final bag = BagService(
        session,
        products: _Api(),
        client: MockClient((request) async {
          if (request.method == 'POST') {
            return fail
                ? http.Response('{"detail":"Sudah ada di bag."}', 400)
                : reply.future;
          }
          return http.Response('{"items": []}', 200);
        }),
      );
      await tester.pumpWidget(
        BagScope(
          bag: bag,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => GaiaAddButton(
                  onAdd: () => addProductToBag(context, current),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Add to bag'));
      await tester.pump(const Duration(milliseconds: 300));
      // The server has not replied yet, but the UI already shows success.
      expect(reply.isCompleted, isFalse);
      expect(find.text('Added'), findsOneWidget);
      expect(find.text('Added “Coat” to bag'), findsOneWidget);
      reply.complete(http.Response('{}', 200));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Add to bag'), findsOneWidget);

      // Produk yang sudah ada di bag tidak ditambah lagi, jadi coba produk lain.
      current = _tote;
      fail = true;
      await tester.tap(find.text('Add to bag'));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(find.text('Add to bag'), findsOneWidget);
      expect(find.textContaining('Sudah ada di bag.'), findsOneWidget);
      expect(find.text('Added “Coat” to bag'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      bag.dispose();
      session.dispose();
    },
  );

  testWidgets('adding the same product twice only reaches the server once', (
    tester,
  ) async {
    final session = UserSession();
    session.api.token = 'test';
    var posts = 0;
    final bag = BagService(
      session,
      products: _Api(),
      client: MockClient((request) async {
        if (request.method == 'POST') posts++;
        return http.Response('{"items": []}', 200);
      }),
    );
    late BuildContext pageContext;
    await tester.pumpWidget(
      BagScope(
        bag: bag,
        child: MaterialApp(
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

    expect(await addProductToBag(pageContext, _coat), isTrue);
    expect(bag.contains(_coat.id), isTrue);
    // Tekan lagi: tidak ada permintaan baru, hanya pemberitahuan.
    expect(await addProductToBag(pageContext, _coat), isTrue);
    await tester.pump();
    expect(posts, 1);
    expect(find.textContaining('sudah ada di bag'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    bag.dispose();
    session.dispose();
  });

  testWidgets('button shows In bag and opens the bag instead of adding', (
    tester,
  ) async {
    var added = 0;
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GaiaAddButton(
            inBag: true,
            onAdd: () async {
              added++;
              return true;
            },
            onOpenBag: () => opened++,
          ),
        ),
      ),
    );
    expect(find.text('In bag'), findsOneWidget);
    await tester.tap(find.text('In bag'));
    await tester.pump();
    expect(added, 0);
    expect(opened, 1);
  });

  test(
    'product detail is served from cache when the network is down',
    () async {
      var online = true;
      final api = ProductApi(
        client: MockClient((request) async {
          if (!online) throw http.ClientException('offline');
          return http.Response(
            jsonEncode({
              'id': 7,
              'title': 'Coat',
              'price': 100000,
              'condition': 'good',
              'category_name': 'Tops',
              'seller_name': 'seller',
            }),
            200,
          );
        }),
      );
      expect((await api.fetchProduct(7)).title, 'Coat');
      online = false;
      expect((await api.fetchProduct(7)).title, 'Coat');
      await expectLater(api.fetchProduct(8), throwsException);
    },
  );

  test(
    'search and filters are sent to the server as query parameters',
    () async {
      Uri? seen;
      final api = ProductApi(
        client: MockClient((request) async {
          seen = request.url;
          return http.Response('[]', 200);
        }),
      );
      await api.searchProducts(
        query: ' silk ',
        departments: {'women'},
        conditions: {'good', 'excellent'},
        minPrice: 1000,
        maxPrice: 5000,
        ordering: '-price',
      );
      expect(seen!.queryParameters, {
        'search': 'silk',
        'department': 'women',
        'condition': 'good,excellent',
        'min_price': '1000',
        'max_price': '5000',
        'ordering': '-price',
      });
      // Both departments selected means no department filter; blank query is omitted.
      await api.searchProducts(departments: {'women', 'men'});
      expect(seen!.queryParameters, isEmpty);
    },
  );

  test('catalog follows DRF pagination', () async {
    final api = ProductApi(
      client: MockClient((request) async {
        final second = request.url.queryParameters['page'] == '2';
        return http.Response(
          jsonEncode({
            'next': second ? null : '${ProductApi.endpoint}?page=2',
            'results': [
              {'id': second ? 2 : 1, 'title': 'p', 'price': 1},
            ],
          }),
          200,
        );
      }),
    );
    expect((await api.fetchProducts()).map((p) => p.id), [1, 2]);
  });
}
