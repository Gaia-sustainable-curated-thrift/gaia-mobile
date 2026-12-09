import 'dart:async';

import 'package:flutter/material.dart';

abstract final class GaiaColors {
  static const greenDark = Color(0xFF505322);
  static const green = Color(0xFF6B6F2D);
  static const greenLight = Color(0xFFF0F1EA);
  static const greenHover = Color(0xFFE9E9E0);
  static const greenActive = Color(0xFFD1D2BE);
  static const red = Color(0xFF740F35);
  static const redLight = Color(0xFFF1E7EB);
  static const dark = Color(0xFF252710);
}

/// Space at the end of scrolling content so the floating bar does not cover it.
class GaiaBottomScrollSpace extends StatelessWidget {
  const GaiaBottomScrollSpace({super.key});
  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 96 + MediaQuery.viewPaddingOf(context).bottom);
}

abstract final class GaiaText {
  static const heading = TextStyle(
    fontFamily: 'EBGaramond',
    fontWeight: FontWeight.w500,
    fontSize: 32,
    height: 1.2,
    color: GaiaColors.greenDark,
  );
  static const body = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 16,
    height: 1.5,
    color: GaiaColors.greenDark,
  );
  static const button = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 12,
    height: 2,
    // Split the extra line height evenly so labels sit centred in buttons.
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
  );
}

Future<bool> showGaiaConfirmation(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: GaiaColors.greenLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: GaiaText.heading.copyWith(fontSize: 24)),
        content: Text(message, style: GaiaText.body.copyWith(fontSize: 14)),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    foregroundColor: GaiaColors.greenDark,
                    side: const BorderSide(color: GaiaColors.greenDark),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(cancelLabel, style: GaiaText.button),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GaiaButton(
                  label: confirmLabel,
                  onPressed: () => Navigator.pop(dialogContext, true),
                ),
              ),
            ],
          ),
        ],
      ),
    ) ??
    false;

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
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: 44,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: GaiaColors.redLight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
  );
}

/// Tombol "Add to bag". Begitu ditekan langsung berubah jadi "Added" tanpa
/// nunggu server, dan balik normal kalau [onAdd] gagal. Setelah itu tombolnya
/// jadi "In bag" ([inBag]); menekannya membuka bag, tidak menambah lagi.
class GaiaAddButton extends StatefulWidget {
  const GaiaAddButton({
    super.key,
    required this.onAdd,
    this.label = 'Add to bag',
    this.leadingIcon,
    this.inBag = false,
    this.onOpenBag,
  });
  final Future<bool> Function() onAdd;
  final String label;
  final IconData? leadingIcon;
  final bool inBag;
  final VoidCallback? onOpenBag;

  @override
  State<GaiaAddButton> createState() => _GaiaAddButtonState();
}

