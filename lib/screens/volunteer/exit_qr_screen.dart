import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class EntryQRScreen extends StatelessWidget {
  final String sessionId;

  const EntryQRScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("ENTRY QR")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Scan this QR to ENTER",
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 20),

            QrImageView(
              data: sessionId,
              size: 220,
              backgroundColor: Colors.white,
            ),

            const SizedBox(height: 20),
            Text("Session ID: $sessionId"),
          ],
        ),
      ),
    );
  }
}
