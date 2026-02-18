import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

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
                title: const Text('Manage Users'),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/admin-home/manage-users');
                },
              ),
              ListTile(
                leading: const Icon(Icons.event),
                title: const Text('Access Log'),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/admin-home/access-log');
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings),
                title: const Text('Lock Managament'),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/admin-home/lock-management');
                },
              ),
              ListTile(
                leading: const Icon(Icons.account_circle),
                title: const Text('Profile'),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/home/profile');
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Logout'),
                onTap: () {
                  Navigator.of(context).pop();
                  AuthService().signOut();
                },
              ),
            ],
          ),
        ),
      ),
      
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32),

            Text(
              'Admin Dashboard',
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),

            FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user?.uid)
                  .get(),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.exists) {
                  var data = snapshot.data!.data() as Map<String, dynamic>;
                  return Text(
                    "Role: ${data['role']}",
                    style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                  );
                }
                return const SizedBox();
              },
            ),

            const SizedBox(height: 40),

            _dashboardCard(
              context,
              title: "Manage Users",
              icon: Icons.group,
              route: '/admin-home/manage-users',
            ),
            const SizedBox(height: 16),

            _dashboardCard(
              context,
              title: "Lock Management",
              icon: Icons.lock_outline,
              route: '/admin-home/lock-management',
            ),
            const SizedBox(height: 16),

            _dashboardCard(
              context,
              title: "Access Log",
              icon: Icons.history,
              route: '/admin-home/access-log',
            ),
          ],
        ),
      ),
    );
  }

  // ───────── Dashboard Card Helper ─────────
  Widget _dashboardCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String route,
  }) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.push(route),
      child: Ink(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outline),
        ),
        child: Row(
          children: [
            Icon(icon, size: 28, color: colors.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }
}
