import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/core/design_system/gaia_format.dart';
import 'package:gaia_mobile/features/product/data/product_api.dart';
import 'package:gaia_mobile/features/product/domain/entities/product.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_page.dart';

const _jacket = Product(
  id: 1,
  title: 'Vintage jacket',
  description: 'A lovely second-hand jacket.',
  price: 150000,
  condition: 'good',
  categoryName: 'Outerwear',
  sellerName: 'gaia-seller',
  imageUrl: null,
);

class _FakeProductApi extends ProductApi {
  // Newest-first requests are served from the same fixed list in tests.
  @override
  Future<List<Product>> fetchNewest({int limit = 4}) => fetchProducts();

  @override
  Future<List<Product>> fetchProducts() async => const [_jacket];

  @override
  Future<Product> fetchProduct(int id) async => _jacket;
}

void main() {
  testWidgets('product detail shows price, condition and seller', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: ProductDetailPage(product: _jacket, api: _FakeProductApi()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Vintage jacket'), findsOneWidget);
    expect(find.text('Rp150.000'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.text('@gaia-seller'), findsOneWidget);
  });

  test('price helpers use the Indonesian thousands separator', () {
    expect(formatThousands(1250000), '1.250.000');
    expect(formatRupiah(150000), 'Rp150.000');
    expect(formatRupiah(0, space: true), 'Rp 0');
    final typed = ThousandsFormatter().formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '1250000',
        selection: TextSelection.collapsed(offset: 7),
      ),
    );
    expect(typed.text, '1.250.000');
    expect(typed.selection.baseOffset, 9);
  });
}
