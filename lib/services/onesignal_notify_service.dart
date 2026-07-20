import 'dart:convert';
import 'package:http/http.dart' as http;
import 'notification_service.dart' show oneSignalAppId;

/// حط الـ REST API Key بتاع OneSignal هنا (من Settings → Keys & IDs)
const String oneSignalRestApiKey =
    'os_v2_app_aukroyaqerg2ph6z36mwlpupr5elbglmftnuxuunhxdm5u22vr65726qm3m3jgcp5ymiznnmplkndo7nmrqr6aac3ikjn52eg6e34oq';

class OneSignalNotifyService {
  Future<void> sendToPlayer({
    required String playerId,
    required String title,
    required String body,
  }) async {
    if (oneSignalAppId.startsWith('ضيف_') ||
        oneSignalRestApiKey.startsWith('ضيف_')) {
      // لسه الإعدادات مش متحطة، متكملش
      return;
    }

    try {
      await http.post(
        Uri.parse('https://onesignal.com/api/v1/notifications'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Key $oneSignalRestApiKey',
        },
        body: jsonEncode({
          'app_id': oneSignalAppId,
          'include_subscription_ids': [playerId],
          'headings': {'ar': title, 'en': title},
          'contents': {'ar': body, 'en': body},
        }),
      );
    } catch (_) {
      // لو الإشعار فشل، نتجاهل الخطأ عشان ميوقفش عملية "شراء الحاجة"
    }
  }
}
