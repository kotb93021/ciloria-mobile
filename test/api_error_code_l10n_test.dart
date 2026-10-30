// PROMPT 31C — map backend error codes to localized snackbar text.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/utils/api_error_l10n.dart';

void main() {
  final en = AppLocalizations(const Locale('en'));
  final ar = AppLocalizations(const Locale('ar'));
  final arabicRe = RegExp(r'[\u0600-\u06FF]');

  test('English locale + code => English text, no Arabic', () {
    for (final code in const [
      'invalid_credentials',
      'email_already_registered',
      'invalid_token',
      'token_expired',
      'empty_image',
      'image_too_large',
      'routine_needs_product',
      'message_required',
      'promo_code_invalid',
      'FEATURE_LOCKED_UPGRADE_REQUIRED',
      'FEATURE_LIMIT_REACHED',
    ]) {
      final text = resolveApiErrorMessage(
        l10n: en,
        code: code,
        detail: 'تجاهل التفاصيل العربية',
        fallback: en.errorUnexpected,
      );
      expect(text, isNotEmpty, reason: code);
      expect(arabicRe.hasMatch(text), isFalse, reason: '$code => $text');
      expect(text, isNot(equals('تجاهل التفاصيل العربية')));
    }
  });

  test('Arabic locale + code => Arabic text', () {
    final text = resolveApiErrorMessage(
      l10n: ar,
      code: 'invalid_credentials',
      detail: 'Email or password is incorrect.',
      fallback: ar.errorUnexpected,
    );
    expect(arabicRe.hasMatch(text), isTrue);
  });

  test('legacy Arabic detail without code uses allowlisted mapping', () {
    final text = resolveApiErrorMessage(
      l10n: en,
      code: null,
      detail: 'الصورة المرسلة فارغة.',
      fallback: en.errorUnexpected,
    );
    expect(text, en.scanImageEmpty);
    expect(arabicRe.hasMatch(text), isFalse);
  });

  test('unknown code falls back to localized detail then generic', () {
    final fromDetail = resolveApiErrorMessage(
      l10n: en,
      code: 'totally_unknown_code_xyz',
      detail: 'Something went wrong on our side.',
      fallback: en.errorUnexpected,
    );
    expect(fromDetail, 'Something went wrong on our side.');

    final arabicDetailBlocked = resolveApiErrorMessage(
      l10n: en,
      code: null,
      detail: 'كود مش معروف خالص هنا',
      fallback: en.errorUnexpected,
    );
    // Not on allowlist → localizeServerMessage strips Arabic for EN UI.
    expect(arabicRe.hasMatch(arabicDetailBlocked), isFalse);
  });

  test('mapped codes never leak Arabic into English snackbar', () {
    final codes = apiErrorCodeCatalog.keys;
    for (final code in codes) {
      final text = resolveApiErrorMessage(
        l10n: en,
        code: code,
        detail: 'البريد الإلكتروني أو كلمة المرور غير صحيحة',
        fallback: en.errorUnexpected,
      );
      expect(arabicRe.hasMatch(text), isFalse, reason: code);
    }
  });
}
