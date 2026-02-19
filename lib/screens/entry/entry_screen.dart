import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';




class EntryQrScreen extends StatelessWidget {
  final String sessionId;

  const EntryQrScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context) {
    final formUrl =
        "https://forms.gle/b4tC22yrxJMqQVx36?sessionId=$sessionId";

    return Scaffold(
      appBar: AppBar(title: const Text("Entry QR")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Entry QR Ready",
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () async {
                final uri = Uri.parse(formUrl);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              },
              child: const Text("OPEN ENTRY FORM"),
            ),

            const SizedBox(height: 10),
            Text(
              formUrl,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
