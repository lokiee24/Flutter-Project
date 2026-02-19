import 'package:flutter/material.dart';
import 'package:smart_parking_event/services/database_service.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  _ScanScreenState createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final db = DatabaseService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ElevatedButton(
        onPressed: () async {
          String code = "TEST123"; // later replace with real scanned QR value

          await db.completeSession(code);
        },
        child: Text("Complete Session"),
      ),
    );
  }
}
