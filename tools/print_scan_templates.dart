// ignore_for_file: avoid_print
import 'package:flutter/material.dart';
import 'package:nadara_mobile/l10n/app_localizations.dart';
import 'package:nadara_mobile/models/scan_analysis_result.dart';
import 'package:nadara_mobile/utils/scan_copy_templates.dart';

RecommendedAlternative _criteria({
  required String key,
  required String type,
  required List<String> lookFor,
  required List<String> avoid,
  required String hint,
  required String why,
}) {
  return RecommendedAlternative(
    categoryKey: key,
    productType: type,
    lookFor: lookFor,
    avoid: avoid,
    texturePriceHint: hint,
    reason: why,
  );
}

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
      result: ScanAnalysisResult(
        scanId: 1,
        compatibilityScore: 0.9,
        safetyScore: 9,
        skinTypeCompatibility: true,
        harmfulIngredients: const [],
        medicalVerdict: '',
        recommendedAlternatives: [
          _criteria(
            key: 'best_overall',
            type: 'مرطب جل خفيف',
            lookFor: const ['نياسيناميد', 'جلسرين', 'غير كوميدوجينيك'],
            avoid: const ['زيوت ثقيلة', 'عطور'],
            hint: 'جل — فئة متوسطة',
            why: 'يناسب البشرة الدهنية من غير سد المسام.',
          ),
          _criteria(
            key: 'best_value',
            type: 'لوشن مرطّب',
            lookFor: const ['سيراميدات', 'بانثينول'],
            avoid: const ['كحول دناتشر'],
            hint: 'لوشن خفيف — أوفر لمتوسط',
            why: 'توازن ترطيب وسعر.',
          ),
          _criteria(
            key: 'best_budget',
            type: 'غسول كريمي لطيف',
            lookFor: const ['منظفات لطيفة', 'جلسرين'],
            avoid: const ['SLS', 'زيوت عطرية'],
            hint: 'غسول كريمي — فئة أوفر',
            why: 'تنظيف من غير تجفيف زيادة.',
          ),
        ],
        fromCache: false,
      ),
    ),
    (
      title: '2) تونر كحولي — بشرة جافة — غير مناسب + فلاج',
      skin: 'dry',
      result: ScanAnalysisResult(
        scanId: 2,
        compatibilityScore: 0.4,
        safetyScore: 4,
        skinTypeCompatibility: false,
        harmfulIngredients: const [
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
          _criteria(
            key: 'best_overall',
            type: 'كريم حاجز لطيف',
            lookFor: const ['سيراميدات', 'سكوالان'],
            avoid: const ['كحول دناتشر', 'عطور / بارفان'],
            hint: 'كريم أغنى — متوسط لبريميوم',
            why: 'يعوّض الجفاف بعد التونر الكحولي.',
          ),
          _criteria(
            key: 'best_value',
            type: 'غسول مرطّب',
            lookFor: const ['جلسرين', 'بدون رغوة قوية'],
            avoid: const ['SLS', 'عطور'],
            hint: 'غسول كريمي — أوفر',
            why: 'تنظيف لطيف للبشرة الجافة.',
          ),
          _criteria(
            key: 'best_budget',
            type: 'مرطب بسيط خالي من العطور',
            lookFor: const ['جلسرين', 'خالي من العطور'],
            avoid: const ['زيوت عطرية', 'كحول دناتشر'],
            hint: 'كريم خفيف — فئة أوفر',
            why: 'ترطيب أساسي من غير مهيجات.',
          ),
        ],
        fromCache: false,
      ),
    ),
    (
      title: '3) كريم معطر — بشرة حساسة — فلاج فقط',
      skin: 'sensitive',
      result: ScanAnalysisResult(
        scanId: 3,
        compatibilityScore: 0.6,
        safetyScore: 6,
        skinTypeCompatibility: true,
        harmfulIngredients: const [
          HarmfulIngredient(
            name: 'Parfum',
            reason: 'مهيج شائع للبشرة الحساسة',
          ),
        ],
        medicalVerdict: '',
        recommendedAlternatives: [
          _criteria(
            key: 'best_overall',
            type: 'بلسم مهدّئ',
            lookFor: const ['بانثينول', 'خالي من العطور'],
            avoid: const ['عطور / بارفان', 'زيوت عطرية', 'كحول دناتشر'],
            hint: 'بلسم — متوسط',
            why: 'يهدّي من غير عطور.',
          ),
          _criteria(
            key: 'best_value',
            type: 'مرطب للبشرة الحساسة',
            lookFor: const ['سيراميدات', 'خالي من العطور'],
            avoid: const ['عطور', 'زيوت عطرية'],
            hint: 'كريم خفيف — أوفر لمتوسط',
            why: 'يقلل مهيجات شائعة.',
          ),
          _criteria(
            key: 'best_budget',
            type: 'كريم بسيط حسّاس',
            lookFor: const ['جلسرين', 'قائمة مكونات قصيرة'],
            avoid: const ['عطور / بارفان', 'كحول دناتشر'],
            hint: 'كريم بسيط — فئة أوفر',
            why: 'صيغة قصيرة أقل عرضة للتهيج.',
          ),
        ],
        fromCache: false,
      ),
    ),
    (
      title: '4) مرطب خفيف — بشرة مختلطة — آمن',
      skin: 'combination',
      result: ScanAnalysisResult(
        scanId: 4,
        compatibilityScore: 0.8,
        safetyScore: 8,
        skinTypeCompatibility: true,
        harmfulIngredients: const [],
        medicalVerdict: '',
        recommendedAlternatives: [
          _criteria(
            key: 'best_overall',
            type: 'جل مائي مرطّب',
            lookFor: const ['حمض الهيالورونيك', 'قوام خفيف'],
            avoid: const ['زيوت ثقيلة'],
            hint: 'جل مائي — متوسط',
            why: 'يرطّب من غير ثقل على المناطق الدهنية.',
          ),
          _criteria(
            key: 'best_value',
            type: 'لوشن نهاري خفيف',
            lookFor: const ['نياسيناميد', 'غير كوميدوجينيك'],
            avoid: const ['عطور قوية'],
            hint: 'لوشن — أوفر لمتوسط',
            why: 'يناسب المناطق المختلطة.',
          ),
          _criteria(
            key: 'best_budget',
            type: 'مرطب جل بسيط',
            lookFor: const ['جلسرين', 'قوام جل'],
            avoid: const ['زيوت عطرية'],
            hint: 'جل — فئة أوفر',
            why: 'ترطيب يومي بسيط.',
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
    print('--- أدلة المواصفات ---');
    for (final alt in c.result.recommendedAlternatives) {
      print('${alt.categoryKey}: ${alt.productType}');
      print('  look_for=${alt.lookFor}');
      print('  avoid=${alt.avoid}');
      print('  hint=${alt.texturePriceHint}');
      print('  why=${alt.reason}');
    }
    print('');
  }
}
