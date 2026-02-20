import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';

class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  Stream<DocumentSnapshot>? _userStream;
  bool _redirected = false;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _userStream = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots();
    }
  }

  void _handleSnapshot(DocumentSnapshot snapshot) {
    if (_redirected || !snapshot.exists) return;
    final data = snapshot.data() as Map<String, dynamic>;
    final status = data['approvalStatus'] as String?;
    if (status == 'approved') {
      _redirected = true;
      // refreshProfile triggers notifyListeners → router re-evaluates and redirects
      authServiceInstance.refreshProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: StreamBuilder<DocumentSnapshot>(
        stream: _userStream,
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data!.exists) {
            // Schedule the side-effect after the current frame
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => _handleSnapshot(snapshot.data!),
            );
          }

          final data = snapshot.data?.data() as Map<String, dynamic>?;
          final org = data?['organization'] as String? ?? '—';
          final role = data?['role'] as String? ?? '—';
          final status = data?['approvalStatus'] as String? ?? 'pending';
          final isDenied = status == 'denied';

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isDenied
                        ? Icons.cancel_outlined
                        : Icons.hourglass_top_rounded,
                    size: 64,
                    color: isDenied ? colors.error : colors.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    isDenied ? 'Request Denied' : 'Pending Approval',
                    style: GoogleFonts.inter(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isDenied
                        ? 'Your request was denied. Please contact your organization\'s administrator for assistance.'
                        : 'Your request is pending approval.\nAn admin at your organization will review your request.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),
                  _infoRow('Organization', org, colors),
                  const SizedBox(height: 8),
                  _infoRow('Role', role, colors),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => authServiceInstance.signOut(),
                      child: const Text('Sign Out'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _infoRow(String label, String value, ColorScheme colors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '$label: ',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: colors.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
