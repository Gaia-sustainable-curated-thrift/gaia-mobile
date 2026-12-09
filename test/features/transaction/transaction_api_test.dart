import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/features/transaction/data/transaction_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'checkout sends the exact quote and exposes a stale quote for refresh',
    () async {
      final api = TransactionApi(
        client: MockClient((request) async {
          expect(request.url.path, '/api/transactions/checkout/');
          expect(request.headers['Authorization'], 'Token buyer');
          expect(jsonDecode(request.body), {
            'payment_method': 'bank_transfer',
            'product_ids': [12],
            'expected_prices': {'12': 90000},
          });
          return http.Response('{"error":"Harga keranjang berubah."}', 409);
        }),
      );
      addTearDown(api.close);

      await expectLater(
        api.checkout('buyer', {'payment_method': 'bank_transfer'}, {12: 90000}),
        throwsA(
          isA<TransactionApiException>().having(
            (error) => error.refreshBag,
            'refreshBag',
            isTrue,
          ),
        ),
      );
    },
  );

  test(
    'order detail reads the server pricing and action eligibility',
    () async {
      final api = TransactionApi(
        client: MockClient((request) async {
          expect(request.url.path, '/api/transactions/42/');
          return http.Response('''
        {"id":42,"number":"G-42","product_id":12,"subtotal":90000,
         "shipping":0,"total":90000,"can_chat_seller":true,"can_review":true}
      ''', 200);
        }),
      );
      addTearDown(api.close);

      final order = await api.fetchTransaction('buyer', 42);
      expect(order.total, 90000);
      expect(order.productId, 12);
      expect(order.canChatSeller, isTrue);
      expect(order.canReview, isTrue);
    },
  );
}
