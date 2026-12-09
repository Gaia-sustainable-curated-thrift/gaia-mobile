import 'package:flutter/material.dart';

/// Shared motion for the Product module: a plain horizontal slide page transition
/// and a stable Hero tag so a card's photo flies into the detail page.
const gaiaPageDuration = Duration(milliseconds: 300);

Route<T> gaiaPageRoute<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
  pageBuilder: (context, _, _) => builder(context),
  transitionDuration: gaiaPageDuration,
  reverseTransitionDuration: const Duration(milliseconds: 240),
  transitionsBuilder: (context, animation, _, child) => SlideTransition(
    position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(
      CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    ),
    child: child,
  ),
);

/// One tag per product: each Product page shows a product at most once.
Object productHeroTag(int productId) => 'gaia-product-image-$productId';

/// Wraps [child] in a [Hero] only when a tag is supplied.
Widget gaiaHero(Object? tag, Widget child) =>
    tag == null ? child : Hero(tag: tag, child: child);

/// Column count for product grids: 2 on phones, more on tablets.
int gaiaGridColumns(double width) => width >= 1000
    ? 4
    : width >= 700
    ? 3
    : 2;
