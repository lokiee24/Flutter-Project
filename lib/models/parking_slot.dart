
// lib/models/parking_slot.dart
enum SlotStatus { free, reserved, occupied }

class ParkingSlot {
  final String id; // e.g., A01
  final String name; // e.g., A01
  final SlotStatus status;
  final String? currentSessionId;

  ParkingSlot({
    required this.id,
    required this.name,
    required this.status,
    this.currentSessionId,
  });

  factory ParkingSlot.fromMap(String id, Map<dynamic, dynamic> map) {
    return ParkingSlot(
      id: id,
      name: map['name'] ?? id,
      status: SlotStatus.values.firstWhere(
        (e) => e.toString().split('.').last == (map['status'] ?? 'free'),
        orElse: () => SlotStatus.free,
      ),
      currentSessionId: map['currentSessionId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'status': status.toString().split('.').last,
      'currentSessionId': currentSessionId,
    };
  }
}
