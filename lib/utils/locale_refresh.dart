import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/services/notification_service.dart';
import '../data/api_service.dart';
import '../data/routine_storage.dart';
import '../data/weather_service.dart';
import '../providers/auth_provider.dart';
import '../providers/points_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/routine_provider.dart';
import 'local_calendar.dart';

/// Syncs notifications, routine, and daily tip after a locale change.
///
/// Each step is isolated in its own try/catch: a failure in one (e.g. the
/// notification plugin throwing on a device without exact-alarm permission)
/// must never prevent the others (most importantly, re-generating the
/// home-screen routine in the new language) from running.
Future<void> refreshContentForLocale(
  BuildContext context,
  String languageCode,
) async {
  final auth = context.read<AuthProvider>();
  final token = auth.token;
  final userId = auth.userId;
  if (token == null || userId == null) {
    return;
  }

  final profileProvider = context.read<ProfileProvider>();
  final routineProvider = context.read<RoutineProvider>();

  try {
    await ApiService().syncUserLanguage(
      token: token,
      language: languageCode,
      languageCode: languageCode,
    );
  } catch (_) {
    // Preference sync is best-effort; local UI already switched.
  }

  try {
    await RoutineStorage.clearDailyTip(userId);
  } catch (_) {
    // Best-effort cache clear.
  }

  try {
    final profile = profileProvider.profile;
    await routineProvider.refreshForLanguage(
      userId: userId,
      token: token,
      profile: profile,
      languageCode: languageCode,
    );
  } catch (_) {
    // Routine refresh failures are surfaced via RoutineProvider.errorMessage;
    // never let this block the daily tip / notification sync below.
  }

  String? tip;
  try {
    final weather = await WeatherService().fetchForCountry(auth.countryCode);
    tip = await ApiService().getTodayInsight(
      token: token,
      languageCode: languageCode,
      temperature: weather?.temperature,
      humidity: weather?.humidity,
      uvIndex: weather?.uvIndex,
      weatherCondition: weather?.condition,
      localDate: LocalCalendar.dateKey(),
      tzOffsetMinutes: LocalCalendar.tzOffsetMinutes(),
    );
    await RoutineStorage.saveDailyTip(
      userId,
      tip,
      languageCode: languageCode,
      localDate: LocalCalendar.dateKey(),
    );
  } catch (_) {
    // Tip refresh is best-effort; home will retry on next open/refresh.
  }

  try {
    await NotificationService.instance.syncLanguage(
      languageCode,
      countryCode: auth.countryCode,
      firstName: auth.displayFirstName,
    );
    if (tip != null) {
      await NotificationService.instance.updateDailyTipBody(
        tip: tip,
        languageCode: languageCode,
        countryCode: auth.countryCode,
      );
    }
  } catch (_) {
    // Local notification scheduling is best-effort and must never block
    // in-app content (routine, daily tip) from refreshing in the new language.
  }

  try {
    final points = context.read<PointsProvider>();
    points.setLanguageCode(languageCode);
    await points.loadRewards();
    await points.refresh();
  } catch (_) {
    // Points/rewards refresh is best-effort after a locale switch.
  }
}
