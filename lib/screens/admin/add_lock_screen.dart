import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AddLockScreen extends StatefulWidget {
  const AddLockScreen({super.key});

  @override
  State<AddLockScreen> createState() => _AddLockScreenState();
}

class _AddLockScreenState extends State<AddLockScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _roomController = TextEditingController();
  final _deviceIdController = TextEditingController();

  TextEditingController? _locationFieldController;

  String? _adminOrg;
  List<_LocationOption> _locations = [];
  bool _loading = true;
  bool _submitting = false;
  String _locationText = '';

  bool get _isNewLocation {
    if (_locationText.isEmpty) return false;
    return !_locations.any(
      (l) => l.name.toLowerCase() == _locationText.toLowerCase(),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadOrgAndLocations();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roomController.dispose();
    _deviceIdController.dispose();
    super.dispose();
  }

  Future<void> _loadOrgAndLocations() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (!userDoc.exists) {
      setState(() => _loading = false);
      return;
    }

    final org =
        (userDoc.data() as Map<String, dynamic>)['organization'] as String?;
    _adminOrg = org;

    if (org != null) {
      final locSnap = await FirebaseFirestore.instance
          .collection('locations')
          .where('organization', isEqualTo: org)
          .get();

      final locs = locSnap.docs.map((d) {
        final data = d.data();
        return _LocationOption(
          id: d.id,
          name: data['name'] as String? ?? d.id,
        );
      }).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      setState(() {
        _locations = locs;
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_adminOrg == null) return;

    final locationText = _locationFieldController?.text.trim() ?? '';
    if (locationText.isEmpty) return;

    setState(() => _submitting = true);

    try {
      // Use existing location doc if name matches, otherwise create a new one.
      final existingLoc = _locations.firstWhere(
        (l) => l.name.toLowerCase() == locationText.toLowerCase(),
        orElse: () => const _LocationOption(id: '', name: ''),
      );

      final String locationId;
      if (existingLoc.id.isNotEmpty) {
        locationId = existingLoc.id;
      } else {
        final newLocRef =
            await FirebaseFirestore.instance.collection('locations').add({
          'name': locationText,
          'organization': _adminOrg,
          'guestPassEnabled': true,
          'guestPassMaxDurationHours': 24,
          'autoRelockSeconds': 5,
          'createdAt': FieldValue.serverTimestamp(),
        });
        locationId = newLocRef.id;
      }

      await FirebaseFirestore.instance.collection('locks').add({
        'name': _nameController.text.trim(),
        'room': _roomController.text.trim(),
        'location': locationText,
        'locationId': locationId,
        'deviceId': _deviceIdController.text.trim(),
        'organization': _adminOrg,
        'isLockedDown': false,
        'unlocked': false,
        'status': 'locked',
        'timestamp': FieldValue.serverTimestamp(),
        'lastEvent': FieldValue.serverTimestamp(),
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
      appBar: AppBar(title: const Text('Add Lock'), elevation: 2),
      body: const Center(child: Text('Add Lock Form goes here')),
    );
  }
}
