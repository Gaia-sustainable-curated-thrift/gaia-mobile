import 'package:flutter/material.dart';

import 'pages/product_home_page.dart';
import 'pages/transaction_page.dart';
import 'pages/chat_page.dart';
import 'pages/account_page.dart';
import 'pages/review_page.dart';
import 'services/user_session.dart';
import 'services/bag_service.dart';
import 'pages/bag_actions.dart';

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
  late final BagService _bag = BagService(_session);

  @override
  void dispose() {
    _bag.dispose();
    _session.dispose();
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
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
            useMaterial3: true,
          ),
          home: const MainPage(),
        ),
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
      appBar: _selectedIndex == 0
          ? null
          : AppBar(
              title: Text(_titles[_selectedIndex]),
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
      body: [
        ProductHomePage(
          onWishlist: () => _onItemTapped(3),
          onBag: () => openShoppingBag(context),
        ),
        const TransactionPage(),
        const ChatPage(),
        const AccountPage(),
        const ReviewPage(),
      ][_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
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
