import 'package:flutter/material.dart';

import '../data/api_service.dart';
import '../l10n/app_localizations.dart';
import '../models/scan_history_item.dart';

class ScanHistoryProvider extends ChangeNotifier {
  ScanHistoryProvider({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  final ApiService _apiService;

  List<ScanHistoryItem> _items = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<ScanHistoryItem> get items => _items;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  /// Newest-first items within the last [days] (local filter on loaded rows).
  List<ScanHistoryItem> itemsWithinDays(int days) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return _items.where((e) => e.scanDate.isAfter(cutoff)).toList();
  }

  Future<void> loadHistory({
    required String token,
    String languageCode = 'ar',
    int limit = 50,
    int? days,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final rows = await _apiService.getScanHistory(
        token: token,
        languageCode: languageCode,
        limit: limit,
        days: days,
      );
      _items = rows.map(ScanHistoryItem.fromJson).toList();
      _hasLoaded = true;
    } on ApiException catch (error) {
      _errorMessage = AppLocalizations(Locale(languageCode))
          .localizeServerMessage(
        error.message,
        statusCode: error.statusCode,
      );
      _hasLoaded = true;
    } catch (_) {
      _errorMessage =
          AppLocalizations(Locale(languageCode)).scanHistoryLoadError;
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<ScanHistoryItem?> fetchScanDetail({
    required String token,
    required int scanId,
    String languageCode = 'ar',
  }) async {
    try {
      final json = await _apiService.getScanHistoryItem(
        token: token,
        scanId: scanId,
        languageCode: languageCode,
      );
      return ScanHistoryItem.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  Future<ScanHistoryItem?> renameItem({
    required String token,
    required int scanId,
    required String displayName,
    String languageCode = 'ar',
  }) async {
    try {
      final json = await _apiService.renameScanHistory(
        token: token,
        scanId: scanId,
        displayName: displayName,
        languageCode: languageCode,
      );
      final updated = ScanHistoryItem.fromJson(json);
      final idx = _items.indexWhere((e) => e.scanId == scanId);
      if (idx >= 0) {
        _items = List<ScanHistoryItem>.from(_items)..[idx] = updated;
        notifyListeners();
      }
      return updated;
    } catch (_) {
      return null;
    }
  }

  void reset() {
    _items = [];
    _isLoading = false;
    _hasLoaded = false;
    _errorMessage = null;
    notifyListeners();
  }
}
