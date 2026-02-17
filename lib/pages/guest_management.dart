import 'package:flutter/material.dart';

class GuestManagement extends StatelessWidget {
  const GuestManagement({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Guest Management", style: TextStyle(color: Colors.white)),
        backgroundColor: Color.fromRGBO(30, 30, 30, 1),
      ),
    );
  }
}
