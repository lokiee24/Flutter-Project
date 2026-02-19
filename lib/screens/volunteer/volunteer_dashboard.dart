import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_parking_event/screens/entry/entry_qr_screen.dart';

import '../../services/database_service.dart';
import 'entry_qr_screen.dart' hide EntryQRScreen;

class VolunteerDashboard extends StatelessWidget {
  const VolunteerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();

    return Scaffold(
      appBar: AppBar(title: const Text("Volunteer Dashboard")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            /// ===== ZONES =====
            StreamBuilder(
              stream: db.getZones(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const CircularProgressIndicator();
                }

                int total = 0, free = 0;
                for (var z in snapshot.data!) {
                  total += z['total'] as int;
                  free += z['free'] as int;
                }
                int occupied = total - free;

                return Row(
                  children: [
                    _box("Total", total, Colors.blue),
                    _box("Free", free, Colors.green),
                    _box("Occupied", occupied, Colors.red),
                  ],
                );
              },
            ),

            const SizedBox(height: 20),

            /// ===== ENTRY REQUESTS =====
            const Align(
              alignment: Alignment.centerLeft,
              child: Text("Entry Requests",
                  style:
                      TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),

            StreamBuilder(
              stream: db.getEntryRequests(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text("No pending entry requests"),
                  );
                }

                final entries = snapshot.data!.entries.where(
                    (e) => e.value['status'] == 'pending');

                return Column(
                  children: entries.map((e) {
                    final req = e.value;
                    return Card(
                      child: ListTile(
                        title: Text(req['vehicle']),
                        subtitle:
                            Text("${req['name']} | ${req['phone']}"),
                        trailing: ElevatedButton(
                          child: const Text("APPROVE"),
                          onPressed: () async {
                            final sessionId = await db.approveEntry(
                                e.key, req['vehicle']);

                            if (sessionId != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      EntryQRScreen(sessionId: sessionId),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            const Divider(height: 40),

            /// ===== EXIT =====
            const Text("Exit Vehicle",
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            _ExitBox(db: db),
          ],
        ),
      ),
    );
  }

  Widget _box(String t, int v, Color c) {
    return Expanded(
      child: Card(
        color: c.withOpacity(.15),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text("$v",
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: c)),
              Text(t),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExitBox extends StatefulWidget {
  final DatabaseService db;
  const _ExitBox({required this.db});

  @override
  State<_ExitBox> createState() => _ExitBoxState();
}

class _ExitBoxState extends State<_ExitBox> {
  final ctrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: "Vehicle Number",
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        ElevatedButton(
          child: const Text("EXIT"),
          onPressed: () async {
            await widget.db.exitByVehicle(ctrl.text.trim());
            ctrl.clear();
          },
        )
      ],
    );
  }
}