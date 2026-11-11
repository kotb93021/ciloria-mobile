import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/notification_service.dart';
import '../data/api_service.dart';
import '../models/care_course.dart';

/// One-time migration flag: clear locally planned courses (PROMPT 46 A2).
const kCareCourseServerMigrationFlag = 'care_course_server_v1_migrated';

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

/// Server-driven care course provider (PROMPT 46). Local storage = offline cache only.
class CareCourseProvider extends ChangeNotifier {
  CareCourseProvider({
    ApiService? apiService,
    CareCourseReminderScheduler? reminderScheduler,
  })  : _api = apiService ?? ApiService(),
        reminderScheduler =
            reminderScheduler ?? NotificationCareCourseReminderScheduler();

  static String prefsKey(String userId) => 'care_course_$userId';

  final ApiService _api;
  final CareCourseReminderScheduler reminderScheduler;

  CareCourse? _course;
  bool _loading = false;
  String? _token;
  String? _userId;
  String? _languageCode = 'en';
  String? _countryCode;
  String? _error;

  CareCourse? get course => _course;
  bool get isLoading => _loading;
  bool get hasActiveCourse => _course?.isActive ?? false;
  String? get error => _error;
  ApiService get apiService => _api;

  /// Test-only seam to inject a parsed course without hitting the network.
  @visibleForTesting
  void debugSetCourseForTest(CareCourse? course) {
    _course = course;
    notifyListeners();
  }

  Future<void> load(
    String? userId, {
    String? token,
    String languageCode = 'en',
    String? countryCode,
  }) async {
    _userId = userId;
    _token = token;
    _languageCode = languageCode;
    _countryCode = countryCode;
    if (userId == null || userId.isEmpty) {
      _course = null;
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    try {
      await ensureServerMigration();
      if (token != null && token.isNotEmpty) {
        try {
          final raw = await _api.fetchCareCourseCurrent(
            token: token,
            languageCode: languageCode,
          );
          if (raw != null) {
            _course = CareCourse.fromServer(raw, userId: userId);
            await _cache(_course!);
          } else {
            _course = null;
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove(prefsKey(userId));
          }
        } catch (_) {
          // Offline: fall back to last server cache only.
          await _loadCache(userId);
        }
      } else {
        await _loadCache(userId);
      }
      _error = null;
    } catch (e) {
      _error = e.toString();
      await _loadCache(userId);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Clears any pre-46 locally planned courses once per install/user store.
  Future<void> ensureServerMigration() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(kCareCourseServerMigrationFlag) == true) return;
    final keys = prefs.getKeys().where((k) => k.startsWith('care_course_')).toList();
    for (final key in keys) {
      await prefs.remove(key);
    }
    await prefs.setBool(kCareCourseServerMigrationFlag, true);
  }

  Future<void> _loadCache(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(prefsKey(userId));
    if (raw == null || raw.isEmpty) {
      _course = null;
      return;
    }
    try {
      _course = CareCourse.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      _course = null;
    }
  }

  Future<void> _cache(CareCourse course) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey(course.userId), jsonEncode(course.toJson()));
  }

  /// Start (or replace) the active course on the server from the latest face scan.
  Future<CareCourse> startFromServer({
    required String userId,
    required String token,
    required String languageCode,
    String? countryCode,
    String? courseType,
  }) async {
    _userId = userId;
    _token = token;
    _languageCode = languageCode;
    _countryCode = countryCode;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await ensureServerMigration();
      final raw = await _api.startCareCourse(
        token: token,
        languageCode: languageCode,
        courseType: courseType,
      );
      final course = CareCourse.fromServer(raw, userId: userId);
      await _cache(course);
      _course = course;
      await _maybeScheduleReminder(course);
      return course;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> stopCourse() async {
    final course = _course;
    final token = _token;
    if (course == null) return;
    if (token != null && token.isNotEmpty && course.id > 0) {
      try {
        final raw = await _api.stopCareCourse(
          token: token,
          courseId: course.id,
          languageCode: _languageCode ?? 'en',
        );
        _course = CareCourse.fromServer(raw, userId: course.userId)
            .copyWith(stopped: true, status: 'stopped');
      } catch (_) {
        _course = course.copyWith(stopped: true, status: 'stopped');
      }
    } else {
      _course = course.copyWith(stopped: true, status: 'stopped');
    }
    await _cache(_course!);
    notifyListeners();
    try {
      await reminderScheduler.cancelRescanReminder();
    } catch (_) {}
  }

  Future<void> clearStopped({String? userId}) async {
    final id = userId ?? _course?.userId ?? _userId;
    if (id == null || id.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey(id));
    _course = null;
    notifyListeners();
    try {
      await reminderScheduler.cancelRescanReminder();
    } catch (_) {}
  }

  Future<void> reset() => clearStopped();

  Future<void> _maybeScheduleReminder(CareCourse course) async {
    try {
      final enabled = await reminderScheduler.areRoutineRemindersEnabled();
      if (!enabled) return;
      final when = course.endsAt.subtract(const Duration(days: 1));
      if (when.isBefore(DateTime.now())) return;
      await reminderScheduler.scheduleRescanReminder(
        languageCode: _languageCode ?? 'en',
        when: when,
        countryCode: _countryCode,
      );
    } catch (_) {}
  }
}
