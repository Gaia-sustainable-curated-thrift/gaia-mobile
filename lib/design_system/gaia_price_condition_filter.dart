import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'gaia_design.dart';

class GaiaPriceConditionValue {
  const GaiaPriceConditionValue({
    this.minimum,
    this.maximum,
    this.conditions = const {},
  });
  final int? minimum;
  final int? maximum;
  final Set<String> conditions;
}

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

  int? _parse(String value) => int.tryParse(value.replaceAll('.', ''));

  void _apply() {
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
  Widget build(BuildContext context) => Container(
    padding: _expanded
        ? const EdgeInsets.all(20)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    decoration: BoxDecoration(
      color: const Color(0xFFF9F8F5),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: SizedBox(
              height: _expanded ? null : 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filters',
                    style: GaiaText.body.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: GaiaColors.greenDark,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const SizedBox(height: 20),
            Text('Price Range', style: GaiaText.body),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _priceField(_minimum, 'From')),
                const SizedBox(width: 12),
                Expanded(child: _priceField(_maximum, 'To')),
              ],
            ),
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
                    child: InkWell(
                      onTap: () => setState(() {
                        if (!_conditions.add(option.$2)) {
                          _conditions.remove(option.$2);
                        }
                      }),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: _conditions.contains(option.$2),
                            onChanged: (value) => setState(() {
                              if (value == true) {
                                _conditions.add(option.$2);
                              } else {
                                _conditions.remove(option.$2);
                              }
                            }),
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
        ],
      ),
    ),
  );

  Widget _priceField(
    TextEditingController controller,
    String hint,
  ) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.number,
    inputFormatters: [_ThousandsFormatter()],
    validator: (value) {
      if (value != null && value.isNotEmpty && _parse(value) == null) {
        return 'Invalid price';
      }
      final min = _parse(_minimum.text);
      final max = _parse(_maximum.text);
      if (controller == _maximum && min != null && max != null && min > max) {
        return 'Must be ≥ From';
      }
      return null;
    },
    decoration: InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: GaiaColors.greenHover,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}

class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final formatted = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    final end = newValue.selection.end.clamp(0, newValue.text.length);
    final before = newValue.text
        .substring(0, end)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;
    var offset = 0;
    var count = 0;
    while (offset < formatted.length && count < before) {
      if (formatted[offset] != '.') count++;
      offset++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
