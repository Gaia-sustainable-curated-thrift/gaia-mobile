import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gaia_mobile/features/user/domain/entities/user_profile.dart';
import 'package:gaia_mobile/features/review/presentation/pages/review_page.dart';
import 'package:gaia_mobile/features/review/presentation/pages/review_form.dart';
import 'package:gaia_mobile/features/review/data/review_api.dart';
import 'package:gaia_mobile/features/user/data/user_api.dart';
import 'package:gaia_mobile/features/user/data/user_session.dart';
import 'package:gaia_mobile/core/theme/gaia_theme.dart';

import '../../support/routed_app.dart';

const order = {
  'id': 8,
  'number': 'GAIA-8',
  'title': 'Kemeja',
  'seller_name': 'toko',
};
Map<String, dynamic> review({bool owner = false}) => {
  'id': 7,
  'seller_name': 'Toko Preloved',
  'reviewer_name': 'Buyer Gaia',
  'rating': 4,
  'title': 'Pengiriman rapi',
  'comment': 'Seller ramah.',
  'is_owner': owner,
};
Map<String, dynamic> page(List<Object> items, {bool next = false}) => {
  'next': next ? 'https://unused.test?page=2' : null,
  'results': items,
};
http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);
http.Response defaults(http.Request request) => json(
  page(request.url.path.endsWith('/eligible-orders/') ? [order] : [review()]),
);

