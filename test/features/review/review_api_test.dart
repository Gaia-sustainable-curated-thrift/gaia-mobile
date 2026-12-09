import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gaia_mobile/features/review/data/review_api.dart';
import 'package:gaia_mobile/features/review/domain/entities/review.dart';

http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test(
    'seller reviews query only the selected seller and keep pagination',
    () async {
      final api = ReviewApi(
        client: MockClient((request) async {
          expect(request.url.path, '/api/reviews/seller/42/');
          expect(request.url.queryParameters['page'], '2');
          return json({'results': [], 'next': null});
        }),
      );
      addTearDown(api.close);
      final result = await api.fetchReviews(sellerId: 42, page: 2);
      expect(result.items, isEmpty);
      expect(result.hasNext, isFalse);
    },
  );

  test(
    'helpful, seller reply and report use authenticated review actions',
    () async {
      final requests = <http.Request>[];
      final api = ReviewApi(
        client: MockClient((request) async {
          requests.add(request);
          expect(request.headers['Authorization'], 'Token account');
          return json({});
        }),
      );
      addTearDown(api.close);

      await api.toggleHelpful(7, token: 'account');
      await api.reply(7, token: 'account', text: ' Terima kasih ');
      await api.reply(7, token: 'account', text: null);
      await api.report(
        7,
        token: 'account',
        reason: ReviewReportReason.privacy,
        details: ' Data pribadi ',
      );

      expect(requests.map((r) => '${r.method} ${r.url.path}'), [
        'POST /api/reviews/7/helpful/',
        'POST /api/reviews/7/reply/',
        'DELETE /api/reviews/7/reply/',
        'POST /api/reviews/7/report/',
      ]);
      expect(jsonDecode(requests[1].body), {'reply': 'Terima kasih'});
      expect(jsonDecode(requests.last.body), {
        'reason': 'privacy',
        'details': 'Data pribadi',
      });
    },
  );

  test('public review JSON is parsed without a token', () async {
    final api = ReviewApi(
      client: MockClient((request) async {
        expect(request.headers.containsKey('Authorization'), isFalse);
        expect(request.url.queryParameters['page'], '2');
        return json({
          'next': 'https://unused.test',
          'results': [
            {
              'id': 7,
              'seller_name': 'Toko ✨',
              'reviewer_name': 'Anonymous',
              'rating': 4,
              'title': 'Bagus',
              'comment': 'Rapi',
              'is_owner': false,
            },
          ],
        });
      }),
    );
    addTearDown(api.close);
    final result = await api.fetchReviews(page: 2);
    expect(result.items.single.sellerName, 'Toko ✨');
    expect(result.items.single.reviewerName, 'Anonymous');
    expect(result.hasNext, isTrue);
  });

  test(
    'own reviews and eligible orders use the shared account token',
    () async {
      final paths = <String>[];
      final api = ReviewApi(
        client: MockClient((request) async {
          paths.add(request.url.path);
          expect(request.headers['Authorization'], 'Token buyer');
          return json({
            'next': null,
            'results': request.url.path.endsWith('/mine/')
                ? []
                : [
                    {
                      'id': 8,
                      'number': 'GAIA-8',
                      'title': 'Kemeja',
                      'seller_name': 'toko',
                    },
                  ],
          });
        }),
      );
      addTearDown(api.close);
      await api.fetchReviews(mine: true, token: 'buyer');
      final orders = await api.fetchOrders(token: 'buyer');
      expect(paths, ['/api/reviews/mine/', '/api/reviews/eligible-orders/']);
      expect(orders.items.single.id, 8);
      expect(orders.items.single.label, 'GAIA-8 · Kemeja · @toko');
    },
  );

  test(
    'create edit delete use JSON and preserve server-owned identities',
    () async {
      final requests = <http.Request>[];
      final api = ReviewApi(
        client: MockClient((request) async {
          requests.add(request);
          expect(request.headers['Authorization'], 'Token buyer');
          return request.method == 'DELETE'
              ? http.Response('', 204)
              : json({'id': 7});
        }),
      );
      addTearDown(api.close);
      await api.save(
        token: 'buyer',
        order: 8,
        rating: 5,
        title: ' Bagus ✨ ',
        comment: ' Rapi ',
      );
      await api.save(
        token: 'buyer',
        id: 7,
        rating: 4,
        title: 'Edit',
        comment: 'Updated',
      );
      await api.delete(7, token: 'buyer');
      expect(requests.map((request) => request.method), [
        'POST',
        'PATCH',
        'DELETE',
      ]);
      final create = jsonDecode(requests[0].body) as Map;
      final edit = jsonDecode(requests[1].body) as Map;
      expect(create, {
        'order': 8,
        'rating': 5,
        'title': 'Bagus ✨',
        'comment': 'Rapi',
      });
      expect(edit.containsKey('order'), isFalse);
      expect(edit.containsKey('seller'), isFalse);
      expect(edit.containsKey('reviewer'), isFalse);
    },
  );

  test('invalid token expires session but ownership denial does not', () async {
    for (final entry in {
      'Invalid token.': true,
      'Sesi berakhir. Silakan masuk lagi.': true,
      'Only the author can edit this review.': false,
      'Anda tidak memiliki izin untuk mengubah review ini.': false,
    }.entries) {
      final api = ReviewApi(
        client: MockClient((_) async => json({'detail': entry.key}, 403)),
      );
      addTearDown(api.close);
      await expectLater(
        api.delete(7, token: 'buyer'),
        throwsA(
          isA<ReviewApiException>().having(
            (error) => error.sessionExpired,
            'sessionExpired',
            entry.value,
          ),
        ),
      );
    }
  });

  test('server validation errors remain readable', () async {
    final api = ReviewApi(
      client: MockClient(
        (_) async => json({
          'order': ['This order is not eligible.'],
        }, 400),
      ),
    );
    addTearDown(api.close);
    await expectLater(
      api.save(
        token: 'buyer',
        order: 8,
        rating: 5,
        title: 'Title',
        comment: 'Comment',
      ),
      throwsA(
        isA<ReviewApiException>().having(
          (error) => error.message,
          'message',
          contains('not eligible'),
        ),
      ),
    );
  });

  test('network and non JSON responses become useful errors', () async {
    final html = ReviewApi(
      client: MockClient((_) async => http.Response('<html>Error</html>', 502)),
    );
    final offline = ReviewApi(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    addTearDown(html.close);
    addTearDown(offline.close);
    await expectLater(
      html.fetchReviews(),
      throwsA(
        isA<ReviewApiException>().having(
          (error) => error.message,
          'message',
          contains('Respons server'),
        ),
      ),
    );
    await expectLater(
      offline.fetchReviews(),
      throwsA(
        isA<ReviewApiException>().having(
          (error) => error.message,
          'message',
          contains('koneksi internet'),
        ),
      ),
    );
  });
}
