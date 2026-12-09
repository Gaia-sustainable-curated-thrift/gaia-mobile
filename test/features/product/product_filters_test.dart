import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/features/product/presentation/pages/product_collection_page.dart';
import 'package:gaia_mobile/features/product/presentation/widgets/price_range_fields.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_product_repository.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('kolom harga tetap sejajar saat salah satunya error', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final formKey = GlobalKey<FormState>();
    final minimum = TextEditingController(text: '11');
    final maximum = TextEditingController(text: '1');
    addTearDown(minimum.dispose);
    addTearDown(maximum.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: PriceRangeFields(minimum: minimum, maximum: maximum),
          ),
        ),
      ),
    );
    // Label tetap tampil walaupun kolom sudah terisi.
    expect(find.text('From'), findsOneWidget);
    expect(find.text('To'), findsOneWidget);

    formKey.currentState!.validate();
    await tester.pump();
    expect(find.text('Must be at least the From price'), findsOneWidget);
    // Kotak kiri dan kanan rata atas, tidak bergeser karena pesan error.
    final fields = find.byType(TextFormField);
    expect(
      tester.getTopLeft(fields.first).dy,
      tester.getTopLeft(fields.last).dy,
    );
  });

  testWidgets('koleksi tanpa hasil memakai tampilan "No results found"', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProductCollectionPage(
          title: 'Picked For You',
          api: InMemoryProductRepository(const []),
          onBag: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No results found'), findsOneWidget);
  });
}
