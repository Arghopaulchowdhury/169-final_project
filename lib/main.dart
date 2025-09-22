// lib/main.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// auth flow pages
import 'package:signinup/pages/sign_in.dart';
import 'package:signinup/pages/sign_up.dart';

// home shell
import 'package:signinup/pages/home_page.dart';

// (you can keep these routes too if you want direct links)
import 'package:signinup/pages/profile_page.dart';
import 'package:signinup/pages/note_page.dart';
import 'package:signinup/pages/market_wishlist_page.dart';
import 'package:signinup/pages/settings_page.dart';
import 'package:signinup/pages/order_history_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = 'https://letblsutuucxtyfkmluy.supabase.co';
  const supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxldGJsc3V0dXVjeHR5ZmttbHV5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTcyMzYxODAsImV4cCI6MjA3MjgxMjE4MH0.zPBRjjs17WCBankUGPCMNpUZaPVziMB_cDz1tdlHqLs';

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
    authOptions: const FlutterAuthClientOptions(
      autoRefreshToken: true, // keep only supported options for v2.10.0
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chandropath Manipuri Collection',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFFE42108)),
      initialRoute: '/signup',
      routes: {
        '/signin': (_) => const SignInPage(),
        '/signup': (_) => const SignUpPage(),
        '/home': (_)   => const HomePage(),

        // Optional direct routes (not required once Home exists)
        '/profile': (_) => const ProfilePage(),
        '/notes': (_) => const NotePage(),
        '/market': (_) => const MarketWishlistPage(),
        '/settings': (_) => const SettingsPage(),
        '/orders': (_) => const OrderHistoryPage(),
      },
    );
  }
}
