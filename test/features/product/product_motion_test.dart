import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/core/design_system/gaia_design.dart';
import 'package:gaia_mobile/features/bag/presentation/state/bag_service.dart';
import 'package:gaia_mobile/features/bag/presentation/pages/shopping_bag_page.dart';
import 'package:gaia_mobile/features/bag/presentation/widgets/bag_actions.dart';
import 'package:gaia_mobile/features/product/data/product_api.dart';
import 'package:gaia_mobile/features/product/domain/entities/product.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_home_page.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_listing_page.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_page.dart';
import 'package:gaia_mobile/features/user/data/user_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _selectPhoto(WidgetTester tester) async {
  const channel = MethodChannel('plugins.flutter.io/image_picker');
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    channel,
    (_) async => ['assets/branding/gaia-emblem.png'],
  );
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  await tester.runAsync(() async {
    await tester.tap(find.byIcon(Icons.add));
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
  await tester.pumpAndSettle();
}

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

  testWidgets(
    'leave-listing dialog opens only once however often it is asked',
    (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProductListingPage(api: _Api())),
        ),
      );
      await tester.pumpAndSettle();

      final state = ProductListingPageState.current!;
      final first = state.confirmLeave();
      final second = state.confirmLeave();
      await tester.pumpAndSettle();
      expect(find.text('Leave listing?'), findsOneWidget);
      expect(await second, isFalse);

      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
      expect(await first, isFalse);
      expect(find.text('Leave listing?'), findsNothing);

      // After closing, the dialog can be opened again.
      final third = state.confirmLeave();
      await tester.pumpAndSettle();
      expect(find.text('Leave listing?'), findsOneWidget);
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(await third, isTrue);
    },
  );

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
    expect(
      tester
          .widget<GaiaButton>(find.widgetWithText(GaiaButton, 'Next'))
          .onPressed,
      isNull,
    );
    await _selectPhoto(tester);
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
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProductListingPage(api: _Api())),
      ),
    );
    await tester.pumpAndSettle();
    await _selectPhoto(tester);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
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
    'add to bag shows In bag at once and reverts when the server refuses',
    (tester) async {
      final session = UserSession();
      session.api.token = 'test';
      final reply = Completer<http.Response>();
      var refuse = false;
      final bag = BagService(
        session,
        products: _Api(),
        client: MockClient((request) async {
          if (request.method == 'POST') {
            return refuse
                ? http.Response('{"detail":"Tidak bisa ditambahkan."}', 400)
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
              body: Column(
                children: [
                  BagToggleButton(product: _coat),
                  BagToggleButton(product: _tote),
                ],
              ),
            ),
          ),
        ),
      );

      // Server belum menjawab, tapi tombol dan toast sudah berubah.
      await tester.tap(find.text('Add to bag').first);
      await tester.pumpAndSettle();
      expect(reply.isCompleted, isFalse);
      expect(find.text('In bag'), findsOneWidget);
      expect(find.text('Added “Coat” to bag'), findsOneWidget);
      reply.complete(http.Response('{}', 200));
      await tester.pumpAndSettle();

      // Produk kedua ditolak server: tombolnya kembali dan toast sukses ditarik.
      refuse = true;
      await tester.tap(find.text('Add to bag'));
      await tester.pumpAndSettle();
      expect(find.text('Add to bag'), findsOneWidget);
      expect(find.textContaining('Tidak bisa ditambahkan.'), findsOneWidget);
      expect(find.text('Added “Tote” to bag'), findsNothing);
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

  testWidgets('pressing the button again takes the product out of the bag', (
    tester,
  ) async {
    final session = UserSession();
    session.api.token = 'test';
    final calls = <String>[];
    final bag = BagService(
      session,
      products: _Api(),
      client: MockClient((request) async {
        calls.add(request.method);
        return http.Response(
          '{"items": []}',
          request.method == 'DELETE' ? 204 : 200,
        );
      }),
    );
    await tester.pumpWidget(
      BagScope(
        bag: bag,
        child: MaterialApp(
          home: Scaffold(body: BagToggleButton(product: _coat)),
        ),
      ),
    );

    await tester.tap(find.byType(BagToggleButton));
    await tester.pumpAndSettle();
    expect(find.text('In bag'), findsOneWidget);
    expect(bag.contains(_coat.id), isTrue);

    await tester.tap(find.byType(BagToggleButton));
    await tester.pumpAndSettle();
    expect(find.text('Add to bag'), findsOneWidget);
    expect(bag.contains(_coat.id), isFalse);
    expect(find.text('Removed “Coat” from bag'), findsOneWidget);
    expect(calls, containsAllInOrder(['POST', 'DELETE']));
    await tester.pumpWidget(const SizedBox.shrink());
    bag.dispose();
    session.dispose();
  });

  testWidgets('search bar stays on screen while the page scrolls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductDetailPage(product: _coat, api: _Api()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.byType(TextField).first);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(TextField).first), before);
  });

  testWidgets('home scrolls back to the top through its controller', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    // Lebar 800: font tes (Ahem) jauh lebih lebar dari font asli.
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProductHomePage(
            api: _Api(),
            onBag: () {},
            scrollController: controller,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(0));

    // Jangan di-await: animasinya baru jalan kalau frame dipompa di bawah.
    controller.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  testWidgets('Women/Men tabs slide the pill and report the choice', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => GaiaTabs(
              labels: const ['Women', 'Men'],
              selected: selected,
              onChanged: (value) => setState(() => selected = value),
            ),
          ),
        ),
      ),
    );
    AnimatedAlign pill() =>
        tester.widget<AnimatedAlign>(find.byType(AnimatedAlign));
    expect(pill().alignment, const Alignment(-1, 0));

    await tester.tap(find.text('Men'));
    await tester.pump(const Duration(milliseconds: 130));
    // Di tengah animasi kapsul belum sampai ujung.
    final midway = tester.getTopLeft(find.byType(FractionallySizedBox)).dx;
    await tester.pumpAndSettle();
    final end = tester.getTopLeft(find.byType(FractionallySizedBox)).dx;
    expect(pill().alignment, const Alignment(1, 0));
    expect(selected, 1);
    expect(midway, lessThan(end));
  });

  testWidgets('bag badge shows how many items are in the bag', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(children: const [GaiaBadge(count: 0), GaiaBadge(count: 3)]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    expect(find.text('0'), findsOneWidget); // ada tapi diskalakan ke 0
    final zero = tester.getSize(find.byType(GaiaBadge).first);
    expect(zero.width, greaterThan(0)); // layout tetap, hanya tidak terlihat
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
