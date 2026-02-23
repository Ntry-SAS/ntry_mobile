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
      appBar: AppBar(title: const Text('Add Lock')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Lock Identity ──────────────────────────────────
                    const _SectionLabel('Lock Identity'),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Lock Name',
                        hintText: 'e.g. Colony A1 — Main Entrance',
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                      textCapitalization: TextCapitalization.words,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _roomController,
                      decoration: const InputDecoration(
                        labelText: 'Room',
                        hintText: 'e.g. Colony A1',
                        prefixIcon: Icon(Icons.door_front_door_outlined),
                      ),
                      textCapitalization: TextCapitalization.words,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),

                    // ── Location ───────────────────────────────────────
                    const SizedBox(height: 24),
                    const _SectionLabel('Location'),
                    const SizedBox(height: 4),
                    Text(
                      'The building or area this lock belongs to (e.g. Smith Hall).',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Autocomplete<_LocationOption>(
                      optionsBuilder: (textEditingValue) {
                        if (textEditingValue.text.isEmpty) return _locations;
                        final q = textEditingValue.text.toLowerCase();
                        return _locations
                            .where((l) => l.name.toLowerCase().contains(q));
                      },
                      displayStringForOption: (o) => o.name,
                      onSelected: (option) =>
                          setState(() => _locationText = option.name),
                      fieldViewBuilder:
                          (context, controller, focusNode, onSubmitted) {
                        _locationFieldController = controller;
                        return TextFormField(
                          controller: controller,
                          focusNode: focusNode,
                          decoration: const InputDecoration(
                            labelText: 'Building / Area',
                            hintText: 'e.g. Colony Living Area, Smith Hall',
                            prefixIcon: Icon(Icons.apartment_outlined),
                          ),
                          textCapitalization: TextCapitalization.words,
                          onChanged: (v) =>
                              setState(() => _locationText = v.trim()),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        );
                      },
                      optionsViewBuilder: (context, onSelected, options) {
                        return Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 4,
                            borderRadius: BorderRadius.circular(12),
                            color: colors.surfaceContainerHighest,
                            child: ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxHeight: 200),
                              child: ListView.builder(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                shrinkWrap: true,
                                itemCount: options.length,
                                itemBuilder: (context, index) {
                                  final option = options.elementAt(index);
                                  return InkWell(
                                    onTap: () => onSelected(option),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.apartment_outlined,
                                            size: 16,
                                            color: colors.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            option.name,
                                            style: GoogleFonts.inter(
                                                fontSize: 14),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    if (_isNewLocation) ...[
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 14,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'This will be created as a new location with default settings.',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    // ── Hardware ───────────────────────────────────────
                    const SizedBox(height: 24),
                    const _SectionLabel('Hardware'),
                    const SizedBox(height: 4),
                    Text(
                      'Enter the M5Stack device ID as registered in Cloud IoT Core.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _deviceIdController,
                      decoration: const InputDecoration(
                        labelText: 'Device ID',
                        hintText: 'e.g. m5stack-door-01',
                        prefixIcon: Icon(Icons.developer_board_outlined),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),

                    // ── Submit ─────────────────────────────────────────
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              )
                            : const Text('Add Lock'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// ── Data model ────────────────────────────────────────────────────────────────

class _LocationOption {
  final String id;
  final String name;
  const _LocationOption({required this.id, required this.name});
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.primary,
        letterSpacing: 1.0,
      ),
    );
  }
}
