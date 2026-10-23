import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/notification_service.dart';
import '../data/api_service.dart';
import '../models/face_scan_result.dart';
import '../models/treatment_course.dart';

class TreatmentCourseProvider extends ChangeNotifier {
  TreatmentCourseProvider({ApiService? apiService})
      : _api = apiService ?? ApiService();

  static String _prefsKey(String userId) => 'treatment_course_$userId';

  final ApiService _api;

  TreatmentCourse? _course;
  bool _loading = false;
  bool _starting = false;
  String? _error;

  TreatmentCourse? get course => _course;
  bool get isLoading => _loading;
  bool get isStarting => _starting;
  String? get errorMessage => _error;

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
      final raw = prefs.getString(_prefsKey(userId));
      if (raw == null || raw.isEmpty) {
        _course = null;
      } else {
        _course = TreatmentCourse.fromJson(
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

  Future<TreatmentCourse?> startCourse({
    required String userId,
    required String token,
    required FaceScanResult result,
    required File imageFile,
    required String languageCode,
    String? countryCode,
  }) async {
    _starting = true;
    _error = null;
    notifyListeners();

    try {
      final reco = await _api.recommendTreatmentCourse(
        token: token,
        languageCode: languageCode,
        overallScore: result.overallScore,
        acneScore: result.acneScore,
        pigmentationScore: result.pigmentationScore,
        radianceScore: result.radianceScore,
        summary: result.summary,
        concerns: result.concerns,
      );

      final productsRaw = reco['products'];
      final products = productsRaw is List
          ? productsRaw
              .whereType<Map<String, dynamic>>()
              .map(TreatmentCourseProduct.fromJson)
              .take(2)
              .toList()
          : <TreatmentCourseProduct>[];
      if (products.isEmpty) {
        throw ApiException('No products');
      }

      final savedPath = await _persistCheckInImage(
        userId: userId,
        source: imageFile,
        index: 0,
      );
      final now = DateTime.now();
      final course = TreatmentCourse(
        userId: userId,
        startAt: now,
        endAt: now.add(const Duration(days: TreatmentCourse.durationDays)),
        courseTitle: (reco['course_title'] ?? '').toString(),
        focus: (reco['focus'] ?? '').toString(),
        products: products,
        baselineOverall: result.overallScore,
        summary: result.summary,
        concerns: result.concerns,
        checkIns: [
          TreatmentCheckIn(
            at: now,
            imagePath: savedPath,
            overallScore: result.overallScore,
            faceScanId: result.faceScanId,
          ),
        ],
      );

      await _persist(course);
      _course = course;

      await NotificationService.instance.scheduleTreatmentCourseReminders(
        languageCode: languageCode,
        countryCode: countryCode,
        days: TreatmentCourse.durationDays,
      );
      return course;
    } on ApiException catch (error) {
      _error = error.message;
      rethrow;
    } catch (_) {
      _error = 'failed';
      rethrow;
    } finally {
      _starting = false;
      notifyListeners();
    }
  }

  Future<void> recordCheckIn({
    required File imageFile,
    required FaceScanResult result,
  }) async {
    final course = _course;
    if (course == null || !course.isActive) {
      return;
    }
    final path = await _persistCheckInImage(
      userId: course.userId,
      source: imageFile,
      index: course.checkIns.length,
    );
    final updated = course.copyWith(
      checkIns: [
        ...course.checkIns,
        TreatmentCheckIn(
          at: DateTime.now(),
          imagePath: path,
          overallScore: result.overallScore,
          faceScanId: result.faceScanId,
        ),
      ],
    );
    await _persist(updated);
    _course = updated;
    notifyListeners();
  }

  Future<void> dismissEndCard() async {
    final course = _course;
    if (course == null) {
      return;
    }
    final updated = course.copyWith(endCardDismissed: true);
    await _persist(updated);
    _course = updated;
    notifyListeners();
  }

  Future<void> clearFinishedCourse() async {
    final course = _course;
    if (course == null || course.isActive) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey(course.userId));
    await _deleteCheckInDir(course.userId);
    await NotificationService.instance.cancelTreatmentCourseReminders();
    _course = null;
    notifyListeners();
  }

  /// Wipe in-memory + on-disk treatment course data (account deletion).
  Future<void> reset({String? userId}) async {
    final id = userId ?? _course?.userId;
    _course = null;
    _error = null;
    _loading = false;
    _starting = false;
    notifyListeners();
    if (id != null && id.isNotEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_prefsKey(id));
        await _deleteCheckInDir(id);
      } catch (_) {}
    }
    try {
      await NotificationService.instance.cancelTreatmentCourseReminders();
    } catch (_) {}
  }

  static Future<void> _deleteCheckInDir(String userId) async {
    try {
      final root = await getApplicationDocumentsDirectory();
      final dir = Directory('${root.path}/treatment_course_$userId');
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }

  /// Best-effort: remove every `treatment_course_*` folder under documents.
  static Future<void> wipeAllLocalCourseFiles() async {
    try {
      final root = await getApplicationDocumentsDirectory();
      final parent = Directory(root.path);
      if (!await parent.exists()) {
        return;
      }
      await for (final entity in parent.list()) {
        if (entity is Directory &&
            entity.path.split(RegExp(r'[/\\]')).last.startsWith('treatment_course_')) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> _persist(TreatmentCourse course) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey(course.userId), jsonEncode(course.toJson()));
  }

  Future<String> _persistCheckInImage({
    required String userId,
    required File source,
    required int index,
  }) async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory('${root.path}/treatment_course_$userId');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final dest = File(
      '${dir.path}/checkin_${index}_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await source.copy(dest.path);
    return dest.path;
  }
}
