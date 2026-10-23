import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/notification_service.dart';
import '../providers/treatment_course_provider.dart';

/// Wipe on-device state after account deletion (or a hard logout wipe).
class LocalUserData {
  LocalUserData._();

  /// Clears SharedPreferences, notification schedules, treatment images,
  /// and the in-memory image cache. Language/tour flags go too — safer
  /// than leaving cached tiers/routines for a deleted account.
  static Future<void> clearEverything() async {
    try {
      await NotificationService.instance.cancelAllReminders();
    } catch (_) {}

    try {
      await TreatmentCourseProvider.wipeAllLocalCourseFiles();
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  }
}
