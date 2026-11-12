import '../l10n/app_localizations.dart';

/// Classified scan failures for plain-language error UI (PROMPT 39).
enum ScanFailureKind {
  unclearPhoto,
  noInternet,
  serverBusy,
  rateLimited,
  rateLimitedLong,
  timeout,
  generic,
}

extension ScanFailureKindX on ScanFailureKind {
  String message(AppLocalizations l10n) {
    switch (this) {
      case ScanFailureKind.unclearPhoto:
        return l10n.scanErrorUnclearPhoto;
      case ScanFailureKind.noInternet:
        return l10n.scanErrorNoInternet;
      case ScanFailureKind.serverBusy:
        return l10n.scanErrorServerBusy;
      case ScanFailureKind.rateLimited:
        return l10n.scanErrorRateLimited;
      case ScanFailureKind.rateLimitedLong:
        return l10n.errorRateLimitedLong;
      case ScanFailureKind.timeout:
        return l10n.scanErrorTimeout;
      case ScanFailureKind.generic:
        return l10n.scanAnalyzeError;
    }
  }
}
