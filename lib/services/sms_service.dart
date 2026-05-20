import 'dart:convert';
import 'package:http/http.dart' as http;

class SmsService {
  // ⚠️ IMPORTANT: After testing, move this to a secure backend
  // Never expose API keys in production apps
  static const String _apiKey = 'luypdWpyljFegcdbhhT9X4uU5nT7l7RyLNsLbJrhRp4MYz3KxCgCsYcERwG3'; // Replace with your NEW key after regenerating

  /// Sends SMS to user after slot allocation
  static Future<bool> sendAllocationSMS({
    required String phone,
    required String name,
    required String vehicle,
    required String zone,
    required String slot,
    required String sessionId,
  }) async {
    final message =
        'Smart Parking: Slot Allocated!\n'
        'Name: $name\n'
        'Vehicle: $vehicle\n'
        'Zone: $zone | Slot: $slot\n'
        'Show this code at exit: $sessionId\n'
        'Thank you!';

    try {
      final response = await http.get(
        Uri.parse(
          'https://www.fast2sms.com/dev/bulkV2'
          '?authorization=$_apiKey'
          '&message=${Uri.encodeComponent(message)}'
          '&language=english'
          '&route=v'
          '&numbers=$phone',
        ),
        headers: {
          'cache-control': 'no-cache',
        },
      );

      final data = jsonDecode(response.body);
      if (data['return'] == true) {
        print('SMS sent successfully to $phone');
        return true;
      } else {
        print('SMS failed: ${data['message']}');
        return false;
      }
    } catch (e) {
      print('SMS error: $e');
      return false;
    }
  }
}