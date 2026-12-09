import 'package:flutter/material.dart';

// Animasi yang dipakai di halaman-halaman Product.

/// Pindah halaman dengan slide dari kanan, seperti biasa di iOS. Halaman di
/// belakangnya ikut bergeser sedikit supaya terasa menumpuk.
Route<T> gaiaPageRoute<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
  pageBuilder: (context, _, _) => builder(context),
  transitionDuration: const Duration(milliseconds: 300),
  reverseTransitionDuration: const Duration(milliseconds: 260),
  transitionsBuilder: (context, animation, secondaryAnimation, child) {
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
  },
);

/// Memunculkan [child] pelan-pelan saat pertama kali muncul. Dipakai untuk isi
/// tab: beri `key` yang berbeda per tab supaya animasinya jalan lagi.
class GaiaFadeIn extends StatefulWidget {
  const GaiaFadeIn({super.key, required this.child});

  final Widget child;

  @override
  State<GaiaFadeIn> createState() => _GaiaFadeInState();
}

class _GaiaFadeInState extends State<GaiaFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..forward();
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.02),
        end: Offset.zero,
      ).animate(_curve),
      child: widget.child,
    ),
  );
}
