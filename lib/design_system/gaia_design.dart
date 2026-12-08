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
    fontWeight: FontWeight.w600,
  );
}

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
        wishlistButton ??
            IconButton(
              onPressed: onWishlist,
              tooltip: 'Wishlist',
              icon: const Icon(Icons.favorite_border),
            ),
        IconButton(
          onPressed: onBag,
          tooltip: 'Shopping bag',
          icon: const Icon(Icons.shopping_bag_outlined),
        ),
      ],
    ),
  );
}

/// Mobile product card: Figma product card component, with caller-supplied data.
class GaiaProductCard extends StatelessWidget {
  const GaiaProductCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.imageUrl,
    required this.onTap,
    required this.onAction,
    this.actionLabel = 'View item',
  });

  final String title;
  final String subtitle;
  final String price;
  final String? imageUrl;
  final VoidCallback onTap;
  final VoidCallback? onAction;
  final String actionLabel;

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

/// Show only after the server confirms that the product is in the bag.
void showGaiaAddedToBag(
  BuildContext context,
  String productName, {
  VoidCallback? onBag,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      backgroundColor: GaiaColors.greenLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      content: Row(
        children: [
          Expanded(
            child: Text(
              'Added “$productName” to bag',
              style: GaiaText.button.copyWith(color: GaiaColors.greenDark),
            ),
          ),
          IconButton(
            onPressed: onBag,
            tooltip: 'Shopping bag',
            padding: const EdgeInsets.all(4.8),
            constraints: const BoxConstraints(minWidth: 29, minHeight: 29),
            icon: const Icon(
              Icons.shopping_bag_outlined,
              size: 20,
              color: GaiaColors.greenDark,
            ),
          ),
        ],
      ),
    ),
  );
}

void showGaiaBagUnavailable(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Keranjang mobile belum terhubung ke server.'),
    ),
  );
}