Future<UserSession> openReviews(
  WidgetTester tester, {
  bool signedIn = false,
  Future<http.Response> Function(http.Request)? handler,
  Size size = const Size(800, 1200),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final session = UserSession(
    api: UserApi(client: MockClient((_) async => json({}))),
  );
  if (signedIn) {
    session.user = const UserProfile({'id': 1, 'username': 'buyer'});
    session.api.token = 'buyer-token';
  }
  final api = ReviewApi(
    client: MockClient(handler ?? (request) async => defaults(request)),
  );
  addTearDown(session.dispose);
  addTearDown(api.close);
  await tester.pumpWidget(
    UserScope(
      session: session,
      child: routedApp(
        theme: GaiaTheme.light,
        home: Scaffold(body: ReviewPage(api: api)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return session;
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    160,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String label, String value) async {
  await tap(tester, find.widgetWithText(DropdownButtonFormField<int>, label));
  await tester.tap(find.text(value).last);
  await tester.pumpAndSettle();
}

Future<void> fill(WidgetTester tester, String label, String text) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('guest reads rating at 320px and cannot edit or delete', (
    tester,
  ) async {
    await openReviews(tester, size: const Size(320, 800));
    expect(find.text('Toko Preloved'), findsOneWidget);
    expect(find.text('★ 4/5'), findsOneWidget);
    expect(find.text('Tulis review'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'create validates fields and sends completed order with shared login',
    (tester) async {
      Map<String, dynamic>? submitted;
      await openReviews(
        tester,
        signedIn: true,
        handler: (request) async {
          if (request.method == 'POST') {
            expect(request.headers['Authorization'], 'Token buyer-token');
            submitted = jsonDecode(request.body) as Map<String, dynamic>;
            return json({'id': 9}, 201);
          }
          return defaults(request);
        },
      );
      await tap(tester, find.text('Tulis review'));
      await tap(tester, find.text('Simpan review'));
      expect(find.text('Pilih pesanan terlebih dahulu.'), findsOneWidget);
      expect(find.text('Pilih rating 1 sampai 5.'), findsOneWidget);
      expect(submitted, isNull);
      await choose(tester, 'Pesanan selesai', 'GAIA-8 · Kemeja · @toko');
      await choose(tester, 'Rating', '5 bintang');
      await fill(tester, 'Judul review', 'Barang bagus');
      await fill(tester, 'Komentar', 'Seller sangat membantu.');
      await tap(tester, find.text('Simpan review'));
      expect(submitted, {
        'order': 8,
        'rating': 5,
        'title': 'Barang bagus',
        'comment': 'Seller sangat membantu.',
      });
      expect(find.byType(ReviewFormPage), findsNothing);
      expect(find.text('Review berhasil disimpan.'), findsOneWidget);
    },
  );

  testWidgets('empty eligible orders prevent submitting a new review', (
    tester,
  ) async {
    await openReviews(
      tester,
      signedIn: true,
      handler: (request) async => request.url.path.endsWith('/eligible-orders/')
          ? json(page([]))
          : defaults(request),
    );
    await tap(tester, find.text('Tulis review'));
    expect(
      find.textContaining('Belum ada pesanan yang bisa direview.'),
      findsOneWidget,
    );
    expect(find.text('Simpan review'), findsNothing);
  });

  testWidgets('retry finds an order completed after an empty result', (
    tester,
  ) async {
    var completed = false;
    final requested = <String?>[];
    await openReviews(
      tester,
      signedIn: true,
      handler: (request) async {
        if (!request.url.path.endsWith('/eligible-orders/')) {
          return defaults(request);
        }
        requested.add(request.url.queryParameters['page']);
        if (request.url.queryParameters['page'] != '1') {
          return json({'detail': 'Invalid page.'}, 404);
        }
        return json(page(completed ? [order] : []));
      },
    );
    await tap(tester, find.text('Tulis review'));
    expect(
      find.textContaining('Belum ada pesanan yang bisa direview.'),
      findsOneWidget,
    );
    completed = true;
    await tap(tester, find.text('Coba lagi'));
    expect(requested, ['1', '1']);
    await choose(tester, 'Pesanan selesai', 'GAIA-8 · Kemeja · @toko');
    expect(find.text('Simpan review'), findsOneWidget);
  });

  testWidgets(
    'loading more orders retries the failed page and preserves selection',
    (tester) async {
      final requested = <String?>[];
      var failed = false;
      await openReviews(
        tester,
        signedIn: true,
        handler: (request) async {
          if (!request.url.path.endsWith('/eligible-orders/')) {
            return defaults(request);
          }
          final number = request.url.queryParameters['page'];
          requested.add(number);
          if (number == '1') return json(page([order], next: true));
          if (!failed) {
            failed = true;
            throw http.ClientException('offline');
          }
          return json(
            page([
              {...order, 'id': 9, 'number': 'GAIA-9'},
            ]),
          );
        },
      );
      await tap(tester, find.text('Tulis review'));
      await choose(tester, 'Pesanan selesai', 'GAIA-8 · Kemeja · @toko');
      await tap(tester, find.text('Muat pesanan lainnya'));
      expect(find.textContaining('Tidak dapat terhubung.'), findsOneWidget);
      await tap(tester, find.text('Muat pesanan lainnya'));
      expect(requested, ['1', '2', '2']);
      expect(find.text('GAIA-8 · Kemeja · @toko'), findsOneWidget);
      expect(find.text('Muat pesanan lainnya'), findsNothing);
      await choose(tester, 'Pesanan selesai', 'GAIA-9 · Kemeja · @toko');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('edit preserves order identity and deletion needs confirmation', (
    tester,
  ) async {
    Map<String, dynamic>? edited;
    var deleted = false;
    await openReviews(
      tester,
      signedIn: true,
      handler: (request) async {
        if (request.method == 'PATCH') {
          edited = jsonDecode(request.body) as Map<String, dynamic>;
          return json(review(owner: true));
        }
        if (request.method == 'DELETE') {
          deleted = true;
          return http.Response('', 204);
        }
        if (request.url.path.endsWith('/mine/')) {
          return json(page(deleted ? [] : [review(owner: true)]));
        }
        return defaults(request);
      },
    );
    await tap(tester, find.text('Review saya'));
    await tap(tester, find.text('Edit'));
    expect(
      find.widgetWithText(DropdownButtonFormField<int>, 'Pesanan selesai'),
      findsNothing,
    );
    await fill(tester, 'Judul review', 'Judul diperbarui');
    await tap(tester, find.text('Simpan review'));
    expect(edited, containsPair('title', 'Judul diperbarui'));
    expect(edited!.containsKey('order'), isFalse);
    await tap(tester, find.text('Hapus'));
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(deleted, isFalse);
    await tap(tester, find.text('Hapus'));
    await tester.tap(find.text('Hapus review'));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
    expect(find.text('Belum ada review.'), findsOneWidget);
  });

  testWidgets('failed submission keeps draft and allows retry', (tester) async {
    await openReviews(
      tester,
      signedIn: true,
      handler: (request) async {
        if (request.method == 'POST') {
          return json({
            'order': ['Order no longer eligible.'],
          }, 400);
        }
        return defaults(request);
      },
    );
    await tap(tester, find.text('Tulis review'));
    await choose(tester, 'Pesanan selesai', 'GAIA-8 · Kemeja · @toko');
    await choose(tester, 'Rating', '4 bintang');
    await fill(tester, 'Judul review', 'Draft saya');
    await fill(tester, 'Komentar', 'Tetap tersimpan.');
    await tap(tester, find.text('Simpan review'));
    expect(find.textContaining('Order no longer eligible.'), findsOneWidget);
    expect(find.text('Draft saya'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Simpan review'),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('retry and pagination fetch real next pages', (tester) async {
    var failed = false;
    final requested = <String?>[];
    await openReviews(
      tester,
      handler: (request) async {
        if (!failed) {
          failed = true;
          throw http.ClientException('offline');
        }
        requested.add(request.url.queryParameters['page']);
        return json(
          page([review()], next: request.url.queryParameters['page'] == '1'),
        );
      },
    );
    await tap(tester, find.text('Coba lagi'));
    await tap(tester, find.text('Berikutnya'));
    expect(requested, ['1', '2']);
    expect(find.text('Halaman 2'), findsOneWidget);
  });

  testWidgets('an invalid review page can return to the first page', (
    tester,
  ) async {
    final pending = Completer<http.Response>();
    final requested = <String?>[];
    await openReviews(
      tester,
      handler: (request) async {
        final number = request.url.queryParameters['page'];
        requested.add(number);
        if (number == '2') return pending.future;
        return json(page([review()], next: true));
      },
    );
    await tester.ensureVisible(find.text('Berikutnya'));
    await tester.tap(find.text('Berikutnya'));
    await tester.pump();
    pending.complete(json({'detail': 'Invalid page.'}, 404));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid page.'), findsOneWidget);
    await tap(tester, find.text('Kembali ke halaman pertama'));
    expect(requested, ['1', '2', '1']);
    expect(find.text('Halaman 1'), findsOneWidget);
    expect(find.text('Pengiriman rapi'), findsOneWidget);
    expect(find.textContaining('Invalid page.'), findsNothing);
  });

  testWidgets('logout discards a pending private response', (tester) async {
    final pending = Completer<http.Response>();
    final session = await openReviews(
      tester,
      signedIn: true,
      handler: (request) async => request.url.path.endsWith('/mine/')
          ? pending.future
          : defaults(request),
    );
    await tester.tap(find.text('Review saya'));
    await tester.pump();
    session.clear();
    await tester.pump();
    pending.complete(json(page([review(owner: true)])));
    await tester.pumpAndSettle();
    expect(find.text('Pengiriman rapi'), findsNothing);
    expect(find.text('Edit'), findsNothing);
  });

  testWidgets(
    'form scrolls above keyboard at 320px and hides draft on logout',
    (tester) async {
      final session = await openReviews(
        tester,
        signedIn: true,
        size: const Size(320, 800),
      );
      await tap(tester, find.text('Tulis review'));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await fill(tester, 'Judul review', 'Private draft');
      await fill(tester, 'Komentar', 'Bisa digulir saat keyboard muncul.');
      await tap(tester, find.text('Simpan review'));
      expect(tester.takeException(), isNull);
      session.clear();
      await tester.pumpAndSettle();
      expect(find.text('Private draft'), findsNothing);
      expect(find.textContaining('Sesi berubah atau berakhir'), findsOneWidget);
      tester.view.resetViewInsets();
    },
  );

  testWidgets('invalid token clears shared session', (tester) async {
    final session = await openReviews(
      tester,
      signedIn: true,
      handler: (request) async => request.headers.containsKey('Authorization')
          ? json({'detail': 'Invalid token.'}, 403)
          : defaults(request),
    );
    expect(session.api.token, isNull);
    expect(session.user, isNull);
    expect(find.text('Tulis review'), findsNothing);
  });

  testWidgets(
    'expired mobile session clears login and returns to public reviews',
    (tester) async {
      final session = await openReviews(
        tester,
        signedIn: true,
        handler: (request) async => request.headers.containsKey('Authorization')
            ? json({'detail': 'Sesi berakhir. Silakan masuk lagi.'}, 403)
            : defaults(request),
      );
      expect(session.api.token, isNull);
      expect(session.user, isNull);
      expect(find.text('Tulis review'), findsNothing);
      expect(find.text('Pengiriman rapi'), findsOneWidget);
      expect(find.textContaining('Masuk melalui menu Account'), findsOneWidget);
    },
  );
}
