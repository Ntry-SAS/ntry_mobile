import 'package:flutter/material.dart';
import 'package:ntry_mobile/auth/auth_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = authServiceInstance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: Text("Hello, ${user?.displayName}"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => authServiceInstance.signOut(),
          ),
        ],
      ),
      body: const Center(child: Text("Welcome to Ntry!")),
    );
  }
}
