// ignore_for_file: avoid_print
/// Measure chat bubble line counts with the app Arabic font (NotoSansArabic).
///
/// Previous flutter_test runs used the default Ahem test font (square glyphs)
/// — those line counts are invalid for Arabic. This loads the real asset font.
///
/// Run: flutter test tools/_measure_chat_bubble_lines.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nadara_mobile/ui/theme.dart';

const fontFamily = 'NotoSansArabic';
const fontAsset = 'assets/fonts/NotoSansArabic-Regular.ttf';

/// Exactly 40 Arabic words (space-separated).
const reply40 =
    'مرطب خفيف جل مناسب لبشرتك الدهنية الحساسة واختاري تركيبة من غير زيوت تقيلة ورطبي بعد الغسيل على طول وركزي على واقي الشمس كل يوم حتى لو قاعدة في البيت وخففي الطبقات بالليل لو بتلمعي قبل الدورة وقللي من الأحماض لو';

/// Exactly 67 Arabic words (space-separated).
const reply67 =
    'مرطب خفيف جل مناسب لبشرتك الدهنية الحساسة واختاري تركيبة من غير زيوت تقيلة ورطبي بعد الغسيل على طول وركزي على واقي الشمس كل يوم حتى لو قاعدة في البيت وخففي الطبقات بالليل لو بتلمعي قبل الدورة وقللي من الأحماض لو بشرتك حساسة مع روتين لطيف يومي بالليل خففي الطبقات لو بتلمعي قبل الدورة غسول لطيف وعلاج موضعي خفيف لو محتاجة وبعدين مرطب بسيط لو حسيتي جفاف زودي';
Future<void> loadAppArabicFont() async {
  final loader = FontLoader(fontFamily);
  // Prefer asset (bundled with app); fall back to absolute file for tools/.
  try {
    final data = await rootBundle.load(fontAsset);
    loader.addFont(Future.value(data));
  } catch (_) {
    final file = File(fontAsset);
    if (!file.existsSync()) {
      // From tools/ cwd during `flutter test tools/...`
      final alt = File('c:/Users/omar/Desktop/nadara_mobile/$fontAsset');
      loader.addFont(alt.readAsBytes().then((b) => ByteData.sublistView(b)));
    } else {
      loader.addFont(file.readAsBytes().then((b) => ByteData.sublistView(b)));
    }
  }
  await loader.load();
}

int countLines(String text, {required double maxWidth}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(
        fontFamily: fontFamily,
        fontSize: 13.5,
        height: 1.35,
        color: SeraColors.textBody,
      ),
    ),
    textDirection: TextDirection.rtl,
  )..layout(maxWidth: maxWidth);
  return painter.computeLineMetrics().length;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppArabicFont();
  });

  test('NotoSansArabic line counts at 360 and 320', () {
    final words40 = reply40.trim().split(RegExp(r'\s+')).length;
    final words67 = reply67.trim().split(RegExp(r'\s+')).length;
    print('font=$fontFamily asset=$fontAsset');
    print('reply40_words=$words40 reply67_words=$words67');

    for (final screenW in [360.0, 320.0]) {
      final bubbleW = screenW * 0.82;
      final lines40 = countLines(reply40, maxWidth: bubbleW);
      final lines67 = countLines(reply67, maxWidth: bubbleW);
      print(
        'screen=$screenW bubble=$bubbleW '
        'lines_40w=$lines40 lines_67w=$lines67',
      );
    }

    expect(words40, 40);
    expect(words67, 67);
  });
}
