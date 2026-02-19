import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class EntryQRScreen extends StatelessWidget {
  const EntryQRScreen({super.key, required String sessionId});

  final String googleFormUrl =
      "https://docs.google.com/forms/d/e/YOUR_FORM_ID/viewform";

  Future<void> _openForm() async {
    final uri = Uri.parse(googleFormUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw "Could not launch form";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Entry QR")),
      body: Center(
        child: ElevatedButton.icon(
          icon: const Icon(Icons.open_in_browser),
          label: const Text("Open Entry Form"),
          onPressed: _openForm,
        ),
      ),
    );
  }
}
