import 'package:flutter/material.dart';

import 'pages/product_page.dart';
import 'pages/transaction_page.dart';
import 'pages/chat_page.dart';
import 'pages/account_page.dart';
import 'pages/review_page.dart';
import 'services/user_session.dart';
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
  final UserSession _session = UserSession();

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return UserScope(
      session: _session,
      child: MaterialApp(
        title: 'GAIA Mobile',
        debugShowCheckedModeBanner: false,
        theme: GaiaTheme.light,
        home: const MainPage(),
      ),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    ProductPage(),
    TransactionPage(),
    ChatPage(),
    AccountPage(),
    ReviewPage(),
  ];

  final List<String> _titles = const [
    'Produk GAIA',
    'Transaksi GAIA',
    'Chat GAIA',
    'Akun GAIA',
    'Review & Rating GAIA',
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/branding/gaia-emblem.png',
              width: 36,
              height: 36,
            ),
            const SizedBox(width: 12),
            const Text(
              'GAIA',
              style: TextStyle(
                fontFamily: 'CormorantGaramond',
                fontSize: 30,
                color: GaiaTheme.oliveDark,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                _titles[_selectedIndex].replaceAll(' GAIA', ''),
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag_outlined),
            label: 'Produk',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Transaksi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Akun',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.star_outline),
            label: 'Review',
          ),
        ],
      ),
    );
  }
}
