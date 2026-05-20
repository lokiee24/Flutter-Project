import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';
import 'package:smart_parking_event/services/database_service.dart';
import 'package:smart_parking_event/services/whatsapp_service.dart';

class EntryScreen extends StatefulWidget {
  const EntryScreen({super.key});

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen>
    with SingleTickerProviderStateMixin {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _vehicle = TextEditingController();
  final _screenshotController = ScreenshotController();
  bool _isLoading = false;
  bool _isSending = false;
  bool _whatsappSent = false;
  String? _sessionId;
  String? _assignedSlot;
  String? _assignedZone;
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
    _animController.dispose();
    _name.dispose();
    _phone.dispose();
    _vehicle.dispose();
    super.dispose();
  }

  Future<void> _allocate() async {
    if (_name.text.trim().isEmpty ||
        _phone.text.trim().isEmpty ||
        _vehicle.text.trim().isEmpty) {
      _snack('Please fill all fields', isError: true);
      return;
    }
    if (_phone.text.trim().length < 10) {
      _snack('Please enter a valid 10-digit phone number', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final db = context.read<DatabaseService>();
      final result = await db.allocateParking(
        _name.text.trim(),
        _phone.text.trim(),
        _vehicle.text.trim().toUpperCase(),
      );

      setState(() {
        _sessionId = result['sessionId'];
        _assignedSlot = result['slot'];
        _assignedZone = result['zone'];
        _isLoading = false;
        _isSending = true;
      });

      // Wait for QR widget to render on screen
      await Future.delayed(const Duration(milliseconds: 600));

      // Capture QR as image
      final imageBytes = await _screenshotController.capture(pixelRatio: 3.0);

      if (imageBytes != null) {
        // Upload to Firebase + send WhatsApp AUTOMATICALLY
        final sent = await WhatsAppService.sendQRViaWhatsApp(
          phone: _phone.text.trim(),
          name: _name.text.trim(),
          vehicle: _vehicle.text.trim().toUpperCase(),
          zone: _assignedZone!,
          slot: _assignedSlot!,
          sessionId: _sessionId!,
          qrImageBytes: imageBytes,
        );
        setState(() {
          _whatsappSent = sent;
          _isSending = false;
        });
      } else {
        setState(() => _isSending = false);
        _snack('Could not capture QR image', isError: true);
      }

    } catch (e) {
      setState(() {
        _isLoading = false;
        _isSending = false;
      });
      _snack(
        e.toString().contains('No free slot')
            ? 'No free slots available right now'
            : 'Something went wrong. Try again.',
        isError: true,
      );
    }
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
        title: const Text('Vehicle Entry',
            style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: _sessionId != null ? _buildSuccess() : _buildForm(),
      ),
    );
  }

  // ── Entry Form ───────────────────────────────────────────────
  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF00E676).withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFF00E676).withOpacity(0.22)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.login_rounded,
                      color: Color(0xFF00E676), size: 22),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('New Vehicle Entry',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      SizedBox(height: 2),
                      Text(
                          'QR code auto-sent to driver via WhatsApp',
                          style: TextStyle(
                              fontSize: 12, color: Colors.white38)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _label('Driver Name'),
          const SizedBox(height: 8),
          _field(_name, 'e.g. Lokesh Kumar',
              Icons.person_outline_rounded),
          const SizedBox(height: 18),
          _label('Phone Number (WhatsApp)'),
          const SizedBox(height: 8),
          _field(_phone, 'e.g. 9876543210', Icons.phone_outlined,
              type: TextInputType.phone),
          const SizedBox(height: 18),
          _label('Vehicle Number'),
          const SizedBox(height: 8),
          _field(_vehicle, 'e.g. TN01AB1234',
              Icons.directions_car_outlined,
              caps: TextCapitalization.characters),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _allocate,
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
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_rounded, size: 20),
                        SizedBox(width: 8),
                        Text('Allocate Slot & Send QR',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Success Screen ───────────────────────────────────────────
  Widget _buildSuccess() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Slot allocated banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF00E676).withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: const Color(0xFF00E676).withOpacity(0.22)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E676).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.check_circle_rounded,
                      color: Color(0xFF00E676), size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Slot Allocated!',
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      Text(
                          'Zone: $_assignedZone  •  Slot: $_assignedSlot',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.white54)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // WhatsApp status banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF25D366).withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: const Color(0xFF25D366).withOpacity(0.25)),
            ),
            child: Row(
              children: [
                _isSending
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF25D366)))
                    : const Icon(Icons.chat_rounded,
                        color: Color(0xFF25D366), size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _isSending
                        ? 'Uploading QR & opening WhatsApp...'
                        : _whatsappSent
                            ? 'WhatsApp opened for ${_phone.text} ✓'
                            : 'WhatsApp sending failed',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF25D366)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ✅ Individual QR card wrapped in Screenshot
          Screenshot(
            controller: _screenshotController,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Text('🅿️ Smart Parking',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0A0E1A))),
                  const SizedBox(height: 4),
                  Text(
                    'Zone: $_assignedZone  •  Slot: $_assignedSlot',
                    style: const TextStyle(
                        fontSize: 13, color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Driver: ${_name.text}  •  Vehicle: ${_vehicle.text.toUpperCase()}',
                    style: const TextStyle(
                        fontSize: 12, color: Colors.black45),
                  ),
                  const SizedBox(height: 16),
                  // ✅ Unique QR per session
                  QrImageView(
                    data: _sessionId!,
                    version: QrVersions.auto,
                    size: 200,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  const Text('Show this QR at exit',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.black54)),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Driver info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF141824),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.06)),
            ),
            child: Column(
              children: [
                _infoRow('Driver', _name.text),
                _divider(),
                _infoRow('Phone', _phone.text),
                _divider(),
                _infoRow('Vehicle', _vehicle.text.toUpperCase()),
                _divider(),
                _infoRow('Zone', _assignedZone ?? '-'),
                _divider(),
                _infoRow('Slot', _assignedSlot ?? '-'),
              ],
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00D4FF),
                foregroundColor: const Color(0xFF0A0E1A),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: const Text('Done',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 13, color: Colors.white38)),
            Text(value,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ],
        ),
      );

  Widget _divider() =>
      Divider(height: 1, color: Colors.white.withOpacity(0.06));

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white54,
          letterSpacing: 0.3));

  Widget _field(
    TextEditingController c,
    String hint,
    IconData icon, {
    TextInputType? type,
    TextCapitalization caps = TextCapitalization.none,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF141824),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: TextField(
        controller: c,
        keyboardType: type,
        textCapitalization: caps,
        style: const TextStyle(color: Colors.white, fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              const TextStyle(color: Colors.white24, fontSize: 15),
          prefixIcon: Icon(icon, color: Colors.white30, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 18),
        ),
      ),
    );
  }
}