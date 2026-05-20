import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_parking_event/screens/exit/exit_scan_screen.dart';
import '../../services/database_service.dart';
import '../../services/auth_service.dart';
import '../entry/entry_screen.dart';
import '../admin/admin_panel.dart';
import '../history/history_screen.dart';
import '../map/slot_map_screen.dart';

class VolunteerDashboard extends StatefulWidget {
  const VolunteerDashboard({super.key});

  @override
  State<VolunteerDashboard> createState() => _VolunteerDashboardState();
}

class _VolunteerDashboardState extends State<VolunteerDashboard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    await context.read<AuthService>().signOut();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = context.read<DatabaseService>();

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: FutureBuilder<Map<String, int>>(
            future: db.getDashboardStats(),
            builder: (context, snapshot) {
              final isLoading =
                  snapshot.connectionState == ConnectionState.waiting;
              final data =
                  snapshot.data ?? {'total': 0, 'free': 0, 'occupied': 0};

              return CustomScrollView(
                slivers: [
                  // Header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                      child: Row(
                        children: [
                          Container(
                            width: 42, height: 42,
                            decoration: BoxDecoration(
                              color:
                                  const Color(0xFF00D4FF).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.local_parking_rounded,
                                color: Color(0xFF00D4FF), size: 22),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Smart Parking',
                                  style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                              Text('Volunteer Dashboard',
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.white38)),
                            ],
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => setState(() {}),
                            child: Container(
                              width: 38, height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.06),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.refresh_rounded,
                                  color: Colors.white54, size: 20),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _signOut,
                            child: Container(
                              width: 38, height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF5252)
                                    .withOpacity(0.10),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.logout_rounded,
                                  color: Color(0xFFFF5252), size: 18),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Title
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Live Overview',
                              style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          SizedBox(height: 4),
                          Text('Real-time parking slot status',
                              style: TextStyle(
                                  fontSize: 14, color: Colors.white38)),
                        ],
                      ),
                    ),
                  ),

                  // Stats
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                      child: isLoading
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.all(32),
                                child: CircularProgressIndicator(
                                    color: Color(0xFF00D4FF), strokeWidth: 2),
                              ),
                            )
                          : Row(
                              children: [
                                _statCard('Total', data['total']!,
                                    Icons.grid_view_rounded,
                                    const Color(0xFF00D4FF)),
                                const SizedBox(width: 10),
                                _statCard('Free', data['free']!,
                                    Icons.check_circle_outline_rounded,
                                    const Color(0xFF00E676)),
                                const SizedBox(width: 10),
                                _statCard('Taken', data['occupied']!,
                                    Icons.directions_car_rounded,
                                    const Color(0xFFFF5252)),
                              ],
                            ),
                    ),
                  ),

                  // Occupancy bar
                  if (!isLoading && (data['total'] ?? 0) > 0)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                        child: _occupancyBar(data),
                      ),
                    ),

                  // Actions title
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
                      child: const Text('Actions',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                    ),
                  ),

                  // Action cards
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          _actionCard(
                            title: 'Vehicle Entry',
                            subtitle:
                                'Register a new vehicle & allocate slot',
                            icon: Icons.login_rounded,
                            color: const Color(0xFF00E676),
                            onTap: () => _push(const EntryScreen()),
                          ),
                          const SizedBox(height: 12),
                          _actionCard(
                            title: 'Vehicle Exit',
                            subtitle:
                                'Scan QR or manual exit & free the slot',
                            icon: Icons.logout_rounded,
                            color: const Color(0xFFFF5252),
                            onTap: () => _push(const ExitScreen()),
                          ),
                          const SizedBox(height: 12),
                          _actionCard(
                            title: 'Slot Map',
                            subtitle:
                                'Live visual map of all parking slots',
                            icon: Icons.map_rounded,
                            color: const Color(0xFF00D4FF),
                            onTap: () => _push(const SlotMapScreen()),
                          ),
                          const SizedBox(height: 12),
                          _actionCard(
                            title: 'Session History',
                            subtitle:
                                'View all past and active parking sessions',
                            icon: Icons.history_rounded,
                            color: const Color(0xFFFFAB40),
                            onTap: () => _push(const HistoryScreen()),
                          ),
                          const SizedBox(height: 12),
                          _actionCard(
                            title: 'Admin Panel',
                            subtitle:
                                'Manage zones, reset slots & sessions',
                            icon: Icons.admin_panel_settings_rounded,
                            color: Colors.white54,
                            onTap: () => _push(const AdminPanel()),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _push(Widget screen) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => screen));

  Widget _statCard(String label, int value, IconData icon, Color color) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF141824),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(height: 10),
              Text('$value',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: color)),
              const SizedBox(height: 2),
              Text(label,
                  style: const TextStyle(
                      fontSize: 12, color: Colors.white38)),
            ],
          ),
        ),
      );

  Widget _occupancyBar(Map<String, int> data) {
    final total = data['total']!;
    final occupied = data['occupied']!;
    final pct = total > 0 ? occupied / total : 0.0;
    final barColor =
        pct > 0.8 ? const Color(0xFFFF5252) : const Color(0xFF00E676);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141824),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Occupancy Rate',
                  style: TextStyle(
                      fontSize: 13,
                      color: Colors.white54,
                      fontWeight: FontWeight.w600)),
              Text('${(pct * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: barColor)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 8,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF141824),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
          ),
          child: Row(
            children: [
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                    const SizedBox(height: 3),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white38)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white24, size: 15),
            ],
          ),
        ),
      );
}