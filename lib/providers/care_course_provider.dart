import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/notification_service.dart';
import '../models/care_course.dart';
import '../models/face_scan_result.dart';
import '../utils/care_course_planner.dart';

/// Injectable seam for care-course re-scan reminders (tests use a fake).
abstract class CareCourseReminderScheduler {
  Future<bool> areRoutineRemindersEnabled();

  Future<void> scheduleRescanReminder({
    required String languageCode,
    required DateTime when,
    String? countryCode,
  });

  Future<void> cancelRescanReminder();
}

class NotificationCareCourseReminderScheduler
    implements CareCourseReminderScheduler {
  @override
  Future<bool> areRoutineRemindersEnabled() {
    return NotificationService.instance.areRoutineRemindersEnabled();
  }

  @override
  Future<void> scheduleRescanReminder({
    required String languageCode,
    required DateTime when,
    String? countryCode,
  }) {
    return NotificationService.instance.scheduleCareCourseRescanReminder(
      languageCode: languageCode,
      when: when,
      countryCode: countryCode,
    );
  }

  @override
  Future<void> cancelRescanReminder() {
    return NotificationService.instance.cancelCareCourseRescanReminder();
  }
}

class CareCourseProvider extends ChangeNotifier {
  CareCourseProvider({CareCourseReminderScheduler? reminderScheduler})
      : reminderScheduler =
            reminderScheduler ?? NotificationCareCourseReminderScheduler();

  static String prefsKey(String userId) => 'care_course_$userId';

  final CareCourseReminderScheduler reminderScheduler;

  CareCourse? _course;
  bool _loading = false;
  String? _languageCode = 'en';
  String? _countryCode;

  CareCourse? get course => _course;
  bool get isLoading => _loading;
  bool get hasActiveCourse => _course?.isActive ?? false;

  Future<void> load(String? userId) async {
    if (userId == null || userId.isEmpty) {
      _course = null;
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(prefsKey(userId));
      if (raw == null || raw.isEmpty) {
        _course = null;
      } else {
        _course = CareCourse.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      _course = null;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  CareCoursePlan preview({
    required FaceScanResult scan,
    required CareCourseKind kind,
    required String languageCode,
  }) {
    return CareCoursePlanner.plan(scan, kind, languageCode: languageCode);
  }

  Future<CareCourse> startFromPlan({
    required String userId,
    required CareCoursePlan plan,
    required String languageCode,
    String? countryCode,
  }) async {
    _languageCode = languageCode;
    _countryCode = countryCode;
    final course = CareCourse.fromPlan(userId: userId, plan: plan);
    await _persist(course);
    _course = course;
    notifyListeners();
    await _maybeScheduleReminder(course);
    return course;
  }

  /// Test / debug helper — same as [startFromPlan] without locale args.
  Future<CareCourse> debugStartPlan({
    required String userId,
    required CareCoursePlan plan,
  }) {
    return startFromPlan(
      userId: userId,
      plan: plan,
      languageCode: _languageCode ?? 'en',
      countryCode: _countryCode,
    );
  }

  Future<void> stopCourse() async {
    final course = _course;
    if (course == null) return;
    final stopped = course.copyWith(stopped: true);
    await _persist(stopped);
    _course = stopped;
    notifyListeners();
    try {
      await reminderScheduler.cancelRescanReminder();
    } catch (_) {}
  }

  Future<void> clearStopped({String? userId}) async {
    final id = userId ?? _course?.userId;
    if (id == null || id.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey(id));
    _course = null;
    notifyListeners();
    try {
      await reminderScheduler.cancelRescanReminder();
    } catch (_) {}
  }

  Future<void> reset({String? userId}) async {
    final id = userId ?? _course?.userId;
    _course = null;
    _loading = false;
    notifyListeners();
    if (id != null && id.isNotEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(prefsKey(id));
      } catch (_) {}
    }
    try {
      await reminderScheduler.cancelRescanReminder();
    } catch (_) {}
  }

  Future<void> _maybeScheduleReminder(CareCourse course) async {
    try {
      final enabled = await reminderScheduler.areRoutineRemindersEnabled();
      if (!enabled) {
        await reminderScheduler.cancelRescanReminder();
        return;
      }
      await reminderScheduler.scheduleRescanReminder(
        languageCode: _languageCode ?? 'en',
        when: course.endsAt,
        countryCode: _countryCode,
      );
    } catch (_) {}
  }

  Future<void> _persist(CareCourse course) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey(course.userId), jsonEncode(course.toJson()));
  }
}
