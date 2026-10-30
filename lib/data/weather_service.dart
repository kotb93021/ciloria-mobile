import 'package:dio/dio.dart';

import '../l10n/app_localizations.dart';

/// Live weather snapshot used to personalize Ciloria's daily tip.
class WeatherSnapshot {
  const WeatherSnapshot({
    this.temperature,
    this.humidity,
    this.uvIndex,
    this.condition,
    this.week = const [],
  });

  final double? temperature;
  final double? humidity;
  final double? uvIndex;
  final String? condition;

  /// Next 6 calendar days (after today) for the tip-card week strip.
  final List<WeatherDayOutlook> week;

  bool get hasAnyData =>
      temperature != null ||
      humidity != null ||
      uvIndex != null ||
      (condition != null && condition!.trim().isNotEmpty);

  Map<String, dynamic> toQueryParams() {
    final params = <String, dynamic>{};
    if (temperature != null) {
      params['temperature'] = temperature;
    }
    if (humidity != null) {
      params['humidity'] = humidity;
    }
    if (uvIndex != null) {
      params['uv_index'] = uvIndex;
    }
    final trimmed = condition?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      params['weather_condition'] = trimmed;
    }
    return params;
  }
}

/// One day in the simplified week outlook (icons only in UI).
class WeatherDayOutlook {
  const WeatherDayOutlook({
    required this.date,
    this.temperature,
    this.humidity,
    this.uvIndex,
    this.kind = WeatherDayKind.mild,
  });

  final DateTime date;
  final double? temperature;
  final double? humidity;
  final double? uvIndex;
  final WeatherDayKind kind;

  bool get isWarning => uvIndex != null && uvIndex! >= 7;

  /// Higher = more attention needed for skin care this day.
  int get attentionScore {
    var score = 0;
    final uv = uvIndex ?? 0;
    final temp = temperature ?? 0;
    final hum = humidity ?? 50;
    if (uv >= 7) {
      score += 3;
    } else if (uv >= 6) {
      score += 2;
    }
    if (temp >= 32 && hum < 40) score += 2;
    if (hum < 35) score += 2;
    if (hum >= 75) score += 1;
    if (temp >= 35) score += 1;
    return score;
  }
}

/// Local, short actionable tip for a forecast day (not from the server tip).
String weatherDayActionHint(
  WeatherDayOutlook day, {
  required bool isArabic,
}) {
  final uv = day.uvIndex ?? 0;
  final temp = day.temperature ?? 0;
  final hum = day.humidity ?? 50;
  // Copy lives in AppLocalizations — keep English here only as a safe
  // fallback when callers haven't threaded l10n yet.
  if (uv >= 6) {
    return isArabic ? 'Reapply sunscreen' : 'Reapply sunscreen';
  }
  if (hum < 40 || (temp >= 32 && hum < 50)) {
    return isArabic ? 'Use a richer moisturizer' : 'Use a richer moisturizer';
  }
  if (temp >= 32) {
    return isArabic ? 'Prefer lighter textures' : 'Prefer lighter textures';
  }
  if (hum >= 65) {
    return isArabic
        ? 'Light hydration + breathable layers'
        : 'Light hydration + breathable layers';
  }
  return 'Your usual routine is fine';
}

/// Locale-aware weather action hint (preferred over [weatherDayActionHint]).
String weatherDayActionHintL10n(WeatherDayOutlook day, AppLocalizations l10n) {
  final uv = day.uvIndex ?? 0;
  final temp = day.temperature ?? 0;
  final hum = day.humidity ?? 50;
  if (uv >= 6) return l10n.weatherActionReapplySunscreen;
  if (hum < 40 || (temp >= 32 && hum < 50)) {
    return l10n.weatherActionRicherMoisturizer;
  }
  if (temp >= 32) return l10n.weatherActionLighterTextures;
  if (hum >= 65) return l10n.weatherActionLightHydration;
  return l10n.weatherActionUsualRoutine;
}

enum WeatherDayKind {
  /// UV elevated — emphasize sun care.
  highUv,

  /// Humid air — light hydration cues.
  highHumidity,

  /// Hot + dry — cooling / barrier balance.
  hotDry,

  /// Default calm day.
  mild,
}

/// Classifies a day into a single simple icon kind.
WeatherDayKind classifyWeatherDay({
  double? temperature,
  double? humidity,
  double? uvIndex,
}) {
  final uv = uvIndex ?? 0;
  final temp = temperature ?? 0;
  final hum = humidity ?? 50;

  if (uv >= 6) {
    return WeatherDayKind.highUv;
  }
  if (temp >= 32 && hum < 40) {
    return WeatherDayKind.hotDry;
  }
  if (hum >= 65) {
    return WeatherDayKind.highHumidity;
  }
  return WeatherDayKind.mild;
}

