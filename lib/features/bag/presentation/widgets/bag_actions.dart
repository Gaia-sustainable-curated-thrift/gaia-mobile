import 'package:flutter/material.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../../../product/domain/entities/product.dart';
import '../state/bag_service.dart';
import '../pages/shopping_bag_page.dart';

final _openBagRoutes = Expando<ModalBottomSheetRoute<void>>();

void openShoppingBag(BuildContext context) {
  final navigator = Navigator.of(context);
  final active = _openBagRoutes[navigator];
  if (active != null && active.isActive) {
    if (active.isCurrent) navigator.pop();
    return;
  }
  final route = ModalBottomSheetRoute<void>(
    builder: (_) => const ShoppingBagPage(),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    modalBarrierColor: Colors.black54,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  );
  _openBagRoutes[navigator] = route;
  navigator.push(route).whenComplete(() {
    if (identical(_openBagRoutes[navigator], route)) {
      _openBagRoutes[navigator] = null;
    }
  });
}

bool isInBag(BuildContext context, Product product) =>
    BagScope.maybeOf(context)?.contains(product.id) ?? false;

/// Toast muncul langsung tanpa nunggu server, lalu ditarik lagi kalau server
/// menolak. Mengembalikan true kalau produknya memang masuk (atau sudah ada).
Future<bool> addProductToBag(BuildContext context, Product product) async {
  final bag = BagScope.maybeOf(context);
  if (bag == null) {
    showGaiaBagUnavailable(context);
    return false;
  }
  if (bag.contains(product.id)) {
    showGaiaBagToast(
      context,
      '“${product.title}” sudah ada di bag',
      onBag: () => openShoppingBag(context),
      belowSearchBar: true,
    );
    return true;
  }
  final withdraw = showGaiaAddedToBag(
    context,
    product.title,
    onBag: () => openShoppingBag(context),
  );
  try {
    await bag.add(product);
    return true;
  } catch (error) {
    withdraw();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
    return false;
  }
}

/// Dipakai tombol "In bag": menekannya lagi mengeluarkan produk dari bag.
/// Sama seperti menambah, toast muncul dulu dan ditarik kalau server menolak.
Future<bool> removeProductFromBag(BuildContext context, Product product) async {
  final bag = BagScope.maybeOf(context);
  if (bag == null) return false;
  final withdraw = showGaiaBagToast(
    context,
    'Removed “${product.title}” from bag',
    belowSearchBar: true,
    actionLabel: 'Undo',
    onAction: () => addProductToBag(context, product),
  );
  try {
    await bag.remove(product);
    return true;
  } catch (error) {
    withdraw();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
    return false;
  }
}

/// Tombol bag untuk satu produk. Tampilannya murni mengikuti isi bag:
/// belum ada -> "Add to bag" (merah), sudah ada -> "In bag" (hijau).
/// Menekannya menambah atau mengeluarkan produk, tergantung keadaan itu.
class BagToggleButton extends StatelessWidget {
  const BagToggleButton({super.key, required this.product, this.leadingIcon});

  final Product product;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final inBag = isInBag(context, product);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      // Lebar mengikuti induknya, sama seperti GaiaButton biasa.
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.center,
        fit: StackFit.passthrough,
        children: [...previous, ?current],
      ),
      child: GaiaButton(
        key: ValueKey(inBag),
        label: inBag ? 'In bag' : 'Add to bag',
        leadingIcon: inBag ? Icons.check : leadingIcon,
        backgroundColor: inBag ? GaiaColors.green : GaiaColors.red,
        onPressed: () => inBag
            ? removeProductFromBag(context, product)
            : addProductToBag(context, product),
      ),
    );
  }
}
