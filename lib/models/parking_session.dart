
// lib/models/parking_session.dart
class ParkingSession {
  final String id;
  final String zoneId;
  final String slotId;
  final DateTime entryTime;
  final DateTime? exitTime;
  final bool isActive;
  final String? userId;

  ParkingSession({
    required this.id,
    required this.zoneId,
    required this.slotId,
    required this.entryTime,
    this.exitTime,
    this.isActive = true,
    this.userId,
  });

  factory ParkingSession.fromMap(String id, Map<dynamic, dynamic> map) {
    return ParkingSession(
      id: id,
      zoneId: map['zoneId'] ?? '',
      slotId: map['slotId'] ?? '',
      entryTime: DateTime.fromMillisecondsSinceEpoch(map['entryTime'] ?? 0),
      exitTime: map['exitTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['exitTime'])
          : null,
      isActive: map['status'] == 'active',
      userId: map['userId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sessionId': id,
      'zoneId': zoneId,
      'slotId': slotId,
      'entryTime': entryTime.millisecondsSinceEpoch,
      'exitTime': exitTime?.millisecondsSinceEpoch,
      'status': isActive ? 'active' : 'completed',
      'userId': userId,
    };
  }
}
