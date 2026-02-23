import 'package:flutter/material.dart';

class LocationManagementScreen extends StatefulWidget{
  const LocationManagementScreen({super.key});

  @override
  State<LocationManagementScreen> createState() => LocationManagementScreenState();
}

class LocationManagementScreenState extends State<LocationManagementScreen>{
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Location Management'),
      ),
      body: const Center(
        child: Text('Location management features coming soon!'),
      ),
    );
  }

}