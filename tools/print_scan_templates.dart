// ignore_for_file: avoid_print
import 'package:flutter/material.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/utils/scan_copy_templates.dart';

/// Run from app root: dart run tools/print_scan_templates.dart
void main() {
  final l10n = AppLocalizations(const Locale('ar'));

  final cases = <({
    String title,
    String skin,
    ScanAnalysisResult result,
  })>[
    (
      title: '1) سيروم فيتامين C — بشرة دهنية — آمن',
      skin: 'oily',
      result: const ScanAnalysisResult(
        scanId: 1,
        compatibilityScore: 0.9,
        safetyScore: 9,
        skinTypeCompatibility: true,
        harmfulIngredients: [],
        medicalVerdict: '',
        recommendedAlternatives: [
          RecommendedAlternative(
            categoryKey: 'best_overall',
            productName: 'CeraVe PM Facial Moisturising Lotion',
            brand: 'CeraVe',
            reason: '',
          ),
          RecommendedAlternative(
            categoryKey: 'best_value',
            productName: 'La Roche-Posay Toleriane Sensitive',
            brand: 'La Roche-Posay',
            reason: '',
          ),
          RecommendedAlternative(
            categoryKey: 'best_budget',
            productName: 'The Ordinary Natural Moisturizing Factors',
            brand: 'The Ordinary',
            reason: '',
          ),
        ],
        fromCache: false,
      ),
    ),
    (
      title: '2) تونر كحولي — بشرة جافة — غير مناسب + فلاج',
      skin: 'dry',
      result: const ScanAnalysisResult(
        scanId: 2,
        compatibilityScore: 0.4,
        safetyScore: 4,
        skinTypeCompatibility: false,
        harmfulIngredients: [
          HarmfulIngredient(
            name: 'Alcohol Denat.',
            reason: 'يجفف البشرة الجافة بشدة',
          ),
          HarmfulIngredient(
            name: 'Fragrance',
            reason: 'قد يهيّج البشرة الجافة',
          ),
        ],
        medicalVerdict: '',
        recommendedAlternatives: [
          RecommendedAlternative(
            categoryKey: 'best_overall',
            productName: 'Avene Tolerance Control Cream',
            brand: 'Avène',
            reason: '',
          ),
          RecommendedAlternative(
            categoryKey: 'best_value',
            productName: 'CeraVe Hydrating Cleanser',
            brand: 'CeraVe',
            reason: '',
          ),
          RecommendedAlternative(
            categoryKey: 'best_budget',
            productName: 'Simple Kind To Skin Moisturiser',
            brand: 'Simple',
            reason: '',
          ),
        ],
        fromCache: false,
      ),
    ),
    (
      title: '3) كريم معطر — بشرة حساسة — فلاج فقط',
      skin: 'sensitive',
      result: const ScanAnalysisResult(
        scanId: 3,
        compatibilityScore: 0.6,
        safetyScore: 6,
        skinTypeCompatibility: true,
        harmfulIngredients: [
          HarmfulIngredient(
            name: 'Parfum',
            reason: 'مهيج شائع للبشرة الحساسة',
          ),
        ],
        medicalVerdict: '',
        recommendedAlternatives: [
          RecommendedAlternative(
            categoryKey: 'best_overall',
            productName: 'La Roche-Posay Cicaplast Baume B5',
            brand: 'La Roche-Posay',
            reason: '',
          ),
          RecommendedAlternative(
            categoryKey: 'best_value',
            productName: 'Bioderma Sensibio Defensive',
            brand: 'Bioderma',
            reason: '',
          ),
          RecommendedAlternative(
            categoryKey: 'best_budget',
            productName: 'Isana Med Ultra Sensitive Cream',
            brand: 'Isana Med',
            reason: '',
          ),
        ],
        fromCache: false,
      ),
    ),
    (
      title: '4) مرطب خفيف — بشرة مختلطة — آمن',
      skin: 'combination',
      result: const ScanAnalysisResult(
        scanId: 4,
        compatibilityScore: 0.8,
        safetyScore: 8,
        skinTypeCompatibility: true,
        harmfulIngredients: [],
        medicalVerdict: '',
        recommendedAlternatives: [
          RecommendedAlternative(
            categoryKey: 'best_overall',
            productName: 'Neutrogena Hydro Boost Water Gel',
            brand: 'Neutrogena',
            reason: '',
          ),
          RecommendedAlternative(
            categoryKey: 'best_value',
            productName: 'CeraVe Facial Moisturising Lotion AM',
            brand: 'CeraVe',
            reason: '',
          ),
          RecommendedAlternative(
            categoryKey: 'best_budget',
            productName: 'Garnier SkinActive Moisture Bomb',
            brand: 'Garnier',
            reason: '',
          ),
        ],
        fromCache: false,
      ),
    ),
  ];

  for (final c in cases) {
    print('========== ${c.title} ==========');
    print(
      'skin_type=${c.skin} score=${c.result.safetyScore} '
      'skin_ok=${c.result.skinTypeCompatibility} '
      'flags=${c.result.harmfulIngredients.length}',
    );
    print('');
    print('--- قرار الصيدلانية ---');
    print(
      ScanCopyTemplates.pharmacistVerdict(
        l10n,
        c.result,
        skinType: c.skin,
      ),
    );
    print('');
    print('--- لمسة طبيعية ---');
    print(
      ScanCopyTemplates.naturalTip(
        l10n,
        c.result,
        skinType: c.skin,
      ),
    );
    print('');
    if (c.result.harmfulIngredients.isNotEmpty) {
      print('--- أسباب المكونات (من Gemini المختصر، كما تظهر) ---');
      for (final h in c.result.harmfulIngredients) {
        print('${h.name}: ${h.reason}');
      }
      print('');
    }
    print('--- أسباب البدائل (قوالب) ---');
    for (final alt in c.result.recommendedAlternatives) {
      print(
        '${alt.categoryKey}: ${ScanCopyTemplates.alternativeReason(l10n, alt, skinType: c.skin)}',
      );
    }
    print('');
  }
}
