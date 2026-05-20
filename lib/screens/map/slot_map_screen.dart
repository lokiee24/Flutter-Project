import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/parking_slot.dart';
import '../../services/database_service.dart';

class SlotMapScreen extends StatefulWidget {
  const SlotMapScreen({super.key});

  @override
  State<SlotMapScreen> createState() => _SlotMapScreenState();
}

class _SlotMapScreenState extends State<SlotMapScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  String _selectedZone = 'ZoneA';

  final List<Map<String, String>> _zones = [
    {'id': 'ZoneA', 'label': 'Zone A'},
    {'id': 'ZoneB', 'label': 'Zone B'},
    {'id': 'ZoneC', 'label': 'Zone C'},
    {'id': 'ZoneD', 'label': 'Zone D'},
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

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
        title: const Text('Slot Map',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Column(
          children: [
            // Zone selector tabs
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _zones.map((z) {
                    final selected = _selectedZone == z['id'];
                    return GestureDetector(
                      onTap: () => setState(() => _selectedZone = z['id']!),
                      child: Container(
                        margin: const EdgeInsets.only(right: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFF00D4FF).withOpacity(0.15)
                              : const Color(0xFF141824),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF00D4FF).withOpacity(0.5)
                                : Colors.white.withOpacity(0.07),
                          ),
                        ),
                        child: Text(
                          z['label']!,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? const Color(0xFF00D4FF)
                                : Colors.white38,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Live slot stream
            Expanded(
              child: StreamBuilder<List<ParkingSlot>>(
                stream: db.getSlots(_selectedZone),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF00D4FF), strokeWidth: 2),
                    );
                  }

                  final slots = snapshot.data ?? [];
                  final free = slots
                      .where((s) => s.status == SlotStatus.free)
                      .length;
                  final occupied = slots
                      .where((s) => s.status == SlotStatus.occupied)
                      .length;
                  final total = slots.length;
                  final pct =
                      total > 0 ? occupied / total : 0.0;

                  return CustomScrollView(
                    slivers: [
                      // Stats + bar
                      SliverToBoxAdapter(
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  _miniStat('Total', total,
                                      const Color(0xFF00D4FF)),
                                  const SizedBox(width: 10),
                                  _miniStat('Free', free,
                                      const Color(0xFF00E676)),
                                  const SizedBox(width: 10),
                                  _miniStat('Taken', occupied,
                                      const Color(0xFFFF5252)),
                                ],
                              ),
                              const SizedBox(height: 12),
                              // Occupancy bar
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF141824),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color:
                                          Colors.white.withOpacity(0.06)),
                                ),
                                child: Row(
                                  children: [
                                    const Text('Occupancy',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.white38)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          value: pct,
                                          minHeight: 7,
                                          backgroundColor: Colors.white10,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            pct > 0.8
                                                ? const Color(0xFFFF5252)
                                                : const Color(0xFF00E676),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      '${(pct * 100).toStringAsFixed(0)}%',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: pct > 0.8
                                            ? const Color(0xFFFF5252)
                                            : const Color(0xFF00E676),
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
                                  _legendDot('Free', const Color(0xFF00E676)),
                                  const SizedBox(width: 20),
                                  _legendDot(
                                      'Occupied', const Color(0xFFFF5252)),
                                  const SizedBox(width: 20),
                                  _legendDot(
                                      'Reserved', const Color(0xFFFFAB40)),
                                ],
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),

                      // Slot grid
                      slots.isEmpty
                          ? SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.all(40),
                                child: Column(
                                  children: const [
                                    Icon(Icons.local_parking_rounded,
                                        color: Colors.white38, size: 48),
                                    SizedBox(height: 12),
                                    Text('No slots found',
                                        style: TextStyle(
                                            color: Colors.white38,
                                            fontSize: 14)),
                                  ],
                                ),
                              ),
                            )
                          : SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                  20, 0, 20, 30),
                              sliver: SliverGrid(
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 4,
                                  childAspectRatio: 1.1,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) =>
                                      _slotTile(slots[index]),
                                  childCount: slots.length,
                                ),
                              ),
                            ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slotTile(ParkingSlot slot) {
    Color bg, border, fg;
    IconData icon;

    switch (slot.status) {
      case SlotStatus.free:
        bg = const Color(0xFF00E676).withOpacity(0.10);
        border = const Color(0xFF00E676).withOpacity(0.3);
        fg = const Color(0xFF00E676);
        icon = Icons.check_rounded;
        break;
      case SlotStatus.occupied:
        bg = const Color(0xFFFF5252).withOpacity(0.10);
        border = const Color(0xFFFF5252).withOpacity(0.3);
        fg = const Color(0xFFFF5252);
        icon = Icons.directions_car_rounded;
        break;
      case SlotStatus.reserved:
        bg = const Color(0xFFFFAB40).withOpacity(0.10);
        border = const Color(0xFFFFAB40).withOpacity(0.3);
        fg = const Color(0xFFFFAB40);
        icon = Icons.bookmark_rounded;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: fg, size: 16),
          const SizedBox(height: 4),
          Text(
            slot.name.split('-').last, // show just the number e.g. "01"
            style: TextStyle(
                color: fg, fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, int value, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF141824),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: Colors.white.withOpacity(0.06)),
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
                  style: const TextStyle(
                      fontSize: 11, color: Colors.white38)),
            ],
          ),
        ),
      );

  Widget _legendDot(String label, Color color) => Row(
        children: [
          Container(
              width: 9, height: 9,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: color)),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(
                  fontSize: 12, color: Colors.white38)),
        ],
      );
}