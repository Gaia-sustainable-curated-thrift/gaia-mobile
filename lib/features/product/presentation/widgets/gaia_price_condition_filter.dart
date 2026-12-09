import 'package:flutter/material.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../../domain/entities/product.dart';
import 'price_range_fields.dart';

/// Pilihan filter yang sedang aktif: rentang harga dan kondisi barang.
/// Nilai kosong (null / himpunan kosong) berarti "tidak dibatasi".
class GaiaPriceConditionValue {
  const GaiaPriceConditionValue({
    this.minimum,
    this.maximum,
    this.conditions = const {},
  });
  final int? minimum;
  final int? maximum;
  final Set<String> conditions;

  /// True kalau [product] lolos semua batas yang dipilih.
  bool allows(Product product) =>
      (minimum == null || product.price >= minimum!) &&
      (maximum == null || product.price <= maximum!) &&
      (conditions.isEmpty ||
          conditions.contains(product.condition.toLowerCase()));
}

/// Panel "Filters" untuk harga dan kondisi (halaman koleksi). Pilihan baru
/// berlaku setelah "Apply Filters" ditekan; saat itu [onChanged] dipanggil.
class GaiaPriceConditionFilter extends StatefulWidget {
  const GaiaPriceConditionFilter({super.key, required this.onChanged});
  final ValueChanged<GaiaPriceConditionValue> onChanged;

  @override
  State<GaiaPriceConditionFilter> createState() =>
      _GaiaPriceConditionFilterState();
}

class _GaiaPriceConditionFilterState extends State<GaiaPriceConditionFilter> {
  final _form = GlobalKey<FormState>();
  final _minimum = TextEditingController();
  final _maximum = TextEditingController();
  final _conditions = <String>{};
  bool _expanded = false;

  @override
  void dispose() {
    _minimum.dispose();
    _maximum.dispose();
    super.dispose();
  }

  // Kolom harga memakai titik ribuan ("1.250.000"), jadi titiknya dibuang dulu.
  int? _parse(String value) => int.tryParse(value.replaceAll('.', ''));

  void _toggleCondition(String condition) => setState(() {
    if (!_conditions.add(condition)) _conditions.remove(condition);
  });

  void _apply() {
    // Berhenti kalau ada kolom harga yang tidak valid (lihat validator di bawah).
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    widget.onChanged(
      GaiaPriceConditionValue(
        minimum: _parse(_minimum.text),
        maximum: _parse(_maximum.text),
        conditions: Set.unmodifiable(_conditions),
      ),
    );
    setState(() => _expanded = false);
  }

  void _clear() {
    _minimum.clear();
    _maximum.clear();
    setState(() => _conditions.clear());
    widget.onChanged(const GaiaPriceConditionValue());
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: GaiaCollapsiblePanel(
      title: 'Filters',
      expanded: _expanded,
      onToggle: () => setState(() => _expanded = !_expanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          Text('Price Range', style: GaiaText.body),
          const SizedBox(height: 8),
          PriceRangeFields(minimum: _minimum, maximum: _maximum),
          const SizedBox(height: 20),
          Text('Condition', style: GaiaText.body),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in const [
                ('Excellent', 'excellent'),
                ('Good', 'good'),
                ('Signs of wear', 'signs_of_wear'),
              ])
                SizedBox(
                  width: 145,
                  // Seluruh baris bisa ditekan, bukan hanya kotak centangnya.
                  child: InkWell(
                    onTap: () => _toggleCondition(option.$2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: _conditions.contains(option.$2),
                          onChanged: (_) => _toggleCondition(option.$2),
                          activeColor: GaiaColors.greenDark,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                        Expanded(
                          child: Text(
                            option.$1,
                            style: const TextStyle(
                              fontFamily: 'PlusJakartaSans',
                              fontSize: 12,
                              color: GaiaColors.greenDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          GaiaButton(label: 'Apply Filters', onPressed: _apply),
          TextButton(
            onPressed: _clear,
            child: const Text(
              'Clear all',
              style: TextStyle(color: GaiaColors.dark),
            ),
          ),
        ],
      ),
    ),
  );
}
