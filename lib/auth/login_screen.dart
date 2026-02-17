import 'package:flutter/material.dart';
import 'package:ntry_mobile/auth/auth_service.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton.icon(
          onPressed: () => AuthService().signInWithGoogle(),
          icon: const Icon(Icons.login),
          label: const Text("Sign in with Google"),
        ),
      ),
    );
  }
}
