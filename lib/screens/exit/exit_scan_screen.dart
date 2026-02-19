import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../../services/database_service.dart';

class ExitScanScreen extends StatelessWidget {
  const ExitScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();

    return Scaffold(
      appBar: AppBar(title: const Text("Scan Exit QR")),
      body: MobileScanner(
        onDetect: (BarcodeCapture capture) async {
          final barcode = capture.barcodes.first;
          final sessionId = barcode.rawValue;

          if (sessionId == null) return;

          

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Exit Successful")),
            );
            Navigator.pop(context);
          }
        },
      ),
    );
  }
}
