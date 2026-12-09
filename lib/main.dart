import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app_router.dart';
import 'features/product/presentation/pages/product_home_page.dart';
import 'features/chat/presentation/pages/chat_page.dart';
import 'features/user/presentation/pages/account_page.dart';
import 'features/product/presentation/pages/product_listing_page.dart';
import 'core/design_system/gaia_design.dart';
import 'features/user/data/user_session.dart';
import 'features/bag/presentation/state/bag_service.dart';
import 'features/bag/presentation/widgets/bag_actions.dart';
import 'core/theme/gaia_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final UserSession _session = UserSession(
    storage: switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS when !kIsWeb => const FlutterSecureStorage(
        iOptions: IOSOptions(
          accessibility: KeychainAccessibility.first_unlock_this_device,
        ),
      ),
      _ => null,
    },
  );
  late final BagService _bag = BagService(_session);
  final _navigatorKey = GlobalKey<NavigatorState>();
  final ValueNotifier<int> _selected = ValueNotifier(0);
  final _homeScroll = ScrollController();

  // Semua halaman terdaftar di app_router.dart; "/" adalah halaman utama bertab.
  late final _router = buildGaiaRouter(
    navigatorKey: _navigatorKey,
    home: (_) => MainPage(selected: _selected, homeScroll: _homeScroll),
  );

  @override
  void initState() {
    super.initState();
    _session.restore();
  }

  @override
  void dispose() {
    _bag.dispose();
    _session.dispose();
    _router.dispose();
    _homeScroll.dispose();
    _selected.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return UserScope(
      session: _session,
      child: BagScope(
        bag: _bag,
        child: MaterialApp.router(
          title: 'GAIA Mobile',
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
          theme: GaiaTheme.light,
          builder: (context, child) => Scaffold(
            backgroundColor: GaiaColors.greenLight,
            extendBody: true,
            body: child ?? const SizedBox.shrink(),
            bottomNavigationBar: ValueListenableBuilder<int>(
              valueListenable: _selected,
              builder: (context, selected, _) => GaiaBottomNavigation(
                selected: selected,
                bagCount: BagScope.maybeOf(context)?.count ?? 0,
                onTap: (index) async {
                  final navigator = _navigatorKey.currentState;
                  if (navigator == null) return;
                  if (index == 3) {
                    openShoppingBag(navigator.context);
                    return;
                  }
                  if (_selected.value == 2 && index != 2) {
                    final leave =
                        await ProductListingPageState.current?.confirmLeave() ??
                        true;
                    if (!leave || !mounted) return;
                  }
                  // Home ditekan saat sudah di Home (tanpa halaman lain di atasnya):
                  // gulung ke paling atas.
                  if (index == 0 &&
                      _selected.value == 0 &&
                      !navigator.canPop()) {
                    if (_homeScroll.hasClients) {
                      _homeScroll.animateTo(
                        0,
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                      );
                    }
                    return;
                  }
                  navigator.popUntil((route) => route.isFirst);
                  _selected.value = index;
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key, required this.selected, required this.homeScroll});
  final ValueNotifier<int> selected;
  final ScrollController homeScroll;

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  static const _duration = Duration(milliseconds: 280);

  // Home dibuat sekali dan tetap hidup di belakang tab lain, jadi kembali ke
  // Home tidak memuat ulang produk (tidak ada spinner lagi).
  // RepaintBoundary: saat tab bergeser di atasnya, Home tidak digambar ulang.
  late final Widget _home = RepaintBoundary(
    child: ProductHomePage(
      onBag: () => openShoppingBag(context),
      scrollController: widget.homeScroll,
    ),
  );

  // Arah geser: +1 kalau pindah ke tab bernomor lebih besar (masuk dari
  // kanan), -1 kalau ke yang lebih kecil (masuk dari kiri).
  int _direction = 1;
  int _lastSelected = 0;

  @override
  void initState() {
    super.initState();
    widget.selected.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    final now = widget.selected.value;
    _direction = now >= _lastSelected ? 1 : -1;
    _lastSelected = now;
  }

  @override
  void dispose() {
    widget.selected.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: widget.selected,
    builder: (context, selected, _) {
      final onHome = selected == 0;
      return Scaffold(
        body: Stack(
          children: [
            // Home diam di bawah. Tab lain menggeser menutupinya, atau
            // bergeser pergi dan menampakkannya lagi.
            IgnorePointer(
              ignoring: !onHome,
              child: TickerMode(enabled: onHome, child: _home),
            ),
            // Hanya transformasi (geser), tanpa transparansi: tidak ada
            // bayangan ganda dan tidak butuh buffer gambar tambahan.
            AnimatedSwitcher(
              duration: _duration,
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.expand,
                children: [...previous, ?current],
              ),
              transitionBuilder: _slide(_direction),
              child: onHome
                  ? const SizedBox.shrink(key: ValueKey('home'))
                  : KeyedSubtree(
                      key: ValueKey(selected),
                      child: _otherTab(context, selected),
                    ),
            ),
          ],
        ),
      );
    },
  );

  AnimatedSwitcherTransitionBuilder _slide(int direction) =>
      (child, animation) => SlideTransition(
        position: Tween(
          begin: Offset(0.3 * direction, 0),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      );

  /// Isi tab selain Home. Dibuat opaque supaya tidak tembus ke Home selama
  /// crossfade. AppBar ikut di dalam isi tab (bukan di Scaffold), jadi tidak
  /// ada loncatan layout saat tab berganti.
  Widget _otherTab(BuildContext context, int selected) => RepaintBoundary(
    child: ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: switch (selected) {
        1 => _withAppBar(context, 'Chat GAIA', const ChatPage()),
        2 => ProductListingPage(onBack: () => widget.selected.value = 0),
        _ => _withAppBar(context, 'Akun GAIA', const AccountPage()),
      },
    ),
  );

  Widget _withAppBar(BuildContext context, String title, Widget page) => Column(
    children: [
      SizedBox(
        height: kToolbarHeight + MediaQuery.paddingOf(context).top,
        child: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            onPressed: () => widget.selected.value = 0,
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(title),
        ),
      ),
      Expanded(child: page),
    ],
  );
}
