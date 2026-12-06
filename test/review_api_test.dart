import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gaia_mobile/services/review_api.dart';

http.Response response(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> page(List<Object> rows, {Object? next}) => {
  'count': rows.length,
  'next': next,
  'previous': null,
  'results': rows,
};

void main() {
  test(
    'seller search encodes text, parses Unicode and never follows next URL',
    () async {
      var calls = 0;
      final api = ReviewApi(
        baseUrl: 'https://gaia.test/api/reviews/',
        client: MockClient((request) async {
          calls++;
          expect(request.url.path, '/api/reviews/sellers/');
          expect(request.url.queryParameters, {
            'page': '2',
            'search': 'Toko & Cantik',
          });
          expect(request.headers.containsKey('Authorization'), isFalse);
          return response(
            page([
              {
                'id': 2,
                'username': 'cantik',
                'display_name': 'Toko Cantik ✨',
                'total_reviews': 2,
                'average_rating': 4.5,
              },
            ], next: 'https://other.test/not-followed'),
          );
        }),
      );
      addTearDown(api.close);
      final result = await api.sellers(page: 2, search: 'Toko & Cantik');
      expect(result.items.single.displayName, 'Toko Cantik ✨');
      expect(result.items.single.averageRating, 4.5);
      expect(result.hasNext, isTrue);
      expect(calls, 1);
    },
  );

  test(
    'own reviews use shared login token with filter, sort and pagination',
    () async {
      final api = ReviewApi(
        baseUrl: 'https://gaia.test/api/reviews/',
        client: MockClient((request) async {
          expect(request.url.path, '/api/reviews/mine/');
          expect(request.url.queryParameters, {
            'page': '2',
            'sort': 'helpful',
            'rating': '4',
          });
          expect(request.headers['Authorization'], 'Token shared-login-token');
          return response(
            page([
              {
                'id': 1,
                'seller': 2,
                'rating': 4,
                'reviewer_name': 'Anonymous',
                'title': 'Nyaman',
                'comment': 'Pelayanan ramah.',
                'is_anonymous': true,
                'is_owner': true,
                'is_verified_purchase': true,
                'helpful_count': 3,
              },
            ]),
          );
        }),
      );
      addTearDown(api.close);
      final result = await api.reviews(
        mine: true,
        page: 2,
        rating: 4,
        sort: 'helpful',
        token: 'shared-login-token',
      );
      expect(result.items.single.isOwner, isTrue);
      expect(result.items.single.isAnonymous, isTrue);
      expect(result.items.single.reviewerName, 'Anonymous');
      expect(result.items.single.isVerified, isTrue);
      expect(result.items.single.helpfulCount, 3);
    },
  );

  test(
    'eligible orders provide server-owned seller and order identities',
    () async {
      final api = ReviewApi(
        baseUrl: 'https://gaia.test/api/reviews/',
        client: MockClient((request) async {
          expect(request.url.path, '/api/reviews/eligible-orders/');
          expect(request.headers['Authorization'], 'Token buyer');
          return response(
            page([
              {
                'id': 8,
                'seller': 2,
                'number': 'GAIA-8',
                'title': 'Kemeja',
                'seller_name': 'toko',
              },
            ]),
          );
        }),
      );
      addTearDown(api.close);
      final result = await api.eligibleOrders(token: 'buyer');
      expect(result.items.single.id, 8);
      expect(result.items.single.sellerName, 'toko');
    },
  );

  test(
    'create edit and delete use JSON, token, trailing slashes and empty 204',
    () async {
      final requests = <http.Request>[];
      final api = ReviewApi(
        baseUrl: 'https://gaia.test/api/reviews/',
        client: MockClient((request) async {
          requests.add(request);
          expect(request.headers['Authorization'], 'Token buyer');
          if (request.method == 'DELETE') return http.Response('', 204);
          expect(request.headers['Content-Type'], contains('application/json'));
          return response({'id': 7}, request.method == 'POST' ? 201 : 200);
        }),
      );
      addTearDown(api.close);
      await api.save(
        token: 'buyer',
        data: {
          'order': 8,
          'rating': 5,
          'title': 'Bagus ✨',
          'comment': 'Terima kasih',
        },
      );
      await api.save(token: 'buyer', id: 7, data: {'rating': 4});
      await api.delete(7, token: 'buyer');
      expect(requests.map((request) => request.method), [
        'POST',
        'PATCH',
        'DELETE',
      ]);
      expect(requests.map((request) => request.url.path), [
        '/api/reviews/',
        '/api/reviews/7/',
        '/api/reviews/7/',
      ]);
      expect(jsonDecode(requests.first.body)['title'], 'Bagus ✨');
      expect(jsonDecode(requests[1].body).containsKey('order'), isFalse);
    },
  );

  test(
    'invalid token expires the session but ownership denial does not',
    () async {
      for (final detail in [
        'Invalid token.',
        'Only the author can edit or delete this review.',
      ]) {
        final api = ReviewApi(
          client: MockClient((_) async => response({'detail': detail}, 403)),
        );
        addTearDown(api.close);
        await expectLater(
          api.delete(1, token: 'buyer'),
          throwsA(
            isA<ReviewApiException>().having(
              (error) => error.sessionExpired,
              'sessionExpired',
              detail == 'Invalid token.',
            ),
          ),
        );
      }
    },
  );

  test('non JSON and network failures become useful errors', () async {
    final html = ReviewApi(
      client: MockClient(
        (_) async => http.Response('<html>Unavailable</html>', 502),
      ),
    );
    final offline = ReviewApi(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    addTearDown(html.close);
    addTearDown(offline.close);
    await expectLater(
      html.sellers(),
      throwsA(
        isA<ReviewApiException>().having(
          (error) => error.message,
          'message',
          contains('Respons server'),
        ),
      ),
    );
    await expectLater(
      offline.sellers(),
      throwsA(
        isA<ReviewApiException>().having(
          (error) => error.message,
          'message',
          contains('koneksi internet'),
        ),
      ),
    );
  });

  test(
    'empty seller summary supports null average and zero distributions',
    () async {
      final api = ReviewApi(
        client: MockClient(
          (_) async => response({
            'seller': 2,
            'total_reviews': 0,
            'average_rating': null,
            'rating_breakdown': [
              for (var i = 5; i >= 1; i--)
                {'rating': i, 'count': 0, 'percent': 0},
            ],
          }),
        ),
      );
      addTearDown(api.close);
      final summary = await api.summary(2);
      expect(summary.average, isNull);
      expect(summary.total, 0);
      expect(summary.breakdown, {5: 0, 4: 0, 3: 0, 2: 0, 1: 0});
    },
  );
}
