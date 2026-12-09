// Warna dan gaya teks dasar GAIA. Semua komponen lain memakai ini.

import 'package:flutter/material.dart';

/// Palet warna GAIA. Nama lain seperti `GaiaTheme.olive` hanyalah alias ke
/// warna-warna ini.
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

/// Gaya teks dasar: judul (CormorantGaramond), isi dan tombol
/// (PlusJakartaSans).
abstract final class GaiaText {
  static const heading = TextStyle(
    fontFamily: 'CormorantGaramond',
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
