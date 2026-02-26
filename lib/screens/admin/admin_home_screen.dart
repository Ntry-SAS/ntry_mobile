import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/user_helper.dart';

class AdminHomeScreen extends StatelessWidget {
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
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDashboardGridCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String route,
    int? badgeCount,
  }) {
    final colors = Theme.of(context).colorScheme;
    
    return InkWell(
      onTap: () => _navigate(route),
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: colors.primary),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentActivitySection(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    
    // Dummy activity data
    final activities = [
      {
        'initial': 'E',
        'name': 'Eli Manning',
        'type': 'bluetooth',
        'time': '8:47 AM',
        'status': 'online',
      },
      {
        'initial': 'G',
        'name': 'Guest - Sarah',
        'type': 'qr',
        'time': '7:17 AM',
        'status': 'online',
      },
      {
        'initial': 'E',
        'name': 'Eli Manning',
        'type': 'manual',
        'time': '5:17 AM',
        'status': 'online',
      },
      {
        'initial': 'U',
        'name': 'Unknown Device',
        'type': 'bluetooth',
        'time': '4:17 AM',
        'status': 'offline',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Activity',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            GestureDetector(
              onTap: () => _navigate('/admin-home/access-log'),
              child: Text(
                'View All',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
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