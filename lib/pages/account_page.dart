import 'package:flutter/material.dart';

import '../services/user_session.dart';

import 'user/account_forms.dart';
import 'user/account_sections.dart';
import 'user/user_page.dart';
import 'transaction_page.dart';
import 'review_page.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = UserScope.of(context).user;
    return UserPage(
      children: [
        UserAvatar(url: user?.text('avatar_url') ?? ''),
        const SizedBox(height: 16),
        Text(
          user == null ? 'Ruang preloved kamu' : 'Halo, ${user.displayName}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text('Kelola profil dan simpan barang favoritmu di Gaia.'),
        const SizedBox(height: 20),
        if (user == null)
          FilledButton(
            onPressed: () => openUserPage(context, const LoginPage()),
            child: const Text('Masuk'),
          ),
        if (user == null)
          OutlinedButton(
            onPressed: () => openUserPage(context, const RegisterPage()),
            child: const Text('Buat akun'),
          ),
        const SizedBox(height: 24),
        Text(
          user == null
              ? 'Masuk untuk mengelola akun dan wishlist.'
              : 'Akun Gaia kamu',
        ),
        const SizedBox(height: 8),
        if (user != null)
          Card(
            child: Column(
              children: [
                _menu(
                  context,
                  Icons.person_outline,
                  'Profil saya',
                  'Identitas dan informasi kontak',
                  const ProfilePage(),
                ),
                _menu(
                  context,
                  Icons.favorite_border,
                  'Wishlist',
                  'Koleksi produk favorit',
                  const WishlistPage(),
                ),
                _menu(
                  context,
                  Icons.security_outlined,
                  'Pengaturan akun',
                  'Email, password, dan keamanan',
                  const AccountSettingsPage(),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        ListTile(
          leading: const Icon(Icons.receipt_long_outlined),
          title: const Text('Transaksi'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(
                appBar: _ModuleAppBar(title: 'Transaksi GAIA'),
                body: TransactionPage(),
              ),
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.star_outline),
          title: const Text('Review & Rating'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(
                appBar: _ModuleAppBar(title: 'Review & Rating GAIA'),
                body: ReviewPage(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _menu(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Widget page,
  ) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => openUserPage(context, page),
    );
  }
}

class _ModuleAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ModuleAppBar({required this.title});
  final String title;
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
  @override
  Widget build(BuildContext context) => AppBar(title: Text(title));
}
