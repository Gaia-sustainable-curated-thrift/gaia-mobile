// Tata letak bersama: ruang di bawah navigasi, panel yang bisa dibuka-tutup, dan grid produk.

import 'package:flutter/material.dart';

import 'gaia_tokens.dart';

/// Space at the end of scrolling content so the floating bar does not cover it.
class GaiaBottomScrollSpace extends StatelessWidget {
  const GaiaBottomScrollSpace({super.key});
  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 96 + MediaQuery.viewPaddingOf(context).bottom);
}

/// Panel yang bisa dibuka-tutup (dipakai untuk "Filters"). Tingginya, ikon
/// panah, dan isinya berubah pelan-pelan, tidak langsung loncat.
class GaiaCollapsiblePanel extends StatelessWidget {
  const GaiaCollapsiblePanel({
    super.key,
    required this.title,
    required this.expanded,
    required this.onToggle,
    required this.child,
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggle;

  /// Isi panel, hanya ditampilkan saat [expanded].
  final Widget child;

  static const _duration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: _duration,
    curve: Curves.easeInOutCubic,
    // Samping dan atas tetap, hanya bawah yang melebar saat dibuka, jadi
    // judul dan panah tidak bergeser.
    padding: EdgeInsets.fromLTRB(16, 4, 16, expanded ? 20 : 4),
    decoration: BoxDecoration(
      color: const Color(0xFFF9F8F5),
      borderRadius: BorderRadius.circular(20),
    ),
    child: AnimatedSize(
      duration: _duration,
      curve: Curves.easeInOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            child: SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: GaiaText.body.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: _duration,
                    curve: Curves.easeInOutCubic,
                    child: const Icon(
                      Icons.keyboard_arrow_down,
                      color: GaiaColors.greenDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Isi memudar dulu, baru panelnya menciut (dan sebaliknya saat dibuka).
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: expanded
                ? KeyedSubtree(key: const ValueKey('open'), child: child)
                : const SizedBox.shrink(key: ValueKey('closed')),
          ),
        ],
      ),
    ),
  );
}

/// Susunan grid kartu produk yang sama di semua halaman: kolom selebar
/// maksimal 250, jadi di HP 2 kolom dan di tablet otomatis lebih banyak.
SliverGridDelegate gaiaProductGridDelegate({double mainSpacing = 24}) =>
    SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 250,
      mainAxisExtent: 330,
      crossAxisSpacing: 16,
      mainAxisSpacing: mainSpacing,
    );
