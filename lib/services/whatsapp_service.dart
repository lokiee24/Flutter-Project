import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatsAppService {
  /// Uploads QR image to Firebase Storage and sends WhatsApp automatically
  static Future<bool> sendQRViaWhatsApp({
    required String phone,
    required String name,
    required String vehicle,
    required String zone,
    required String slot,
    required String sessionId,
    required Uint8List qrImageBytes,
  }) async {
    try {
      // Step 1 — Upload QR image to Firebase Storage
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('qr_codes/$sessionId.png');

      final uploadTask = await storageRef.putData(
        qrImageBytes,
        SettableMetadata(contentType: 'image/png'),
      );

      // Step 2 — Get public download URL
      final qrImageUrl = await uploadTask.ref.getDownloadURL();

      // Step 3 — Clean phone number
      String cleanPhone = phone.trim();
      if (cleanPhone.startsWith('+')) {
        cleanPhone = cleanPhone.replaceAll('+', '');
      } else if (cleanPhone.startsWith('0')) {
        cleanPhone = '91${cleanPhone.substring(1)}';
      } else if (cleanPhone.length == 10) {
        cleanPhone = '91$cleanPhone';
      }

      // Step 4 — Build WhatsApp message with QR image link
      final message =
          '🅿️ *Smart Parking — Slot Allocated!*\n\n'
          '👤 *Name:* $name\n'
          '🚗 *Vehicle:* $vehicle\n'
          '📍 *Zone:* $zone\n'
          '🔢 *Slot:* $slot\n\n'
          '🔑 *Exit Code:* $sessionId\n\n'
          '📷 *Your QR Code:*\n'
          '$qrImageUrl\n\n'
          '⚠️ Open the link above to see your QR code.\n'
          'Show QR to volunteer at exit.\n\n'
          '_Smart Parking System_';

      // Step 5 — Open WhatsApp automatically
      final whatsappUrl = Uri.parse(
        'whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(message)}',
      );

      final webUrl = Uri.parse(
        'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}',
      );

      // Try app first, fallback to web
      try {
        final launched = await launchUrl(
          whatsappUrl,
          mode: LaunchMode.externalApplication,
        );
        if (launched) return true;
      } catch (_) {}

      final launched = await launchUrl(
        webUrl,
        mode: LaunchMode.externalApplication,
      );
      return launched;

    } catch (e) {
      print('WhatsApp QR send error: $e');
      return false;
    }
  }
}