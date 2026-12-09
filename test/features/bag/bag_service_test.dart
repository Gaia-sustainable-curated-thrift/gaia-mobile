import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/features/bag/presentation/state/bag_service.dart';
import 'package:gaia_mobile/features/product/data/product_api.dart';
import 'package:gaia_mobile/features/product/domain/entities/product.dart';
import 'package:gaia_mobile/features/user/data/user_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const product = Product(
  id: 7,
  title: 'Coat',
  description: '',
  price: 100,
  condition: 'good',
  categoryName: 'Tops',
  sellerName: 'seller',
  imageUrl: null,
);

class FakeProducts extends ProductApi {
  @override
  Future<List<Product>> fetchProducts() async => [product];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'guest bag persists and merges with account only after server confirmation',
    () async {
      final session = UserSession();
      final requests = <String>[];
      final client = MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');
        expect(request.headers['Authorization'], 'Token secret');
        if (request.url.path.endsWith('/merge/')) {
          expect(jsonDecode(request.body)['product_ids'], [7]);
          return http.Response('{"merged_ids":[7]}', 200);
        }
        return http.Response('{"items":[]}', 200);
      });
      final bag = BagService(session, client: client, products: FakeProducts());
      await bag.add(product);
      await bag.add(product);
      expect((await bag.refresh()).map((p) => p.id), [7]);
      session.api.token = 'secret';
      await bag.refresh();
      expect(requests, ['POST /api/bag/merge/', 'GET /api/bag/']);
      expect(
        (await SharedPreferences.getInstance()).getStringList(
          'gaia_guest_bag_ids',
        ),
        isEmpty,
      );
      bag.dispose();
      session.dispose();
    },
  );

  test('failed merge retains guest items for retry', () async {
    final session = UserSession();
    final bag = BagService(
      session,
      products: FakeProducts(),
      client: MockClient(
        (_) async => http.Response('{"detail":"unavailable"}', 503),
      ),
    );
    await bag.add(product);
    session.api.token = 'secret';
    await expectLater(bag.refresh(), throwsException);
    expect(
      (await SharedPreferences.getInstance()).getStringList(
        'gaia_guest_bag_ids',
      ),
      ['7'],
    );
    bag.dispose();
    session.dispose();
  });
}
