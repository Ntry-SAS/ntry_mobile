import 'package:flutter/material.dart';
import 'package:ntry_mobile/pages/home.dart';
import 'package:ntry_mobile/pages/profile.dart';
import 'package:ntry_mobile/pages/device_settings.dart';
import 'package:ntry_mobile/pages/activity.dart';
import 'package:ntry_mobile/pages/guest_management.dart';

// The main function is the entry point of the Flutter app.
void main() {
  runApp(const MyApp());
}

// MyApp is a Stateless Widget, which means its properties are immutable.
class MyApp extends StatelessWidget {
  const MyApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomePage(),
      routes: {
        'ProfilePage': (context) => ProfilePage(),
        'DeviceSettings': (context) => DeviceSettings(),
        'Activity': (context) => Activity(),
        'GuestManagement': (context) => GuestManagement(),
      },
    );
  }
}
