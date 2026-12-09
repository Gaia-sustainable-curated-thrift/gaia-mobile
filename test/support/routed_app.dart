import 'package:flutter/material.dart';
import 'package:gaia_mobile/app_router.dart';

/// Membungkus [home] dengan go_router yang sama seperti di aplikasi, supaya
/// halaman yang membuka halaman lain lewat `context.push` bisa dites.
Widget routedApp({required Widget home, ThemeData? theme}) =>
    MaterialApp.router(
      theme: theme,
      routerConfig: buildGaiaRouter(
        navigatorKey: GlobalKey<NavigatorState>(),
        home: (_) => home,
      ),
    );
