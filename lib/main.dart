import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'pages/product_home_page.dart';
import 'pages/chat_page.dart';
import 'pages/account_page.dart';
import 'pages/user/account_sections.dart';
import 'pages/product_listing_page.dart';
import 'design_system/gaia_design.dart';
import 'services/user_session.dart';
import 'services/bag_service.dart';
import 'pages/bag_actions.dart';
import 'theme/gaia_theme.dart';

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
  final _listingKey = GlobalKey<ProductListingPageState>();

  @override
  void initState() {
    super.initState();
    _session.restore();
  }

  @override
  void dispose() {
    _bag.dispose();
    _session.dispose();
    _selected.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return UserScope(
      session: _session,
      child: BagScope(
        bag: _bag,
        child: MaterialApp(
          title: 'GAIA Mobile',
          navigatorKey: _navigatorKey,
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
                onTap: (index) async {
                  final navigator = _navigatorKey.currentState;
                  if (navigator == null) return;
                  if (index == 3) {
                    openShoppingBag(navigator.context);
                    return;
                  }
                  if (_selected.value == 2 && index != 2) {
                    final leave =
                        await _listingKey.currentState?.confirmLeave() ?? true;
                    if (!leave || !mounted) return;
                  }
                  navigator.popUntil((route) => route.isFirst);
                  _selected.value = index;
                },
              ),
            ),
          ),
          home: MainPage(selected: _selected, listingKey: _listingKey),
        ),
      ),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key, required this.selected, required this.listingKey});
  final ValueNotifier<int> selected;
  final GlobalKey<ProductListingPageState> listingKey;

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: widget.selected,
    builder: (context, selected, _) => Scaffold(
      appBar: selected == 1 || selected == 4
          ? AppBar(
              leading: IconButton(
                tooltip: 'Back',
                onPressed: () => widget.selected.value = 0,
                icon: const Icon(Icons.arrow_back),
              ),
              title: Text(selected == 1 ? 'Chat GAIA' : 'Akun GAIA'),
            )
          : null,
      body: switch (selected) {
        1 => const ChatPage(),
        2 => ProductListingPage(
          key: widget.listingKey,
          onBack: () => widget.selected.value = 0,
        ),
        4 => const AccountPage(),
        _ => ProductHomePage(
          onWishlist: () => openWishlist(context),
          onBag: () => openShoppingBag(context),
        ),
      },
    ),
  );
}
