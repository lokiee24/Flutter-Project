import 'package:firebase_database/firebase_database.dart';
import 'package:smart_parking_event/models/parking_slot.dart';

class DatabaseService {
  final _db = FirebaseDatabase.instance.ref();

  DatabaseService() {
    FirebaseDatabase.instance.setPersistenceEnabled(true);
    FirebaseDatabase.instance.ref().keepSynced(true);
  }

  // ── Dashboard Stats ──────────────────────────────────────────
  Future<Map<String, int>> getDashboardStats() async {
    final snapshot = await _db.child('slots').get();
    int total = 0, free = 0, occupied = 0;
    for (var zone in snapshot.children) {
      for (var slot in zone.children) {
        total++;
        final status = slot.child('status').value as String? ?? 'free';
        if (status == 'free') free++; else occupied++;
      }
    }
    return {'total': total, 'free': free, 'occupied': occupied};
  }

  // ── Allocate Parking ─────────────────────────────────────────
  Future<Map<String, String>> allocateParking(
      String name, String phone, String vehicle) async {
    final snapshot = await _db.child('slots').get();
    String? selectedSlot, selectedZone;

    for (var zone in snapshot.children) {
      for (var slot in zone.children) {
        if ((slot.child('status').value as String? ?? 'free') == 'free') {
          selectedSlot = slot.key;
          selectedZone = zone.key;
          await _db
              .child('slots/$selectedZone/$selectedSlot')
              .update({'status': 'occupied'});
          break;
        }
      }
      if (selectedSlot != null) break;
    }

    if (selectedSlot == null) throw Exception('No free slot available');

    final ref = _db.child('sessions').push();
    await ref.set({
      'name': name,
      'phone': phone,
      'vehicle': vehicle,
      'slot': selectedSlot,
      'zone': selectedZone,
      'status': 'active',
      'entryTime': DateTime.now().toIso8601String(),
    });

    return {
      'sessionId': ref.key!,
      'slot': selectedSlot,
      'zone': selectedZone!,
    };
  }

  // ── Get session by ID (for QR scan) ─────────────────────────
  Future<Map<String, dynamic>?> getSessionById(String sessionId) async {
    final snapshot = await _db.child('sessions/$sessionId').get();
    if (!snapshot.exists) return null;
    final map = Map<String, dynamic>.from(
        snapshot.value as Map<dynamic, dynamic>);
    map['sessionId'] = sessionId;
    return map;
  }

  // ── Get active session by vehicle number ─────────────────────
  Future<Map<String, dynamic>?> getSessionByVehicle(String vehicle) async {
    final snapshot = await _db.child('sessions').get();
    for (var child in snapshot.children) {
      final v = child.child('vehicle').value as String?;
      final s = child.child('status').value as String?;
      if (v == vehicle && s == 'active') {
        final map = Map<String, dynamic>.from(
            child.value as Map<dynamic, dynamic>);
        map['sessionId'] = child.key;
        return map;
      }
    }
    return null;
  }

  // ── Complete session by ID with bill ─────────────────────────
  Future<void> completeSessionWithBill({
    required String sessionId,
    required double amount,
  }) async {
    final snapshot =
        await _db.child('sessions/$sessionId').get();
    if (!snapshot.exists) throw Exception('Session not found');

    final slotId = snapshot.child('slot').value as String?;
    final zoneId = snapshot.child('zone').value as String?;

    await _db.child('sessions/$sessionId').update({
      'status': 'completed',
      'exitTime': DateTime.now().toIso8601String(),
      'amountPaid': amount,
    });

    if (slotId != null && zoneId != null) {
      await _db
          .child('slots/$zoneId/$slotId')
          .update({'status': 'free'});
    }
  }

  // ── Complete exit by vehicle with bill ───────────────────────
  Future<void> completeExitWithBill({
    required String vehicle,
    required double amount,
  }) async {
    final snapshot = await _db.child('sessions').get();
    for (var child in snapshot.children) {
      final v = child.child('vehicle').value as String?;
      final s = child.child('status').value as String?;
      if (v == vehicle && s == 'active') {
        final slotId = child.child('slot').value as String?;
        final zoneId = child.child('zone').value as String?;

        await child.ref.update({
          'status': 'completed',
          'exitTime': DateTime.now().toIso8601String(),
          'amountPaid': amount,
        });

        if (slotId != null && zoneId != null) {
          await _db
              .child('slots/$zoneId/$slotId')
              .update({'status': 'free'});
        }
        break;
      }
    }
  }

  // ── Complete exit by vehicle (no bill) ───────────────────────
  Future<void> completeExit(String vehicle) async {
    await completeExitWithBill(vehicle: vehicle, amount: 0);
  }

  // ── Complete session by ID (no bill) ────────────────────────
  Future<void> completeSession(String sessionId) async {
    await completeSessionWithBill(sessionId: sessionId, amount: 0);
  }

  // ── Get slots stream ─────────────────────────────────────────
  Stream<List<ParkingSlot>> getSlots(String zoneId) {
    return _db.child('slots/$zoneId').onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) return [];
      return data.entries.map((e) {
        return ParkingSlot.fromMap(
          e.key as String,
          Map<dynamic, dynamic>.from(e.value as Map),
        );
      }).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
    });
  }

  // ── Get all sessions ─────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getAllSessions() async {
    final snapshot = await _db.child('sessions').get();
    final sessions = <Map<String, dynamic>>[];
    for (var child in snapshot.children) {
      final map = Map<String, dynamic>.from(
          child.value as Map<dynamic, dynamic>);
      map['id'] = child.key;
      sessions.add(map);
    }
    return sessions;
  }

  // ── Initialize zones ─────────────────────────────────────────
  Future<void> initializeZones() async {
    final zones = {
      'ZoneA': {'name': 'Zone A', 'slots': 10},
      'ZoneB': {'name': 'Zone B', 'slots': 10},
      'ZoneC': {'name': 'Zone C', 'slots': 10},
      'ZoneD': {'name': 'Zone D', 'slots': 10},
    };
    for (var entry in zones.entries) {
      final zoneId = entry.key;
      final slotCount = entry.value['slots'] as int;
      final zoneName = entry.value['name'] as String;
      await _db.child('zones/$zoneId').set({'name': zoneName});
      for (int i = 1; i <= slotCount; i++) {
        final slotId = '$zoneId-${i.toString().padLeft(2, '0')}';
        await _db.child('slots/$zoneId/$slotId').set({
          'name': slotId,
          'status': 'free',
        });
      }
    }
  }

  // ── Reset all slots ──────────────────────────────────────────
  Future<void> resetAllSlots() async {
    final snapshot = await _db.child('slots').get();
    for (var zone in snapshot.children) {
      for (var slot in zone.children) {
        await _db
            .child('slots/${zone.key}/${slot.key}')
            .update({'status': 'free'});
      }
    }
  }

  // ── Clear all sessions ───────────────────────────────────────
  Future<void> clearAllSessions() async {
    await _db.child('sessions').remove();
  }
}