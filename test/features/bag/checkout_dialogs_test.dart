import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/features/bag/presentation/pages/checkout_dialogs.dart';

void main() {
  testWidgets('checkout keeps a draft and puts the API error under its field', (
    tester,
  ) async {
    Map<String, String>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showCheckoutAddress(
                  context,
                  {
                    'recipient': 'Pembeli',
                    'phone': '123',
                    'address': 'Jalan Contoh',
                    'city': 'Depok',
                    'postal_code': '16424',
                    'country': 'Indonesia',
                    'payment_method': 'cod',
                  },
                  {'phone': 'Nomor tidak valid.'},
                );
              },
              child: const Text('Buka checkout'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka checkout'));
    await tester.pumpAndSettle();
    expect(find.text('Nomor tidak valid.'), findsOneWidget);
    expect(find.text('Jalan Contoh'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('phone')), '081234567890');
    await tester.pumpAndSettle();
    expect(find.text('Nomor tidak valid.'), findsNothing);
    await tester.tap(find.text('Lanjutkan Checkout'));
    await tester.pumpAndSettle();
    expect(result?['phone'], '081234567890');
    expect(result?['address'], 'Jalan Contoh');
    expect(result?['payment_method'], 'cod');
  });
}
