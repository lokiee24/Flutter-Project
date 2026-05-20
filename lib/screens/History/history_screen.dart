import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/database_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  String _filter = 'all'; // all, active, completed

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

  String _formatTime(String? isoString) {
    if (isoString == null) return '-';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final hour = dt.hour.toString().padLeft(2, '0');
      final min = dt.minute.toString().padLeft(2, '0');
      final day = dt.day.toString().padLeft(2, '0');
      final month = dt.month.toString().padLeft(2, '0');
      return '$day/$month  $hour:$min';
    } catch (_) {
      return isoString;
    }
  }

  String _duration(String? entry, String? exit) {
    if (entry == null) return '-';
    try {
      final start = DateTime.parse(entry);
      final end = exit != null ? DateTime.parse(exit) : DateTime.now();
      final diff = end.difference(start);
      if (diff.inHours > 0) return '${diff.inHours}h ${diff.inMinutes % 60}m';
      return '${diff.inMinutes}m';
    } catch (_) {
      return '-';
    }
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
        title: const Text('Session History',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: db.getAllSessions(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                    color: Color(0xFF00D4FF), strokeWidth: 2),
              );
            }

            final allSessions = snapshot.data ?? [];

            // Apply filter
            final sessions = allSessions.where((s) {
              if (_filter == 'active') return s['status'] == 'active';
              if (_filter == 'completed') return s['status'] == 'completed';
              return true;
            }).toList();

            // Sort: newest first
            sessions.sort((a, b) {
              final aTime = a['entryTime'] as String? ?? '';
              final bTime = b['entryTime'] as String? ?? '';
              return bTime.compareTo(aTime);
            });

            final activeCount =
                allSessions.where((s) => s['status'] == 'active').length;
            final completedCount =
                allSessions.where((s) => s['status'] == 'completed').length;

            return CustomScrollView(
              slivers: [
                // Summary cards
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Row(
                      children: [
                        _summaryCard('Total', allSessions.length,
                            const Color(0xFF00D4FF)),
                        const SizedBox(width: 10),
                        _summaryCard(
                            'Active', activeCount, const Color(0xFF00E676)),
                        const SizedBox(width: 10),
                        _summaryCard('Completed', completedCount,
                            const Color(0xFFFFAB40)),
                      ],
                    ),
                  ),
                ),

                // Filter tabs
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Row(
                      children: [
                        _filterTab('All', 'all'),
                        const SizedBox(width: 8),
                        _filterTab('Active', 'active'),
                        const SizedBox(width: 8),
                        _filterTab('Completed', 'completed'),
                      ],
                    ),
                  ),
                ),

                // Session list
                sessions.isEmpty
                    ? SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(48),
                          child: Column(
                            children: const [
                              Icon(Icons.history_rounded,
                                  color: Colors.white38, size: 52),
                              SizedBox(height: 14),
                              Text('No sessions found',
                                  style: TextStyle(
                                      color: Colors.white38, fontSize: 15)),
                            ],
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => _sessionCard(sessions[i]),
                            childCount: sessions.length,
                          ),
                        ),
                      ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _sessionCard(Map<String, dynamic> s) {
    final isActive = s['status'] == 'active';
    final statusColor =
        isActive ? const Color(0xFF00E676) : const Color(0xFFFFAB40);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141824),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: vehicle + status badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.directions_car_rounded,
                      color: Colors.white54, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    s['vehicle'] ?? '-',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor.withOpacity(0.3)),
                ),
                child: Text(
                  isActive ? 'Active' : 'Completed',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: Colors.white.withOpacity(0.06)),
          const SizedBox(height: 10),

          // Details grid
          Row(
            children: [
              Expanded(child: _detail('Driver', s['name'] ?? '-')),
              Expanded(child: _detail('Phone', s['phone'] ?? '-')),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                  child: _detail(
                      'Slot', '${s['zone'] ?? '-'} / ${s['slot'] ?? '-'}')),
              Expanded(
                  child: _detail(
                      'Duration', _duration(s['entryTime'], s['exitTime']))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                  child: _detail('Entry', _formatTime(s['entryTime'] as String?))),
              Expanded(
                  child: _detail('Exit',
                      isActive ? 'Still parked' : _formatTime(s['exitTime'] as String?))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 11, color: Colors.white38)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70)),
        ],
      );

  Widget _summaryCard(String label, int value, Color color) => Expanded(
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
                      fontSize: 22,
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

  Widget _filterTab(String label, String value) => GestureDetector(
        onTap: () => setState(() => _filter = value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: _filter == value
                ? const Color(0xFF00D4FF).withOpacity(0.15)
                : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _filter == value
                  ? const Color(0xFF00D4FF).withOpacity(0.4)
                  : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _filter == value
                  ? const Color(0xFF00D4FF)
                  : Colors.white38,
            ),
          ),
        ),
      );
}