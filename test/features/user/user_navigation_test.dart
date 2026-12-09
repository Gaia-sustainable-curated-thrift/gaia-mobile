import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gaia_mobile/features/user/domain/entities/user_profile.dart';
import 'package:gaia_mobile/features/user/presentation/pages/account_page.dart';
import 'package:gaia_mobile/features/user/presentation/pages/account_forms.dart';
import 'package:gaia_mobile/features/user/presentation/pages/account_sections.dart';
import 'package:gaia_mobile/features/user/data/user_api.dart';
import 'package:gaia_mobile/features/user/data/user_session.dart';

import '../../support/routed_app.dart';

const profile = <String, dynamic>{
  'id': 1,
  'full_name': 'Gaia Buyer',
  'username': 'buyer',
  'email': 'buyer@example.com',
  'phone': '+628123456789',
  'city': 'Depok',
  'country': 'Indonesia',
  'email_verified': false,
  'has_password': true,
  'avatar_url': null,
};

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<UserSession> openAccount(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) handler, {
  bool signedIn = false,
  Map<String, dynamic> initialProfile = profile,
}) async {
  final session = UserSession(
    api: UserApi(
      client: MockClient(handler),
      baseUrl: 'https://gaia.test/api/accounts/',
    ),
  );
  if (signedIn) {
    session.user = UserProfile(initialProfile);
    session.api.token = 'test-token';
  }
  addTearDown(session.dispose);
  await tester.pumpWidget(
    UserScope(
      session: session,
      child: routedApp(
        theme: ThemeData(splashFactory: NoSplash.splashFactory),
        home: const Scaffold(body: AccountPage()),
      ),
    ),
  );
  return session;
}

