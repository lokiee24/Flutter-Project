import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/parking_slot.dart';
import '../../services/database_service.dart';

class ZoneDetailsScreen extends StatelessWidget {
  final String zoneId;
  final String zoneName;

  const ZoneDetailsScreen({
    super.key,
    required this.zoneId,
    required this.zoneName,
  });

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0E1A),
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white70, size: 16),
          ),
        ),
        title: Text(
          zoneName,
          style: const TextStyle(
              fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
      body: StreamBuilder<List<ParkingSlot>>(
        stream: db.getSlots(zoneId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                  color: Color(0xFF00D4FF), strokeWidth: 2),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}',
                  style: const TextStyle(color: Colors.white54)),
            );
          }

          final slots = snapshot.data ?? [];
          final free = slots.where((s) => s.status == SlotStatus.free).length;
          final occupied =
              slots.where((s) => s.status == SlotStatus.occupied).length;
          final reserved =
              slots.where((s) => s.status == SlotStatus.reserved).length;
          final total = slots.length;
          final occupancyPercent = total > 0 ? occupied / total : 0.0;

          return CustomScrollView(
            slivers: [
              // Stats summary
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Column(
                    children: [
                      // Stats row
                      Row(
                        children: [
                          _miniStat('Total', total, const Color(0xFF00D4FF)),
                          const SizedBox(width: 10),
                          _miniStat('Free', free, const Color(0xFF00E676)),
                          const SizedBox(width: 10),
                          _miniStat('Taken', occupied, const Color(0xFFFF5252)),
                          const SizedBox(width: 10),
                          _miniStat('Reserved', reserved, const Color(0xFFFFAB40)),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Occupancy bar
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141824),
                          borderRadius: BorderRadius.circular(14),
                          border:
                              Border.all(color: Colors.white.withOpacity(0.06)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Occupancy',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white54,
                                        fontWeight: FontWeight.w600)),
                                Text(
                                  '${(occupancyPercent * 100).toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: occupancyPercent > 0.8
                                        ? const Color(0xFFFF5252)
                                        : const Color(0xFF00E676),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: occupancyPercent,
                                minHeight: 6,
                                backgroundColor: Colors.white10,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  occupancyPercent > 0.8
                                      ? const Color(0xFFFF5252)
                                      : const Color(0xFF00E676),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Legend
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _legendItem('Free', const Color(0xFF00E676)),
                          const SizedBox(width: 16),
                          _legendItem('Occupied', const Color(0xFFFF5252)),
                          const SizedBox(width: 16),
                          _legendItem('Reserved', const Color(0xFFFFAB40)),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),

              // Slots grid
              slots.isEmpty
                  ? SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          children: const [
                            Icon(Icons.local_parking_rounded,
                                color: Colors.white24, size: 48),
                            SizedBox(height: 12),
                            Text('No slots found for this zone',
                                style: TextStyle(
                                    color: Colors.white38, fontSize: 14)),
                          ],
                        ),
                      ),
                    )
                  : SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 1.3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final slot = slots[index];
                            return _slotTile(slot);
                          },
                          childCount: slots.length,
                        ),
                      ),
                    ),
            ],
          );
        },
      ),
    );
  }

  Widget _slotTile(ParkingSlot slot) {
    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData icon;

    switch (slot.status) {
      case SlotStatus.free:
        bgColor = const Color(0xFF00E676).withOpacity(0.12);
        borderColor = const Color(0xFF00E676).withOpacity(0.35);
        textColor = const Color(0xFF00E676);
        icon = Icons.check_rounded;
        break;
      case SlotStatus.occupied:
        bgColor = const Color(0xFFFF5252).withOpacity(0.12);
        borderColor = const Color(0xFFFF5252).withOpacity(0.35);
        textColor = const Color(0xFFFF5252);
        icon = Icons.directions_car_rounded;
        break;
      case SlotStatus.reserved:
        bgColor = const Color(0xFFFFAB40).withOpacity(0.12);
        borderColor = const Color(0xFFFFAB40).withOpacity(0.35);
        textColor = const Color(0xFFFFAB40);
        icon = Icons.bookmark_rounded;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: textColor, size: 18),
          const SizedBox(height: 6),
          Text(
            slot.name,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, int value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF141824),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Column(
          children: [
            Text('$value',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: color)),
            const SizedBox(height: 2),
            Text(label,
                style:
                    const TextStyle(fontSize: 11, color: Colors.white38)),
          ],
        ),
      ),
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 10, height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.white38)),
      ],
    );
  }
}