import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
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
        final org = data?['organization'] as String?;

        return Scaffold(
          appBar: AppBar(
            title: Text(firstName.isEmpty ? 'Hello...' : 'Hello, $firstName'),
          ),
          endDrawer: Drawer(
            child: SafeArea(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.group_outlined),
                    title: const Text('Manage Users'),
                    onTap: () => _navigate('/admin-home/manage-users'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('Access Log'),
                    onTap: () => _navigate('/admin-home/access-log'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('Lock Management'),
                    onTap: () => _navigate('/admin-home/lock-management'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: const Text('Location Management'),
                    onTap: () => _navigate('/admin-home/location-management'),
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
                const SizedBox(height: 40),
                // Manage Users card with live pending badge
                if (org != null)
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .where('organization', isEqualTo: org)
                        .where('approvalStatus', isEqualTo: 'pending')
                        .snapshots(),
                    builder: (context, badgeSnapshot) {
                      final pendingCount =
                          badgeSnapshot.data?.docs.length ?? 0;
                      return _dashboardCard(
                        context,
                        title: 'Manage Users',
                        icon: Icons.group_outlined,
                        route: '/admin-home/manage-users',
                        badgeCount: pendingCount > 0 ? pendingCount : null,
                      );
                    },
                  )
                else
                  _dashboardCard(
                    context,
                    title: 'Manage Users',
                    icon: Icons.group_outlined,
                    route: '/admin-home/manage-users',
                  ),
                const SizedBox(height: 16),
                _dashboardCard(
                  context,
                  title: 'Lock Management',
                  icon: Icons.lock_outline,
                  route: '/admin-home/lock-management',
                ),
                const SizedBox(height: 16),
                _dashboardCard(
                  context,
                  title: 'Access Log',
                  icon: Icons.history,
                  route: '/admin-home/access-log',
                ),
                const SizedBox(height: 16),
                _dashboardCard(
                  context,
                  title: 'Location Management',
                  icon: Icons.location_on_outlined,
                  route: '/admin-home/location-management',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _dashboardCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String route,
    int? badgeCount,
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
            if (badgeCount != null) ...[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.error,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badgeCount',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.onError,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }
}