class _GaiaAddButtonState extends State<GaiaAddButton> {
  bool _added = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _tap() async {
    _reset?.cancel();
    setState(() => _added = true);
    final ok = await widget.onAdd();
    if (!mounted) return;
    if (!ok) {
      setState(() => _added = false);
      return;
    }
    _reset = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _added = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = _added || widget.inBag;
    final label = _added ? 'Added' : (widget.inBag ? 'In bag' : widget.label);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutBack,
      // Lebar tombol mengikuti induknya, sama seperti GaiaButton biasa.
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.center,
        fit: StackFit.passthrough,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: GaiaButton(
        key: ValueKey(label),
        label: label,
        leadingIcon: done ? Icons.check : widget.leadingIcon,
        backgroundColor: done ? GaiaColors.green : GaiaColors.red,
        // Pakai fungsi kosong (bukan null) supaya warna hijaunya tidak
        // berubah jadi abu-abu seperti tombol nonaktif.
        onPressed: _added ? () {} : (widget.inBag ? _openBag : _tap),
      ),
    );
  }

  void _openBag() => widget.onOpenBag?.call();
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
    padding: expanded
        ? const EdgeInsets.all(20)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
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
              height: expanded ? null : 40,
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

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: GaiaColors.greenActive,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              selected: i == selected,
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => onChanged(i),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: labels.length > 2 ? 4 : 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: i == selected
                        ? GaiaColors.greenDark
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: GaiaText.button.copyWith(
                      color: i == selected
                          ? GaiaColors.greenLight
                          : GaiaColors.greenDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class GaiaNavBar extends StatelessWidget {
  const GaiaNavBar({
    super.key,
    required this.onSearch,
    required this.onWishlist,
    required this.onBag,
    this.searchController,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.autofocus = false,
    this.onBack,
    this.wishlistButton,
  });
  final VoidCallback onSearch;
  final VoidCallback onWishlist;
  final VoidCallback onBag;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final bool autofocus;
  final VoidCallback? onBack;
  final Widget? wishlistButton;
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

class GaiaBottomNavigation extends StatelessWidget {
  const GaiaBottomNavigation({
    super.key,
    required this.selected,
    required this.onTap,
  });
  final int selected;
  final ValueChanged<int> onTap;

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
                      _item(3, Icons.shopping_bag_outlined, 'Shopping bag'),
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

  Widget _item(int index, IconData icon, String label) => Expanded(
    child: Center(
      child: Semantics(
        label: label,
        button: true,
        selected: selected == index,
        child: IconButton(
          onPressed: () => onTap(index),
          style: IconButton.styleFrom(
            backgroundColor: selected == index
                ? const Color(0xFF606429)
                : Colors.transparent,
            foregroundColor: GaiaColors.greenLight,
          ),
          icon: Icon(icon, size: 28),
        ),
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

/// Mobile product card: Figma product card component, with caller-supplied data.
class GaiaProductCard extends StatelessWidget {
  const GaiaProductCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.imageUrl,
    required this.onTap,
    this.onAction,
    this.actionLabel = 'View item',
    this.onAdd,
    this.inBag = false,
    this.onOpenBag,
  });

  final String title;
  final String subtitle;
  final String price;
  final String? imageUrl;
  final VoidCallback onTap;
  final VoidCallback? onAction;
  final String actionLabel;

  /// When set, the action becomes an optimistic [GaiaAddButton].
  final Future<bool> Function()? onAdd;
  final bool inBag;
  final VoidCallback? onOpenBag;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF9F8F5),
    borderRadius: BorderRadius.circular(30),
    child: InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: ColoredBox(
                  color: GaiaColors.greenHover,
                  child: imageUrl == null || imageUrl!.isEmpty
                      ? const Icon(
                          Icons.checkroom_outlined,
                          color: GaiaColors.greenDark,
                        )
                      : Image.network(
                          imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.broken_image_outlined,
                            color: GaiaColors.greenDark,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GaiaText.button.copyWith(color: GaiaColors.dark),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 12,
                      height: 1.5,
                      color: GaiaColors.greenDark,
                    ),
                  ),
                  Text(
                    price,
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 12,
                      height: 1.5,
                      color: GaiaColors.greenDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (onAdd != null)
                    GaiaAddButton(
                      label: actionLabel,
                      onAdd: onAdd!,
                      inBag: inBag,
                      onOpenBag: onOpenBag,
                    )
                  else
                    GaiaButton(label: actionLabel, onPressed: onAction),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BagToastEntry {
  _BagToastEntry(this.entry);
  final OverlayEntry entry;

  void remove() {
    entry.remove();
    entry.dispose();
  }
}

class _ToastLifetime extends StatefulWidget {
  const _ToastLifetime({required this.onExpire, required this.child});
  final VoidCallback onExpire;
  final Widget child;

  @override
  State<_ToastLifetime> createState() => _ToastLifetimeState();
}

class _ToastLifetimeState extends State<_ToastLifetime> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 4), widget.onExpire);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

final _bagToasts = Expando<_BagToastEntry>();

/// Displays above both page content and the shopping-bag sheet.
/// Returns a function that dismisses this toast early.
VoidCallback showGaiaBagToast(
  BuildContext context,
  String message, {
  VoidCallback? onBag,
  bool belowSearchBar = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _bagToasts[overlay]?.remove();
  final top =
      MediaQuery.viewPaddingOf(overlay.context).top +
      (belowSearchBar ? 72 : 12);
  late final _BagToastEntry toast;
  void dismiss() {
    if (identical(_bagToasts[overlay], toast)) {
      _bagToasts[overlay] = null;
      toast.remove();
    }
  }

  final entry = OverlayEntry(
    builder: (_) => _ToastLifetime(
      onExpire: dismiss,
      child: Positioned(
        top: top,
        left: 16,
        right: 16,
        child: _ToastEntrance(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 358),
              child: Material(
                color: GaiaColors.greenLight,
                elevation: 4,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          message,
                          style: GaiaText.button.copyWith(
                            color: GaiaColors.greenDark,
                          ),
                        ),
                      ),
                      if (actionLabel != null && onAction != null)
                        TextButton(
                          onPressed: () {
                            dismiss();
                            onAction();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: GaiaColors.green,
                            minimumSize: const Size(48, 29),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: Text(
                            actionLabel,
                            style: GaiaText.button.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      IconButton(
                        onPressed: onBag == null
                            ? null
                            : () {
                                dismiss();
                                onBag();
                              },
                        tooltip: 'Shopping bag',
                        padding: const EdgeInsets.all(4.8),
                        constraints: const BoxConstraints(
                          minWidth: 29,
                          minHeight: 29,
                        ),
                        icon: const Icon(
                          Icons.shopping_bag_outlined,
                          size: 20,
                          color: GaiaColors.greenDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  toast = _BagToastEntry(entry);
  _bagToasts[overlay] = toast;
  overlay.insert(entry);
  return dismiss;
}

/// Slides and fades a toast in from above.
class _ToastEntrance extends StatelessWidget {
  const _ToastEntrance({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, -16 * (1 - t)),
        child: child,
      ),
    ),
    child: child,
  );
}

/// Shows the confirmation at once (optimistic). Callers dismiss it if the
/// server rejects the change.
VoidCallback showGaiaAddedToBag(
  BuildContext context,
  String productName, {
  VoidCallback? onBag,
}) {
  return showGaiaBagToast(
    context,
    'Added “$productName” to bag',
    onBag: onBag,
    belowSearchBar: true,
  );
}

void showGaiaBagUnavailable(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Keranjang mobile belum terhubung ke server.'),
    ),
  );
}
