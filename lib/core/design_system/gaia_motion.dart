import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// Animasi perpindahan halaman yang dipakai seluruh aplikasi.

/// Slide dari kanan, seperti biasa di iOS. Halaman di belakangnya ikut
/// bergeser sedikit supaya terasa menumpuk. Dipakai oleh go_router
/// ([gaiaTransitionPage]) maupun [gaiaPageRoute].
Widget gaiaSlideTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final push = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  final covered = CurvedAnimation(
    parent: secondaryAnimation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  return SlideTransition(
    position: Tween(
      begin: Offset.zero,
      end: const Offset(-0.2, 0),
    ).animate(covered),
    child: SlideTransition(
      position: Tween(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(push),
      child: child,
    ),
  );
}

const _slideIn = Duration(milliseconds: 300);
const _slideOut = Duration(milliseconds: 260);

/// Halaman go_router dengan transisi slide Gaia.
CustomTransitionPage<T> gaiaTransitionPage<T>({
  required GoRouterState state,
  required Widget child,
}) => CustomTransitionPage<T>(
  key: state.pageKey,
  child: child,
  transitionDuration: _slideIn,
  reverseTransitionDuration: _slideOut,
  transitionsBuilder: gaiaSlideTransition,
);

/// Pindah halaman dengan Navigator biasa (dialog dan alur kecil di dalam
/// satu modul), memakai transisi yang sama dengan go_router.
Route<T> gaiaPageRoute<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
  pageBuilder: (context, _, _) => builder(context),
  transitionDuration: _slideIn,
  reverseTransitionDuration: _slideOut,
  transitionsBuilder: gaiaSlideTransition,
);
