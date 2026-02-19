import 'package:flutter/material.dart';

class MyParkingScreen extends StatelessWidget {
  final String sessionId;

  const MyParkingScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Parking")),
      body: Center(
        child: Text(
          "Session ID:\n$sessionId",
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
 