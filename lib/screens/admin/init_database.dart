import 'package:flutter/material.dart';
import '../../services/database_service.dart';

class InitDatabaseScreen extends StatelessWidget {
  const InitDatabaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService();

    return Scaffold(
      appBar: AppBar(title: const Text("Init DB")),
      body: Center(
        child: ElevatedButton(
          child: const Text("Initialize Database"),
          onPressed: () async {
            await db.initializeZones();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Database initialized")),
            );
          },
        ),
      ),
    );
  }
}