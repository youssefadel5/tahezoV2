import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

/// حط الـ App ID بتاع OneSignal هنا (من Settings → Keys & IDs)
const String oneSignalAppId = '05151760-1024-4da7-9fd9-df9965be8f8f';

/// مفتاح عام عشان نقدر نعرض إشعار (SnackBar) فوق أي شاشة حتى لو المستخدم
/// مش واقف في شاشة معينة وقت وصول الإشعار.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class NotificationService {
  static final NotificationService _instance =
      NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (oneSignalAppId.startsWith('ضيف_')) {
      // لسه مفيش App ID متحط، متكملش عشان متضربش error
      return;
    }

    OneSignal.initialize(oneSignalAppId);
    await OneSignal.Notifications.requestPermission(true);

    // لما إشعار يوصل والتطبيق مفتوح قدام المستخدم، نوريه SnackBar بدل
    // ما يظهر كإشعار نظام عادي (تقدر تشيل الجزء ده لو عايز يظهر عادي)
    OneSignal.Notifications.addForegroundWillDisplayListener((event) {
      event.preventDefault();
      final title = event.notification.title ?? 'جهزها';
      final body = event.notification.body ?? '';
      final context = navigatorKey.currentContext;
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            content: Row(
              children: [
                const Icon(Icons.notifications_active_rounded,
                    color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style:
                              const TextStyle(fontWeight: FontWeight.bold)),
                      if (body.isNotEmpty) Text(body),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }
    });
  }

  /// بيسجل الـ Player ID بتاع الجهاز الحالي في بروفايل المستخدم على
  /// Firestore، عشان لما شريكه يعلّم على حاجة نقدر نبعتله إشعار مباشرة
  Future<void> registerToken(String uid) async {
    await init();
    if (oneSignalAppId.startsWith('ضيف_')) return;

    try {
      final playerId = OneSignal.User.pushSubscription.id;
      if (playerId != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .update({'oneSignalId': playerId});
      }
      // لو الـ Player ID اتغير بعدين، نحدّثه تلقائيًا
      OneSignal.User.pushSubscription.addObserver((state) async {
        final id = state.current.id;
        if (id != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .update({'oneSignalId': id});
        }
      });
    } catch (_) {
      // لو حصل خطأ (مثلاً المستخدم رفض صلاحية الإشعارات) نتجاهله بهدوء
    }
  }
}
