import '../models/skin_type_result.dart';

/// One multiple-choice option with skin-type / sensitivity weights.
class SkinTypeQuizOption {
  const SkinTypeQuizOption({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    this.typeWeights = const {},
    this.sensitivityWeights = const {},
  });

  final String id;
  final String labelAr;
  final String labelEn;
  final Map<String, int> typeWeights;
  final Map<String, int> sensitivityWeights;

  String label(bool isArabic) => isArabic ? labelAr : labelEn;
}

class SkinTypeQuizQuestion {
  const SkinTypeQuizQuestion({
    required this.id,
    required this.promptAr,
    required this.promptEn,
    required this.options,
  });

  final String id;
  final String promptAr;
  final String promptEn;
  final List<SkinTypeQuizOption> options;

  String prompt(bool isArabic) => isArabic ? promptAr : promptEn;
}

/// Fixed 5-question questionnaire for skin type + sensitivity.
const List<SkinTypeQuizQuestion> skinTypeQuizQuestions = [
  SkinTypeQuizQuestion(
    id: 'q1',
    promptAr: 'بعد غسيل الوش بساعتين، بشرتك حاسة إيه؟',
    promptEn: 'Two hours after washing your face, how does it feel?',
    options: [
      SkinTypeQuizOption(
        id: 'q1_dry',
        labelAr: 'مشدودة وناشفة',
        labelEn: 'Tight and dry',
        typeWeights: {'dry': 2},
      ),
      SkinTypeQuizOption(
        id: 'q1_normal',
        labelAr: 'عادية مرتاحة',
        labelEn: 'Comfortable / normal',
        typeWeights: {'normal': 2},
      ),
      SkinTypeQuizOption(
        id: 'q1_combo',
        labelAr: 'لامعة شوية في النص',
        labelEn: 'A bit shiny in the T-zone',
        typeWeights: {'combination': 2},
      ),
      SkinTypeQuizOption(
        id: 'q1_oily',
        labelAr: 'لامعة في كل الوجه',
        labelEn: 'Shiny all over',
        typeWeights: {'oily': 2},
      ),
    ],
  ),
  SkinTypeQuizQuestion(
    id: 'q2',
    promptAr: 'المسام (البورز) باينة عندك في إيه؟',
    promptEn: 'Where are your pores most visible?',
    options: [
      SkinTypeQuizOption(
        id: 'q2_hidden',
        labelAr: 'مش باينة تقريبًا',
        labelEn: 'Barely visible',
        typeWeights: {'dry': 1, 'normal': 1},
      ),
      SkinTypeQuizOption(
        id: 'q2_tzone',
        labelAr: 'باينة في الأنف والجبهة بس',
        labelEn: 'Mainly nose and forehead',
        typeWeights: {'combination': 2},
      ),
      SkinTypeQuizOption(
        id: 'q2_all',
        labelAr: 'باينة في كل الوجه',
        labelEn: 'Visible across the face',
        typeWeights: {'oily': 2},
      ),
    ],
  ),
  SkinTypeQuizQuestion(
    id: 'q3',
    promptAr: 'بتجربي منتج جديد بتتهيجي بسهولة؟',
    promptEn: 'Do new products irritate your skin easily?',
    options: [
      SkinTypeQuizOption(
        id: 'q3_low',
        labelAr: 'نادرًا',
        labelEn: 'Rarely',
        sensitivityWeights: {'low': 2},
      ),
      SkinTypeQuizOption(
        id: 'q3_med',
        labelAr: 'أحيانًا',
        labelEn: 'Sometimes',
        sensitivityWeights: {'medium': 2},
      ),
      SkinTypeQuizOption(
        id: 'q3_high',
        labelAr: 'كتير',
        labelEn: 'Often',
        sensitivityWeights: {'high': 2},
      ),
    ],
  ),
  SkinTypeQuizQuestion(
    id: 'q4',
    promptAr: 'آخر مرة استخدمتي مرطب، حسيتي بإيه؟',
    promptEn: 'Last time you used moisturizer, how did it feel?',
    options: [
      SkinTypeQuizOption(
        id: 'q4_light',
        labelAr: 'خفة فورية',
        labelEn: 'Felt instantly light',
        typeWeights: {'oily': 1, 'combination': 1},
      ),
      SkinTypeQuizOption(
        id: 'q4_normal',
        labelAr: 'امتص عادي',
        labelEn: 'Absorbed normally',
        typeWeights: {'normal': 2},
      ),
      SkinTypeQuizOption(
        id: 'q4_heavy',
        labelAr: 'حسيتي إنه تقيل عليكي',
        labelEn: 'Felt heavy / not enough',
        typeWeights: {'dry': 2},
      ),
    ],
  ),
  SkinTypeQuizQuestion(
    id: 'q5',
    promptAr: 'بشرتك بتتعرض لحبوب أو بثور بشكل؟',
    promptEn: 'How often do you get breakouts?',
    options: [
      SkinTypeQuizOption(
        id: 'q5_rare',
        labelAr: 'نادر جدًا',
        labelEn: 'Very rarely',
        typeWeights: {'dry': 1, 'normal': 1},
      ),
      SkinTypeQuizOption(
        id: 'q5_zone',
        labelAr: 'أحيانًا في منطقة معينة',
        labelEn: 'Sometimes in one area',
        typeWeights: {'combination': 2},
      ),
      SkinTypeQuizOption(
        id: 'q5_often',
        labelAr: 'بشكل متكرر',
        labelEn: 'Frequently',
        typeWeights: {'oily': 2},
        sensitivityWeights: {'high': 1},
      ),
    ],
  ),
];

SkinTypeResult scoreSkinTypeQuiz(Map<String, String> selectedOptionIds) {
  final typeScores = <String, int>{
    'oily': 0,
    'dry': 0,
    'combination': 0,
    'normal': 0,
  };
  final sensitivityScores = <String, int>{
    'low': 0,
    'medium': 0,
    'high': 0,
  };

  for (final question in skinTypeQuizQuestions) {
    final selectedId = selectedOptionIds[question.id];
    if (selectedId == null) {
      continue;
    }
    SkinTypeQuizOption? option;
    for (final o in question.options) {
      if (o.id == selectedId) {
        option = o;
        break;
      }
    }
    if (option == null) {
      continue;
    }
    option.typeWeights.forEach((key, value) {
      typeScores[key] = (typeScores[key] ?? 0) + value;
    });
    option.sensitivityWeights.forEach((key, value) {
      sensitivityScores[key] = (sensitivityScores[key] ?? 0) + value;
    });
  }

  final skinType = _winner(
    typeScores,
    preferredOrder: const ['combination', 'oily', 'dry', 'normal'],
  );
  final sensitivity = _winner(
    sensitivityScores,
    preferredOrder: const ['medium', 'high', 'low'],
    fallback: 'medium',
  );

  return SkinTypeResult(
    skinType: skinType,
    sensitivityLevel: sensitivity,
    confidence: 100,
    note: '',
    accepted: true,
    source: 'quiz',
  );
}

String _winner(
  Map<String, int> scores, {
  required List<String> preferredOrder,
  String fallback = 'normal',
}) {
  var bestKey = fallback;
  var bestScore = -1;
  for (final key in preferredOrder) {
    final score = scores[key] ?? 0;
    if (score > bestScore) {
      bestScore = score;
      bestKey = key;
    }
  }
  if (bestScore <= 0) {
    return fallback;
  }
  return bestKey;
}
