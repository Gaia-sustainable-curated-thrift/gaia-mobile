// Kartu produk.

import 'package:flutter/material.dart';

import 'gaia_buttons.dart';
import 'gaia_tokens.dart';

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
    this.action,
  });

  final String title;
  final String subtitle;
  final String price;
  final String? imageUrl;
  final VoidCallback onTap;
  final VoidCallback? onAction;
  final String actionLabel;

  /// Pengganti tombol bawaan, misalnya BagToggleButton.
  final Widget? action;

  @override
  Widget build(BuildContext context) => GaiaPressable(
    scale: 0.97,
    child: Material(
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
                    action ??
                        GaiaButton(label: actionLabel, onPressed: onAction),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
