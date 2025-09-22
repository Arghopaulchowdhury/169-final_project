// lib/pages/profile_page.dart
import 'package:flutter/material.dart';
import 'package:signinup/authentication/auth.dart';
import 'package:signinup/pages/note_page.dart'; // <-- import NotePage

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final authService = Auth();

  void logOut() async {
    await authService.signOut();
  }

  void goToNotes() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        actions: [
          // 👉 Note page এ যাওয়ার জন্য Icon
          IconButton(
            onPressed: goToNotes,
            icon: const Icon(Icons.note),
            tooltip: "Go to Notes",
          ),

          // 👉 Logout icon
          IconButton(
            onPressed: logOut,
            icon: const Icon(Icons.logout),
            tooltip: "Logout",
          ),
        ],
      ),
      body: const Center(
        child: Text(
          "Welcome to Profile Page",
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
