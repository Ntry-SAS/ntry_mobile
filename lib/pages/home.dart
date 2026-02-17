import 'package:flutter/material.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Home Page", style: TextStyle(color: Colors.white)),
        backgroundColor: Color.fromRGBO(30, 30, 30, 1),
      ),
      backgroundColor: Color.fromRGBO(30, 30, 30, 1),
      endDrawer: Drawer(
        backgroundColor: Color.fromRGBO(44, 44, 44, 1),
        child: Column(
          children: [
            //Guest Management List
            ListTile(
              leading: Icon(Icons.person),

              title: Text(
                "Guest Management",
                style: TextStyle(color: Colors.white),
              ),

              onTap: () {
                Navigator.pushNamed(context, 'GuestManagement');
              },
            ),

            //Activity List
            ListTile(
              leading: Icon(Icons.event),
              title: Text("Activity", style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pushNamed(context, 'Activity');
              },
            ),
            //Device Settings List
            ListTile(
              leading: Icon(Icons.settings),
              title: Text(
                "Device Settings",
                style: TextStyle(color: Colors.white),
              ),
              onTap: () {
                Navigator.pushNamed(context, 'DeviceSettings');
              },
            ),

            //Profile List
            ListTile(
              leading: Icon(Icons.account_circle),
              title: Text("Profile", style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pushNamed(context, 'ProfilePage');
              },
            ),
          ],
        ),
      ),
    );
  }
}
