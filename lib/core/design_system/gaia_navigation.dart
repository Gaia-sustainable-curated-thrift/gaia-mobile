// Navigasi: tab kapsul, navbar dengan kolom cari, dan navigasi bawah.

import 'package:flutter/material.dart';

import 'gaia_buttons.dart';
import 'gaia_feedback.dart';
import 'gaia_tokens.dart';

/// Tab bergaya kapsul (misalnya Women / Men). Kapsul penandanya bergeser
/// halus ke tab yang dipilih, dan warna teksnya ikut berubah pelan.
class GaiaTabs extends StatelessWidget {
  const GaiaTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  static const _duration = Duration(milliseconds: 260);

  // Posisi kapsul: -1 = paling kiri, 1 = paling kanan.
  double get _pillX =>
      labels.length < 2 ? 0 : -1 + 2 * selected / (labels.length - 1);

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: GaiaColors.greenActive,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Stack(
      children: [
        // Kapsul gelap di belakang teks; yang bergerak hanya posisinya.
        Positioned.fill(
          child: AnimatedAlign(
            alignment: Alignment(_pillX, 0),
            duration: _duration,
            curve: Curves.easeInOutCubic,
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: GaiaColors.greenDark,
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
        ),
        Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == selected,
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => onChanged(i),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: labels.length > 2 ? 4 : 16,
                        vertical: 8,
                      ),
                      child: AnimatedDefaultTextStyle(
                        duration: _duration,
                        style: GaiaText.button.copyWith(
                          color: i == selected
                              ? GaiaColors.greenLight
                              : GaiaColors.greenDark,
                        ),
                        child: Text(labels[i], textAlign: TextAlign.center),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

/// Bilah atas: kolom cari dan tombol kembali (opsional).
class GaiaNavBar extends StatelessWidget {
  const GaiaNavBar({
    super.key,
    required this.onSearch,
    required this.onBag,
    this.searchController,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.autofocus = false,
    this.onBack,
  });
  final VoidCallback onSearch;
  final VoidCallback onBag;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final bool autofocus;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFFFEFEFE),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        if (onBack != null) ...[
          IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back, color: GaiaColors.greenDark),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: SizedBox(
            height: 48,
            child: TextField(
              controller: searchController,
              readOnly: searchController == null,
              onTap: searchController == null ? onSearch : null,
              onChanged: onSearchChanged,
              onSubmitted: onSearchSubmitted,
              autofocus: autofocus,
              textInputAction: TextInputAction.search,
              style: GaiaText.body,
              decoration: InputDecoration(
                filled: true,
                fillColor: GaiaColors.greenHover,
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: GaiaColors.greenDark,
                ),
                hintText: 'Search coats...',
                hintStyle: GaiaText.body.copyWith(
                  color: const Color(0xFF959593),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Navigasi bawah (Home, Chat, tombol +, Bag, Akun). Ikon bag menampilkan
/// badge jumlah barang.
class GaiaBottomNavigation extends StatelessWidget {
  const GaiaBottomNavigation({
    super.key,
    required this.selected,
    required this.onTap,
    this.bagCount = 0,
  });
  final int selected;
  final ValueChanged<int> onTap;

  /// Jumlah barang di bag, ditampilkan sebagai badge di ikon bag.
  final int bagCount;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: SizedBox(
            height: 52,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: GaiaColors.greenDark,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Row(
                    children: [
                      _item(0, Icons.home_outlined, 'Home'),
                      _item(1, Icons.chat_bubble_outline, 'Chat'),
                      const Expanded(child: SizedBox()),
                      _item(
                        3,
                        Icons.shopping_bag_outlined,
                        'Shopping bag',
                        badge: bagCount,
                      ),
                      _item(4, Icons.person_outline, 'Account'),
                    ],
                  ),
                ),
                Positioned(
                  top: -13,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Material(
                      shape: const CircleBorder(
                        side: BorderSide(color: GaiaColors.greenDark, width: 4),
                      ),
                      color: GaiaColors.greenActive,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => onTap(2),
                        child: const SizedBox(
                          width: 48,
                          height: 48,
                          child: Icon(
                            Icons.add,
                            color: GaiaColors.greenDark,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _item(int index, IconData icon, String label, {int badge = 0}) {
    final active = selected == index;
    return Expanded(
      child: Center(
        child: Semantics(
          label: label,
          button: true,
          selected: active,
          child: GaiaPressable(
            scale: 0.88,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Lingkaran penanda tab aktif muncul dan hilang dengan halus.
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    width: active ? 44 : 30,
                    height: active ? 44 : 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: active
                          ? const Color(0xFF606429)
                          : Colors.transparent,
                    ),
                  ),
                  IconButton(
                    onPressed: () => onTap(index),
                    style: IconButton.styleFrom(
                      foregroundColor: GaiaColors.greenLight,
                    ),
                    icon: AnimatedScale(
                      scale: active ? 1.12 : 1,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutBack,
                      child: Icon(icon, size: 28),
                    ),
                  ),
                  if (badge > 0)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: IgnorePointer(child: GaiaBadge(count: badge)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