Future<void> tapText(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  final target = button.evaluate().isNotEmpty ? button : find.text(label).last;
  await tester.scrollUntilVisible(
    target,
    160,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester, String label, String value) async {
  final target = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.enterText(target, value);
}

void main() {
  testWidgets(
    'password reset finishes in Flutter after entering the email code',
    (tester) async {
      final calls = <String>[];
      await openAccount(tester, (request) async {
        final path = request.url.path;
        calls.add(path);
        final data = jsonDecode(request.body);
        expect(data['email'], 'buyer@example.com');
        if (path.endsWith('/confirm/')) {
          expect(data['code'], '000123');
          expect(data['new_password1'], 'NewPass!8462');
          expect(data['new_password2'], data['new_password1']);
        }
        return jsonResponse({'detail': 'Berhasil'});
      });
      await tapText(tester, 'Masuk');
      await tapText(tester, 'Lupa password?');
      await fill(tester, 'Email', 'buyer@example.com');
      await tapText(tester, 'Kirim kode ke email');
      await fill(tester, 'Kode email', '000123');
      await fill(tester, 'Password baru', 'NewPass!8462');
      await fill(tester, 'Konfirmasi password baru', 'NewPass!8462');
      await tapText(tester, 'Simpan password baru');
      expect(find.byType(LoginPage), findsOneWidget);
      expect(calls, [
        '/api/accounts/password/reset/code/',
        '/api/accounts/password/reset/confirm/',
      ]);
    },
  );

  testWidgets('verification updates account status inside Flutter', (
    tester,
  ) async {
    final calls = <String>[];
    final session = await openAccount(tester, (request) async {
      final path = request.url.path;
      calls.add(path);
      expect(request.headers['Authorization'], 'Token test-token');
      if (path.endsWith('/confirm/')) {
        expect(jsonDecode(request.body), {'code': '000123'});
        return jsonResponse({...profile, 'email_verified': true});
      }
      return jsonResponse({'detail': 'Kode dikirim'});
    }, signedIn: true);
    await tapText(tester, 'Verifikasi email');
    await tapText(tester, 'Kirim kode ke email');
    await fill(tester, 'Kode email', '000123');
    await tapText(tester, 'Verifikasi email');
    expect(session.user?.emailVerified, true);
    expect(calls, [
      '/api/accounts/verify/code/',
      '/api/accounts/verify/confirm/',
    ]);
  });

  testWidgets(
    'account without password sends and confirms an email code in app',
    (tester) async {
      final calls = <String>[];
      final session = await openAccount(
        tester,
        (request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.method == 'POST') {
            return jsonResponse({'detail': 'Kode sudah dikirim.'});
          }
          expect(jsonDecode(request.body), {
            'code': '000042',
            'confirmation': 'DELETE',
            'acknowledge': true,
          });
          return http.Response('', 204);
        },
        signedIn: true,
        initialProfile: {
          ...profile,
          'has_password': false,
          'email_verified': true,
        },
      );
      await tapText(tester, 'Pengaturan akun');
      await tapText(tester, 'Hapus akun');
      expect(find.text('Password saat ini'), findsNothing);
      await tapText(tester, 'Kirim kode ke email');
      expect(find.text('Kode sudah dikirim.'), findsOneWidget);
      await fill(tester, 'Kode email', '000042');
      await fill(tester, 'Ketik DELETE', 'DELETE');
      final acknowledgement = find.byType(CheckboxListTile);
      await tester.ensureVisible(acknowledgement);
      await tester.tap(acknowledgement);
      await tester.pumpAndSettle();
      await tapText(tester, 'Hapus akun');
      expect(calls, [
        'POST /api/accounts/me/deletion-code/',
        'DELETE /api/accounts/me/',
      ]);
      expect(session.user, isNull);
    },
  );

  testWidgets('sold listings come from the account API and open in app', (
    tester,
  ) async {
    final filters = <String?>[];
    await openAccount(tester, (request) async {
      expect(request.url.path, '/api/accounts/products/');
      expect(request.headers['Authorization'], 'Token test-token');
      final filter = request.url.queryParameters['status'];
      filters.add(filter);
      return jsonResponse({
        'count': 1,
        'results': [
          {
            'id': 7,
            'title': filter == 'sold' ? 'Jaket lama' : 'Jaket baru',
            'status': filter == 'sold' ? 'sold' : 'available',
            'price': 40000,
          },
        ],
      });
    }, signedIn: true);
    await tapText(tester, 'Produk saya');
    expect(find.text('Jaket baru'), findsOneWidget);
    await tapText(tester, 'Terjual');
    await tapText(tester, 'Jaket lama');
    expect(find.text('Produk terjual'), findsOneWidget);
    expect(find.text('Rp40.000'), findsOneWidget);
    expect(filters, [null, 'sold']);
  });

  testWidgets('opening wishlist as a guest continues there after login', (
    tester,
  ) async {
    final session = UserSession(
      api: UserApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/login/')) {
            return jsonResponse({'token': 'test-token', 'user': profile});
          }
          expect(request.url.path, '/api/accounts/wishlist/');
          expect(request.headers['Authorization'], 'Token test-token');
          return jsonResponse({'count': 0, 'results': []});
        }),
      ),
    );
    addTearDown(session.dispose);
    await tester.pumpWidget(
      UserScope(
        session: session,
        child: routedApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ListView(
                children: [
                  TextButton(
                    onPressed: () => openWishlist(context),
                    child: const Text('Buka wishlist'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tapText(tester, 'Buka wishlist');
    await fill(tester, 'Email atau username', 'buyer');
    await fill(tester, 'Password', 'password-contoh');
    await tapText(tester, 'Masuk');
    expect(find.byType(WishlistPage), findsOneWidget);
    expect(find.text('Belum ada favorit'), findsOneWidget);
  });

  testWidgets(
    'login validates input, reports server errors, and opens real account',
    (tester) async {
      var calls = 0;
      final session = await openAccount(tester, (request) async {
        expect(request.url.path, '/api/accounts/login/');
        expect(request.method, 'POST');
        expect(jsonDecode(request.body)['username'], 'buyer@example.com');
        calls++;
        if (calls == 1) {
          return jsonResponse({
            '__all__': ['Invalid credentials.'],
          }, 400);
        }
        return jsonResponse({'token': 'valid-token', 'user': profile});
      });
      await tapText(tester, 'Masuk');
      await tapText(tester, 'Masuk');
      expect(calls, 0);
      await fill(tester, 'Email atau username', 'buyer@example.com');
      await fill(tester, 'Password', 'StrongPass!8462');
      expect(
        tester.widgetList<TextField>(find.byType(TextField)).last.obscureText,
        isTrue,
      );
      await tapText(tester, 'Masuk');
      expect(find.text('Invalid credentials.'), findsOneWidget);
      expect(find.byType(LoginPage), findsOneWidget);
      await tapText(tester, 'Masuk');
      expect(session.api.token, 'valid-token');
      expect(find.text('Halo, Gaia Buyer'), findsOneWidget);
      expect(find.text('Profil saya'), findsOneWidget);
    },
  );

  testWidgets('login opened directly leaves the login route after success', (
    tester,
  ) async {
    tester.platformDispatcher.defaultRouteNameTestValue = '/login';
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    final session = await openAccount(tester, (request) async {
      expect(request.url.path, '/api/accounts/login/');
      return jsonResponse({'token': 'valid-token', 'user': profile});
    });

    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    await fill(tester, 'Email atau username', 'buyer@example.com');
    await fill(tester, 'Password', 'StrongPass!8462');
    await tapText(tester, 'Masuk');

    expect(session.api.token, 'valid-token');
    expect(find.byType(LoginPage), findsNothing);
    expect(find.text('Halo, Gaia Buyer'), findsOneWidget);
  });

  testWidgets('registration confirms password and submits web field names', (
    tester,
  ) async {
    var calls = 0;
    await openAccount(tester, (request) async {
      calls++;
      expect(request.url.path, '/api/accounts/register/');
      final data = jsonDecode(request.body);
      expect(data['full_name'], 'New Buyer');
      expect(data['verification_delivery'], 'code');
      expect(data['password1'], data['password2']);
      return jsonResponse({
        'token': 'registered',
        'user': profile,
        'warning': null,
      }, 201);
    });
    await tapText(tester, 'Buat akun');
    await fill(tester, 'Nama lengkap', 'New Buyer');
    await fill(tester, 'Email', 'new@example.com');
    await fill(tester, 'Password', 'StrongPass!8462');
    await fill(tester, 'Konfirmasi password', 'wrong');
    await tapText(tester, 'Daftar');
    expect(calls, 0);
    await fill(tester, 'Konfirmasi password', 'StrongPass!8462');
    await tapText(tester, 'Daftar');
    expect(calls, 1);
    expect(find.text('Halo, Gaia Buyer'), findsOneWidget);
  });

  testWidgets(
    'small phone edits profile with keyboard and preserves immutable email',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      var saved = false;
      final session = await openAccount(tester, (request) async {
        expect(request.headers['Authorization'], 'Token test-token');
        if (request.method == 'PATCH') {
          final data = jsonDecode(request.body) as Map<String, dynamic>;
          expect(data.containsKey('email'), isFalse);
          saved = true;
          return jsonResponse({...profile, ...data});
        }
        return jsonResponse(profile);
      }, signedIn: true);
      await tapText(tester, 'Profil saya');
      expect(find.text('buyer@example.com'), findsOneWidget);
      await tapText(tester, 'Edit profil');
      await fill(tester, 'Nama lengkap', 'Updated Buyer');
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await tapText(tester, 'Simpan perubahan');
      expect(saved, isTrue);
      expect(session.user!.displayName, 'Updated Buyer');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'profile reloads after re-authentication from an expired session',
    (tester) async {
      await openAccount(tester, (request) async {
        if (request.url.path.endsWith('/login/')) {
          return jsonResponse({'token': 'new-token', 'user': profile});
        }
        expect(request.url.path, '/api/accounts/me/');
        if (request.headers['Authorization'] == 'Token test-token') {
          return jsonResponse({'detail': 'Sesi berakhir'}, 401);
        }
        expect(request.headers['Authorization'], 'Token new-token');
        return jsonResponse({...profile, 'city': 'Jakarta'});
      }, signedIn: true);
      await tapText(tester, 'Profil saya');
      await tapText(tester, 'Masuk lagi');
      await fill(tester, 'Email atau username', 'buyer');
      await fill(tester, 'Password', 'StrongPass!8462');
      await tapText(tester, 'Masuk');
      expect(find.text('Jakarta, Indonesia'), findsOneWidget);
    },
  );

  testWidgets('wishlist displays server rows, removes and restores own item', (
    tester,
  ) async {
    var removed = false;
    await openAccount(tester, (request) async {
      expect(request.headers['Authorization'], 'Token test-token');
      if (request.method == 'DELETE') {
        expect(request.url.path, '/api/accounts/wishlist/7/');
        removed = true;
        return http.Response('', 204);
      }
      if (request.method == 'POST') {
        expect(request.url.path, '/api/accounts/wishlist/7/restore/');
        removed = false;
        return jsonResponse({'id': 7});
      }
      return jsonResponse({
        'count': removed ? 0 : 1,
        'next': null,
        'previous': null,
        'results': removed
            ? []
            : [
                {
                  'id': 7,
                  'title': 'Vintage Jacket',
                  'price': 125000,
                  'condition': 'Good',
                },
              ],
      });
    }, signedIn: true);
    await tapText(tester, 'Wishlist');
    expect(find.text('Vintage Jacket'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus Vintage Jacket'));
    await tester.pumpAndSettle();
    expect(removed, isTrue);
    expect(find.text('Vintage Jacket'), findsNothing);
    await tapText(tester, 'Urungkan penghapusan terakhir');
    expect(removed, isFalse);
    expect(find.text('Vintage Jacket'), findsOneWidget);
  });

  testWidgets('logout requires confirmation and clears account', (
    tester,
  ) async {
    final session = await openAccount(tester, (request) async {
      expect(request.url.path, '/api/accounts/logout/');
      return http.Response('', 204);
    }, signedIn: true);
    await tapText(tester, 'Pengaturan akun');
    await tapText(tester, 'Keluar');
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(session.user, isNull);
    expect(session.api.token, isNull);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
