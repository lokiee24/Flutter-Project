class ParkingZone {
  final String id;
  final String name;
  final int totalSlots;
  final int freeSlots;

  ParkingZone({
    required this.id,
    required this.name,
    required this.totalSlots,
    required this.freeSlots,
  });

  factory ParkingZone.fromMap(String id, Map data) {
    return ParkingZone(
      id: id,
      name: data['name'] ?? '',
      totalSlots: data['totalSlots'] ?? 0,
      freeSlots: data['freeSlots'] ?? 0,
    );
  }
}
