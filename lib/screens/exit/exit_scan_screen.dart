import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:smart_parking_event/services/database_service.dart';

class ExitScreen extends StatefulWidget {
  const ExitScreen({super.key});

  @override
  State<ExitScreen> createState() => _ExitScreenState();
}

class _ExitScreenState extends State<ExitScreen>
    with SingleTickerProviderStateMixin {
  final _vehicle = TextEditingController();
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isProcessing = false;
  bool _isLoading = false;
  bool _useScanner = true;

  // Billing details shown after scan
  Map<String, dynamic>? _billDetails;

  // ── Pricing config ────────────────────────────────────────────
  static const double _ratePerHour = 10.0; // ₹10 per hour
  static const double _minimumCharge = 10.0; // minimum ₹10

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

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
    _scannerController.dispose();
    _vehicle.dispose();
    _animController.dispose();
    super.dispose();
  }

  // ── Calculate bill ────────────────────────────────────────────
  Map<String, dynamic> _calculateBill(String entryTimeStr) {
    final entryTime = DateTime.parse(entryTimeStr).toLocal();
    final exitTime = DateTime.now();
    final duration = exitTime.difference(entryTime);

    final totalMinutes = duration.inMinutes;
    final hours = duration.inHours;
    final minutes = totalMinutes % 60;

    // ✅ Exact time billing — charge per minute, no rounding up
    // ₹10/hour = ₹0.1667 per minute
    final exactHours = totalMinutes / 60.0;
    double amount = exactHours * _ratePerHour;

    // Minimum charge ₹10
    if (amount < _minimumCharge) amount = _minimumCharge;

    // Round to nearest rupee
    amount = (amount).roundToDouble();

    return {
      'entryTime': entryTime,
      'exitTime': exitTime,
      'hours': hours,
      'minutes': minutes,
      'totalMinutes': totalMinutes,
      'exactHours': exactHours,
      'amount': amount,
      'durationText': hours > 0
          ? '${hours}h ${minutes}m'
          : '${minutes}m',
    };
  }

  // ── QR Scanned ────────────────────────────────────────────────
  Future<void> _onQRDetected(String sessionId) async {
    if (_isProcessing) return;
    _isProcessing = true;
    _scannerController.stop();

    try {
      final db = context.read<DatabaseService>();
      final sessionData = await db.getSessionById(sessionId);

      if (sessionData == null) {
        _snack('Session not found!', isError: true);
        _scannerController.start();
        _isProcessing = false;
        return;
      }

      if (sessionData['status'] == 'completed') {
        _snack('This session is already completed!', isError: true);
        _scannerController.start();
        _isProcessing = false;
        return;
      }

      final bill = _calculateBill(sessionData['entryTime'] as String);

      setState(() {
        _billDetails = {
          ...sessionData,
          'sessionId': sessionId,
          ...bill,
        };
      });

    } catch (e) {
      _snack('Error reading QR. Try again.', isError: true);
      _scannerController.start();
      _isProcessing = false;
    }
  }

  // ── Manual vehicle lookup ─────────────────────────────────────
  Future<void> _manualLookup() async {
    if (_vehicle.text.trim().isEmpty) {
      _snack('Please enter vehicle number', isError: true);
      return;
    }
    setState(() => _isLoading = true);

    try {
      final db = context.read<DatabaseService>();
      final sessionData = await db.getSessionByVehicle(
          _vehicle.text.trim().toUpperCase());

      if (sessionData == null) {
        _snack('No active session found for this vehicle', isError: true);
        setState(() => _isLoading = false);
        return;
      }

      final bill = _calculateBill(sessionData['entryTime'] as String);
      setState(() {
        _billDetails = {
          ...sessionData,
          ...bill,
        };
        _isLoading = false;
      });
    } catch (e) {
      _snack('Error finding session. Try again.', isError: true);
      setState(() => _isLoading = false);
    }
  }

  // ── Confirm exit and complete session ─────────────────────────
  Future<void> _confirmExit() async {
    if (_billDetails == null) return;
    setState(() => _isLoading = true);

    try {
      final db = context.read<DatabaseService>();
      final sessionId = _billDetails!['sessionId'] as String?;
      final vehicle = _billDetails!['vehicle'] as String?;

      if (sessionId != null) {
        await db.completeSessionWithBill(
          sessionId: sessionId,
          amount: _billDetails!['amount'] as double,
        );
      } else if (vehicle != null) {
        await db.completeExitWithBill(
          vehicle: vehicle,
          amount: _billDetails!['amount'] as double,
        );
      }

      if (mounted) {
        _showPaymentSuccess(_billDetails!['amount'] as double);
      }
    } catch (e) {
      _snack('Error processing exit. Try again.', isError: true);
      setState(() => _isLoading = false);
    }
  }

  void _showPaymentSuccess(double amount) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141824),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFF00E676).withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: Color(0xFF00E676), size: 36),
            ),
            const SizedBox(height: 16),
            const Text('Exit Complete!',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(height: 8),
            Text(
              'Amount Collected: ₹${amount.toStringAsFixed(0)}',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF00E676)),
            ),
            const SizedBox(height: 6),
            const Text('Slot is now free',
                style: TextStyle(fontSize: 13, color: Colors.white38)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00E676),
                  foregroundColor: const Color(0xFF0A0E1A),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Done',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor:
          isError ? const Color(0xFFE53935) : const Color(0xFF00C853),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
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
        title: const Text('Vehicle Exit',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
        actions: [
          if (_billDetails == null)
            GestureDetector(
              onTap: () {
                setState(() {
                  _useScanner = !_useScanner;
                  _billDetails = null;
                });
                if (_useScanner) _scannerController.start();
              },
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF5252).withOpacity(0.10),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: const Color(0xFFFF5252).withOpacity(0.3)),
                ),
                child: Text(
                  _useScanner ? 'Manual' : 'Scan QR',
                  style: const TextStyle(
                      color: Color(0xFFFF5252),
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: _billDetails != null
            ? _buildBillScreen()
            : _useScanner
                ? _buildScanner()
                : _buildManual(),
      ),
    );
  }

  // ── QR Scanner ───────────────────────────────────────────────
  Widget _buildScanner() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFF5252).withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: const Color(0xFFFF5252).withOpacity(0.2)),
            ),
            child: const Row(
              children: [
                Icon(Icons.qr_code_scanner_rounded,
                    color: Color(0xFFFF5252), size: 22),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Scan driver\'s QR code to calculate parking fee',
                    style: TextStyle(fontSize: 13, color: Colors.white54),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  MobileScanner(
                    controller: _scannerController,
                    onDetect: (capture) {
                      final barcode = capture.barcodes.firstOrNull;
                      final val = barcode?.rawValue;
                      if (val != null && val.isNotEmpty) {
                        _onQRDetected(val);
                      }
                    },
                  ),
                  Center(
                    child: Container(
                      width: 220, height: 220,
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: const Color(0xFFFF5252), width: 2.5),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  if (_isProcessing)
                    Container(
                      color: Colors.black54,
                      child: const Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFFFF5252)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Manual Entry ─────────────────────────────────────────────
  Widget _buildManual() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Vehicle Number',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white54)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF141824),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.07)),
            ),
            child: TextField(
              controller: _vehicle,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(color: Colors.white, fontSize: 15),
              decoration: const InputDecoration(
                hintText: 'e.g. TN01AB1234',
                hintStyle:
                    TextStyle(color: Colors.white24, fontSize: 15),
                prefixIcon: Icon(Icons.directions_car_outlined,
                    color: Colors.white30, size: 20),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                    horizontal: 16, vertical: 18),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _manualLookup,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5252),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 22, width: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : const Text('Calculate Bill',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bill Screen ──────────────────────────────────────────────
  Widget _buildBillScreen() {
    final bill = _billDetails!;
    final amount = bill['amount'] as double;
    final durationText = bill['durationText'] as String;
    final hours = bill['hours'] as int;
    final minutes = bill['minutes'] as int;
    final exactHours = bill['exactHours'] as double;
    final entryTime = bill['entryTime'] as DateTime;
    final exitTime = bill['exitTime'] as DateTime;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Bill header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF141824),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              children: [
                const Icon(Icons.receipt_long_rounded,
                    color: Color(0xFFFFAB40), size: 36),
                const SizedBox(height: 12),
                const Text('Parking Bill',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(height: 20),

                // Duration box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D4FF).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: const Color(0xFF00D4FF).withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.access_time_rounded,
                          color: Color(0xFF00D4FF), size: 22),
                      const SizedBox(width: 10),
                      Text(
                        'Parked for $durationText',
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF00D4FF)),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Amount box
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: const Color(0xFF00E676).withOpacity(0.2)),
                  ),
                  child: Column(
                    children: [
                      const Text('Amount to Collect',
                          style: TextStyle(
                              fontSize: 13, color: Colors.white38)),
                      const SizedBox(height: 8),
                      Text(
                        '₹${amount.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF00E676)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Billing breakdown
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF141824),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Billing Breakdown',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(height: 14),
                _billRow('Entry Time', _formatTime(entryTime)),
                _divider(),
                _billRow('Exit Time', _formatTime(exitTime)),
                _divider(),
                _billRow('Duration',
                    '${hours > 0 ? "${hours}h " : ""}${minutes}m'),
                _divider(),
                _billRow('Exact Hours',
                    '${exactHours.toStringAsFixed(2)} hrs'),
                _divider(),
                _billRow('Rate', '₹$_ratePerHour / hour'),
                _divider(),
                _billRow('Total', '₹${amount.toStringAsFixed(0)}',
                    highlight: true),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Driver details
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF141824),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              children: [
                _billRow('Driver', bill['name'] ?? '-'),
                _divider(),
                _billRow('Vehicle', bill['vehicle'] ?? '-'),
                _divider(),
                _billRow('Zone', bill['zone'] ?? '-'),
                _divider(),
                _billRow('Slot', bill['slot'] ?? '-'),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Confirm exit button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _confirmExit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00E676),
                foregroundColor: const Color(0xFF0A0E1A),
                disabledBackgroundColor:
                    const Color(0xFF00E676).withOpacity(0.3),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 22, width: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Color(0xFF0A0E1A)))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle_rounded, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          'Collected ₹${amount.toStringAsFixed(0)} — Exit',
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 12),

          // Cancel / rescan button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: () {
                setState(() {
                  _billDetails = null;
                  _isProcessing = false;
                });
                if (_useScanner) _scannerController.start();
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.white.withOpacity(0.15)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Scan Again',
                  style: TextStyle(color: Colors.white54, fontSize: 14)),
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _billRow(String label, String value, {bool highlight = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 13, color: Colors.white38)),
            Text(value,
                style: TextStyle(
                    fontSize: highlight ? 16 : 13,
                    fontWeight: highlight
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: highlight
                        ? const Color(0xFF00E676)
                        : Colors.white)),
          ],
        ),
      );

  Widget _divider() =>
      Divider(height: 1, color: Colors.white.withOpacity(0.06));

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$d/$mo  $h:$m';
  }
}