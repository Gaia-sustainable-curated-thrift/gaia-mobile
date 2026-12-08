import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../services/user_session.dart';
import 'user_page.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.returnToPrevious = false});
  final bool returnToPrevious;
  @override
  Widget build(BuildContext context) =>
      _AccountForm(_Mode.login, returnToPrevious: returnToPrevious);
}

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});
  @override
  Widget build(BuildContext context) => const _AccountForm(_Mode.register);
}

class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});
  @override
  Widget build(BuildContext context) => const _AccountForm(_Mode.edit);
}

class ResetPasswordPage extends StatelessWidget {
  const ResetPasswordPage({super.key});
  @override
  Widget build(BuildContext context) => const _AccountForm(_Mode.reset);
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

enum _Mode { login, register, edit, reset, password, delete }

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
  Uint8List? _avatarBytes;
  String? _avatarName;
  String? _photoError;
  bool _picking = false;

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
    _Mode.reset => 'Reset password',
    _Mode.password => 'Ganti password',
    _Mode.delete => 'Hapus akun',
  };

  String get _submitLabel => switch (widget.mode) {
    _Mode.register => 'Daftar',
    _Mode.edit => 'Simpan perubahan',
    _Mode.reset => 'Kirim tautan reset',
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
      _Mode.reset => [_field('email', 'Email')],
      _Mode.password => [
        _field('old_password', 'Password saat ini', secret: true),
        _field('new_password1', 'Password baru', secret: true),
        _field('new_password2', 'Konfirmasi password baru', secret: true),
      ],
      _Mode.delete => [
        _field('password', 'Password saat ini', secret: true),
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
    return null;
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (widget.mode == _Mode.delete && !_acknowledge) {
      setState(() => _error = 'Setujui penghapusan akun terlebih dahulu.');
      return;
    }
    final session = UserScope.of(context);
    final values = <String, dynamic>{
      for (final field in _fields)
        if (!(widget.mode == _Mode.edit && field.key == 'email'))
          field.key: field.secret
              ? _controllers[field.key]!.text
              : _controllers[field.key]!.text.trim(),
    };
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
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
          if (widget.returnToPrevious) {
            Navigator.of(context).pop();
          } else {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
          if (warning != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(warning)));
          }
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
          Navigator.of(context).pop();
        case _Mode.reset:
          final response = await session.api.request(
            'POST',
            'password/reset/',
            values,
          );
          if (!mounted) return;
          setState(() => _message = response['detail'] as String);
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
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return UserPage(
      title: _title,
      requiresLogin: [
        _Mode.edit,
        _Mode.password,
        _Mode.delete,
      ].contains(widget.mode),
      children: [
        if (widget.mode == _Mode.reset) ...[
          const Text(
            'Tautan pemulihan dikirim ke email akun. Buka tautan tersebut untuk memilih password baru.',
          ),
          const SizedBox(height: 20),
        ],
        if (widget.mode == _Mode.edit) ...[
          UserAvatar(
            url: UserScope.of(context).user?.text('avatar_url') ?? '',
            bytes: _avatarBytes,
          ),
          TextButton.icon(
            onPressed: _busy || _picking ? null : _pickAvatar,
            icon: const Icon(Icons.photo_outlined),
            label: const Text('Pilih foto profil'),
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
          Text(_photoError ?? 'JPG, PNG, atau WebP hingga 2 MB.'),
          const SizedBox(height: 20),
        ],
        if (widget.mode == _Mode.delete) ...[
          const Text(
            'Penghapusan akun bersifat permanen. Selesaikan pesanan pembelian dan penjualan terlebih dahulu.',
          ),
          const SizedBox(height: 20),
        ],
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final field in _fields)
                AccountField(
                  field.label,
                  controller: _controllers[field.key],
                  secret: field.secret,
                  enabled:
                      !_busy &&
                      !(widget.mode == _Mode.edit && field.key == 'email'),
                  keyboardType: field.key == 'email'
                      ? TextInputType.emailAddress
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
                onPressed: _busy || _picking ? null : _submit,
                child: Text(_busy ? 'Memproses...' : _submitLabel),
              ),
            ],
          ),
        ),
        if (widget.mode == _Mode.login) ...[
          GaiaWebButton(
            enabled: !_busy,
            path: '/accounts/google/login/',
            label: 'Masuk dengan Google di web',
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => openUserPage(context, const ResetPasswordPage()),
            child: const Text('Lupa password?'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => openUserPage(context, const RegisterPage()),
            child: const Text('Belum punya akun? Daftar'),
          ),
        ],
      ],
    );
  }
}
