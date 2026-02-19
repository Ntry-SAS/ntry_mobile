import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  bool _isLoading = false;
  int _roleIndex = 0; // 0 = Resident, 1 = Admin
  String? _selectedOrganization;
  final List<String> _organizations = ['CBU'];
  bool _ownDevice = false;
  final _formKey = GlobalKey<FormState>();

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final user = FirebaseAuth.instance.currentUser;
      await FirebaseFirestore.instance.collection('users').doc(user?.uid).set({
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'email': user?.email,
        'createdAt': FieldValue.serverTimestamp(),
        'hasCompletedOnboarding': true,
        'role': _roleIndex == 0 ? 'resident' : 'admin',
        'organization': _selectedOrganization,
      });
      await authServiceInstance.refreshProfile();
      if (mounted) router.go('/home');
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text("Error saving profile: $e")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Complete Your Profile",
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'First name is required'
                          : null,
                      controller: _firstNameController,
                      decoration: const InputDecoration(hintText: 'First Name'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Last name is required'
                          : null,
                      controller: _lastNameController,
                      decoration: const InputDecoration(hintText: 'Last Name'),
                    ),
                  ),
                ],
              ),
              if (!_ownDevice) ...[
                const SizedBox(height: 10),
                _buildRoleSelector(Theme.of(context).colorScheme),
                if (_roleIndex == 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      "You will need to be approved to be registered as an admin.",
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),

                DropdownButtonFormField<String>(
                  initialValue: _selectedOrganization,
                  decoration: const InputDecoration(
                    hintText: 'Select Organization',
                    prefixIcon: Icon(Icons.business_outlined, size: 20),
                  ),
                  items: _organizations.map((String org) {
                    return DropdownMenuItem<String>(
                      value: org,
                      child: Text(org, style: GoogleFonts.inter(fontSize: 14)),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedOrganization = newValue;
                    });
                  },
                  // Simple validation to make sure they pick one
                  validator: (value) =>
                      _ownDevice ? null : value == null ? 'Please select an organization' : null,
                ),
              ],
              if (_roleIndex == 0)
                CheckboxListTile(
                  value: _ownDevice,
                  onChanged: (bool? value) {
                    setState(() {
                      _ownDevice = value ?? false;
                      _roleIndex = 0;
                      _selectedOrganization = _ownDevice ? "Individual" : null;
                    });
                  },
                  title: Text(
                    "I have my own personal Ntry device",
                    style: GoogleFonts.inter(fontSize: 14),
                  ),
                  controlAffinity: ListTileControlAffinity
                      .leading, // Moves checkbox to the left
                  contentPadding: EdgeInsets
                      .zero, // Removes default padding to align with textfields
                  activeColor: Theme.of(context).colorScheme.primary,
                ),

              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: _isLoading ? null : _saveProfile,
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text("Finish"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Role Selector Widget ───────────────────────────────────────────
  Widget _buildRoleSelector(ColorScheme colors) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        children: [
          _roleOption(colors, 'Resident', 0),
          _roleOption(colors, 'Admin', 1),
        ],
      ),
    );
  }

  Widget _roleOption(ColorScheme colors, String label, int index) {
    final bool isSelected = _roleIndex == index;

    final Color contentColor = isSelected
        ? colors.onPrimary
        : colors.onSurfaceVariant;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _roleIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isSelected ? colors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),

          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  index == 0 ? Icons.person_outline : Icons.shield_outlined,
                  size: 18,
                  color: contentColor,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: contentColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