/// Fetches current weather + UV via the free Open-Meteo API.
///
/// Uses approximate capital/city coordinates from [countryCode] so we avoid
/// requiring device location permission.
class WeatherService {
  WeatherService({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  static const _endpoint = 'https://api.open-meteo.com/v1/forecast';

  /// Approximate city coordinates used when GPS is unavailable.
  static const Map<String, (double, double)> _countryCoords = {
    'EG': (30.0444, 31.2357), // Cairo
    'SA': (24.7136, 46.6753), // Riyadh
    'AE': (25.2048, 55.2708), // Dubai
    'KW': (29.3759, 47.9774), // Kuwait City
    'QA': (25.2854, 51.5310), // Doha
    'OM': (23.5880, 58.3829), // Muscat
    'BH': (26.2235, 50.5876), // Manama
    'JO': (31.9454, 35.9284), // Amman
    'IQ': (33.3152, 44.3661), // Baghdad
    'LB': (33.8938, 35.5018), // Beirut
    'SY': (33.5138, 36.2765), // Damascus
    'PS': (31.7683, 35.2137), // Jerusalem area
    'YE': (15.3694, 44.1910), // Sana'a
    'SD': (15.5007, 32.5599), // Khartoum
    'LY': (32.8872, 13.1913), // Tripoli
    'TN': (36.8065, 10.1815), // Tunis
    'DZ': (36.7538, 3.0588), // Algiers
    'MA': (33.5731, -7.5898), // Casablanca
    'MR': (18.0735, -15.9582), // Nouakchott
    'US': (40.7128, -74.0060), // New York
    'GB': (51.5074, -0.1278), // London
    'FR': (48.8566, 2.3522), // Paris
    'DE': (52.5200, 13.4050), // Berlin
  };

  Future<WeatherSnapshot?> fetchForCountry(String? countryCode) async {
    final code = (countryCode ?? 'EG').trim().toUpperCase();
    final coords = _countryCoords[code] ?? _countryCoords['EG']!;
    return fetchForCoordinates(coords.$1, coords.$2);
  }

  Future<WeatherSnapshot?> fetchForCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        _endpoint,
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'current': 'temperature_2m,relative_humidity_2m,weather_code',
          'daily':
              'temperature_2m_max,relative_humidity_2m_max,uv_index_max,weather_code',
          'timezone': 'auto',
          // Today + next 6 days → strip uses the upcoming 6.
          'forecast_days': 7,
        },
        options: Options(
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      final data = response.data;
      if (data == null) {
        return null;
      }

      final current = data['current'];
      final daily = data['daily'];

      double? temperature;
      double? humidity;
      int? weatherCode;
      if (current is Map) {
        temperature = _asDouble(current['temperature_2m']);
        humidity = _asDouble(current['relative_humidity_2m']);
        final codeRaw = current['weather_code'];
        if (codeRaw is num) {
          weatherCode = codeRaw.round();
        }
      }

      double? uvIndex;
      final week = <WeatherDayOutlook>[];
      if (daily is Map) {
        final uvList = daily['uv_index_max'];
        if (uvList is List && uvList.isNotEmpty) {
          uvIndex = _asDouble(uvList.first);
        }
        week.addAll(_parseWeekOutlook(daily));
      }

      final snapshot = WeatherSnapshot(
        temperature: temperature,
        humidity: humidity,
        uvIndex: uvIndex,
        condition: _conditionFromCode(weatherCode, temperature, humidity),
        week: week,
      );
      return snapshot.hasAnyData || week.isNotEmpty ? snapshot : null;
    } catch (_) {
      // Weather is optional enrichment — never block the daily tip.
      return null;
    }
  }

  /// Builds the next 6 days after today from Open-Meteo daily arrays.
  static List<WeatherDayOutlook> _parseWeekOutlook(Map daily) {
    final datesRaw = daily['time'];
    if (datesRaw is! List || datesRaw.isEmpty) {
      return const [];
    }
    final temps = daily['temperature_2m_max'];
    final hums = daily['relative_humidity_2m_max'];
    final uvs = daily['uv_index_max'];

    final out = <WeatherDayOutlook>[];
    // Skip index 0 (today) — tip card covers today; strip = upcoming 6.
    for (var i = 1; i < datesRaw.length && out.length < 6; i++) {
      final date = DateTime.tryParse(datesRaw[i].toString());
      if (date == null) {
        continue;
      }
      final temp = temps is List && i < temps.length ? _asDouble(temps[i]) : null;
      final hum = hums is List && i < hums.length ? _asDouble(hums[i]) : null;
      final uv = uvs is List && i < uvs.length ? _asDouble(uvs[i]) : null;
      out.add(
        WeatherDayOutlook(
          date: DateTime(date.year, date.month, date.day),
          temperature: temp,
          humidity: hum,
          uvIndex: uv,
          kind: classifyWeatherDay(
            temperature: temp,
            humidity: hum,
            uvIndex: uv,
          ),
        ),
      );
    }
    return out;
  }

  static double? _asDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  /// Maps WMO weather codes + climate cues into a short English label the
  /// backend prompt understands (Sunny/Humid/Hot/…).
  static String? _conditionFromCode(
    int? code,
    double? temperature,
    double? humidity,
  ) {
    final labels = <String>[];

    if (code != null) {
      if (code == 0) {
        labels.add('Sunny');
      } else if (code >= 1 && code <= 3) {
        labels.add('Partly cloudy');
      } else if (code == 45 || code == 48) {
        labels.add('Foggy');
      } else if (code >= 51 && code <= 67) {
        labels.add('Rainy');
      } else if (code >= 71 && code <= 77) {
        labels.add('Snowy');
      } else if (code >= 80 && code <= 82) {
        labels.add('Showers');
      } else if (code >= 95 && code <= 99) {
        labels.add('Stormy');
      }
    }

    if (temperature != null && temperature >= 32) {
      labels.add('Hot');
    } else if (temperature != null && temperature <= 12) {
      labels.add('Cold');
    }

    if (humidity != null && humidity >= 70) {
      labels.add('Humid');
    } else if (humidity != null && humidity <= 30) {
      labels.add('Dry');
    }

    if (labels.isEmpty) {
      return null;
    }
    return labels.join('/');
  }
}
