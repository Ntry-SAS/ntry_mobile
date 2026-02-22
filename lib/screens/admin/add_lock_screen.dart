import 'package:flutter/material.dart';

class AddLockScreen extends StatefulWidget{
  const AddLockScreen({super.key});

  @override
  State<AddLockScreen> createState() => _AddLockScreenState();
}

class _AddLockScreenState extends State<AddLockScreen>{
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Lock'), elevation: 2),
      body: const Center(child: Text('Add Lock Form goes here')),
    );
  }
}