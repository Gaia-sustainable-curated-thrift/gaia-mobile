import 'package:flutter/material.dart';

import '../../domain/entities/review.dart';

Future<String?> showReviewReplyDialog(BuildContext context, String reply) {
  var value = reply;
  final form = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Balasan seller'),
      content: Form(
        key: form,
        child: TextFormField(
          initialValue: reply,
          minLines: 2,
          maxLines: 4,
          maxLength: 1000,
          onChanged: (text) => value = text,
          validator: (text) => text == null || text.trim().isEmpty
              ? 'Tulis balasan terlebih dahulu.'
              : null,
          decoration: const InputDecoration(labelText: 'Balasan'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) {
              Navigator.pop(context, value.trim());
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}

typedef ReviewReportDraft = ({ReviewReportReason reason, String details});

Future<ReviewReportDraft?> showReviewReportDialog(BuildContext context) {
  var reason = ReviewReportReason.spam;
  var details = '';
  return showDialog<ReviewReportDraft>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Laporkan review'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<ReviewReportReason>(
              initialValue: reason,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Alasan'),
              onChanged: (value) {
                if (value != null) reason = value;
              },
              items: const [
                DropdownMenuItem(
                  value: ReviewReportReason.spam,
                  child: Text('Spam atau menyesatkan'),
                ),
                DropdownMenuItem(
                  value: ReviewReportReason.offensive,
                  child: Text('Bahasa menghina'),
                ),
                DropdownMenuItem(
                  value: ReviewReportReason.privacy,
                  child: Text('Informasi pribadi'),
                ),
                DropdownMenuItem(
                  value: ReviewReportReason.other,
                  child: Text('Lainnya'),
                ),
              ],
            ),
            TextField(
              onChanged: (value) => details = value,
              maxLength: 1000,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Keterangan opsional',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, (reason: reason, details: details.trim())),
          child: const Text('Kirim laporan'),
        ),
      ],
    ),
  );
}
