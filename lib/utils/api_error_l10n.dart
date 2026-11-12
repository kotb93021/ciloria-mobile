import '../l10n/app_localizations.dart';

/// Backend `code` → localized user-facing copy (PROMPT 31C).
///
/// Priority when resolving an error: [code] → l10n, else server [detail]
/// (with legacy Arabic/English substring allowlist), else [fallback].
final Map<String, String Function(AppLocalizations l10n)> apiErrorCodeCatalog =
    {
  // auth / tokens
  'invalid_credentials': (l) => l.apiErrorInvalidCredentials,
  'invalid_token': (l) => l.sessionExpired,
  'token_expired': (l) => l.sessionExpired,
  'user_not_found': (l) => l.apiErrorUserNotFound,
  'email_already_registered': (l) => l.apiErrorEmailAlreadyRegistered,
  // verification / password
  'verification_resend_wait': (l) => l.apiErrorVerificationResendWait,
  'reset_link_invalid': (l) => l.apiErrorResetLinkInvalid,
  // scan / media
  'empty_image': (l) => l.scanImageEmpty,
  'image_too_large': (l) => l.scanImageTooLarge,
  'server_error_retry': (l) => l.scanErrorServerBusy,
  'server_busy': (l) => l.scanErrorServerBusy,
  'rate_limited': (l) => l.scanErrorRateLimited,
  'rate_limited_long': (l) => l.errorRateLimitedLong,
  // routine
  'routine_needs_product': (l) => l.ownedProductsEmptyError,
  'routine_slot_invalid': (l) => l.errorUnexpected,
  'routine_date_invalid': (l) => l.errorUnexpected,
  // chat
  'message_required': (l) => l.apiErrorMessageRequired,
  'message_too_long': (l) => l.apiErrorMessageTooLong,
  'invalid_source': (l) => l.errorUnexpected,
  'chat_in_flight': (l) => l.apiErrorChatInFlight,
  'chat_min_interval': (l) => l.apiErrorChatMinInterval,
  'context_id_forbidden': (l) => l.apiErrorContextForbidden,
  // points / promo
  'promo_code_invalid': (l) => l.apiErrorPromoInvalid,
  'points_event_type_forbidden': (l) => l.errorUnexpected,
  'points_day_key_invalid': (l) => l.errorUnexpected,
  // profile / onboarding
  'profile_not_found': (l) => l.apiErrorProfileNotFound,
  'invalid_birth_date': (l) => l.apiErrorInvalidBirthDate,
  'invalid_skin_type': (l) => l.errorUnexpected,
  'invalid_sensitivity': (l) => l.errorUnexpected,
  'cycle_data_missing': (l) => l.errorUnexpected,
  // paywall / limits (also matched case-insensitively)
  'FEATURE_LOCKED_UPGRADE_REQUIRED': (l) => l.featureLockedUpgradeRequired,
  'FEATURE_LIMIT_REACHED': (l) => l.featureLimitReached,
};

/// Resolve snackbar/dialog text from a backend error payload.
String resolveApiErrorMessage({
  required AppLocalizations l10n,
  String? code,
  String? detail,
  int? statusCode,
  required String fallback,
  String? Function(String message, AppLocalizations l10n)? legacyMapper,
}) {
  final normalizedCode = (code ?? '').trim();
  if (normalizedCode.isNotEmpty) {
    final upper = normalizedCode.toUpperCase();
    if (upper.contains('FEATURE_LIMIT_REACHED')) {
      return l10n.featureLimitReached;
    }
    if (upper.contains('FEATURE_LOCKED_UPGRADE_REQUIRED') ||
        (upper.startsWith('FEATURE_') && upper.contains('LOCKED'))) {
      return l10n.featureLockedUpgradeRequired;
    }
    final byExact = apiErrorCodeCatalog[normalizedCode];
    if (byExact != null) {
      return byExact(l10n);
    }
    final byUpper = apiErrorCodeCatalog[upper];
    if (byUpper != null) {
      return byUpper(l10n);
    }
  }

  final detailText = (detail ?? '').trim();
  if (detailText.isNotEmpty) {
    final mapped = (legacyMapper ?? mapLegacyServerDetail)(detailText, l10n);
    if (mapped != null && mapped.isNotEmpty) {
      return mapped;
    }
    return l10n.localizeServerMessage(detailText, statusCode: statusCode);
  }

  return fallback;
}

/// Allowlisted legacy Arabic/English detail strings (old backends without `code`).
String? mapLegacyServerDetail(String message, AppLocalizations l10n) {
  final lower = message.toLowerCase();
  if (message.contains('تعذر إيجاد قائمة المكونات') ||
      message.contains('تعذر التعرف على المنتج') ||
      message.contains('ظهر العبوة') ||
      (lower.contains('could not find') && lower.contains('ingredient')) ||
      (lower.contains('could not identify') && lower.contains('product'))) {
    return l10n.scanIngredientsNotFound;
  }
  if (message.contains('تعذر قراءة قائمة المكونات') ||
      message.contains('تصويرها بوضوح') ||
      (lower.contains('could not read') && lower.contains('ingredient'))) {
    return l10n.scanImageUnclear;
  }
  if (message.contains('الصورة المرسلة فارغة') ||
      lower.contains('empty image') ||
      lower.contains('image is empty')) {
    return l10n.scanImageEmpty;
  }
  if (message.contains('حجم الصورة كبير') ||
      (lower.contains('too large') && lower.contains('image')) ||
      (lower.contains('8') &&
          (message.contains('ميجابايت') || lower.contains('mb')))) {
    return l10n.scanImageTooLarge;
  }
  if (message.contains('فشل قراءة المكونات') ||
      message.contains('فشل تحليل المكونات') ||
      lower.contains('failed to analyze') ||
      lower.contains('failed to read')) {
    return l10n.errorAnalyzeProduct;
  }
  return null;
}

/// Pull machine `code` + string `detail` (+ optional `guidance`) from a Dio/JSON error body.
///
/// Supports Prompt 30 sibling shape `{detail: str, code: str}` and the older
/// feature-lock shape `{detail: {code, message, ...}}`.
/// PROMPT 46B: scan failures may also carry additive `guidance`.
({String? code, String? detail, Map<String, dynamic>? guidance})
    extractApiErrorFields(Object? responseData) {
  if (responseData is! Map) {
    return (code: null, detail: null, guidance: null);
  }
  final map = Map<String, dynamic>.from(responseData);
  String? code;
  String? detail;
  Map<String, dynamic>? guidance;

  final topCode = map['code']?.toString().trim();
  if (topCode != null && topCode.isNotEmpty) {
    code = topCode;
  }

  final rawDetail = map['detail'];
  if (rawDetail is Map) {
    final nestedCode = rawDetail['code']?.toString().trim();
    if (nestedCode != null && nestedCode.isNotEmpty) {
      code ??= nestedCode;
    }
    final nestedMessage = rawDetail['message']?.toString();
    if (nestedMessage != null && nestedMessage.isNotEmpty) {
      detail = nestedMessage;
    }
  } else if (rawDetail is String && rawDetail.isNotEmpty) {
    detail = rawDetail;
  } else if (rawDetail is List && rawDetail.isNotEmpty) {
    final first = rawDetail.first;
    if (first is Map && first['msg'] != null) {
      detail = first['msg'].toString();
    }
  }

  detail ??= map['message'] is String ? map['message'] as String : null;
  final rawGuidance = map['guidance'];
  if (rawGuidance is Map) {
    guidance = Map<String, dynamic>.from(rawGuidance);
  }
  return (code: code, detail: detail, guidance: guidance);
}
