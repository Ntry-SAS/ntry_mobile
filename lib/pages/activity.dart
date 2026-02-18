import 'package:flutter/material.dart';

class Activity extends StatelessWidget {
  const Activity({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Activity", style: TextStyle(color: Colors.white)),
        backgroundColor: Color.fromRGBO(30, 30, 30, 1),
      ),
    );
  }
}
