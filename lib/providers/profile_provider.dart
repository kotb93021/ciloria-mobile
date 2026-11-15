import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api_service.dart';
import '../l10n/app_localizations.dart';
import '../models/sensitivity_choice.dart';
import '../models/subscription_tier.dart';

class ProfileProvider extends ChangeNotifier {
  ProfileProvider({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  static const int freeScanLimit = 3;

  static String _tierKey(String userId) => 'subscription_tier_$userId';
  static String _expiresKey(String userId) => 'subscription_expires_at_$userId';
  static String _scansMonthKey(String userId) => 'free_scans_month_$userId';
  static String _scansKey(String userId) => 'free_scans_used_$userId';

  static String _currentMonthKey() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    return '${now.year}-$month';
  }

  final ApiService _apiService;

  bool _isProfileChecked = false;
  bool _hasProfile = false;
  bool _profileCheckFailed = false;
  bool _isCheckingProfile = false;
  bool _isSubmittingProfile = false;
  String? _errorMessage;
  int? _errorStatusCode;
  Map<String, dynamic>? _profile;

  String? _userId;
  SubscriptionTier _subscriptionTier = SubscriptionTier.free;
  DateTime? _subscriptionExpiresAt;
  int _freeScansUsed = 0;

  bool get isProfileChecked => _isProfileChecked;
  bool get hasProfile => _hasProfile;
  /// True when the last [checkProfile] call failed to reach the server
  /// (network/timeout/5xx) rather than confirming "no profile exists".
  /// Callers should show a retry UI instead of routing to onboarding.
  bool get profileCheckFailed => _profileCheckFailed;
  bool get isCheckingProfile => _isCheckingProfile;
  bool get isSubmittingProfile => _isSubmittingProfile;
  String? get errorMessage => _errorMessage;
  int? get errorStatusCode => _errorStatusCode;
  Map<String, dynamic>? get profile => _profile;

  SubscriptionTier get subscriptionTier => _effectiveTier;
  DateTime? get subscriptionExpiresAt => _subscriptionExpiresAt;
  int get freeScansUsed => _freeScansUsed;
  int get freeScansRemaining =>
      (freeScanLimit - _freeScansUsed).clamp(0, freeScanLimit);

  bool get hasActivePaidSubscription {
    if (_subscriptionTier == SubscriptionTier.free) {
      return false;
    }
    final expires = _subscriptionExpiresAt;
    if (expires == null) {
      return true;
    }
    return expires.isAfter(DateTime.now());
  }

  bool get isPremium => hasActivePaidSubscription;

  /// VIP-only features (advanced conflict checker, VIP badge, etc.).
  bool get isVip => _effectiveTier == SubscriptionTier.vip;

  bool get isStandardOrHigher =>
      _effectiveTier == SubscriptionTier.standard ||
      _effectiveTier == SubscriptionTier.vip;

  /// Product scans: free monthly quota or any paid plan.
  bool get canAccessProductScan =>
      hasActivePaidSubscription || _freeScansUsed < freeScanLimit;

  /// Face scan / shelf-routine entry (Standard+).
  bool get canAccessStandardFeatures => isStandardOrHigher;

  /// Product scan stays open while free quota remains or paid plan is active.
  /// Prefer [canAccessProductScan] / [canAccessStandardFeatures] for new gates.
  bool get canAccessPremiumFeatures => canAccessProductScan;

  /// PROMPT 46D — from GET /profile `care_course_enabled` (default true).
  bool get careCourseEnabled {
    final raw = _profile?['care_course_enabled'];
    if (raw is bool) return raw;
    if (raw == null) return true;
    final s = raw.toString().trim().toLowerCase();
    return s != 'false' && s != '0' && s != 'no' && s != 'off';
  }

  // ---- PROMPT 55A: sensitivity mode + one-time Home card ----

  static String _sensitivityCardKey(String userId) =>
      'sensitivity_card_seen_$userId';

  /// Hidden until [loadSensitivityCardState] has read the stored flag.
  bool _sensitivityCardSeen = true;
  String? _sensitivityCardUserId;

  /// `none` | `all` | `specific` (derived from the legacy level when the
  /// server has not sent a mode yet); null while there is no profile.
  String? get sensitivityMode => sensitivityModeFromProfile(_profile);

  List<String> get sensitivityTriggers =>
      sensitivityTriggersFromProfile(_profile);

  /// One-time card: mode == all and she has not dismissed it / chosen yet.
  bool get showSensitivityCard =>
      !_sensitivityCardSeen && sensitivityMode == kSensitivityModeAll;

  Future<void> loadSensitivityCardState(String? userId) async {
    if (userId == null || userId.isEmpty) {
      return;
    }
    if (_sensitivityCardUserId == userId) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _sensitivityCardUserId = userId;
    _sensitivityCardSeen = prefs.getBool(_sensitivityCardKey(userId)) ?? false;
    notifyListeners();
  }

  /// The "Not now" button — never show the card again.
  Future<void> dismissSensitivityCard() => _persistSensitivityCardSeen(
        _sensitivityCardUserId ?? _userId,
      );

  /// Called after she saves a choice (onboarding / edit screen): the card is
  /// irrelevant from then on, whatever she picked.
  Future<void> markSensitivityChoiceMade(String? userId) =>
      _persistSensitivityCardSeen(userId ?? _sensitivityCardUserId ?? _userId);

  Future<void> _persistSensitivityCardSeen(String? userId) async {
    _sensitivityCardSeen = true;
    notifyListeners();
    if (userId == null || userId.isEmpty) {
      return;
    }
    _sensitivityCardUserId = userId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_sensitivityCardKey(userId), true);
  }

