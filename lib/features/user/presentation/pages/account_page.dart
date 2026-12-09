import 'package:flutter/material.dart';

import '../../../../core/design_system/gaia_design.dart';
import '../../data/user_session.dart';
import '../../../review/presentation/pages/review_page.dart';
import 'account_activity.dart';
import 'account_email.dart';
import 'account_forms.dart';
import 'account_sections.dart';
import 'user_page.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = UserScope.of(context);
    if (session.restoring) {
      return const Center(child: CircularProgressIndicator());
    }
    final user = session.user;
    final text = Theme.of(context).textTheme;
    return UserPage(
      children: [
        if (user == null)
          AccountPanel(
            children: [
              Image.asset(
                'assets/branding/gaia-emblem.png',
                alignment: Alignment.centerLeft,
                height: 54,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: 14),
              const AccountHeading('Akun Gaia'),
              const SizedBox(height: 6),
              const Text(
                'Masuk untuk mengelola profil, pesanan, dan wishlist.',
              ),
              const SizedBox(height: 18),
              if (session.restoreFailed)
                TextButton(
                  onPressed: session.restore,
                  child: const Text('Coba muat sesi sebelumnya'),
                ),
              FilledButton(
                onPressed: () => openUserPage(context, const LoginPage()),
                child: const Text('Masuk'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => openUserPage(context, const RegisterPage()),
                child: const Text('Buat akun'),
              ),
            ],
          )
        else ...[
          AccountPanel(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: GaiaColors.greenLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      UserAvatar(
                        url: user.text('avatar_url'),
                        name: user.displayName,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AccountHeading('Halo, ${user.displayName}'),
                            if (user.text('email').isNotEmpty)
                              Text(user.text('email'), style: text.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (!user.emailVerified)
                TextButton.icon(
                  onPressed: () =>
                      openUserPage(context, const VerifyEmailPage()),
                  icon: const Icon(Icons.mail_outline),
                  label: const Text('Verifikasi email'),
                ),
              _entry(
                context,
                Icons.person_outline,
                'Profil saya',
                const ProfilePage(),
              ),
              const Divider(height: 1),
              _entry(
                context,
                Icons.favorite_border,
                'Wishlist',
                const WishlistPage(),
              ),
              const Divider(height: 1),
              _entry(
                context,
                Icons.shield_outlined,
                'Pengaturan akun',
                const AccountSettingsPage(),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        AccountPanel(
          children: [
            if (user != null) ...[
              _entry(
                context,
                Icons.checkroom_outlined,
                'Produk saya',
                const MyListingsPage(),
              ),
              const Divider(height: 1),
            ],
            _entry(
              context,
              Icons.receipt_long_outlined,
              'Transaksi',
              const AccountOrdersPage(),
            ),
            const Divider(height: 1),
            _entry(
              context,
              Icons.star_outline,
              'Review & Rating',
              const _ReviewsPage(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _entry(
    BuildContext context,
    IconData icon,
    String label,
    Widget page,
  ) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    leading: Icon(icon, color: GaiaColors.greenDark),
    title: Text(label),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => openUserPage(context, page),
  );
}

class _ReviewsPage extends StatelessWidget {
  const _ReviewsPage();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Review & Rating GAIA')),
    body: const ReviewPage(),
  );
}
