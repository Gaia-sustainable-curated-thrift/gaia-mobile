import 'dart:convert';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gaia_mobile/features/user/domain/entities/user_profile.dart';
import 'package:gaia_mobile/features/user/data/user_api.dart';
import 'package:gaia_mobile/features/user/data/user_session.dart';

void main() {
  test(
    'favorite lookup follows pages and returns the wishlist item id',
    () async {
      final pages = <String?>[];
      final api = UserApi(
        client: MockClient((request) async {
          final page = request.url.queryParameters['page'];
          expect(request.headers['Authorization'], 'Token test-token');
          if (request.method == 'DELETE') {
            expect(request.url.path, '/api/accounts/wishlist/19/');
            return http.Response('', 204);
          }
          if (request.url.path.endsWith('/wishlist/products/2/')) {
            return http.Response('', 405);
          }
          pages.add(page);
          return http.Response(
            jsonEncode({
              'count': 2,
              'next': page == '1' ? 'https://gaia.test/?page=2' : null,
              'results': [
                {
                  'id': page == '1' ? 18 : 19,
                  'product_key': page == '1' ? 'wool-coat' : 'vintage-jacket',
                  'title': 'Preloved',
                  'condition': 'Good',
                  'price': 1000,
                },
              ],
            }),
            200,
          );
        }),
      )..token = 'test-token';
      addTearDown(api.close);
      final favorite = await api.findFavorite(2, 'vintage-jacket');
      expect(favorite?.id, 19);
      expect(pages, ['1', '2']);
      await api.removeFavorite(favorite!.id);
    },
  );

  test(
    'favorite lookup uses one request when the product endpoint exists',
    () async {
      var requests = 0;
      final api = UserApi(
        client: MockClient((request) async {
          expect(request.url.path, '/api/accounts/wishlist/products/15/');
          requests++;
          return http.Response('{"item":null}', 200);
        }),
      )..token = 'token';
      addTearDown(api.close);
      expect(await api.findFavorite(15, 'unused'), isNull);
      expect(requests, 1);
    },
  );

  test(
    'stored session restores across launches and logout clears it',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = FlutterSecureStorage();
      final session = UserSession(
        storage: storage,
        api: UserApi(
          client: MockClient((request) async {
            expect(request.url.path, '/api/accounts/login/');
            return http.Response(
              '{"token":"persisted","user":{"username":"buyer"}}',
              200,
            );
          }),
        ),
      );
      addTearDown(session.dispose);
      await session.authenticate('login', {});
      final reopened = UserSession(
        storage: storage,
        api: UserApi(
          client: MockClient((request) async {
            expect(request.headers['Authorization'], 'Token persisted');
            if (request.url.path.endsWith('/logout/')) {
              return http.Response('', 204);
            }
            expect(request.url.path, '/api/accounts/me/');
            return http.Response('{"username":"buyer"}', 200);
          }),
        ),
      );
      addTearDown(reopened.dispose);
      await reopened.restore();
      expect(reopened.user?.text('username'), 'buyer');
      await reopened.logout();
      expect(await storage.read(key: reopened.api.sessionStorageKey), isNull);
    },
  );

  test('malformed login response leaves both token and user empty', () async {
    final session = UserSession(
      api: UserApi(
        client: MockClient(
          (_) async => http.Response('{"token":"test-token","user":null}', 200),
        ),
      ),
    );
    addTearDown(session.dispose);
    await expectLater(
      session.authenticate('login', {}),
      throwsA(isA<UserApiException>()),
    );
    expect(session.api.token, isNull);
    expect(session.user, isNull);
  });

  test('late profile response cannot restore a logged-out session', () async {
    final response = Completer<http.Response>();
    final session = UserSession(
      api: UserApi(client: MockClient((_) => response.future)),
    );
    addTearDown(session.dispose);
    session.api.token = 'old-token';
    session.user = const UserProfile({'username': 'buyer'});
    final pending = session.refreshProfile();
    session.clear();
    response.complete(http.Response('{"username":"buyer"}', 200));
    await pending;
    expect(session.user, isNull);
    expect(session.api.token, isNull);
  });
  test('API uses JSON, token, HTTP method and configured backend', () async {
    final api = UserApi(
      baseUrl: 'https://gaia.test/api/accounts/',
      client: MockClient((request) async {
        expect(request.url.toString(), 'https://gaia.test/api/accounts/me/');
        expect(request.method, 'PATCH');
        expect(request.headers['Authorization'], 'Token private-token');
        expect(request.headers['Content-Type'], 'application/json');
        expect(jsonDecode(request.body), {'city': 'Depok'});
        return http.Response.bytes(
          utf8.encode(jsonEncode({'full_name': 'Pembeli Gaia'})),
          200,
        );
      }),
    );
    addTearDown(api.close);
    api.token = 'private-token';
    expect(
      (await api.request('PATCH', 'me/', {'city': 'Depok'}))['full_name'],
      'Pembeli Gaia',
    );
  });

  test('401 clears revoked session and reports server error', () async {
    final api = UserApi(
      client: MockClient(
        (_) async => http.Response('{"detail":"Invalid token."}', 401),
      ),
    );
    final session = UserSession(api: api);
    addTearDown(session.dispose);
    session.user = const UserProfile({'username': 'buyer'});
    api.token = 'revoked';
    await expectLater(
      session.refreshProfile(),
      throwsA(isA<UserApiException>()),
    );
    expect(session.user, isNull);
    expect(api.token, isNull);
  });

  test(
    'HTML from an undeployed endpoint becomes a useful connection error',
    () async {
      final api = UserApi(
        client: MockClient(
          (_) async => http.Response('<html>Not found</html>', 404),
        ),
      );
      addTearDown(api.close);
      await expectLater(
        api.request('POST', 'login/', {}),
        throwsA(
          isA<UserApiException>().having(
            (e) => e.message,
            'message',
            contains('API User belum tersedia'),
          ),
        ),
      );
    },
  );

  test('network errors do not expose a fake logged-in account', () async {
    final session = UserSession(
      api: UserApi(
        client: MockClient((_) async => throw http.ClientException('offline')),
      ),
    );
    addTearDown(session.dispose);
    await expectLater(
      session.authenticate('login', {
        'username': 'buyer',
        'password': 'invalid',
      }),
      throwsA(isA<UserApiException>()),
    );
    expect(session.user, isNull);
    expect(session.api.token, isNull);
  });
}
