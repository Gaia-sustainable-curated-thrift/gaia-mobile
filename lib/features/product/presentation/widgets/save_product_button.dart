import 'package:flutter/material.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../../../user/data/user_session.dart';

/// Tombol simpan ke wishlist. Bisa berbentuk ikon hati kecil (di navbar)
/// atau tombol selebar layar ([fullWidth]).
class SaveProductButton extends StatefulWidget {
  const SaveProductButton({
    super.key,
    required this.productId,
    this.fullWidth = false,
    this.onSaved,
  });

  final int productId;
  final bool fullWidth;
  final VoidCallback? onSaved;

  @override
  State<SaveProductButton> createState() => _SaveProductButtonState();
}

class _SaveProductButtonState extends State<SaveProductButton> {
  bool _busy = false;
  bool _saved = false;

  Future<void> _save() async {
    final session = UserScope.maybeOf(context);
    if (session?.user == null) {
      _showMessage('Masuk melalui tab Akun untuk menyimpan produk.');
      return;
    }

    // Hatinya langsung terisi tanpa nunggu server. Kalau gagal, dikembalikan.
    setState(() {
      _busy = true;
      _saved = true;
    });
    try {
      await session!.api.request(
        'POST',
        'wishlist/products/${widget.productId}/',
      );
      if (!mounted) return;
      widget.onSaved?.call();
      _showMessage('Produk disimpan ke wishlist.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _saved = false);
      _showMessage('$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    if (widget.fullWidth) {
      return GaiaButton(
        label: _busy ? 'Saving...' : (_saved ? 'Saved' : 'Save to wishlist'),
        leadingIcon: _saved ? Icons.favorite : Icons.favorite_border,
        onPressed: _busy ? null : _save,
        backgroundColor: GaiaColors.green,
      );
    }
    return IconButton(
      tooltip: 'Simpan ke wishlist',
      onPressed: _busy ? null : _save,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        switchInCurve: Curves.elasticOut,
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          _saved ? Icons.favorite : Icons.favorite_border,
          key: ValueKey(_saved),
          color: _saved ? GaiaColors.red : null,
        ),
      ),
    );
  }
}
