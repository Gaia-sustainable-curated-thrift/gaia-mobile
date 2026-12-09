import 'package:flutter/material.dart';

import '../../../../core/design_system/gaia_tokens.dart';

/// Tampilan "tidak ada hasil" (sesuai desain Figma): ilustrasi dan satu
/// kalimat. Dipakai halaman search dan halaman koleksi.
class NoResults extends StatelessWidget {
  const NoResults({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 24, 8, 32),
    child: Column(
      children: [
        Image.asset('assets/home/search_empty.png', width: 158, height: 151),
        const SizedBox(height: 32),
        Text(
          message,
          textAlign: TextAlign.center,
          style: GaiaText.heading.copyWith(color: GaiaColors.green),
        ),
      ],
    ),
  );
}
