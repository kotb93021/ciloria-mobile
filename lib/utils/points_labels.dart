// Egyptian Arabic (feminine) labels for points events / missions.

String pointsMissionLabel(String eventType) {
  switch (eventType) {
    case 'app_open':
      return 'افتحي التطبيق';
    case 'routine_morning':
      return 'روتين الصبح';
    case 'routine_evening':
      return 'روتين الليل';
    case 'scan_daily':
      return 'سكان النهارده';
    case 'routine_both_bonus':
      return 'اكتمل يومك';
    default:
      return 'نقاط';
  }
}

String pointsLedgerLabel(String eventType) {
  if (eventType.startsWith('streak_')) {
    final n = eventType.substring('streak_'.length);
    return 'سلسلة $n أيام';
  }
  switch (eventType) {
    case 'app_open':
      return 'فتحتي التطبيق';
    case 'routine_morning':
      return 'روتين الصبح';
    case 'routine_evening':
      return 'روتين الليل';
    case 'routine_both_bonus':
      return 'اكتمل يومك';
    case 'scan_daily':
      return 'سكان النهارده';
    case 'first_scan':
      return 'أول سكان';
    case 'profile_complete':
      return 'إكمال الملف';
    case 'email_verified':
      return 'تأكيد الإيميل';
    case 'first_routine':
      return 'أول روتين';
    case 'weekly_routine_goal':
      return 'هدف الأسبوع';
    default:
      return 'نقاط';
  }
}

String pointsRelativeDay(String dayKey, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today =
      '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  final y = n.subtract(const Duration(days: 1));
  final yesterday =
      '${y.year.toString().padLeft(4, '0')}-${y.month.toString().padLeft(2, '0')}-${y.day.toString().padLeft(2, '0')}';
  if (dayKey == today) return 'النهارده';
  if (dayKey == yesterday) return 'إمبارح';
  return dayKey;
}
