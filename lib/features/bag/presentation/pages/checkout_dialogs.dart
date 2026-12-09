import 'package:flutter/material.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../../../../core/design_system/gaia_format.dart';
import '../../../product/domain/entities/product.dart';

const _addressFields = [
  (
    key: 'recipient',
    label: 'Nama penerima',
    requiredMessage: 'Nama penerima wajib diisi',
  ),
  (key: 'phone', label: 'Nomor HP', requiredMessage: 'Nomor HP wajib diisi'),
  (
    key: 'address',
    label: 'Alamat lengkap',
    requiredMessage: 'Alamat wajib diisi',
  ),
  (key: 'city', label: 'Kota', requiredMessage: 'Kota wajib diisi'),
  (
    key: 'postal_code',
    label: 'Kode pos',
    requiredMessage: 'Kode pos wajib diisi',
  ),
  (key: 'country', label: 'Negara', requiredMessage: 'Negara wajib diisi'),
];

const _paymentLabels = {
  'bank_transfer': 'Bank Transfer',
  'e_wallet': 'E-Wallet',
  'cod': 'Cash on Delivery (COD)',
};

Future<Map<String, String>?> showCheckoutAddress(
  BuildContext context,
  Map<String, String> draft,
  Map<String, String> fieldErrors,
) {
  final form = GlobalKey<FormState>();
  final values = {
    'country': 'Indonesia',
    'payment_method': 'bank_transfer',
    ...draft,
  };
  final errors = Map.of(fieldErrors);

  return showDialog<Map<String, String>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, updateDialog) => AlertDialog(
        title: const Text('Alamat Pengiriman'),
        scrollable: true,
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final field in _addressFields)
                TextFormField(
                  key: ValueKey(field.key),
                  initialValue: values[field.key],
                  keyboardType: field.key == 'phone'
                      ? TextInputType.phone
                      : null,
                  decoration: InputDecoration(
                    labelText: field.label,
                    errorText: errors[field.key],
                  ),
                  onChanged: (value) {
                    values[field.key] = value.trim();
                    if (errors.containsKey(field.key)) {
                      updateDialog(() => errors.remove(field.key));
                    }
                  },
                  validator: (value) => value == null || value.trim().isEmpty
                      ? field.requiredMessage
                      : null,
                ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: values['payment_method'],
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Metode pembayaran',
                  errorText: errors['payment_method'],
                ),
                items: [
                  for (final option in _paymentLabels.entries)
                    DropdownMenuItem(
                      value: option.key,
                      child: Text(option.value),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  updateDialog(() {
                    values['payment_method'] = value;
                    errors.remove('payment_method');
                  });
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(context, values);
            },
            child: const Text('Lanjutkan Checkout'),
          ),
        ],
      ),
    ),
  );
}

Future<bool?> showCheckoutConfirmation(
  BuildContext context, {
  required List<Product> items,
  required Map<int, int> prices,
  required Map<String, String> address,
  String? priceNotice,
}) {
  final checkoutTotal = prices.values.fold(0, (sum, price) => sum + price);
  final paymentLabel = _paymentLabels[address['payment_method']] ?? '-';
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Konfirmasi Pesanan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (priceNotice != null) ...[
              Text(
                priceNotice,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: GaiaColors.red),
              ),
              const SizedBox(height: 12),
            ],
            const Text('Periksa kembali semua barang sebelum membuat pesanan:'),
            const SizedBox(height: 12),
            ...items.map(
              (product) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(product.title)),
                    const SizedBox(width: 12),
                    Text(formatRupiah(prices[product.id]!, space: true)),
                  ],
                ),
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total pembayaran'),
                Text(
                  formatRupiah(checkoutTotal, space: true),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Metode pembayaran: $paymentLabel'),
            const SizedBox(height: 8),
            Text('Penerima: ${address['recipient']}'),
            Text('Alamat: ${address['address']}, ${address['city']}'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Kembali'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Konfirmasi Pesanan'),
        ),
      ],
    ),
  );
}
