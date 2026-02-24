/// Shared form widgets used by AddLocationScreen and LocationDetailScreen.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/widgets/lock_form_widgets.dart';

// ── Section Label ─────────────────────────────────────────────────────────────

class LocationSectionLabel extends StatelessWidget {
  final String text;
  const LocationSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => LockSectionLabel(text);
}

// ── Name Field ────────────────────────────────────────────────────────────────

class LocationNameField extends StatelessWidget {
  final TextEditingController controller;
  const LocationNameField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return LockTextField(
      controller: controller,
      label: 'Location Name',
      icon: Icons.location_on_outlined,
      hintText: 'e.g. Smith Hall, Colony Living Area',
    );
  }
}

// ── Guest Pass Switch ─────────────────────────────────────────────────────────

class LocationGuestPassSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const LocationGuestPassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text(
        'Guest Pass',
        style: TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        'Allow temporary guest access to locks at this location.',
        style: GoogleFonts.inter(
          fontSize: 12,
          color: colors.onSurfaceVariant,
        ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}

// ── Duration Field ────────────────────────────────────────────────────────────

class LocationDurationField extends StatelessWidget {
  final TextEditingController controller;
  const LocationDurationField({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: const InputDecoration(
        labelText: 'Max Guest Pass Duration (hours)',
        prefixIcon: Icon(Icons.schedule_outlined),
        hintText: 'e.g. 2',
      ),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Required';
        final n = int.tryParse(v.trim());
        if (n == null || n < 1) return 'Must be at least 1';
        return null;
      },
    );
  }
}

