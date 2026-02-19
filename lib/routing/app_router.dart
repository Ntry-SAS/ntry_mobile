import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/screens/admin/access_log_screen.dart';
import 'package:ntry_mobile/screens/admin/lock_management_screen.dart';
import 'package:ntry_mobile/screens/admin/manage_users_screen.dart';
import 'package:ntry_mobile/screens/resident/activity_screen.dart';
import 'package:ntry_mobile/screens/admin/admin_home_screen.dart';
import 'package:ntry_mobile/screens/resident/device_settings_screen.dart';
import 'package:ntry_mobile/screens/resident/guest_management_screen.dart';
import 'package:ntry_mobile/screens/resident/home_screen.dart';
import 'package:ntry_mobile/screens/resident/login_screen.dart';
import 'package:ntry_mobile/screens/resident/onboarding_screen.dart';
import 'package:ntry_mobile/screens/resident/profile_screen.dart';
import 'package:ntry_mobile/screens/guest/guest_code_screen.dart';
import 'package:ntry_mobile/screens/guest/guest_qr_screen.dart';

GoRouter buildRouter(AuthService authService) {
  return GoRouter(
    refreshListenable: authService,
    initialLocation: '/login',
    redirect: (BuildContext context, GoRouterState state) {
      // Wait for the auth service to finish its first check.
      if (!authService.isInitialized) return null;

      final loggedIn = authService.isLoggedIn;
      final hasProfile = authService.hasProfile;
      final location = state.matchedLocation;
      final isAdmin = authService.isAdmin;
      final isResident = authService.isResident;

      // Not authenticated → force login.
      if (!loggedIn) {
        if (location == '/login' ||
            location.startsWith('/guest')) return null;
      return '/login';
      }

      // Authenticated but no profile → force onboarding.
      if (!hasProfile) {
        return location == '/onboarding' ? null : '/onboarding';
      }

      // Authenticated with profile → go home (unless already there).
      if (isAdmin) {
        // Block admin from resident routes
        if (location.startsWith('/home')) {
          return '/admin-home';
        }

        // If admin is on login/onboarding → send to admin home
        if (location == '/login' || location == '/onboarding') {
          return '/admin-home';
        }
      }

      if (!isAdmin) {
        // Block resident from admin routes
        if (location.startsWith('/admin-home')) {
          return 'home';
        }

        // If resident is on login/onboarding → send to home
        if (location == '/login' || location == '/onboarding') {
          return '/home';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/guest-code',
        builder: (context, state) => const GuestCodeScreen(),
      ),
      GoRoute(
        path: '/guest-qr',
        builder: (context, state) => const GuestQRScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'activity',
            builder: (context, state) => const ActivityScreen(),
          ),
          GoRoute(
            path: 'guests',
            builder: (context, state) => const GuestManagementScreen(),
          ),
          GoRoute(
            path: 'settings',
            builder: (context, state) => const DeviceSettingsScreen(),
          ),
          GoRoute(
            path: 'profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/admin-home',
        builder: (context, state) => const AdminHomeScreen(),
        routes: [
          GoRoute(
            path: 'manage-users',
            builder: (context, state) => const ManageUsersScreen(),
          ),
          GoRoute(
            path: 'access-log',
            builder: (context, state) => const AccessLogScreen(),
          ),
          GoRoute(
            path: 'lock-management',
            builder: (context, state) => const LockManagementScreen(),
          ),
        ]
      ),
    ],
  );
}
