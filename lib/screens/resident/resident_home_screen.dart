import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ntry_mobile/auth/auth_service.dart';

class ResidentHomeScreen extends StatefulWidget {
  const ResidentHomeScreen({super.key});

  @override
  State<ResidentHomeScreen> createState() => _ResidentHomeScreenState();
}

class _ResidentHomeScreenState extends State<ResidentHomeScreen> {
  late final Future<Map<String, dynamic>?> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = _fetchUser();
  }

  Future<Map<String, dynamic>?> _fetchUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (!doc.exists) return null;
    return doc.data() as Map<String, dynamic>;
  }

  void _navigate(String route) {
    Navigator.of(context).pop(); // Close drawer first
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _userFuture,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final firstName = data?['first_name'] as String? ?? '';

        return Scaffold(
          appBar: AppBar(
            title: Text(firstName.isEmpty ? 'Hello...' : 'Hello, $firstName'),
          ),
          endDrawer: Drawer(
            child: SafeArea(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_add_outlined),
                    title: const Text('Guest Management'),
                    onTap: () => _navigate('/home/guests'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('Activity'),
                    onTap: () => _navigate('/home/activity'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined),
                    title: const Text('Device Settings'),
                    onTap: () => _navigate('/home/settings'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.account_circle_outlined),
                    title: const Text('Profile'),
                    onTap: () => _navigate('/profile'),
                  ),
                  const Spacer(),
                  ListTile(
                    leading: Icon(
                      Icons.logout,
                      color: Theme.of(context).colorScheme.primaryContainer,
                    ),
                    title: Text(
                      'Logout',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primaryContainer,
                      ),
                    ),
                    onTap: () => authServiceInstance.signOut(),
                  ),
                ],
              ),
            ),
          ),
          body: Center(child: const Text('Welcome to Ntry!')),
        );
      },
    );
  }
}