  SubscriptionTier get _effectiveTier {
    if (_subscriptionTier == SubscriptionTier.free) {
      return SubscriptionTier.free;
    }
    final expires = _subscriptionExpiresAt;
    if (expires != null && !expires.isAfter(DateTime.now())) {
      return SubscriptionTier.free;
    }
    return _subscriptionTier;
  }

  Future<void> loadSubscription(String? userId) async {
    _userId = userId;
    if (userId == null || userId.isEmpty) {
      _subscriptionTier = SubscriptionTier.free;
      _subscriptionExpiresAt = null;
      _freeScansUsed = 0;
      notifyListeners();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    _subscriptionTier =
        SubscriptionTier.fromStorage(prefs.getString(_tierKey(userId)));
    final expiresRaw = prefs.getString(_expiresKey(userId));
    _subscriptionExpiresAt =
        expiresRaw == null ? null : DateTime.tryParse(expiresRaw);
    final monthKey = _currentMonthKey();
    final storedMonth = prefs.getString(_scansMonthKey(userId));
    if (storedMonth != monthKey) {
      _freeScansUsed = 0;
      await prefs.setString(_scansMonthKey(userId), monthKey);
      await prefs.setInt(_scansKey(userId), 0);
    } else {
      _freeScansUsed = prefs.getInt(_scansKey(userId)) ?? 0;
    }

    if (_subscriptionTier != SubscriptionTier.free &&
        _subscriptionExpiresAt != null &&
        !_subscriptionExpiresAt!.isAfter(DateTime.now())) {
      _subscriptionTier = SubscriptionTier.free;
      _subscriptionExpiresAt = null;
      await prefs.setString(_tierKey(userId), SubscriptionTier.free.storageValue);
      await prefs.remove(_expiresKey(userId));
    }

    notifyListeners();
  }

  Future<void> checkProfile(String token, {String languageCode = 'ar'}) async {
    final l10n = AppLocalizations(Locale(languageCode));
    _isCheckingProfile = true;
    _errorMessage = null;
    _errorStatusCode = null;
    _profileCheckFailed = false;
    notifyListeners();

    try {
      final profile = await _apiService.getSkinProfile(
        token,
        languageCode: languageCode,
      );
      _profile = _normalizeProfile(profile);
      // A successful call that returned null means the server explicitly
      // confirmed there is no profile yet — genuinely route to onboarding.
      _hasProfile = _profile != null;
      _profileCheckFailed = false;
      _isProfileChecked = true;
    } on ApiException catch (error) {
      _errorStatusCode = error.statusCode;
      _errorMessage = AppLocalizations(Locale(languageCode))
          .localizeServerMessage(
        error.message,
        statusCode: error.statusCode,
      );
      // We never actually heard back "no profile" from the server here —
      // don't touch _hasProfile so a transient failure can't bounce an
      // existing user into onboarding; surface a retry state instead.
      _profileCheckFailed = true;
      _isProfileChecked = true;
    } catch (_) {
      _errorStatusCode = null;
      _errorMessage = l10n.errorCheckProfileFailed;
      _profileCheckFailed = true;
      _isProfileChecked = true;
    } finally {
      _isCheckingProfile = false;
      notifyListeners();
    }
  }

  Future<bool> createProfile({
    required String token,
    required Map<String, dynamic> data,
    String languageCode = 'ar',
  }) async {
    final l10n = AppLocalizations(Locale(languageCode));
    _isSubmittingProfile = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.createSkinProfile(
        token: token,
        data: data,
        languageCode: languageCode,
      );

      _profile = _normalizeProfile(response);
      _hasProfile = _profile != null;
      _isProfileChecked = true;
      return _hasProfile;
    } on ApiException catch (error) {
      _errorMessage = AppLocalizations(Locale(languageCode))
          .localizeServerMessage(
        error.message,
        statusCode: error.statusCode,
      );
      return false;
    } catch (_) {
      _errorMessage = l10n.errorSaveProfileFailed;
      return false;
    } finally {
      _isSubmittingProfile = false;
      notifyListeners();
    }
  }

