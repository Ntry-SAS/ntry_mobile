import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ntry_mobile/auth/auth_service.dart';
import 'package:ntry_mobile/database/lock_helper.dart';
import 'package:ntry_mobile/database/user_helper.dart';
import 'package:ntry_mobile/providers/user_provider.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  final _formKey = GlobalKey<FormState>();

  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _dormController = TextEditingController();

  final UserHelper _userHelper = UserHelper();

  String _role = '';
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final doc = await _userHelper.getUser(user.uid);

    if (!doc.exists) return;

    final data = doc.data();
    if (data == null) return;

    final first = data['first_name'] ?? '';
    final last = data['last_name'] ?? '';

    _usernameController.text = '$first $last'.trim();
    _emailController.text = data['email'] ?? '';
    _dormController.text = data['dorm'] ?? '';
    _role = data['role'] ?? '';
    _photoUrl = data['photoUrl'];

    setState(() {});
  }
  


  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    final user = _auth.currentUser;
    if (user == null) return;

    final fullName = _usernameController.text.trim();
    final parts = fullName.split(' ');

    String firstName = '';
    String lastName = '';

    if (parts.isNotEmpty) {
      firstName = parts.first;
    }

    if (parts.length > 1) {
      lastName = parts.sublist(1).join(' ');
    }

    Map<String, dynamic> updates = {
      'first_name': firstName,
      'last_name': lastName,
    };

    if (_role == 'admin') {
      updates['dorm'] = _dormController.text.trim();
    }

    try {
      await _firestore.collection('users').doc(user.uid).update(updates);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile updated')));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _pickProfilePicture() async {
    final user= _auth.currentUser;
    if (user == null) return;
     
     final picker = ImagePicker();
     final pickedFile = await picker.pickImage(source: ImageSource.gallery);
     if (pickedFile == null) return;

     final file = File(pickedFile.path);

     final storageRef = FirebaseStorage.instance
      .ref()
      .child('profile_pictures')
      .child('${user.uid}.jpg');
      await storageRef.putFile(file);

      final downloadUrl = await storageRef.getDownloadURL();

      final userDoc = _firestore.collection('users').doc(user.uid);

      setState(() {
        _photoUrl = downloadUrl;
      });


  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _dormController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 20),

              CircleAvatar(
                radius: 50,
                backgroundImage: const AssetImage(
                  'assets/profile_placeholder.png',
                ),
              ),

              const SizedBox(height: 30),

              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter your name';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _emailController,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 20),

              TextFormField(
                controller: _dormController,
                readOnly: _role == 'resident',
                decoration: InputDecoration(
                  labelText: 'Dorm',
                  prefixIcon: const Icon(Icons.home),
                  border: const OutlineInputBorder(),
                  suffixIcon: _role == 'resident'
                      ? const Icon(Icons.lock)
                      : const Icon(Icons.edit),
                  helperText: _role == 'resident'
                      ? 'Dorm is set by admin and cannot be changed'
                      : null,
                ),
              ),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveChanges,
                  child: const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
