/// Supportive copy comparing estimated skin age to chronological age.
String skinAgeSupportMessage({
  required int estimatedSkinAge,
  required int? chronologicalAge,
  required bool isArabic,
}) {
  if (estimatedSkinAge <= 0) {
    return isArabic
        ? 'قدرنا نقرا نضارة بشرتكِ من الصورة — ركّزي على الترطيب والحماية من الشمس.'
        : 'We read your skin’s glow from the photo — keep up hydration and sun care.';
  }

  if (chronologicalAge == null || chronologicalAge <= 0) {
    return isArabic
        ? 'عمر بشرتكِ المقدّر حوالي $estimatedSkinAge سنة — استمري على العناية اللطيفة 🌸'
        : 'Your estimated skin age is about $estimatedSkinAge — keep up gentle care 🌸';
  }

  final diff = estimatedSkinAge - chronologicalAge;

  if (diff <= 0) {
    final yearsYounger = chronologicalAge - estimatedSkinAge;
    if (isArabic) {
      if (yearsYounger <= 0) {
        return 'بشرتك بتبان بنفس نضارة عمرك الحقيقي! استمري على كده 🌸';
      }
      return 'بشرتك بتبان أصغر من عمرك الحقيقي بـ$yearsYounger سنين! استمري على كده 🌸';
    }
    if (yearsYounger <= 0) {
      return 'Your skin looks as youthful as your age — keep it up 🌸';
    }
    return 'Your skin looks younger than your age by $yearsYounger years! Keep it up 🌸';
  }

  if (diff <= 3) {
    return isArabic
        ? 'بشرتك قريبة جدًا من عمرك الفعلي، وفيه مساحة بسيطة للتحسن مع روتين ثابت'
        : 'Your skin is very close to your actual age, with a little room to glow with a steady routine';
  }

  return isArabic
      ? 'روتينك الحالي ممكن يساعد بشرتك تستعيد نضارتها — خدي بالك بالذات من الترطيب والحماية من الشمس'
      : 'Your current routine can help your skin regain its glow — especially hydration and sun protection';
}

int? chronologicalAgeFromBirthDate(Object? raw) {
  if (raw == null) {
    return null;
  }
  final parsed = DateTime.tryParse(raw.toString().trim());
  if (parsed == null) {
    return null;
  }
  final today = DateTime.now();
  var age = today.year - parsed.year;
  final hadBirthday = today.month > parsed.month ||
      (today.month == parsed.month && today.day >= parsed.day);
  if (!hadBirthday) {
    age -= 1;
  }
  if (age < 10 || age > 100) {
    return null;
  }
  return age;
}
