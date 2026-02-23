import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class LocationManagementScreen extends StatefulWidget {
  const LocationManagementScreen({super.key});

  @override
  State<LocationManagementScreen> createState() =>
      LocationManagementScreenState();
}

class LocationManagementScreenState extends State<LocationManagementScreen> {
  String? _adminOrg;
  bool _loadingOrg = true;

  Future<void> _fetchAdminOrg() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loadingOrg = false);
      return;
    }
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      setState(() {
        _adminOrg = data['organization'] as String?;
        _loadingOrg = false;
      });
    } else {
      setState(() => _loadingOrg = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchAdminOrg();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Location Management')),
      body: _loadingOrg
          ? const Center(child: CircularProgressIndicator())
          : _adminOrg == null
          ? const Center(child: Text('Organization not found.'))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('locations')
                  .where('organization', isEqualTo: _adminOrg)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Center(child: Text('Error loading locations.'));
                }
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('No locations found.'));
                }
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final name = data['name'] as String? ?? 'Unnamed Location';
                    return ListTile(
                      title: Text(name),
                    );
                  },
                );
              },
            ),
    );
  }
}
