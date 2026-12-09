// Umpan balik ke pengguna: dialog konfirmasi, toast, badge, dan indikator loading.

import 'dart:async';

import 'package:flutter/material.dart';

import 'gaia_buttons.dart';
import 'gaia_tokens.dart';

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
                // Tinggi 44, sama dengan GaiaButton di sebelahnya.
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: GaiaColors.greenDark,
                      side: const BorderSide(color: GaiaColors.greenDark),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(cancelLabel, style: GaiaText.button),
                  ),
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

/// Bulatan kecil berisi angka. Muncul dengan membesar, dan angkanya
/// "melompat" saat berubah. Tidak tampil kalau [count] 0.
class GaiaBadge extends StatelessWidget {
  const GaiaBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => AnimatedScale(
    scale: count > 0 ? 1 : 0,
    duration: const Duration(milliseconds: 200),
    curve: Curves.easeOutBack,
    child: Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: GaiaColors.red,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: GaiaColors.greenDark, width: 2),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Text(
          '$count',
          key: ValueKey(count),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      ),
    ),
  );
}

/// Indikator loading yang selalu di tengah dan selebar ruang yang tersedia,
/// jadi tidak menempel ke kiri walaupun induknya Column atau Row.
class GaiaLoading extends StatelessWidget {
  const GaiaLoading({super.key, this.padding = 32});

  final double padding;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: padding),
      child: const Center(
        child: CircularProgressIndicator(color: GaiaColors.green),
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
