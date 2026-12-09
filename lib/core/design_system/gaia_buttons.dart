// Tombol GAIA dan efek "ditekan" yang dipakai tombol dan kartu.

import 'package:flutter/material.dart';

import 'gaia_tokens.dart';

/// Mengecilkan sedikit isinya selama ditekan, supaya tombol dan kartu terasa
/// "ditekan". Tidak mengganggu tap-nya, hanya mendengarkan sentuhan.
class GaiaPressable extends StatefulWidget {
  const GaiaPressable({super.key, required this.child, this.scale = 0.96});

  final Widget child;
  final double scale;

  @override
  State<GaiaPressable> createState() => _GaiaPressableState();
}

class _GaiaPressableState extends State<GaiaPressable> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _set(true),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: AnimatedScale(
      scale: _pressed ? widget.scale : 1,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: widget.child,
    ),
  );
}

/// Tombol utama GAIA setinggi 44, dengan ikon opsional di kiri atau kanan dan
/// efek saat ditekan.
class GaiaButton extends StatelessWidget {
  const GaiaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.backgroundColor = GaiaColors.red,
    this.width,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Color backgroundColor;
  final double? width;

  @override
  Widget build(BuildContext context) => GaiaPressable(
    child: SizedBox(
      width: width,
      height: 44,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: GaiaColors.redLight,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 28),
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(label, maxLines: 1, style: GaiaText.button)),
            if (trailingIcon != null) ...[
              const SizedBox(width: 8),
              Icon(trailingIcon, size: 20),
            ],
          ],
        ),
      ),
    ),
  );
}
