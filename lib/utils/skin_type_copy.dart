/// Friendly Ciloria-voice blurbs for skin-type + sensitivity results.
String skinTypeResultBlurb({
  required String skinType,
  required String sensitivityLevel,
  required bool isArabic,
}) {
  final type = skinType.toLowerCase();
  final sens = sensitivityLevel.toLowerCase();

  if (isArabic) {
    final typeLine = switch (type) {
      'oily' =>
        'بشرتكِ أقرب للدهنية — بتلمع بسهولة وبتحتاجي توازني الرطوبة من غير ما تثقّليها.',
      'dry' =>
        'بشرتكِ أقرب للجافة — محتاجة ترطيب لطيف ومستمر عشان تفضل مرتاحة ومش شدّانة.',
      'combination' =>
        'بشرتكِ مختلطة — منطقة الـ T بتلمع شوية والخدود بتحتاجوا ترطيب مختلف.',
      'normal' =>
        'بشرتكِ متوازنة وعادية — ده أساس حلو، خلّينا نحافظ عليه بروتين بسيط ومنتجات لطيفة.',
      _ => 'خلّينا نراقب بشرتكِ سوا ونختار اللي يناسبها بهدوء.',
    };
    final sensLine = switch (sens) {
      'high' =>
        ' وكمان حساسيتها عالية شوية، فهنفضّل المكونات الهادية ونجرّب الجديد بحذر.',
      'medium' =>
        ' وحساسيتها متوسطة — يعني ممكن تتهيج أحيانًا، فهنمشي خطوة خطوة.',
      'low' => ' وحساسيتها منخفضة، فبتتحمّل منتجات أكتر من غير ما تتهيج بسهولة.',
      _ => '',
    };
    return 'يا قمر، $typeLine$sensLine';
  }

  final typeLine = switch (type) {
    'oily' =>
      'Your skin leans oily — it shines easily and needs light balance without heaviness.',
    'dry' =>
      'Your skin leans dry — it loves gentle, steady moisture so it stays soft, not tight.',
    'combination' =>
      'Your skin is combination — the T-zone gets oilier while the cheeks need different care.',
    'normal' =>
      'Your skin looks balanced — a simple routine will help keep that calm glow.',
    _ => 'We’ll keep learning your skin together with soft, practical care.',
  };
  final sensLine = switch (sens) {
    'high' =>
      ' Sensitivity also looks higher, so we’ll prefer calming formulas and introduce new products carefully.',
    'medium' =>
      ' Sensitivity looks moderate — irritation can show up sometimes, so we’ll go step by step.',
    'low' =>
      ' Sensitivity looks low, so your skin usually handles more products without reacting quickly.',
    _ => '',
  };
  return '$typeLine$sensLine';
}