  /// Updates skin_type + sensitivity only (keeps cycle / birth date intact).
  Future<bool> updateSkinAttributes({
    required String token,
    required String skinType,
    required String sensitivityLevel,
    String? sensitivityMode,
    List<String>? sensitivityTriggers,
    String languageCode = 'ar',
  }) async {
    final l10n = AppLocalizations(Locale(languageCode));
    _isSubmittingProfile = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _apiService.updateSkinAttributes(
        token: token,
        skinType: skinType,
        sensitivityLevel: sensitivityLevel,
        sensitivityMode: sensitivityMode,
        sensitivityTriggers: sensitivityTriggers,
        languageCode: languageCode,
      );
      _profile = _normalizeProfile(response);
      _hasProfile = _profile != null;
      _isProfileChecked = true;
      return _hasProfile;
    } on ApiException catch (error) {
      _errorMessage = AppLocalizations(Locale(languageCode))
          .localizeServerMessage(
        error.message,
        statusCode: error.statusCode,
      );
      return false;
    } catch (_) {
      _errorMessage = l10n.skinTypeSaveFailed;
      return false;
    } finally {
      _isSubmittingProfile = false;
      notifyListeners();
    }
  }

  /// Redeems a promo/beta code via the backend only. The server validates
  /// the code and activates the subscription in the database — nothing is
  /// unlocked locally without a confirmed server response.
  Future<bool> activateBetaPromoCode(
    String code, {
    required String token,
    String languageCode = 'ar',
  }) async {
    final normalized = code.trim();
    if (normalized.isEmpty) {
      return false;
    }

    try {
      final result = await _apiService.redeemPromoCode(
        token: token,
        code: normalized,
        languageCode: languageCode,
      );
      if (result['activated'] != true) {
        return false;
      }

      final tier = SubscriptionTier.fromStorage(
        result['subscription_tier']?.toString(),
      );
      DateTime? expires;
      final rawExpires = result['subscription_expires_at'];
      if (rawExpires != null) {
        expires = DateTime.tryParse(rawExpires.toString());
      }
      await _persistSubscription(tier: tier, expiresAt: expires);
      return true;
    } on ApiException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Pulls premium state from the backend after Paymob checkout/webhook.
  Future<bool> syncSubscriptionFromServer({
    required String token,
    String languageCode = 'ar',
  }) async {
    try {
      final status = await _apiService.fetchSubscriptionStatus(
        token: token,
        languageCode: languageCode,
      );
      final isPremium = status['is_premium'] == true;
      final tier = SubscriptionTier.fromStorage(
        status['subscription_tier']?.toString(),
      );
      DateTime? expires;
      final rawExpires = status['subscription_expires_at'];
      if (rawExpires != null) {
        expires = DateTime.tryParse(rawExpires.toString());
      }

      if (isPremium && tier != SubscriptionTier.free) {
        await _persistSubscription(tier: tier, expiresAt: expires);
        return true;
      }
      return hasActivePaidSubscription;
    } catch (_) {
      return hasActivePaidSubscription;
    }
  }

  Future<void> activateTierLocally({
    required SubscriptionTier tier,
    Duration duration = const Duration(days: 30),
  }) async {
    if (tier == SubscriptionTier.free) {
      await _persistSubscription(tier: SubscriptionTier.free, expiresAt: null);
      return;
    }
    await _persistSubscription(
      tier: tier,
      expiresAt: DateTime.now().add(duration),
    );
  }

  Future<void> recordSuccessfulScan() async {
    if (hasActivePaidSubscription) {
      return;
    }
    final userId = _userId;
    if (userId == null) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final monthKey = _currentMonthKey();
    final storedMonth = prefs.getString(_scansMonthKey(userId));
    if (storedMonth != monthKey) {
      _freeScansUsed = 0;
      await prefs.setString(_scansMonthKey(userId), monthKey);
    }
    _freeScansUsed += 1;
    await prefs.setInt(_scansKey(userId), _freeScansUsed);
    notifyListeners();
  }

  Future<void> _persistSubscription({
    required SubscriptionTier tier,
    required DateTime? expiresAt,
  }) async {
    final userId = _userId;
    _subscriptionTier = tier;
    _subscriptionExpiresAt = expiresAt;
    notifyListeners();

    if (userId == null || userId.isEmpty) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tierKey(userId), tier.storageValue);
    if (expiresAt == null) {
      await prefs.remove(_expiresKey(userId));
    } else {
      await prefs.setString(_expiresKey(userId), expiresAt.toIso8601String());
    }
  }

  Map<String, dynamic>? _normalizeProfile(Map<String, dynamic>? data) {
    if (data == null) {
      return null;
    }

    final nestedProfile = data['profile'];
    if (nestedProfile is Map<String, dynamic>) {
      return nestedProfile;
    }

    if (data.containsKey('skin_type')) {
      return data;
    }

    return null;
  }

  void requestOnboarding() {
    _hasProfile = false;
    _profileCheckFailed = false;
    _isProfileChecked = true;
    notifyListeners();
  }

  void reset() {
    _isProfileChecked = false;
    _hasProfile = false;
    _profileCheckFailed = false;
    _isCheckingProfile = false;
    _isSubmittingProfile = false;
    _errorMessage = null;
    _errorStatusCode = null;
    _profile = null;
    _userId = null;
    _sensitivityCardSeen = true;
    _sensitivityCardUserId = null;
    _subscriptionTier = SubscriptionTier.free;
    _subscriptionExpiresAt = null;
    _freeScansUsed = 0;
    notifyListeners();
  }
}
