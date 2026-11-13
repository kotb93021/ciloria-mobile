import 'package:flutter/material.dart';

import '../data/routine_storage.dart';
import '../data/api_service.dart';
import '../l10n/app_localizations.dart';
import '../models/routine.dart';
import '../models/routine_source.dart';

class RoutineProvider extends ChangeNotifier {
  RoutineProvider({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  final ApiService _apiService;

  Routine? _routine;
  Routine? _profileRoutine;
  Routine? _productsRoutine;
  String? _profileFingerprint;
  String? _productsFingerprint;
  RoutineSource _activeSource = RoutineSource.profile;
  String? _userId;
  List<String> _productsList = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  Routine? get routine => _routine;
  RoutineSource get activeSource => _activeSource;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  bool get hasProfileRoutine => _profileRoutine != null;
  bool get hasProductsRoutine => _productsRoutine != null;
  bool get canSwitchRoutineSource =>
      hasProfileRoutine && hasProductsRoutine;

  /// Shelf product names used when the active routine is products-based.
  List<String> get productsList => List<String>.unmodifiable(_productsList);

  Future<void> ensureHomeRoutine({
    required String userId,
    required String token,
    required Map<String, dynamic>? profile,
    required String languageCode,
  }) async {
    if (_isLoading) {
      return;
    }

    await _loadSnapshotIfNeeded(userId);

    if (_activeSource == RoutineSource.products && _productsRoutine != null) {
      final phase = RoutineStorage.resolveCyclePhaseKey(profile);
      final expected = RoutineStorage.productsFingerprint(
        _productsList,
        languageCode,
        cyclePhase: phase,
      );
      if (_productsFingerprint == expected && _productsList.isNotEmpty) {
        _applyActiveRoutine();
        _hasLoaded = true;
        _errorMessage = null;
        notifyListeners();
        return;
      }
      if (_productsList.isNotEmpty) {
        await generateFromOwnedProducts(
          token: token,
          products: _productsList,
          languageCode: languageCode,
          userId: userId,
          keepExistingOnFailure: true,
          profile: profile,
        );
        // Paid-only feature / quota: if regeneration failed, fall through
        // to the free profile-based routine instead of blanking home.
        if (_productsRoutine != null &&
            _productsFingerprint ==
                RoutineStorage.productsFingerprint(
                  _productsList,
                  languageCode,
                  cyclePhase: phase,
                )) {
          return;
        }
        _activeSource = RoutineSource.profile;
      }
    }

    final fingerprint =
        RoutineStorage.profileFingerprint(profile, languageCode);
    if (_profileRoutine != null && _profileFingerprint == fingerprint) {
      _activeSource = RoutineSource.profile;
      _applyActiveRoutine();
      _hasLoaded = true;
      _errorMessage = null;
      await RoutineStorage.saveActiveSource(userId, _activeSource);
      notifyListeners();
      return;
    }

    await generateRoutine(
      token: token,
      skinConcern: _skinConcernFromProfile(profile),
      languageCode: languageCode,
      userId: userId,
      profile: profile,
    );
  }

  /// Force regenerate cached routines after a language switch.
  ///
  /// Failures here must NEVER blank the home screen: if regeneration is
  /// rejected (quota / paid-only products routine / network), keep showing
  /// whatever routine we already have and clear any transient error.
  Future<void> refreshForLanguage({
    required String userId,
    required String token,
    required Map<String, dynamic>? profile,
    required String languageCode,
  }) async {
    if (_isLoading) {
      return;
    }

    await _loadSnapshotIfNeeded(userId);
    final previousSource = _activeSource;
    final previousRoutine = _routine;

    if (_productsList.isNotEmpty) {
      await generateFromOwnedProducts(
        token: token,
        products: _productsList,
        languageCode: languageCode,
        userId: userId,
        forceRefresh: true,
        forLanguageChange: true,
        keepExistingOnFailure: true,
        profile: profile,
      );
    }

    await generateRoutine(
      token: token,
      skinConcern: _skinConcernFromProfile(profile),
      languageCode: languageCode,
      userId: userId,
      profile: profile,
      forceRefresh: true,
      forLanguageChange: true,
      keepExistingOnFailure: true,
    );

    if (previousSource == RoutineSource.products && _productsRoutine != null) {
      await switchToProductsRoutine();
    } else if (_routine == null && previousRoutine != null) {
      // Absolute fallback: never leave the home screen empty after a
      // language switch if we still have the previous routine in memory.
      _routine = previousRoutine;
      _hasLoaded = true;
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Clears a sticky error so the home screen can retry a failed load
  /// without the early-return guard in [ensureHomeRoutine] short-circuiting.
  void clearError() {
    _errorMessage = null;
    _hasLoaded = false;
    notifyListeners();
  }

  Future<void> generateRoutine({
    required String token,
    required String skinConcern,
    String languageCode = 'ar',
    String? userId,
    Map<String, dynamic>? profile,
    bool forceRefresh = false,
    bool forLanguageChange = false,
    bool keepExistingOnFailure = false,
  }) async {
    final fingerprint =
        RoutineStorage.profileFingerprint(profile, languageCode);
    if (!forceRefresh &&
        _profileRoutine != null &&
        _profileFingerprint == fingerprint) {
      _activeSource = RoutineSource.profile;
      _routine = _profileRoutine;
      _hasLoaded = true;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    final previousRoutine = _routine ?? _profileRoutine;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.generateRoutine(
        token: token,
        skinConcern: skinConcern,
        languageCode: languageCode,
        forLanguageChange: forLanguageChange,
      );

      final routine = Routine.fromJson(response);
      _profileRoutine = routine;
      _profileFingerprint = fingerprint;
      _activeSource = RoutineSource.profile;
      _routine = routine;
      _hasLoaded = true;
      _errorMessage = null;

      final uid = userId ?? _userId;
      if (uid != null) {
        await RoutineStorage.saveProfileRoutine(
          userId: uid,
          routine: routine,
          fingerprint: fingerprint,
          languageCode: languageCode,
        );
        await RoutineStorage.saveActiveSource(uid, _activeSource);
      }
    } on ApiException catch (error) {
      _hasLoaded = true;
      if (keepExistingOnFailure && previousRoutine != null) {
        // Soft failure (language switch / paid-feature rejection): keep
        // showing the previous routine instead of blanking the home UI.
        _routine = previousRoutine;
        _errorMessage = null;
      } else {
        _errorMessage = error.message;
      }
    } catch (_) {
      _hasLoaded = true;
      if (keepExistingOnFailure && previousRoutine != null) {
        _routine = previousRoutine;
        _errorMessage = null;
      } else {
        _errorMessage =
            AppLocalizations(Locale(languageCode)).routineGenerateError;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void reset() {
    _routine = null;
    _profileRoutine = null;
    _productsRoutine = null;
    _profileFingerprint = null;
    _productsFingerprint = null;
      _productsList = const [];
      _activeSource = RoutineSource.profile;
    _userId = null;
    _isLoading = false;
    _hasLoaded = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> invalidateProfileRoutine({String? userId}) async {
    _profileRoutine = null;
    _profileFingerprint = null;
    if (_activeSource == RoutineSource.profile) {
      _routine = _productsRoutine;
      if (_routine != null && userId != null) {
        _activeSource = RoutineSource.products;
        await RoutineStorage.saveActiveSource(userId, _activeSource);
      } else {
        _routine = null;
        _hasLoaded = false;
      }
    }
    final uid = userId ?? _userId;
    if (uid != null) {
      await RoutineStorage.clearProfileRoutine(uid);
    }
    notifyListeners();
  }

  Future<void> generateFromOwnedProducts({
    required String token,
    required List<String> products,
    String languageCode = 'ar',
    String? userId,
    bool forceRefresh = false,
    bool forLanguageChange = false,
    bool keepExistingOnFailure = false,
    Map<String, dynamic>? profile,
    List<int> productIds = const [],
    List<String> goals = const [],
  }) async {
    final uid = userId ?? _userId;
    final phase = RoutineStorage.resolveCyclePhaseKey(profile);
    final fingerprint = RoutineStorage.productsFingerprint(
      products,
      languageCode,
      cyclePhase: phase,
    );

    if (!forceRefresh &&
        _productsRoutine != null &&
        _productsFingerprint == fingerprint &&
        uid != null) {
      _productsList = List<String>.from(products);
      _activeSource = RoutineSource.products;
      _routine = _productsRoutine;
      _hasLoaded = true;
      _errorMessage = null;
      await RoutineStorage.saveActiveSource(uid, _activeSource);
      notifyListeners();
      return;
    }

    final previousRoutine = _routine ?? _productsRoutine ?? _profileRoutine;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.generateRoutineFromProducts(
        token: token,
        products: products,
        languageCode: languageCode,
        forLanguageChange: forLanguageChange,
        productIds: productIds,
        goals: goals,
      );

      final routine = Routine.fromJson(response);
      _productsRoutine = routine;
      _productsFingerprint = fingerprint;
      _productsList = List<String>.from(products);
      _activeSource = RoutineSource.products;
      _routine = routine;
      _hasLoaded = true;
      _errorMessage = null;

      if (uid != null) {
        await RoutineStorage.saveProductsRoutine(
          userId: uid,
          routine: routine,
          fingerprint: fingerprint,
          products: products,
          languageCode: languageCode,
        );
        await RoutineStorage.saveActiveSource(uid, _activeSource);
      }
    } on ApiException catch (error) {
      _hasLoaded = true;
      if (keepExistingOnFailure && previousRoutine != null) {
        _routine = previousRoutine;
        _errorMessage = null;
      } else {
        _errorMessage = error.message;
      }
    } catch (_) {
      _hasLoaded = true;
      if (keepExistingOnFailure && previousRoutine != null) {
        _routine = previousRoutine;
        _errorMessage = null;
      } else {
        _errorMessage =
            AppLocalizations(Locale(languageCode)).routineFromProductsError;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> switchToProfileRoutine() async {
    if (_profileRoutine == null) {
      return;
    }
    _activeSource = RoutineSource.profile;
    _applyActiveRoutine();
    if (_userId != null) {
      await RoutineStorage.saveActiveSource(_userId!, _activeSource);
    }
    notifyListeners();
  }

  Future<void> switchToProductsRoutine() async {
    if (_productsRoutine == null) {
      return;
    }
    _activeSource = RoutineSource.products;
    _applyActiveRoutine();
    if (_userId != null) {
      await RoutineStorage.saveActiveSource(_userId!, _activeSource);
    }
    notifyListeners();
  }

  void applyRoutine(Routine routine) {
    _routine = routine;
    _hasLoaded = true;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> _loadSnapshotIfNeeded(String userId) async {
    if (_userId == userId && (_profileRoutine != null || _productsRoutine != null)) {
      return;
    }
    _userId = userId;
    final snapshot = await RoutineStorage.readSnapshot(userId);
    if (snapshot == null) {
      return;
    }
    _profileRoutine = snapshot.profileRoutine;
    _profileFingerprint = snapshot.profileFingerprint;
    _productsRoutine = snapshot.productsRoutine;
    _productsFingerprint = snapshot.productsFingerprint;
    _productsList = snapshot.productsList;
    _activeSource = snapshot.activeSource;
    _applyActiveRoutine();
  }

  void _applyActiveRoutine() {
    _routine = _activeSource == RoutineSource.products
        ? _productsRoutine
        : (_profileRoutine ?? _productsRoutine);
    if (_routine == null) {
      _hasLoaded = false;
    }
  }

  static String _skinConcernFromProfile(Map<String, dynamic>? profile) {
    if (profile == null) {
      return 'general';
    }
    final skinType = profile['skin_type']?.toString();
    if (skinType != null && skinType.isNotEmpty) {
      return skinType;
    }
    return 'general';
  }
}
