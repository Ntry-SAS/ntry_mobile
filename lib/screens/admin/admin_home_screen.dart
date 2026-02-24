import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/user_helper.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  void _navigate(BuildContext context, String route) {
    Navigator.of(context).pop(); // Close drawer first
    context.push(route);
  }

  @override
  Widget build(BuildContext context) {
    final firstName = authServiceInstance.firstName ?? '';
    final org = authServiceInstance.organization;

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
                onTap: () => _navigate(context, '/admin-home/manage-users'),
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Access Log'),
                onTap: () => _navigate(context, '/admin-home/access-log'),
              ),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Lock Management'),
                onTap: () => _navigate(context, '/admin-home/lock-management'),
              ),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Location Management'),
                onTap: () =>
                    _navigate(context, '/admin-home/location-management'),
              ),
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: const Text('Profile'),
                onTap: () => _navigate(context, '/profile'),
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
              StreamBuilder(
                stream: UserHelper().streamUsersByOrg(
                  org,
                  approvalStatus: 'pending',
                ),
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
