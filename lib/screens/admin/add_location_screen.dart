import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/widgets/lock_form_widgets.dart';

class AddLocationScreen extends StatefulWidget {
  final String organization;
  const AddLocationScreen({super.key, required this.organization});

  @override
  State<AddLocationScreen> createState() => _AddLocationScreenState();
}

class _AddLocationScreenState extends State<AddLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);

    try {
      await FirebaseFirestore.instance.collection('locations').add({
        'name': _nameController.text.trim(),
        'organization': widget.organization,
        'guestPassEnabled': true,
        'guestPassMaxDurationHours': 24,
        'autoRelockSeconds': 5,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Location')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LockSectionLabel('Location Identity'),
              const SizedBox(height: 12),
              LockTextField(
                controller: _nameController,
                label: 'Location Name',
                icon: Icons.location_on_outlined,
                hintText: 'e.g. Smith Hall, Colony Living Area',
              ),
              const SizedBox(height: 8),
              Text(
                'Default settings (guest pass, auto-relock) can be adjusted after creation.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Add Location'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
