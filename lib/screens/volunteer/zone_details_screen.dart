
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_parking_event/models/parking_slot.dart';
import 'package:smart_parking_event/services/database_service.dart';

class ZoneDetailsScreen extends StatelessWidget {
  final String zoneId;
  final String zoneName;

  const ZoneDetailsScreen({super.key, required this.zoneId, required this.zoneName});

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();

    return Scaffold(
      appBar: AppBar(title: Text("$zoneName Slots")),
      body: StreamBuilder<List<ParkingSlot>>(
        stream: db.getSlots(zoneId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final slots = snapshot.data ?? [];

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 1.5,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: slots.length,
            itemBuilder: (context, index) {
              final slot = slots[index];
              Color color;
              switch (slot.status) {
                case SlotStatus.free: color = Colors.green; break;
                case SlotStatus.reserved: color = Colors.orangeAccent; break;
                case SlotStatus.occupied: color = Colors.red; break;
              }

              return Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  slot.name,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
