import 'package:firebase_database/firebase_database.dart';
import 'package:smart_parking_event/models/parking_slot.dart';
import 'package:uuid/uuid.dart';

class DatabaseService {
  final _db = FirebaseDatabase.instance.ref();
  final _uuid = const Uuid();

  /// ================= ENTRY REQUESTS =================

  Stream<Map<String, dynamic>> getEntryRequests() {
    return _db.child('entry_requests').onValue.map((event) {
      final data = event.snapshot.value;
      if (data == null) return {};
      return Map<String, dynamic>.from(data as Map);
    });
  }

  /// ================= ZONES =================

  Stream<List<Map<String, dynamic>>> getZones() {
    return _db.child('zones').onValue.map((event) {
      final data = event.snapshot.value;
      if (data == null) return [];
      final map = Map<String, dynamic>.from(data as Map);
      return map.entries.map((e) {
        return {
          'id': e.key,
          'name': e.value['name'],
          'total': e.value['totalSlots'],
          'free': e.value['freeSlots'],
        };
      }).toList();
    });
  }

  /// ================= APPROVE ENTRY =================

  Future<String?> approveEntry(
      String requestId, String vehicle) async {
    final zonesSnap = await _db.child('zones').get();
    if (!zonesSnap.exists) return null;

    final zones =
        Map<String, dynamic>.from(zonesSnap.value as Map);

    String? zoneId;
    for (var z in zones.entries) {
      if ((z.value['freeSlots'] ?? 0) > 0) {
        zoneId = z.key;
        break;
      }
    }
    if (zoneId == null) return null;

    final slotsSnap = await _db.child('slots/$zoneId').get();
    final slots =
        Map<String, dynamic>.from(slotsSnap.value as Map);

    String? slotId;
    for (var s in slots.entries) {
      if (s.value['status'] == 'free') {
        slotId = s.key;
        break;
      }
    }
    if (slotId == null) return null;

    final sessionId = _uuid.v4();

    await _db.child('sessions/$sessionId').set({
      'vehicle': vehicle,
      'zoneId': zoneId,
      'slotId': slotId,
      'status': 'active',
      'entryTime': DateTime.now().millisecondsSinceEpoch,
    });

    await _db.child('slots/$zoneId/$slotId').update({
      'status': 'occupied',
      'sessionId': sessionId,
    });

    await _db.child('zones/$zoneId/freeSlots')
        .set(ServerValue.increment(-1));

    await _db.child('entry_requests/$requestId').update({
      'status': 'approved',
      'sessionId': sessionId,
      'slotId': slotId,
    });

    return sessionId;
  }

  /// ================= EXIT =================

  Future<void> exitByVehicle(String vehicle) async {
    final snap = await _db
        .child('sessions')
        .orderByChild('vehicle')
        .equalTo(vehicle)
        .get();

    if (!snap.exists) return;

    final sessions =
        Map<String, dynamic>.from(snap.value as Map);
    final entry = sessions.entries.first;

    final sessionId = entry.key;
    final data = entry.value;

    final zoneId = data['zoneId'];
    final slotId = data['slotId'];

    await _db.child('sessions/$sessionId').update({
      'status': 'completed',
      'exitTime': DateTime.now().millisecondsSinceEpoch,
    });

    await _db.child('slots/$zoneId/$slotId').update({
      'status': 'free',
      'sessionId': null,
    });

    await _db.child('zones/$zoneId/freeSlots')
        .set(ServerValue.increment(1));
  }

  Future<void> completeSession(String code) async {}

  Stream<List<ParkingSlot>>? getSlots(String zoneId) {}

  Future<void> initializeZones() async {}
}
