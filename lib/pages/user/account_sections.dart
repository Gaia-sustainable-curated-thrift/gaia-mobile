import 'package:flutter/material.dart';

import '../../theme/gaia_theme.dart';
import '../../models/wishlist_item.dart';
import '../../services/product_api.dart';
import '../../services/user_session.dart';
import '../product_page.dart';
import 'account_forms.dart';
import 'account_activity.dart';
import 'user_page.dart';

Future<void> openWishlist(BuildContext context) async {
  final session = UserScope.of(context);
  if (session.user == null) {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const LoginPage(returnToPrevious: true),
      ),
    );
  }
  if (context.mounted && session.user != null) {
    openUserPage(context, const WishlistPage());
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Future<void>? _request;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (UserScope.of(context).user != null) {
      _request ??= UserScope.of(context).refreshProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = UserScope.of(context);
    final user = session.user;
    return UserPage(
      title: 'Profil saya',
      requiresLogin: true,
      children: [
        FutureBuilder<void>(
          future: _request,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Column(
                children: [
                  Text(snapshot.error.toString()),
                  OutlinedButton(
                    onPressed: () =>
                        setState(() => _request = session.refreshProfile()),
                    child: const Text('Coba lagi'),
                  ),
                ],
              );
            }
            if (user == null) return const SizedBox.shrink();
            final username = user.text('username');
            final location = [
              user.text('city'),
              user.text('country'),
            ].where((part) => part.isNotEmpty).join(', ');
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AccountPanel(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: GaiaTheme.soft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              UserAvatar(
                                url: user.text('avatar_url'),
                                name: user.displayName,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AccountHeading(user.displayName),
                                    if (username.isNotEmpty) Text('@$username'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: () =>
                                openUserPage(context, const EditProfilePage()),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Edit profil'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(
                          user.emailVerified
                              ? Icons.verified_outlined
                              : Icons.mail_outline,
                          color: GaiaTheme.oliveDark,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            user.emailVerified
                                ? 'Email terverifikasi'
                                : 'Email belum terverifikasi',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AccountPanel(
                  title: 'Informasi pribadi',
                  children: [
                    for (final entry in const {
                      'full_name': 'Nama lengkap',
                      'username': 'Username',
                      'email': 'Email',
                      'phone': 'Nomor telepon',
                    }.entries) ...[
                      const Divider(height: 20),
                      Text(
                        entry.value,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.text(entry.key).isEmpty
                            ? 'Belum diisi'
                            : user.text(entry.key),
                      ),
                    ],
                    const Divider(height: 20),
                    Text(location.isEmpty ? 'Lokasi belum diisi' : location),
                  ],
                ),
                const SizedBox(height: 16),
                AccountPanel(
                  title: 'Aktivitas saya',
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.checkroom_outlined),
                      title: const Text('Produk saya'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          openUserPage(context, const MyListingsPage()),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: const Text('Pesanan'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          openUserPage(context, const AccountOrdersPage()),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.favorite_border),
                      title: const Text('Wishlist'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => openUserPage(context, const WishlistPage()),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});
  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  Future<WishlistResult>? _request;
  int _page = 1;
  bool _busy = false;
  String? _error;
  int? _undoId;
  String? _token;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = UserScope.of(context);
    if (session.api.token != _token) {
      _token = session.api.token;
      _page = 1;
      _undoId = null;
      _error = null;
      _request = _token == null ? null : session.api.fetchWishlist(_page);
    }
  }

  void _load([int? page]) {
    final api = UserScope.of(context).api;
    setState(() {
      _page = page ?? _page;
      _error = null;
      _request = api.fetchWishlist(_page);
    });
  }

  Future<void> _mutate(int id, {bool restore = false}) async {
    if (_busy) return;
    final api = UserScope.of(context).api;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final token = api.token;
      if (restore) {
        await api.restoreFavorite(id);
      } else {
        await api.removeFavorite(id);
      }
      if (!mounted || api.token != token) return;
      setState(() => _undoId = restore ? null : id);
      _load(1);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openProduct(String slug) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = ProductApi();
      final products = await api.fetchProducts();
      if (!mounted) return;
      final product = products.where((item) => item.slug == slug).firstOrNull;
      if (product == null) {
        setState(() => _error = 'Produk ini sudah tidak tersedia di katalog.');
        return;
      }
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ProductDetailPage(product: product, api: api),
        ),
      );
      if (mounted && _token != null) _load(1);
    } catch (_) {
      if (mounted) setState(() => _error = 'Detail produk belum bisa dimuat.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => UserPage(
    title: 'Wishlist',
    requiresLogin: true,
    children: [
      if (_error != null) Text(_error!),
      if (_undoId != null)
        OutlinedButton(
          onPressed: _busy ? null : () => _mutate(_undoId!, restore: true),
          child: const Text('Urungkan penghapusan terakhir'),
        ),
      FutureBuilder<WishlistResult>(
        future: _request,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Column(
              children: [
                Text(snapshot.error.toString()),
                OutlinedButton(
                  onPressed: () => _load(1),
                  child: const Text('Coba lagi'),
                ),
              ],
            );
          }
          final data = snapshot.data;
          final rows = data?.items ?? [];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (rows.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    '${data!.total} produk tersimpan',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              if (rows.isEmpty)
                const AccountPanel(
                  title: 'Belum ada favorit',
                  children: [
                    Text(
                      'Simpan produk dari katalog untuk melihatnya lagi di sini.',
                    ),
                  ],
                ),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AccountPanel(
                    children: [
                      Row(
                        children: [
                          _WishlistPhoto(url: row.imageUrl),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  row.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (row.condition.isNotEmpty)
                                  Text(row.condition),
                                Text(
                                  row.formattedPrice,
                                  style: const TextStyle(
                                    color: GaiaTheme.oliveDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (row.productKey case final String slug
                                    when slug.isNotEmpty)
                                  TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _openProduct(slug),
                                    child: const Text('Lihat produk'),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hapus ${row.title}',
                            color: GaiaTheme.wine,
                            icon: const Icon(Icons.favorite),
                            onPressed: _busy ? null : () => _mutate(row.id),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: _busy ? null : () => _load(),
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang wishlist'),
              ),
              if (data?.hasPrevious == true || data?.hasNext == true)
                Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton(
                      onPressed: !_busy && data?.hasPrevious == true
                          ? () => _load(_page - 1)
                          : null,
                      child: const Text('Sebelumnya'),
                    ),
                    Text('Halaman $_page'),
                    TextButton(
                      onPressed: !_busy && data?.hasNext == true
                          ? () => _load(_page + 1)
                          : null,
                      child: const Text('Berikutnya'),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    ],
  );
}

class _WishlistPhoto extends StatelessWidget {
  const _WishlistPhoto({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const placeholder = Icon(Icons.checkroom_outlined);
    final imageUrl = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: SizedBox.square(
          dimension: 72,
          child: imageUrl == null || imageUrl.isEmpty
              ? placeholder
              : Image.network(
                  imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => placeholder,
                ),
        ),
      ),
    );
  }
}

class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({super.key});
  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  bool _busy = false;
  String? _message;

  Future<void> _run(Future<void> Function(UserSession) action) async {
    final session = UserScope.of(context);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action(session);
    } catch (error) {
      if (mounted) setState(() => _message = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari Gaia?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await _run((session) async {
      await session.logout();
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = UserScope.of(context).user;
    return UserPage(
      title: 'Pengaturan akun',
      requiresLogin: true,
      children: [
        AccountPanel(
          title: 'Keamanan akun',
          children: [
            const Divider(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.mail_outline),
              title: Text(user?.text('email') ?? ''),
              subtitle: Text(
                user?.emailVerified == true
                    ? 'Email terverifikasi'
                    : 'Email belum terverifikasi',
              ),
            ),
            if (user?.emailVerified != true) ...[
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _run((session) async {
                        final result = await session.api.request(
                          'POST',
                          'verify/resend/',
                        );
                        if (mounted) {
                          setState(() => _message = result['detail'] as String);
                        }
                      }),
                child: const Text('Kirim ulang verifikasi'),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _run((session) => session.refreshProfile()),
                child: const Text('Perbarui status email'),
              ),
            ],
            const Divider(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline),
              title: Text(
                user?.hasPassword == true
                    ? 'Ganti password'
                    : 'Login eksternal',
              ),
              trailing: user?.hasPassword == true
                  ? const Icon(Icons.chevron_right)
                  : null,
              onTap: _busy || user?.hasPassword != true
                  ? null
                  : () => openUserPage(context, const ChangePasswordPage()),
            ),
            const Divider(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline),
              title: const Text('Sesi aktif'),
              subtitle: Text(user?.displayName ?? ''),
            ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(_message!),
              ),
            if (_busy) const LinearProgressIndicator(),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _busy ? null : _logout,
              child: const Text('Keluar'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AccountPanel(
          title: 'Hapus akun',
          children: [
            const SizedBox(height: 8),
            const Text('Akun dan data terkait akan dihapus permanen.'),
            const SizedBox(height: 14),
            if (user?.hasPassword == true)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: GaiaTheme.wine,
                  side: const BorderSide(color: GaiaTheme.wine),
                ),
                onPressed: _busy
                    ? null
                    : () => openUserPage(context, const DeleteAccountPage()),
                child: const Text('Hapus akun'),
              )
            else
              GaiaWebButton(
                enabled: !_busy,
                path: '/accounts/delete/',
                label: 'Lanjutkan di web',
              ),
          ],
        ),
      ],
    );
  }
}
