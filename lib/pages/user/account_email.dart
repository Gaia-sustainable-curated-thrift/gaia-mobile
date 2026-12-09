import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/user_api.dart';
import '../../services/user_session.dart';
import 'user_page.dart';

class VerifyEmailPage extends StatelessWidget {
  const VerifyEmailPage({super.key});

  @override
  Widget build(BuildContext context) => const AccountEmailPage();
}

class AccountEmailPage extends StatefulWidget {
  const AccountEmailPage({super.key, this.resetPassword = false});

  final bool resetPassword;

  @override
  State<AccountEmailPage> createState() => _AccountEmailPageState();
}

class _AccountEmailPageState extends State<AccountEmailPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  Timer? _countdown;
  int _seconds = 0;
  bool _busy = false;
  bool _requested = false;
  String? _message;
  String? _error;
  Map<String, String> _fieldErrors = {};

  bool get _showCode => !widget.resetPassword || _requested;

  @override
  void dispose() {
    _countdown?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _countdown?.cancel();
    final end = DateTime.now().add(Duration(seconds: seconds));
    setState(() => _seconds = seconds);
    _countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      final milliseconds = end.difference(DateTime.now()).inMilliseconds;
      final remaining = milliseconds <= 0 ? 0 : (milliseconds / 1000).ceil();
      setState(() => _seconds = remaining);
      if (remaining == 0) timer.cancel();
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _fieldErrors = {};
      _message = null;
      _error = null;
    });
    try {
      await action();
    } on UserApiException catch (error) {
      if (!mounted) return;
      final errors = Map<String, String>.of(error.errors);
      final detail = errors.remove('detail');
      setState(() {
        _fieldErrors = errors;
        _error = detail ?? (errors.isEmpty ? error.message : null);
      });
      if (error.retryAfter case final seconds? when seconds > 0) {
        _startCooldown(seconds);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _send() {
    if (widget.resetPassword && !_showCode && !_form.currentState!.validate()) {
      return;
    }
    final api = UserScope.of(context).api;
    _run(() async {
      final response = await api.request(
        'POST',
        widget.resetPassword ? 'password/reset/code/' : 'verify/code/',
        widget.resetPassword ? {'email': _email.text.trim()} : null,
      );
      if (!mounted) return;
      setState(() {
        _requested = true;
        _message = response['detail']?.toString();
        _code.clear();
      });
      _startCooldown(60);
    });
  }

  void _confirm() {
    if (!_form.currentState!.validate()) return;
    final session = UserScope.of(context);
    _run(() async {
      if (widget.resetPassword) {
        await session.api.request('POST', 'password/reset/confirm/', {
          'email': _email.text.trim(),
          'code': _code.text.trim(),
          'new_password1': _password.text,
          'new_password2': _confirmation.text,
        });
      } else {
        await session.verifyEmail(_code.text.trim());
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.resetPassword
                ? 'Password diubah. Silakan masuk dengan password baru.'
                : 'Email berhasil diverifikasi.',
          ),
        ),
      );
      Navigator.of(context).pop();
    });
  }

  Widget _field(
    String field,
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    String? autofill,
    bool secret = false,
    String? Function(String?)? validate,
  }) => AccountField(
    label,
    controller: controller,
    enabled: !_busy,
    keyboardType: keyboardType,
    autofillHints: autofill == null ? null : [autofill],
    secret: secret,
    validator: validate,
    serverError: _fieldErrors[field],
    onChanged: (_) {
      if (_fieldErrors.containsKey(field)) {
        setState(() => _fieldErrors.remove(field));
      }
    },
  );

  @override
  Widget build(BuildContext context) {
    final title = widget.resetPassword ? 'Reset password' : 'Verifikasi email';
    final email = widget.resetPassword
        ? _email.text.trim()
        : UserScope.of(context).user?.text('email') ?? '';
    return UserPage(
      title: title,
      requiresLogin: !widget.resetPassword,
      children: [
        AccountPanel(
          children: [
            Text(
              _showCode
                  ? 'Masukkan kode enam digit dari email $email. Kode berlaku 15 menit.'
                  : 'Masukkan email akun untuk menerima kode reset password.',
            ),
            const SizedBox(height: 18),
            AutofillGroup(
              onDisposeAction: AutofillContextAction.cancel,
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_showCode)
                      _field(
                        'email',
                        'Email',
                        _email,
                        keyboardType: TextInputType.emailAddress,
                        autofill: AutofillHints.email,
                        validate: (value) => (value ?? '').trim().contains('@')
                            ? null
                            : 'Masukkan email yang valid.',
                      ),
                    if (_showCode)
                      _field(
                        'code',
                        'Kode email',
                        _code,
                        keyboardType: TextInputType.number,
                        autofill: AutofillHints.oneTimeCode,
                        validate: (value) =>
                            RegExp(r'^\d{6}$').hasMatch((value ?? '').trim())
                            ? null
                            : 'Masukkan enam digit dari email.',
                      ),
                    if (_showCode && widget.resetPassword) ...[
                      _field(
                        'new_password1',
                        'Password baru',
                        _password,
                        autofill: AutofillHints.newPassword,
                        secret: true,
                        validate: (value) => (value ?? '').isEmpty
                            ? 'Masukkan password baru.'
                            : null,
                      ),
                      _field(
                        'new_password2',
                        'Konfirmasi password baru',
                        _confirmation,
                        autofill: AutofillHints.newPassword,
                        secret: true,
                        validate: (value) => value == _password.text
                            ? null
                            : 'Konfirmasi password tidak sama.',
                      ),
                    ],
                    if (_message case final message?)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(message),
                      ),
                    if (_error case final error?)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          error,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (_busy) const LinearProgressIndicator(),
                    if (_showCode)
                      FilledButton(
                        onPressed: _busy ? null : _confirm,
                        child: Text(
                          widget.resetPassword
                              ? 'Simpan password baru'
                              : 'Verifikasi email',
                        ),
                      ),
                    OutlinedButton(
                      onPressed: _busy || _seconds > 0 ? null : _send,
                      child: Text(
                        _seconds > 0
                            ? 'Kirim ulang dalam $_seconds dtk'
                            : _requested
                            ? 'Kirim ulang kode'
                            : 'Kirim kode ke email',
                      ),
                    ),
                    if (widget.resetPassword && _requested)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () {
                                _countdown?.cancel();
                                setState(() {
                                  _requested = false;
                                  _seconds = 0;
                                  _fieldErrors = {};
                                  _message = null;
                                  _error = null;
                                  _code.clear();
                                  _password.clear();
                                  _confirmation.clear();
                                });
                              },
                        child: const Text('Pakai email lain'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
