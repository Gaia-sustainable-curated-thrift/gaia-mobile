import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/routing/gaia_routes.dart';

import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../data/user_session.dart';
import 'account_email.dart';
import '../../data/user_api.dart';
import '../../data/gaia_google_sign_in.dart';
import 'google_web_button_stub.dart'
    if (dart.library.js_interop) 'package:google_sign_in_web/web_only.dart'
    as google_web;
import 'user_page.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.returnToPrevious = false});
  final bool returnToPrevious;
  @override
  Widget build(BuildContext context) =>
      _AccountForm(_Mode.login, returnToPrevious: returnToPrevious);
}

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key, this.returnToPrevious = false});
  final bool returnToPrevious;
  @override
  Widget build(BuildContext context) =>
      _AccountForm(_Mode.register, returnToPrevious: returnToPrevious);
}

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});
  @override
  Widget build(BuildContext context) => const _AccountForm(_Mode.edit);
}

class ResetPasswordPage extends StatelessWidget {
  const ResetPasswordPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const AccountEmailPage(resetPassword: true);
}

class ChangePasswordPage extends StatelessWidget {
  const ChangePasswordPage({super.key});
  @override
  Widget build(BuildContext context) => const _AccountForm(_Mode.password);
}

class DeleteAccountPage extends StatelessWidget {
  const DeleteAccountPage({super.key});
  @override
  Widget build(BuildContext context) => const _AccountForm(_Mode.delete);
}

enum _Mode { login, register, edit, password, delete }

typedef _Field = ({String key, String label, bool secret});
_Field _field(String key, String label, {bool secret = false}) =>
    (key: key, label: label, secret: secret);

class _AccountForm extends StatefulWidget {
  const _AccountForm(this.mode, {this.returnToPrevious = false});
  final _Mode mode;
  final bool returnToPrevious;
  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final _form = GlobalKey<FormState>();
  late final List<_Field> _fields;
  late final Map<String, TextEditingController> _controllers;
  bool _initialized = false;
  bool _busy = false;
  bool _acknowledge = false;
  String? _error;
  String? _message;
  final _fieldErrors = <String, String>{};
  Uint8List? _avatarBytes;
  String? _avatarName;
  String? _photoError;
  bool _picking = false;
  bool get _allowsGoogle =>
      widget.mode == _Mode.login || widget.mode == _Mode.register;
  Future<void>? _googleWebSetup;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _googleEvents;

  Future<void> _pickAvatar() async {
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (photo == null || !mounted) return;
      if (!RegExp(
            r'\.(jpe?g|png|webp)$',
            caseSensitive: false,
          ).hasMatch(photo.name) ||
          await photo.length() > 2 * 1024 * 1024) {
        if (mounted) {
          setState(
            () => _photoError = 'Pilih foto JPG, PNG, atau WebP maksimal 2 MB.',
          );
        }
        return;
      }
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      setState(() {
        _avatarBytes = bytes;
        _avatarName = photo.name;
      });
    } on PlatformException {
      if (mounted) setState(() => _photoError = 'Galeri tidak bisa dibuka.');
    } on Exception {
      if (mounted) setState(() => _photoError = 'Foto tidak bisa dibaca.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  String get _title => switch (widget.mode) {
    _Mode.login => 'Masuk',
    _Mode.register => 'Buat akun',
    _Mode.edit => 'Edit profil',
    _Mode.password => 'Ganti password',
    _Mode.delete => 'Hapus akun',
  };

  String get _submitLabel => switch (widget.mode) {
    _Mode.register => 'Daftar',
    _Mode.edit => 'Simpan perubahan',
    _ => _title,
  };

  @override
  void initState() {
    super.initState();
    _fields = switch (widget.mode) {
      _Mode.login => [
        _field('username', 'Email atau username'),
        _field('password', 'Password', secret: true),
      ],
      _Mode.register => [
        _field('full_name', 'Nama lengkap'),
        _field('email', 'Email'),
        _field('password1', 'Password', secret: true),
        _field('password2', 'Konfirmasi password', secret: true),
      ],
      _Mode.edit => [
        _field('full_name', 'Nama lengkap'),
        _field('username', 'Username'),
        _field('email', 'Email (tidak dapat diubah)'),
        _field('phone', 'Nomor telepon'),
        _field('city', 'Kota'),
        _field('country', 'Negara'),
      ],
      _Mode.password => [
        _field('old_password', 'Password saat ini', secret: true),
        _field('new_password1', 'Password baru', secret: true),
        _field('new_password2', 'Konfirmasi password baru', secret: true),
      ],
      _Mode.delete => [
        _field('password', 'Password saat ini', secret: true),
        _field('code', 'Kode email'),
        _field('confirmation', 'Ketik DELETE'),
      ],
    };
    _controllers = {
      for (final field in _fields) field.key: TextEditingController(),
    };
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      if (kIsWeb && _allowsGoogle) {
        _googleWebSetup = _prepareGoogleForWeb();
      }
      if (widget.mode == _Mode.edit) {
        final user = UserScope.of(context).user;
        for (final entry in _controllers.entries) {
          entry.value.text = user?.text(entry.key) ?? '';
        }
      }
    }
  }

