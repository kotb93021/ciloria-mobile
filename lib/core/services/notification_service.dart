import '../../l10n/app_localizations.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../ui/theme.dart';

/// Local scheduled reminders for Ciloria (routine + fixed daily tip).
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _prefsEnabledKey = 'routine_notifications_enabled';
  static const String _prefsLanguageKey = 'routine_notifications_language';
  static const String _prefsCountryKey = 'routine_notifications_country';
  static const String _prefsMorningHourKey = 'routine_morning_hour';
  static const String _prefsMorningMinuteKey = 'routine_morning_minute';
  static const String _prefsEveningHourKey = 'routine_evening_hour';
  static const String _prefsEveningMinuteKey = 'routine_evening_minute';
  static const String _prefsDailyTipBodyKey = 'daily_tip_notification_body';
  static const String _prefsFirstNameKey = 'routine_notifications_first_name';

  static const String channelId = 'sera_routine_reminders';
  static const String channelName = 'Ciloria Routine Reminders';
  static const String channelDescription =
      'Daily morning and evening skincare routine reminders from Ciloria.';

  static const String tipChannelId = 'sera_daily_tip';
  static const String tipChannelName = 'Ciloria Daily Tip';
  static const String tipChannelDescription =
      'Daily skincare tip based on weather, cycle, and profile.';

  static const int morningNotificationId = 1001;
  static const int eveningNotificationId = 1002;
  static const int dailyTipNotificationId = 1003;
  static const int birthdayNotificationId = 1005;

  /// Base id for 15-day treatment-course evening check-in nudges (1100–1114).
  static const int treatmentCourseNotificationBaseId = 1100;
  static const int treatmentCourseEveningHour = 20;
  static const int treatmentCourseEveningMinute = 0;

  /// One-shot re-scan nudge at care-course end (PROMPT 43B).
  static const int careCourseRescanNotificationId = 1120;
  static const String _prefsBirthMonthKey = 'birthday_month';
  static const String _prefsBirthDayKey = 'birthday_day';

  /// Fixed daily tip time — automatic, not shown in Profile UI.
  /// Scheduled at 08:00 in the user's country timezone.
  static const int dailyTipHour = 8;
  static const int dailyTipMinute = 0;

  static const Map<String, String> _countryTimeZones = {
    'EG': 'Africa/Cairo',
    'SA': 'Asia/Riyadh',
    'AE': 'Asia/Dubai',
    'KW': 'Asia/Kuwait',
    'QA': 'Asia/Qatar',
    'BH': 'Asia/Bahrain',
    'OM': 'Asia/Muscat',
    'JO': 'Asia/Amman',
    'LB': 'Asia/Beirut',
    'IQ': 'Asia/Baghdad',
    'SY': 'Asia/Damascus',
    'PS': 'Asia/Gaza',
    'YE': 'Asia/Aden',
    'SD': 'Africa/Khartoum',
    'LY': 'Africa/Tripoli',
    'TN': 'Africa/Tunis',
    'DZ': 'Africa/Algiers',
    'MA': 'Africa/Casablanca',
    'MR': 'Africa/Nouakchott',
  };

  static const int defaultMorningHour = 7;
  static const int defaultMorningMinute = 0;
  static const int defaultEveningHour = 21;
  static const int defaultEveningMinute = 0;

  static const Color _channelColor = SeraColors.primaryPink;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  bool get isInitialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    await _configureLocalTimeZone();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/launcher_icon',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings: settings);

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: channelDescription,
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: true,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        tipChannelId,
        tipChannelName,
        description: tipChannelDescription,
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: true,
      ),
    );

    _initialized = true;
  }

  Future<void> bootstrap({
    required String languageCode,
    String? countryCode,
    String? firstName,
  }) async {
    await initialize();

    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_prefsEnabledKey) ?? true;
    await prefs.setBool(_prefsEnabledKey, enabled);
    await prefs.setString(_prefsLanguageKey, languageCode);
    if (countryCode != null && countryCode.trim().isNotEmpty) {
      await prefs.setString(_prefsCountryKey, countryCode.trim().toUpperCase());
    }
    if (firstName != null && firstName.trim().isNotEmpty) {
      await prefs.setString(_prefsFirstNameKey, firstName.trim());
    }

    final granted = await requestPermission();
    if (!granted) {
      await cancelAllReminders();
      return;
    }

    // Daily tip is always scheduled at 08:00 (country TZ), independent of
    // the morning/evening routine toggle the user sees in Profile.
    final tip = prefs.getString(_prefsDailyTipBodyKey);
    await scheduleDailyTipReminder(
      languageCode: languageCode,
      tipBody: tip,
      countryCode: countryCode,
    );

    if (enabled) {
      await scheduleDailyRoutineReminders(
        languageCode: languageCode,
        countryCode: countryCode,
        firstName: firstName,
      );
    } else {
      await cancelRoutineReminders();
    }
  }

  Future<bool> areRoutineRemindersEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefsEnabledKey) ?? true;
  }

  Future<TimeOfDay> getMorningTime() async {
    final prefs = await SharedPreferences.getInstance();
    return TimeOfDay(
      hour: prefs.getInt(_prefsMorningHourKey) ?? defaultMorningHour,
      minute: prefs.getInt(_prefsMorningMinuteKey) ?? defaultMorningMinute,
    );
  }

  Future<TimeOfDay> getEveningTime() async {
    final prefs = await SharedPreferences.getInstance();
    return TimeOfDay(
      hour: prefs.getInt(_prefsEveningHourKey) ?? defaultEveningHour,
      minute: prefs.getInt(_prefsEveningMinuteKey) ?? defaultEveningMinute,
    );
  }

  Future<bool> setRoutineRemindersEnabled({
    required bool enabled,
    required String languageCode,
  }) async {
    await initialize();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsEnabledKey, enabled);
    await prefs.setString(_prefsLanguageKey, languageCode);

    final granted = await requestPermission();
    if (!granted && enabled) {
      await prefs.setBool(_prefsEnabledKey, false);
      await cancelRoutineReminders();
      return false;
    }

    if (!enabled) {
      await cancelRoutineReminders();
    } else {
      await scheduleDailyRoutineReminders(languageCode: languageCode);
    }

    // Tip stays automatic even when routine reminders are off.
    final tip = prefs.getString(_prefsDailyTipBodyKey);
    await scheduleDailyTipReminder(languageCode: languageCode, tipBody: tip);
    return true;
  }

  Future<bool> updateRoutineTimes({
    required TimeOfDay morning,
    required TimeOfDay evening,
    required String languageCode,
  }) async {
    await initialize();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefsMorningHourKey, morning.hour);
    await prefs.setInt(_prefsMorningMinuteKey, morning.minute);
    await prefs.setInt(_prefsEveningHourKey, evening.hour);
    await prefs.setInt(_prefsEveningMinuteKey, evening.minute);

    final enabled = prefs.getBool(_prefsEnabledKey) ?? true;
    if (!enabled) {
      return true;
    }

    final granted = await requestPermission();
    if (!granted) {
      return false;
    }

    await scheduleAllReminders(languageCode: languageCode);
    return true;
  }

  /// Updates the body of the fixed 08:00 daily tip notification.
  Future<void> updateDailyTipBody({
    required String tip,
    required String languageCode,
    String? countryCode,
  }) async {
    final trimmed = tip.trim();
    if (trimmed.isEmpty) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsDailyTipBodyKey, trimmed);

    await scheduleDailyTipReminder(
      languageCode: languageCode,
      tipBody: trimmed,
      countryCode: countryCode,
    );
  }

  Future<bool> requestPermission() async {
    await initialize();

    if (kIsWeb) {
      return false;
    }

    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final notificationsGranted =
          await android?.requestNotificationsPermission() ?? true;
      await android?.requestExactAlarmsPermission();
      return notificationsGranted;
    }

    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final granted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return true;
  }

  Future<void> scheduleAllReminders({
    required String languageCode,
    String? countryCode,
    String? firstName,
  }) async {
    await scheduleDailyRoutineReminders(
      languageCode: languageCode,
      countryCode: countryCode,
      firstName: firstName,
    );
    final prefs = await SharedPreferences.getInstance();
    final tip = prefs.getString(_prefsDailyTipBodyKey);
    await scheduleDailyTipReminder(
      languageCode: languageCode,
      tipBody: tip,
      countryCode: countryCode,
    );
  }

  Future<void> scheduleDailyRoutineReminders({
    required String languageCode,
    String? countryCode,
    String? firstName,
  }) async {
    await initialize();
    await cancelRoutineReminders();

    final morning = await getMorningTime();
    final evening = await getEveningTime();
    final isArabic = languageCode.toLowerCase().startsWith('ar');
    final prefs = await SharedPreferences.getInstance();
    // 'EG' matches the app-wide default (LanguageProvider, backend
    // User.country) so a user with no detected country yet never gets a
    // dialect mismatch between in-app copy and notifications.
    final resolvedCountry =
        (countryCode ?? prefs.getString(_prefsCountryKey) ?? 'EG')
            .toUpperCase();
    await prefs.setString(_prefsCountryKey, resolvedCountry);
    if (firstName != null && firstName.trim().isNotEmpty) {
      await prefs.setString(_prefsFirstNameKey, firstName.trim());
    }
    final resolvedName =
        (firstName ?? prefs.getString(_prefsFirstNameKey) ?? '').trim();

    final copy = _routineCopy(
      isArabic: isArabic,
      isEgyptian: resolvedCountry == 'EG',
      name: resolvedName,
    );
    final details = _notificationDetails(
      channelId,
      channelName,
      channelDescription,
    );
    final scheduleMode = await _androidScheduleMode();

    await _plugin.zonedSchedule(
      id: morningNotificationId,
      title: copy.morningTitle,
      body: copy.morningBody,
      scheduledDate: _nextInstanceOfTime(
        hour: morning.hour,
        minute: morning.minute,
      ),
      notificationDetails: details,
      androidScheduleMode: scheduleMode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'routine_morning',
    );

    await _plugin.zonedSchedule(
      id: eveningNotificationId,
      title: copy.eveningTitle,
      body: copy.eveningBody,
      scheduledDate: _nextInstanceOfTime(
        hour: evening.hour,
        minute: evening.minute,
      ),
      notificationDetails: details,
      androidScheduleMode: scheduleMode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'routine_evening',
    );

    await prefs.setString(_prefsLanguageKey, languageCode);
  }

  ({
    String morningTitle,
    String morningBody,
    String eveningTitle,
    String eveningBody,
  })
  _routineCopy({
    required bool isArabic,
    required bool isEgyptian,
    String name = '',
  }) {
    final l10n = AppLocalizations(Locale(isArabic ? 'ar' : 'en'));
    final morningGreeting = l10n.notifMorningGreeting(name);
    final eveningGreeting = l10n.notifEveningGreeting(name);
    // Egyptian dialect currently shares MSA copy via l10n; dialect split can return later.
    return (
      morningTitle: l10n.notifMorningTitle,
      morningBody: l10n.notifMorningBody(greeting: morningGreeting),
      eveningTitle: l10n.notifEveningTitle,
      eveningBody: l10n.notifEveningBody(greeting: eveningGreeting),
    );
  }

  Future<void> scheduleDailyTipReminder({
    required String languageCode,
    String? tipBody,
    String? countryCode,
  }) async {
    await initialize();
    await _plugin.cancel(id: dailyTipNotificationId);

    final prefs = await SharedPreferences.getInstance();
    final resolvedCountry =
        (countryCode ?? prefs.getString(_prefsCountryKey) ?? 'EG')
            .toUpperCase();
    await prefs.setString(_prefsCountryKey, resolvedCountry);

    final isArabic = languageCode.toLowerCase().startsWith('ar');
    final tipL10n = AppLocalizations(Locale(isArabic ? 'ar' : 'en'));
    final body = (tipBody != null && tipBody.trim().isNotEmpty)
        ? tipBody.trim()
        : tipL10n.notifDailyTipFallbackBody;

    final details = _notificationDetails(
      tipChannelId,
      tipChannelName,
      tipChannelDescription,
    );
    final scheduleMode = await _androidScheduleMode();
    final location = _locationForCountry(resolvedCountry);

    await _plugin.zonedSchedule(
      id: dailyTipNotificationId,
      title: AppLocalizations(Locale(isArabic ? 'ar' : 'en')).notifDailyTipTitle,
      body: body,
      scheduledDate: _nextInstanceOfTime(
        hour: dailyTipHour,
        minute: dailyTipMinute,
        location: location,
      ),
      notificationDetails: details,
      androidScheduleMode: scheduleMode,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'daily_tip',
    );
  }

  Future<void> cancelRoutineReminders() async {
    await initialize();
    await _plugin.cancel(id: morningNotificationId);
    await _plugin.cancel(id: eveningNotificationId);
  }

  Future<void> cancelAllReminders() async {
    await initialize();
    await _plugin.cancel(id: morningNotificationId);
    await _plugin.cancel(id: eveningNotificationId);
    await _plugin.cancel(id: dailyTipNotificationId);
    await cancelTreatmentCourseReminders();
  }

  Future<void> scheduleTreatmentCourseReminders({
    required String languageCode,
    String? countryCode,
    int days = 15,
  }) async {
    await initialize();
    await cancelTreatmentCourseReminders();

    final prefs = await SharedPreferences.getInstance();
    final resolvedCountry =
        (countryCode ?? prefs.getString(_prefsCountryKey) ?? 'EG')
            .toUpperCase();
    final location = _locationForCountry(resolvedCountry);
    final isArabic = languageCode.toLowerCase().startsWith('ar');
    final details = _notificationDetails(
      tipChannelId,
      tipChannelName,
      tipChannelDescription,
    );
    final scheduleMode = await _androidScheduleMode();
    final now = tz.TZDateTime.now(location);

    for (var day = 0; day < days; day++) {
      var scheduled = tz.TZDateTime(
        location,
        now.year,
        now.month,
        now.day,
        treatmentCourseEveningHour,
        treatmentCourseEveningMinute,
      ).add(Duration(days: day));
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id: treatmentCourseNotificationBaseId + day,
        title: AppLocalizations(Locale(isArabic ? 'ar' : 'en')).notifCourseTitle,
        body: AppLocalizations(Locale(isArabic ? 'ar' : 'en')).notifCourseBody,
        scheduledDate: scheduled,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
        payload: 'treatment_course_checkin',
      );
    }
  }

  Future<void> cancelTreatmentCourseReminders() async {
    await initialize();
    for (var day = 0; day < 20; day++) {
      await _plugin.cancel(id: treatmentCourseNotificationBaseId + day);
    }
  }

  /// End-of-course re-scan reminder — only call when routine reminders are on.
  Future<void> scheduleCareCourseRescanReminder({
    required String languageCode,
    required DateTime when,
    String? countryCode,
  }) async {
    await initialize();
    await cancelCareCourseRescanReminder();

    final prefs = await SharedPreferences.getInstance();
    final resolvedCountry =
        (countryCode ?? prefs.getString(_prefsCountryKey) ?? 'EG')
            .toUpperCase();
    final location = _locationForCountry(resolvedCountry);
    final isArabic = languageCode.toLowerCase().startsWith('ar');
    final l10n = AppLocalizations(Locale(isArabic ? 'ar' : 'en'));
    final details = _notificationDetails(
      tipChannelId,
      tipChannelName,
      tipChannelDescription,
    );
    final scheduleMode = await _androidScheduleMode();
    final now = tz.TZDateTime.now(location);
    var scheduled = tz.TZDateTime(
      location,
      when.year,
      when.month,
      when.day,
      treatmentCourseEveningHour,
      treatmentCourseEveningMinute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = now.add(const Duration(hours: 1));
    }
    await _plugin.zonedSchedule(
      id: careCourseRescanNotificationId,
      title: l10n.notifCareCourseRescanTitle,
      body: l10n.notifCareCourseRescanBody,
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: scheduleMode,
      payload: 'care_course_rescan',
    );
  }

  Future<void> cancelCareCourseRescanReminder() async {
    await initialize();
    await _plugin.cancel(id: careCourseRescanNotificationId);
  }

  Future<void> scheduleBirthdayReminder({
    required DateTime birthDate,
    required String languageCode,
    String? firstName,
    String? countryCode,
  }) async {
    await initialize();
    await _plugin.cancel(id: birthdayNotificationId);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefsBirthMonthKey, birthDate.month);
    await prefs.setInt(_prefsBirthDayKey, birthDate.day);

    final resolvedCountry =
        (countryCode ?? prefs.getString(_prefsCountryKey) ?? 'EG')
            .toUpperCase();
    final location = _locationForCountry(resolvedCountry);
    final now = tz.TZDateTime.now(location);
    var next = tz.TZDateTime(
      location,
      now.year,
      birthDate.month,
      birthDate.day,
      10,
      0,
    );
    if (!next.isAfter(now)) {
      next = tz.TZDateTime(
        location,
        now.year + 1,
        birthDate.month,
        birthDate.day,
        10,
        0,
      );
    }

    final isArabic = languageCode.toLowerCase().startsWith('ar');
    final name = (firstName ?? '').trim();
    final l10n = AppLocalizations(Locale(isArabic ? 'ar' : 'en'));
    final title = l10n.notifBirthdayTitle;
    final body = l10n.notifBirthdayBody(name);

    final details = _notificationDetails(
      tipChannelId,
      tipChannelName,
      tipChannelDescription,
    );
    final scheduleMode = await _androidScheduleMode();
    await _plugin.zonedSchedule(
      id: birthdayNotificationId,
      title: title,
      body: body,
      scheduledDate: next,
      notificationDetails: details,
      androidScheduleMode: scheduleMode,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
      payload: 'birthday',
    );
  }

  Future<void> syncBirthdayFromProfile({
    required Map<String, dynamic>? profile,
    required String languageCode,
    String? firstName,
    String? countryCode,
  }) async {
    final raw = profile?['birth_date']?.toString();
    if (raw == null || raw.trim().isEmpty) {
      return;
    }
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) {
      return;
    }
    await scheduleBirthdayReminder(
      birthDate: parsed,
      languageCode: languageCode,
      firstName: firstName,
      countryCode: countryCode,
    );
  }

  Future<void> syncLanguage(
    String languageCode, {
    String? countryCode,
    String? firstName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final tip = prefs.getString(_prefsDailyTipBodyKey);
    await scheduleDailyTipReminder(
      languageCode: languageCode,
      tipBody: tip,
      countryCode: countryCode,
    );

    final enabled = await areRoutineRemindersEnabled();
    if (!enabled) {
      await cancelRoutineReminders();
      return;
    }
    await scheduleDailyRoutineReminders(
      languageCode: languageCode,
      countryCode: countryCode,
      firstName: firstName,
    );
  }

  NotificationDetails _notificationDetails(
    String id,
    String name,
    String description,
  ) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        id,
        name,
        channelDescription: description,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        color: _channelColor,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/launcher_icon',
        category: AndroidNotificationCategory.reminder,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  Future<AndroidScheduleMode> _androidScheduleMode() async {
    if (kIsWeb || !Platform.isAndroid) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final canExact = await android?.canScheduleExactNotifications() ?? false;
    if (canExact) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  tz.TZDateTime _nextInstanceOfTime({
    required int hour,
    required int minute,
    tz.Location? location,
  }) {
    final loc = location ?? tz.local;
    final now = tz.TZDateTime.now(loc);
    var scheduled = tz.TZDateTime(
      loc,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.Location _locationForCountry(String? countryCode) {
    final code = (countryCode ?? '').trim().toUpperCase();
    final zoneId = _countryTimeZones[code];
    if (zoneId != null) {
      try {
        return tz.getLocation(zoneId);
      } catch (_) {}
    }
    return tz.local;
  }

  Future<void> _configureLocalTimeZone() async {
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('UTC'));
      } catch (_) {}
    }
  }
}
