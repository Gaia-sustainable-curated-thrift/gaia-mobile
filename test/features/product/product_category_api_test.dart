import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/features/product/data/product_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final blockedByCors in [false, true]) {
    test(
      'categories use real catalog data when endpoint is missing (CORS: $blockedByCors)',
      () async {
        final api = ProductApi(
          client: MockClient((request) async {
            if (request.url.path.endsWith('/product-categories/')) {
              if (blockedByCors) throw http.ClientException('CORS blocked');
              return http.Response('', 404);
            }
            return http.Response(
              '[{"id":1,"category":2,"category_name":"Tops","department":"Women"},'
              '{"id":2,"category":2,"category_name":"Tops","department":"Women"}]',
              200,
            );
          }),
        );
        final categories = await api.fetchCategories();
        expect(categories.length, 1);
        expect(categories.single.id, 2);
        expect(categories.single.department, 'Women');
        expect(categories.single.fromCatalog, isTrue);
      },
    );
  }
}