  @override
  void dispose() {
    _googleEvents?.cancel();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _validate(_Field field, String? value) {
    if (field.key == 'email' && widget.mode == _Mode.edit) return null;
    if (value == null || value.trim().isEmpty) {
      return '${field.label} wajib diisi.';
    }
    if (field.key == 'email' &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
      return 'Masukkan alamat email yang valid.';
    }
    if (field.key == 'password2' && value != _controllers['password1']!.text ||
        field.key == 'new_password2' &&
            value != _controllers['new_password1']!.text) {
      return 'Konfirmasi password tidak sama.';
    }
    if (field.key == 'confirmation' && value != 'DELETE') {
      return 'Ketik DELETE persis.';
    }
    if (field.key == 'code' && !RegExp(r'^[0-9]{6}$').hasMatch(value.trim())) {
      return 'Masukkan 6 digit kode dari email.';
    }
    return null;
  }

  List<String>? _autofillHints(String key) => switch (key) {
    'username' when widget.mode == _Mode.login => [AutofillHints.username],
    'email' when widget.mode != _Mode.edit => [AutofillHints.email],
    'full_name' when widget.mode == _Mode.register => [AutofillHints.name],
    'password' when widget.mode == _Mode.login => [AutofillHints.password],
    'code' => [AutofillHints.oneTimeCode],
    'password1' ||
    'password2' ||
    'new_password1' ||
    'new_password2' => [AutofillHints.newPassword],
    _ => null,
  };

  Iterable<_Field> _visibleFields(bool hasPassword) => _fields.where(
    (field) =>
        widget.mode != _Mode.delete ||
        (hasPassword ? field.key != 'code' : field.key != 'password'),
  );

  void _finishSignIn([String? warning]) {
    if (warning != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(warning)));
    }
    final navigator = Navigator.of(context);
    final router = GoRouter.maybeOf(context);
    if (!navigator.canPop() && router != null) {
      router.go(GaiaRoutes.home);
    } else if (!widget.returnToPrevious) {
      navigator.popUntil((route) => route.isFirst);
    } else if (widget.mode == _Mode.register) {
      navigator.pop(true);
    } else {
      navigator.pop();
    }
  }

  Future<void> _prepareGoogleForWeb() async {
    final signIn = await GaiaGoogleSignIn.initialize(UserScope.of(context).api);
    if (!mounted) return;
    _googleEvents = signIn.authenticationEvents.listen(
      (event) {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        if (event is GoogleSignInAuthenticationEventSignIn) {
          final token = event.user.authentication.idToken;
          if (token == null) {
            setState(() => _error = 'Google tidak mengirim ID token.');
          } else {
            unawaited(_googleSignIn(webToken: token));
          }
        }
      },
      onError: (Object error) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          setState(() => _error = 'Login Google gagal. Coba lagi.');
        }
      },
    );
  }

  Widget _googleButton() {
    if (!kIsWeb) {
      return OutlinedButton(
        onPressed: _busy ? null : _googleSignIn,
        child: Text(
          widget.mode == _Mode.register
              ? 'Daftar dengan Google'
              : 'Masuk dengan Google',
        ),
      );
    }
    return FutureBuilder<void>(
      future: _googleWebSetup,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return OutlinedButton(
            onPressed: _busy
                ? null
                : () {
                    setState(() => _googleWebSetup = _prepareGoogleForWeb());
                  },
            child: const Text('Masuk dengan Google · coba lagi'),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const OutlinedButton(
            onPressed: null,
            child: Text('Memuat login Google…'),
          );
        }
        return IgnorePointer(
          ignoring: _busy,
          child: Center(child: google_web.renderButton()),
        );
      },
    );
  }

  Future<void> _googleSignIn({String? webToken}) async {
    if (_busy) return;
    final session = UserScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      final token = webToken ?? await GaiaGoogleSignIn.idToken(session.api);
      if (!mounted) return;
      if (token == null) {
        setState(() => _message = 'Login Google belum selesai. Coba lagi.');
        return;
      }
      await session.authenticate('google', {'id_token': token});
      if (mounted) _finishSignIn();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendDeletionCode() async {
    if (_busy) return;
    final session = UserScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
      _fieldErrors.remove('code');
    });
    try {
      final result = await session.api.request('POST', 'me/deletion-code/');
      if (mounted) {
        setState(
          () => _message =
              result['detail'] as String? ??
              'Cek email untuk kode penghapusan.',
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (widget.mode == _Mode.delete && !_acknowledge) {
      setState(() => _error = 'Setujui penghapusan akun terlebih dahulu.');
      return;
    }
    final session = UserScope.of(context);
    final values = <String, dynamic>{
      if (widget.mode == _Mode.register) 'verification_delivery': 'code',
      for (final field in _visibleFields(session.user?.hasPassword != false))
        if (!(widget.mode == _Mode.edit && field.key == 'email'))
          field.key: field.secret
              ? _controllers[field.key]!.text
              : _controllers[field.key]!.text.trim(),
    };
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
      _fieldErrors.clear();
      if (widget.mode == _Mode.edit) _photoError = null;
    });
    try {
      switch (widget.mode) {
        case _Mode.login:
        case _Mode.register:
          final warning = await session.authenticate(
            widget.mode == _Mode.login ? 'login' : 'register',
            values,
          );
          if (!mounted) return;
          TextInput.finishAutofillContext();
          _finishSignIn(warning);
        case _Mode.edit:
          final bytes = _avatarBytes;
          await session.saveProfile(
            values,
            avatar: bytes == null
                ? null
                : http.MultipartFile.fromBytes(
                    'avatar',
                    bytes,
                    filename: _avatarName,
                  ),
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Perubahan profil disimpan.')),
          );
          Navigator.of(context).pop();
        case _Mode.password:
          await session.api.request('POST', 'password/change/', values);
          session.clear();
          if (!mounted) return;
          Navigator.of(context).popUntil((route) => route.isFirst);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Password diubah. Silakan masuk kembali.'),
            ),
          );
        case _Mode.delete:
          await session.api.request('DELETE', 'me/', {
            ...values,
            'acknowledge': _acknowledge,
          });
          session.clear();
          if (!mounted) return;
          Navigator.of(context).popUntil((route) => route.isFirst);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Akun berhasil dihapus.')),
          );
      }
    } on UserApiException catch (error) {
      if (!mounted) return;
      setState(() {
        for (final field in _fields) {
          final message = error.errors[field.key];
          if (message != null) _fieldErrors[field.key] = message;
        }
        if (widget.mode == _Mode.edit) _photoError = error.errors['avatar'];
        _error =
            error.errors['detail'] ??
            error.errors['__all__'] ??
            error.errors['non_field_errors'] ??
            (_fieldErrors.isEmpty && _photoError == null
                ? error.message
                : null);
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = UserScope.of(context).user;
    final needsDeletionCode =
        widget.mode == _Mode.delete && user?.hasPassword == false;
    return UserPage(
      title: _title,
      requiresLogin: [
        _Mode.edit,
        _Mode.password,
        _Mode.delete,
      ].contains(widget.mode),
      children: [
        AccountPanel(
          title: switch (widget.mode) {
            _Mode.login => 'Selamat datang kembali',
            _Mode.register => 'Daftar akun Gaia',
            _Mode.edit => 'Informasi pribadi',
            _ => null,
          },
          children: [
            if ([_Mode.login, _Mode.register, _Mode.edit].contains(widget.mode))
              const SizedBox(height: 16),
            if (widget.mode == _Mode.edit) ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      UserAvatar(
                        url:
                            UserScope.of(context).user?.text('avatar_url') ??
                            '',
                        name: UserScope.of(context).user?.displayName ?? '',
                        bytes: _avatarBytes,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextButton(
                              onPressed: _busy || _picking ? null : _pickAvatar,
                              child: const Text('Pilih foto profil'),
                            ),
                            Text(
                              _photoError ?? 'JPG, PNG, atau WebP hingga 2 MB.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (_avatarBytes != null)
                              TextButton(
                                onPressed: _busy || _picking
                                    ? null
                                    : () => setState(() {
                                        _avatarBytes = null;
                                        _avatarName = null;
                                        _photoError = null;
                                      }),
                                child: const Text('Batalkan pilihan foto'),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (widget.mode == _Mode.delete) ...[
              const Text(
                'Penghapusan akun bersifat permanen. Selesaikan pesanan pembelian dan penjualan terlebih dahulu.',
              ),
              const SizedBox(height: 20),
            ],
            if (needsDeletionCode) ...[
              Text(
                user!.emailVerified
                    ? 'Kode hapus akun akan dikirim ke ${user.text('email')}.'
                    : 'Verifikasi email di pengaturan sebelum menghapus akun.',
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: !_busy && user.emailVerified
                    ? _sendDeletionCode
                    : null,
                child: const Text('Kirim kode ke email'),
              ),
              const SizedBox(height: 16),
            ],
            AutofillGroup(
              onDisposeAction: AutofillContextAction.cancel,
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final field in _visibleFields(
                      user?.hasPassword != false,
                    ))
                      AccountField(
                        field.label,
                        controller: _controllers[field.key],
                        secret: field.secret,
                        serverError: _fieldErrors[field.key],
                        autofillHints: _autofillHints(field.key),
                        onChanged: (_) {
                          if (_fieldErrors.containsKey(field.key)) {
                            setState(() => _fieldErrors.remove(field.key));
                          }
                        },
                        onSubmitted:
                            field == _fields.last && widget.mode != _Mode.delete
                            ? (_) => _submit()
                            : null,
                        enabled:
                            !_busy &&
                            !(widget.mode == _Mode.edit &&
                                field.key == 'email'),
                        keyboardType: field.key == 'email'
                            ? TextInputType.emailAddress
                            : field.key == 'code'
                            ? TextInputType.number
                            : field.key == 'phone'
                            ? TextInputType.phone
                            : null,
                        validator: (value) => _validate(field, value),
                      ),
                    if (widget.mode == _Mode.delete)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Saya memahami akun dan data terkait akan dihapus permanen.',
                        ),
                        value: _acknowledge,
                        onChanged: _busy
                            ? null
                            : (value) =>
                                  setState(() => _acknowledge = value ?? false),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (_message != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(_message!),
                      ),
                    FilledButton(
                      onPressed:
                          _busy ||
                              _picking ||
                              (needsDeletionCode && !user!.emailVerified)
                          ? null
                          : _submit,
                      child: Text(_busy ? 'Memproses...' : _submitLabel),
                    ),
                  ],
                ),
              ),
            ),
            if (_allowsGoogle && GaiaGoogleSignIn.supported) ...[
              const SizedBox(height: 12),
              _googleButton(),
            ],
            if (widget.mode == _Mode.login) ...[
              TextButton(
                onPressed: _busy
                    ? null
                    : () => openUserPage(context, const ResetPasswordPage()),
                child: const Text('Lupa password?'),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () async {
                        if (widget.returnToPrevious) {
                          final registered = await context.push<bool>(
                            GaiaRoutes.register,
                            extra: true,
                          );
                          if (context.mounted && registered == true) {
                            Navigator.of(context).pop();
                          }
                        } else {
                          openUserPage(context, const RegisterPage());
                        }
                      },
                child: const Text('Belum punya akun? Daftar'),
              ),
            ],
            if (widget.mode == _Mode.edit)
              TextButton(
                onPressed: _busy || _picking
                    ? null
                    : () => Navigator.of(context).pop(),
                child: const Text('Batal'),
              ),
          ],
        ),
      ],
    );
  }
}
