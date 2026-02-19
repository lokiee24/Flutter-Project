import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../services/database_service.dart';

class ExitQRScreen extends StatefulWidget {
  const ExitQRScreen({super.key});

  @override
  State<ExitQRScreen> createState() => _ExitQRScreenState();
}

class _ExitQRScreenState extends State<ExitQRScreen> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan Exit QR"),
      ),
      body: MobileScanner(
        onDetect: (capture) async {
          if (_isProcessing) return;

          final barcode = capture.barcodes.first;
          final String? scannedSessionId = barcode.rawValue;

          if (scannedSessionId == null || scannedSessionId.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Invalid QR Code")),
            );
            return;
          }

          _isProcessing = true;

          try {
            await db.completeSession(scannedSessionId);

            if (!mounted) return;

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Exit Successful")),
            );

            Navigator.pop(context);
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Error: $e")),
            );
          } finally {
            _isProcessing = false;
          }
        },
      ),
    );
  }
}
