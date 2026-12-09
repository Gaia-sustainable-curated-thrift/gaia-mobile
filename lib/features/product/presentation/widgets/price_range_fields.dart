import 'package:flutter/material.dart';

import '../../../../core/design_system/gaia_format.dart';
import '../../../../core/design_system/gaia_tokens.dart';

/// Dua kolom harga, "From" (minimum) dan "To" (maksimum). Dipakai di panel
/// filter halaman search dan halaman koleksi.
///
/// Harus berada di dalam `Form` karena validasinya dijalankan lewat Form.
class PriceRangeFields extends StatelessWidget {
  const PriceRangeFields({
    super.key,
    required this.minimum,
    required this.maximum,
  });

  final TextEditingController minimum;
  final TextEditingController maximum;

  // Kolom harga memakai titik ribuan ("1.250.000"), jadi titiknya dibuang dulu.
  int? _parse(String value) => int.tryParse(value.replaceAll('.', ''));

  @override
  Widget build(BuildContext context) => Row(
    // Rata atas: kalau satu kolom menampilkan pesan error di bawahnya, kotak
    // kedua tidak ikut bergeser.
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _field(minimum, 'From')),
      const SizedBox(width: 12),
      Expanded(child: _field(maximum, 'To')),
    ],
  );

  Widget _field(
    TextEditingController controller,
    String label,
  ) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [ThousandsFormatter()],
    validator: (value) {
      if (value != null && value.isNotEmpty && _parse(value) == null) {
        return 'Invalid price';
      }
      // Batas atas tidak boleh lebih kecil dari batas bawah. Dicek hanya
      // di kolom "To" supaya pesannya muncul sekali.
      final min = _parse(minimum.text);
      final max = _parse(maximum.text);
      if (controller == maximum && min != null && max != null && min > max) {
        return 'Must be at least the From price';
      }
      return null;
    },
    decoration: InputDecoration(
      // Label selalu tampil di atas kotak, jadi jelas mana "From" dan
      // "To" walaupun kolomnya sudah terisi.
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      prefixText: 'Rp ',
      filled: true,
      fillColor: GaiaColors.greenHover,
      errorMaxLines: 2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}
