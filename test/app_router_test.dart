import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gaia_mobile/app_router.dart';
import 'package:gaia_mobile/core/routing/gaia_routes.dart';
import 'package:gaia_mobile/features/user/data/user_session.dart';

// Memastikan tabel rute go_router bekerja: rute dengan data terbuka, dan rute
// yang dibuka tanpa data (misalnya dimuat ulang di web) kembali ke beranda.

void main() {
  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    final router = buildGaiaRouter(
      navigatorKey: GlobalKey<NavigatorState>(),
      home: (_) => const Scaffold(body: Text('beranda')),
    );
    await tester.pumpWidget(
      UserScope(
        session: UserSession(),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('beranda tampil di alamat "/"', (tester) async {
    await pumpRouter(tester);
    expect(find.text('beranda'), findsOneWidget);
  });

  testWidgets('halaman yang butuh data kembali ke beranda tanpa data', (
    tester,
  ) async {
    final router = await pumpRouter(tester);
    router.go(GaiaRoutes.product(1));
    await tester.pumpAndSettle();
    expect(find.text('beranda'), findsOneWidget);

    router.go(GaiaRoutes.chatRoom(1));
    await tester.pumpAndSettle();
    expect(find.text('beranda'), findsOneWidget);
  });

  testWidgets('halaman login terbuka dengan transisi dan bisa ditutup', (
    tester,
  ) async {
    final router = await pumpRouter(tester);
    router.push(GaiaRoutes.login, extra: true);
    await tester.pumpAndSettle();
    expect(find.text('beranda'), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('beranda'), findsOneWidget);
  });
}
