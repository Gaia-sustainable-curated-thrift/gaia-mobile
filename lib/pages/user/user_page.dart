import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../design_system/gaia_design.dart';
import '../../services/user_session.dart';
import '../../theme/gaia_theme.dart';

class AccountHeading extends StatelessWidget {
  const AccountHeading(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
      fontFamily: 'CormorantGaramond',
      fontSize: 29,
      fontWeight: FontWeight.w600,
    ),
  );
}

class AccountPanel extends StatelessWidget {
  const AccountPanel({super.key, this.title, required this.children});
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [if (title != null) AccountHeading(title!), ...children],
      ),
    ),
  );
}

void openUserPage(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

class GaiaWebButton extends StatelessWidget {
  const GaiaWebButton({
    super.key,
    required this.path,
    required this.label,
    this.enabled = true,
  });

  final String path;
  final String label;
  final bool enabled;

  Future<void> _open(BuildContext context) async {
    final url = Uri.https('danar-iqbal-gaia.pws.cs.ui.ac.id', path);
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } on PlatformException {
      // Show the same feedback if the platform cannot open a browser.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Halaman Gaia tidak bisa dibuka. Coba lagi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: enabled ? () => _open(context) : null,
    icon: const Icon(Icons.open_in_new),
    label: Text(label),
  );
}

/// Shared scrollable layout for connected account screens.
class UserPage extends StatelessWidget {
  const UserPage({
    super.key,
    this.title,
    required this.children,
    this.requiresLogin = false,
  });

  final String? title;
  final List<Widget> children;
  final bool requiresLogin;

  @override
  Widget build(BuildContext context) {
    final signedIn = UserScope.of(context).user != null;
    final content = SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (requiresLogin && !signedIn) ...[
                const Text(
                  'Sesi berakhir. Masuk melalui tab Akun untuk melanjutkan.',
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
                  child: const Text('Kembali ke Akun'),
                ),
              ] else
                ...children,
              const GaiaBottomScrollSpace(),
            ],
          ),
        ),
      ),
    );
    if (title == null) return content;
    return Scaffold(
      appBar: AppBar(title: Text(title!)),
      body: content,
    );
  }
}

class AccountField extends StatefulWidget {
  const AccountField(
    this.label, {
    super.key,
    this.secret = false,
    this.keyboardType,
    this.enabled = true,
    this.controller,
    this.validator,
    this.serverError,
    this.onChanged,
    this.autofillHints,
    this.onSubmitted,
  });

  final String label;
  final bool secret;
  final TextInputType? keyboardType;
  final bool enabled;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final String? serverError;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AccountField> createState() => _AccountFieldState();
}

class _AccountFieldState extends State<AccountField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      forceErrorText: widget.serverError,
      onChanged: widget.onChanged,
      autofillHints: widget.autofillHints,
      onFieldSubmitted: widget.onSubmitted,
      enabled: widget.enabled,
      obscureText: widget.secret && !_show,
      autocorrect: !widget.secret,
      enableSuggestions: !widget.secret,
      keyboardType: widget.keyboardType,
      decoration: InputDecoration(
        labelText: widget.label,
        suffixIcon: widget.secret
            ? IconButton(
                tooltip: _show ? 'Sembunyikan password' : 'Lihat password',
                onPressed: widget.enabled
                    ? () => setState(() => _show = !_show)
                    : null,
                icon: Icon(
                  _show
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : null,
      ),
    ),
  );
}

class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.url, this.bytes, this.name = ''});

  final String url;
  final Uint8List? bytes;
  final String name;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => String.fromCharCode(word.runes.first).toUpperCase())
        .join();
    final placeholder = initials.isEmpty
        ? const Icon(Icons.person_outline, size: 32)
        : Text(
            initials,
            style: const TextStyle(
              fontFamily: 'CormorantGaramond',
              fontSize: 30,
              color: GaiaTheme.oliveDark,
            ),
          );
    final image = bytes != null
        ? Image.memory(
            bytes!,
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          )
        : url.isEmpty
        ? null
        : Image.network(
            url,
            width: 72,
            height: 72,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          );
    return CircleAvatar(
      radius: 34,
      backgroundColor: GaiaColors.greenActive,
      child: image == null ? placeholder : ClipOval(child: image),
    );
  }
}
