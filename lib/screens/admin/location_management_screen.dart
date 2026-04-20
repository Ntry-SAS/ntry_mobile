import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/location_helper.dart';
import 'package:ntry_mobile/screens/admin/add_location_screen.dart';
import 'package:ntry_mobile/screens/admin/admin_shell.dart';
import 'package:ntry_mobile/screens/admin/location_detail_screen.dart';
import 'package:ntry_mobile/utils/tablet_utils.dart';

class LocationManagementScreen extends StatefulWidget {
  const LocationManagementScreen({super.key});

  @override
  State<LocationManagementScreen> createState() =>
      _LocationManagementScreenState();
}

class _LocationManagementScreenState extends State<LocationManagementScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  QueryDocumentSnapshot<Map<String, dynamic>>? _selectedDoc;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final adminOrg = authServiceInstance.organization;
    final tablet = isTabletDevice(context);

    final masterList = adminOrg == null
        ? const Center(child: Text('Organization not found.'))
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search by location name…',
                    hintStyle: GoogleFonts.inter(fontSize: 14),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: colors.outline),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: LocationHelper().streamByOrg(adminOrg),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Center(
                        child: Text('Error loading locations.'),
                      );
                    }
                    final allDocs = snapshot.data?.docs ?? [];
                    final docs = _query.isEmpty
                        ? allDocs
                        : allDocs.where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final name =
                                (data['name'] as String? ?? '').toLowerCase();
                            return name.contains(_query);
                          }).toList();

                    if (allDocs.isEmpty) {
                      return const Center(
                        child: Text('No locations found.'),
                      );
                    }
                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          'No locations match "$_query".',
                          style: GoogleFonts.inter(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) {
                        final doc = docs[index]
                            as QueryDocumentSnapshot<Map<String, dynamic>>;
                        final data = doc.data();
                        return _LocationCard(
                          doc: doc,
                          data: data,
                          isSelected: tablet && doc.id == _selectedDoc?.id,
                          onSelect: tablet
                              ? () => setState(() => _selectedDoc = doc)
                              : null,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );

    Widget body;
    if (tablet) {
      body = Row(
        children: [
          SizedBox(width: 360, child: masterList),
          VerticalDivider(width: 1, thickness: 1, color: colors.outline),
          Expanded(
            child: _selectedDoc != null
                ? LocationDetailBody(
                    key: ValueKey(_selectedDoc!.id),
                    locationId: _selectedDoc!.id,
                    initialData: _selectedDoc!.data(),
                  )
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 48,
                          color: colors.outlineVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Select a location to view details',
                          style: GoogleFonts.inter(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      );
    } else {
      body = Stack(
        children: [
          masterList,
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              onPressed: adminOrg == null
                  ? null
                  : () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              AddLocationScreen(organization: adminOrg),
                        ),
                      );
                    },
              backgroundColor: colors.primary,
              child: Icon(Icons.add, color: colors.onPrimary),
            ),
          ),
        ],
      );
    }

    return AdminShell(
      title: const Text('Location Management'),
      actions: tablet && adminOrg != null
          ? [
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: 'Add Location',
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AddLocationScreen(organization: adminOrg),
                    ),
                  );
                },
              ),
            ]
          : null,
      child: body,
    );
  }
}

// ── Location Card ──────────────────────────────────────────────────────────────

class _LocationCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final Map<String, dynamic> data;
  final bool isSelected;
  final VoidCallback? onSelect;

  const _LocationCard({
    required this.doc,
    required this.data,
    required this.isSelected,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = data['name'] as String? ?? 'Unnamed Location';
    final guestPassEnabled = data['guestPassEnabled'] as bool? ?? false;

    return ListTile(
      selected: isSelected,
      selectedTileColor: colors.primaryContainer.withAlpha(80),
      leading: CircleAvatar(
        backgroundColor:
            isSelected ? colors.primary : colors.primaryContainer,
        child: Icon(
          Icons.location_on,
          color: isSelected ? colors.onPrimary : colors.primary,
        ),
      ),
      title:
          Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle:
          Text(guestPassEnabled ? 'Guest pass enabled' : 'No guest pass'),
      trailing: isSelected
          ? null
          : const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () {
        if (onSelect != null) {
          onSelect!();
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => LocationDetailScreen(
                locationId: doc.id,
                initialData: data,
              ),
            ),
          );
        }
      },
    );
  }
}
