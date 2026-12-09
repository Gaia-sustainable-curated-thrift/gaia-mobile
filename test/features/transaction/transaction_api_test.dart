import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gaia_mobile/features/transaction/data/transaction_api.dart';
import 'package:gaia_mobile/features/transaction/domain/entities/transaction.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('checkout exposes address and payment errors by input name', () async {
    final api = TransactionApi(
      client: MockClient(
        (_) async => http.Response(
          '{"address_errors":{"phone":["Invalid number."]},"payment_errors":{"payment_method":["Invalid method."]}}',
          400,
        ),
      ),
    );
    addTearDown(api.close);

    await expectLater(
      api.checkout('buyer', {}, {12: 90000}),
      throwsA(
        isA<TransactionApiException>().having(
          (error) => error.fieldErrors,
          'fieldErrors',
          {'phone': 'Invalid number.', 'payment_method': 'Invalid method.'},
        ),
      ),
    );
  });

  test(
    'buyer order actions use authenticated POST and read new eligibility',
    () async {
      final api = TransactionApi(
        client: MockClient((request) async {
          expect(request.url.path, '/api/transactions/42/complete/');
          expect(request.method, 'POST');
          expect(request.headers['Authorization'], 'Token buyer');
          return http.Response(
            '{"id":42,"status":"completed","can_review":true}',
            200,
          );
        }),
      );
      addTearDown(api.close);

      final order = await api.actOnOrder(
        'buyer',
        42,
        BuyerOrderAction.complete,
      );
      expect(order.status, 'completed');
      expect(order.canComplete, isFalse);
      expect(order.canReview, isTrue);
    },
  );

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
