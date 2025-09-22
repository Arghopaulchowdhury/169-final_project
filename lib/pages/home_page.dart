import 'package:flutter/material.dart';

// tabs
import 'package:signinup/pages/profile_page.dart';
import 'package:signinup/pages/market_wishlist_page.dart';
import 'package:signinup/pages/order_history_page.dart';
import 'package:signinup/pages/note_page.dart';
import 'package:signinup/pages/settings_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  final _pages = const [
    ProfilePage(),
    MarketWishlistPage(),
    OrderHistoryPage(),
    NotePage(),
    SettingsPage(),
  ];

  final _titles = const [
    'Profile',
    'Market & Wishlist',
    'Order History',
    'Notes',
    'Settings',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
          NavigationDestination(icon: Icon(Icons.trending_up), selectedIcon: Icon(Icons.show_chart), label: 'Market'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.sticky_note_2_outlined), selectedIcon: Icon(Icons.sticky_note_2), label: 'Notes'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
