import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/database_service.dart';
import '../../services/auth_service.dart';

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  bool _isInitializing = false;
  bool _isClearing = false;
  String? _lastAction;

  // Customizable zone config
  final List<Map<String, dynamic>> _zoneConfig = [
    {'id': 'ZoneA', 'name': 'Zone A', 'slots': 10, 'enabled': true},
    {'id': 'ZoneB', 'name': 'Zone B', 'slots': 10, 'enabled': true},
    {'id': 'ZoneC', 'name': 'Zone C', 'slots': 10, 'enabled': true},
    {'id': 'ZoneD', 'name': 'Zone D', 'slots': 10, 'enabled': true},
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _initializeZones() async {
    final confirm = await _showConfirmDialog(
      'Initialize Zones',
      'This will create all zones and slots in Firebase. Existing data will be overwritten.',
      confirmColor: const Color(0xFF00D4FF),
      confirmLabel: 'Initialize',
    );
    if (!confirm) return;

    setState(() => _isInitializing = true);

    try {
      final db = context.read<DatabaseService>();
      await db.initializeZones();
      setState(() => _lastAction = 'Zones initialized successfully ✓');
      _showSnack('All zones initialized!');
    } catch (e) {
      _showSnack('Failed: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => _isInitializing = false);
    }
  }

  Future<void> _clearAllSessions() async {
    final confirm = await _showConfirmDialog(
      'Clear All Sessions',
      'This will delete all parking sessions. This cannot be undone.',
      confirmColor: const Color(0xFFFF5252),
      confirmLabel: 'Clear All',
    );
    if (!confirm) return;

    setState(() => _isClearing = true);
    try {
      final db = context.read<DatabaseService>();
      await db.clearAllSessions();
      setState(() => _lastAction = 'All sessions cleared ✓');
      _showSnack('All sessions cleared!');
    } catch (e) {
      _showSnack('Failed: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => _isClearing = false);
    }
  }

  Future<void> _resetAllSlots() async {
    final confirm = await _showConfirmDialog(
      'Reset All Slots',
      'This will set all parking slots back to "free". Active sessions will remain.',
      confirmColor: const Color(0xFFFFAB40),
      confirmLabel: 'Reset',
    );
    if (!confirm) return;

    try {
      final db = context.read<DatabaseService>();
      await db.resetAllSlots();
      setState(() => _lastAction = 'All slots reset to free ✓');
      _showSnack('All slots reset to free!');
    } catch (e) {
      _showSnack('Failed: ${e.toString()}', isError: true);
    }
  }

  Future<bool> _showConfirmDialog(
    String title,
    String message, {
    required Color confirmColor,
    required String confirmLabel,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF141824),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text(title,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
            content: Text(message,
                style: const TextStyle(color: Colors.white54, fontSize: 14)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel',
                    style: TextStyle(color: Colors.white38)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: confirmColor,
                  foregroundColor: const Color(0xFF0A0E1A),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(confirmLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? const Color(0xFFE53935) : const Color(0xFF00C853),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text('Admin Panel',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
        actions: [
          // Sign out
          GestureDetector(
            onTap: () async {
              await AuthService().signOut();
              if (mounted) {
                Navigator.pushNamedAndRemoveUntil(
                    context, '/login', (_) => false);
              }
            },
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFF5252).withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: const Color(0xFFFF5252).withOpacity(0.3)),
              ),
              child: const Text('Sign Out',
                  style: TextStyle(
                      color: Color(0xFFFF5252),
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF00D4FF).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: const Color(0xFF00D4FF).withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00D4FF).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.admin_panel_settings_rounded,
                          color: Color(0xFF00D4FF), size: 22),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Database Control',
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          SizedBox(height: 2),
                          Text('Manage zones, slots and sessions',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.white38)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (_lastAction != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: const Color(0xFF00E676).withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded,
                          color: Color(0xFF00E676), size: 16),
                      const SizedBox(width: 8),
                      Text(_lastAction!,
                          style: const TextStyle(
                              fontSize: 13, color: Color(0xFF00E676))),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Zone Config section
              const Text('Zone Configuration',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 4),
              const Text('Zones that will be created on initialization',
                  style: TextStyle(fontSize: 12, color: Colors.white38)),
              const SizedBox(height: 12),

              ..._zoneConfig.map((zone) => _zoneConfigCard(zone)),

              const SizedBox(height: 24),

              // Actions section
              const Text('Actions',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 12),

              _adminActionCard(
                icon: Icons.refresh_rounded,
                title: 'Initialize Zones & Slots',
                subtitle:
                    'Creates all zones with slots in Firebase. Safe to re-run.',
                color: const Color(0xFF00D4FF),
                isLoading: _isInitializing,
                onTap: _initializeZones,
              ),
              const SizedBox(height: 10),

              _adminActionCard(
                icon: Icons.restore_rounded,
                title: 'Reset All Slots to Free',
                subtitle:
                    'Sets every slot status back to free. Does not delete sessions.',
                color: const Color(0xFFFFAB40),
                onTap: _resetAllSlots,
              ),
              const SizedBox(height: 10),

              _adminActionCard(
                icon: Icons.delete_sweep_rounded,
                title: 'Clear All Sessions',
                subtitle:
                    'Permanently deletes all parking session records.',
                color: const Color(0xFFFF5252),
                isLoading: _isClearing,
                onTap: _clearAllSessions,
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _zoneConfigCard(Map<String, dynamic> zone) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF141824),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF00D4FF).withOpacity(0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.grid_view_rounded,
                color: Color(0xFF00D4FF), size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(zone['name'] as String,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
                Text('${zone['slots']} slots',
                    style: const TextStyle(
                        fontSize: 12, color: Colors.white38)),
              ],
            ),
          ),
          Switch(
            value: zone['enabled'] as bool,
            onChanged: (val) => setState(() => zone['enabled'] = val),
            activeColor: const Color(0xFF00D4FF),
            inactiveTrackColor: Colors.white12,
          ),
        ],
      ),
    );
  }

  Widget _adminActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF141824),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: isLoading
                  ? Padding(
                      padding: const EdgeInsets.all(11),
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: color),
                    )
                  : Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: Colors.white38)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white38, size: 14),
          ],
        ),
      ),
    );
  }
}