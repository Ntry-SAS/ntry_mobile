import 'package:flutter/material.dart';

class DeviceSettings extends StatelessWidget {
  const DeviceSettings({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Device Settings", style: TextStyle(color: Colors.white)),
        backgroundColor: Color.fromRGBO(30, 30, 30, 1),
      ),
    );
  }
}
