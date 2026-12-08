import 'package:flutter/material.dart';

import '../design_system/gaia_design.dart';
import '../models/product.dart';
import '../services/bag_service.dart';
import 'shopping_bag_page.dart';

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

Future<void> addProductToBag(BuildContext context, Product product) async {
  final bag = BagScope.maybeOf(context);
  if (bag == null) {
    showGaiaBagUnavailable(context);
    return;
  }
  try {
    await bag.add(product);
    if (!context.mounted) return;
    showGaiaAddedToBag(
      context,
      product.title,
      onBag: () => openShoppingBag(context),
    );
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$error')));
  }
}
