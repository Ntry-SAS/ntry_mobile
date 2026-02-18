import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ntry_mobile/auth/auth_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user?.uid)
              .get(),
          builder: (context, snapshot) {
            if (snapshot.hasData && snapshot.data!.exists) {
              var data = snapshot.data!.data() as Map<String, dynamic>;
              return Text("Hello, ${data['first_name']}");
            }
            return const Text("Hello...");
          },
        ),
      ),
      endDrawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.person),
                title: const Text('Guest Management'),
                onTap: () {
                  Scaffold.of(context).closeEndDrawer();
                  context.push('/home/guests');
                },
              ),
              ListTile(
                leading: const Icon(Icons.event),
                title: const Text('Activity'),
                onTap: () {
                  Scaffold.of(context).closeEndDrawer();
                  context.push('/home/activity');
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text('Device Settings'),
                onTap: () {
                  Scaffold.of(context).closeEndDrawer();
                  context.push('/home/settings');
                },
              ),
              ListTile(
                leading: const Icon(Icons.account_circle),
                title: const Text('Profile'),
                onTap: () {
                  Scaffold.of(context).closeEndDrawer();
                  context.push('/home/profile');
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: () {
                  Scaffold.of(context).closeEndDrawer();
                  AuthService().signOut();
                },
              ),
            ],
          ),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Welcome to Ntry!"),
            FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user?.uid)
                  .get(),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  var data = snapshot.data!.data() as Map<String, dynamic>;
                  return Text("Role: ${data['role']}");
                }
                return const SizedBox();
              },
            ),
          ],
        ),
      ),
    );
  }
}
