import 'package:flutter/material.dart';

class AppLocalizations {

  AppLocalizations(this.locale);

  final Locale locale;

  bool get isArabic => locale.languageCode == 'ar';

  static AppLocalizations of(BuildContext context) {

    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  }

  static const LocalizationsDelegate<AppLocalizations> delegate =

      _AppLocalizationsDelegate();

  String get appName => isArabic ? 'سيلوريا' : 'Ciloria';

  String get loginWelcome => isArabic ? 'مرحباً بكِ في سيلوريا' : 'Welcome to Ciloria';

  String get loginSubtitle => isArabic

      ? 'سجّلي دخولكِ لمتابعة رحلتكِ في العناية بالبشرة'

      : 'Sign in to continue your skincare journey';

  String get emailLabel => isArabic ? 'البريد الإلكتروني' : 'Email';

  String get passwordLabel => isArabic ? 'كلمة المرور' : 'Password';

  String get loginButton => isArabic ? 'تسجيل الدخول' : 'Sign in';

  String get forgotPasswordLink =>
      isArabic ? 'نسيتِ كلمة السر؟' : 'Forgot password?';

  String get forgotPasswordTitle =>
      isArabic ? 'نسيان كلمة السر' : 'Forgot password';

  String get forgotPasswordSubtitle => isArabic
      ? 'اكتبي إيميلكِ وهنبعتلكِ رابط لإعادة تعيين كلمة السر.'
      : 'Enter your email and we’ll send a reset link.';

  String get forgotPasswordSubmit =>
      isArabic ? 'إرسال رابط الاستعادة' : 'Send reset link';

  String get forgotPasswordSentMessage => isArabic
      ? 'لو الإيميل ده مسجل عندنا، هيوصلك رابط الاستعادة خلال دقايق.'
      : 'If that email is registered with us, a reset link will arrive shortly.';

  String get resetPasswordTitle =>
      isArabic ? 'إعادة تعيين كلمة السر' : 'Reset password';

  String get resetPasswordSubtitle => isArabic
      ? 'اختاري كلمة سر جديدة لحسابكِ.'
      : 'Choose a new password for your account.';

  String get newPasswordLabel =>
      isArabic ? 'كلمة السر الجديدة' : 'New password';

  String get resetPasswordSubmit =>
      isArabic ? 'حفظ كلمة السر' : 'Save password';

  String get resetPasswordSuccess => isArabic
      ? 'تم تحديث كلمة السر بنجاح. تقدري تسجّلي دخولكِ دلوقتي.'
      : 'Password updated. You can sign in now.';

  String get resetPasswordError => isArabic
      ? 'تعذر تحديث كلمة السر. الرابط قد يكون منتهيًا.'
      : 'Could not reset password. The link may have expired.';

  String get verifyEmailTitle =>
      isArabic ? 'تحققي من إيميلكِ 📩' : 'Check your email 📩';

  String verifyEmailBody(String email) => isArabic
      ? 'بعتنالكِ رسالة تأكيد على\n$email\nافتحيها واضغطي «تأكيد إيميلي».'
      : 'We sent a confirmation link to\n$email\nOpen it and tap “Confirm my email”.';

  String get verifyEmailContinue =>
      isArabic ? 'كمّلي للتطبيق' : 'Continue to the app';

  String get resendVerificationButton =>
      isArabic ? 'إعادة إرسال' : 'Resend email';

  String resendVerificationCooldown(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    if (isArabic) {
      return 'إعادة الإرسال بعد ${m.toString().padLeft(1, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return 'Resend in ${m.toString().padLeft(1, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get resendVerificationSent => isArabic
      ? 'لو الإيميل محتاج تحقق، هيوصلك رابط خلال دقايق.'
      : 'If verification is needed, a link will arrive shortly.';

  String get homeVerifyEmailBanner => isArabic
      ? 'لسه مأكدتيش إيميلكِ — افتحي الرسالة واضغطي التأكيد عشان حسابكِ يبقى محمي.'
      : 'Please confirm your email — open the message and tap confirm to keep your account safe.';

  String get homeVerifyEmailResend =>
      isArabic ? 'إعادة إرسال' : 'Resend';
  String get registerButton => isArabic ? 'إنشاء حساب' : 'Create account';
  String get registerWelcome =>
      isArabic ? 'انضمي إلى سيلوريا' : 'Join Ciloria';
  String get registerSubtitle => isArabic
      ? 'أنشئي حسابكِ ثم أكملي استبيان البشرة المخصص'
      : 'Create your account, then complete your skin profile';
  String get fullNameLabel => isArabic ? 'الاسم الكامل' : 'Full name';
  String get fullNameRequired =>
      isArabic ? 'يرجى إدخال الاسم' : 'Please enter your name';
  String get confirmPasswordLabel =>
      isArabic ? 'تأكيد كلمة المرور' : 'Confirm password';
  String get passwordMismatch => isArabic
      ? 'كلمتا المرور غير متطابقتين'
      : 'Passwords do not match';
  String get registerSuccess => isArabic
      ? 'تم إنشاء حسابكِ بنجاح ✨'
      : 'Your account was created ✨';
  String get errorRegisterFailed => isArabic
      ? 'تعذر إنشاء الحساب. حاولي مرة أخرى.'
      : 'Could not create your account. Please try again.';
  String get alreadyHaveAccount => isArabic
      ? 'لديكِ حساب؟ سجّلي الدخول'
      : 'Already have an account? Sign in';
  String get noAccountYet => isArabic
      ? 'ليس لديكِ حساب؟ سجّلي الآن'
      : "Don't have an account? Sign up";

  String get noAccountYetPrefix => isArabic
      ? 'ليس لديكِ حساب؟ '
      : "Don't have an account? ";

  String get noAccountYetSignUp =>
      isArabic ? 'سجّلي الآن' : 'Sign up';

  String get emailRequired =>

      isArabic ? 'يرجى إدخال البريد الإلكتروني' : 'Please enter your email';

  String get emailInvalid =>

      isArabic ? 'يرجى إدخال بريد إلكتروني صحيح' : 'Please enter a valid email';

  String get passwordRequired =>

      isArabic ? 'يرجى إدخال كلمة المرور' : 'Please enter your password';

  String get passwordMinLength => isArabic

      ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل'

      : 'Password must be at least 6 characters';

  String get loginSuccess =>

      isArabic ? 'مرحباً بكِ في سيلوريا ✨' : 'Welcome to Ciloria ✨';

  String get profileTitle => isArabic ? 'الملف الشخصي' : 'Profile';

  String get profileDefaultUser =>

      isArabic ? 'مستخدمة سيلوريا' : 'Ciloria member';

  /// Neutral profile header when no display name is set (PROMPT 46 D1).
  String get profileHeaderFallback =>
      isArabic ? 'ملفك الشخصي' : 'Your profile';

  String get profileSkinSection =>

      isArabic ? 'تفاصيل البشرة والهرمونات' : 'Skin & cycle details';

  String get languageLabel => isArabic ? 'اللغة' : 'Language';

  String get languageArabic => 'العربية';

  String get languageEnglish => 'English';

  String get languageComingSoon => isArabic ? 'قريبًا' : 'Coming soon';

  String get languageComingSoonMessage =>
      isArabic ? 'هنضيفها قريبًا' : 'We’ll add it soon';

  String get languageChooseTitleEn => 'Choose your language';

  String get languageChooseTitleAr => 'اختاري لغتك';

  String get countryLabel => isArabic ? 'الدولة' : 'Country';

  String get countryPickerTitle =>
      isArabic ? 'اختاري دولتك' : 'Select your country';

  String get countryPickerSubtitle => isArabic
      ? 'بيحدد أسلوب كلام سيلوريا معاكِ والعروض السعرية المناسبة لدولتك'
      : "Determines Ciloria's tone of voice with you and pricing for your region";

  String get countryUpdateSuccess =>
      isArabic ? 'تم تحديث دولتك بنجاح.' : 'Your country was updated.';

  String get countryUpdateFailed => isArabic
      ? 'تعذر تحديث الدولة، حاولي مرة أخرى.'
      : 'Could not update your country, please try again.';

  String get profileAccountSection => isArabic ? 'حسابكِ' : 'Your account';

  String get profileNotificationsTitle => isArabic
      ? 'تذكيرات الروتين'
      : 'Routine reminders';

  String get profileNotificationsSubtitle => isArabic
      ? 'تنبيهات روتين الصباح والمساء فقط'
      : 'Morning and evening routine reminders only';

  String get profileNotificationsDenied => isArabic
      ? 'لم نتمكّن من تفعيل التنبيهات. اسمحي بالإشعارات من إعدادات الجهاز.'
      : 'Couldn’t enable reminders. Please allow notifications in system settings.';

  String get profileSubscriptionTitle =>
      isArabic ? 'الاشتراكات وباقات سيلوريا' : 'Ciloria subscriptions';

  String get profileSubscriptionSubtitle =>
      isArabic ? 'مجاني · Standard · VIP' : 'Free · Standard · VIP';

  String subscriptionTierLabel(String tier) {
    switch (tier.toLowerCase()) {
      case 'standard':
        return isArabic ? 'سيلوريا العادية' : 'Ciloria Standard';
      case 'vip':
      case 'luxury':
        return isArabic ? 'سيلوريا VIP' : 'Ciloria VIP';
      default:
        return isArabic ? 'مجاني' : 'Free';
    }
  }

  String get subscriptionTitle =>
      isArabic ? 'عالم سيلوريا' : 'Enter Ciloria';

  String get subscriptionHeadline => isArabic
      ? 'اختاري الباقة التي تليق ببشرتكِ'
      : 'Choose the plan that fits your glow';

  String get subscriptionSubtitle => isArabic
      ? 'افتحي فحص المكونات، روتينكِ المخصص، ومزايا VIP بلمسة ناعمة.'
      : 'Unlock scans, your personalized routine, and VIP tools with a soft touch.';

  String get subscriptionDiscountBadge =>
      isArabic ? 'خصم لفترة محدودة' : 'Limited-time offer';

  String subscriptionFreeQuota(int remaining) => isArabic
      ? 'متبقّي لديكِ $remaining من 3 فحوصات مجانية هذا الشهر'
      : '$remaining of 3 free scans remaining this month';

  String get subscriptionBillingMonthly => isArabic ? 'شهري' : 'Monthly';

  String get subscriptionPricePeriodMonth => isArabic ? 'شهر' : 'month';

  String get subscriptionPricePeriodYear => isArabic ? 'سنة' : 'year';

  /// Native currency unit for Arabic UI; English always uses Latin codes.
  String currencyUnitLabel(String currencyCode) {
    if (!isArabic) {
      return currencyCode;
    }
    return switch (currencyCode) {
      'EGP' => 'جنيه',
      'AED' => 'درهم',
      'SAR' => 'ريال',
      'USD' => 'دولار',
      _ => currencyCode,
    };
  }

  // 10 months billed instead of 12 for annual plans — a real ~17% saving.
  String get subscriptionBillingYearly =>
      isArabic ? 'سنوي (وفّري 17%)' : 'Yearly (save 17%)';

  String get subscriptionStandardTitle =>
      isArabic ? 'سيلوريا العادية 🌸' : 'Ciloria Standard 🌸';

  String get subscriptionVipTitle =>
      isArabic ? 'سيلوريا VIP ✨' : 'Ciloria VIP ✨';

  String get subscriptionVipBadge => isArabic ? 'VIP' : 'VIP';

  String get subscriptionStandardF1 => isArabic
      ? 'فحوصات منتجات غير محدودة ♾️'
      : 'Unlimited product scans ♾️';

  String get subscriptionStandardF2 => isArabic
      ? 'تحليل تفصيلي للمكونات + إرشاد «إيه تدوري عليه»'
      : 'Detailed ingredient analysis + what-to-look-for guidance';

  String get subscriptionStandardF3 => isArabic
      ? 'تتبع الروتين الصباحي والمسائي وتنبيهات يومية'
      : 'Morning & evening routine tracking with daily alerts';

  String get subscriptionStandardF4 => isArabic
      ? 'فحص الوجه لتتبّع نضارة بشرتكِ'
      : 'Face scan to track your skin’s glow';

  String get subscriptionStandardF5 => isArabic
      ? '٣ ردود يومياً من سيلوريا في الشات'
      : '3 Ciloria chat replies per day';

  String get subscriptionVipF1 => isArabic
      ? 'جميع مزايا الباقة العادية +'
      : 'Everything in Standard, plus:';

  String get subscriptionVipF2 => isArabic
      ? 'كاشف تعارض المواد المتقدم وتنبيهات الأمان ✨'
      : 'Advanced ingredient conflict checker & safety alerts ✨';

  String get subscriptionVipF3 => isArabic
      ? 'كورس علاجي مخصّص بعد فحص الوجه ✨'
      : 'Personalized treatment course after face scan ✨';

  String get subscriptionVipF4 => isArabic
      ? 'معالجة أسرع على السيرفر (Fast-Lane AI)'
      : 'Faster processing (Fast-Lane AI)';

  String get subscriptionVipF5 => isArabic
      ? 'شارة البروفايل الـ VIP ✨ (Ciloria VIP Member)'
      : 'VIP profile badge ✨ (Ciloria VIP Member)';

  String get subscriptionVipF6 => isArabic
      ? '٢٠ رد يومياً من سيلوريا في الشات'
      : '20 Ciloria chat replies per day';

  String get conflictCheckerTitle => isArabic
      ? 'كاشف تعارض المواد ✨'
      : 'Ingredient conflict checker ✨';

  String get conflictCheckerVipOnly => isArabic
      ? 'كاشف التعارض المتقدم متاح لمشتركات سيلوريا VIP.'
      : 'Advanced conflict checker is available on Ciloria VIP.';

  /// Compact teaser on scan results when conflicts are soft-gated for non-VIP.
  String get conflictCheckerVipBadge => isArabic
      ? '🔒 كاشفة التعارض متاحة في VIP'
      : '🔒 Conflict checker available on VIP';

  /// Legacy alias.
  String get conflictCheckerLuxuryOnly => conflictCheckerVipOnly;

  String get profileVipBadge =>
      isArabic ? 'Ciloria VIP Member ✨' : 'Ciloria VIP Member ✨';

  String featureLockedTitle(String planName) => isArabic
      ? 'هذه الميزة مخصصة لمشتركي باقة $planName ✨'
      : 'This feature is for $planName subscribers ✨';

  String featureLockedBody(String planName) => isArabic
      ? 'رقّي اشتراكك إلى $planName لفتح هذه الميزة والاستمتاع بتجربة سيلوريا الكاملة.'
      : 'Upgrade to $planName to unlock this feature and enjoy the full Ciloria experience.';

  String get featureLockedUpgradeCta =>
      isArabic ? 'ترقية الحساب الآن' : 'Upgrade now';

  String get featureLockedUpgradeRequired => isArabic
      ? 'هذه الميزة تتطلب ترقية الباقة.'
      : 'This feature requires a plan upgrade.';

  String get featureLimitReached => isArabic
      ? 'وصلتي للحد الشهري من هذه الميزة. جرّبي مرة أخرى الشهر الجاي، أو رقّي باقتكِ لمواصلة الاستخدام.'
      : "You've reached this month's limit for this feature. Try again next month, or upgrade your plan to continue.";

  String get faceScanTitle =>
      isArabic ? 'فحص الوجه وتطور البشرة' : 'Face scan & skin progress';

  String get faceScanSubtitle => isArabic
      ? 'خلي وجهكِ في منتصف الكادر — هنلتقط الصورة تلقائيًا لما يكون الوضع جاهز.'
      : 'Keep your face centered — we’ll capture automatically when you’re ready.';

  String get faceScanCta =>
      isArabic ? 'بدء فحص الوجه' : 'Start face scan';

  String get faceScanAnalyzing =>
      isArabic ? 'بنحلّل…' : 'Analyzing…';

  String get faceScanLiveHint => isArabic
      ? 'ثبّتي وجهكِ في المنتصف بهدوء'
      : 'Hold still with your face centered';

  String get faceScanLightingTip => isArabic
      ? 'قربي شوية من مصدر ضوء'
      : 'Move a little closer to a light source';

  // --- Live face scan: per-reason tips (light tip is ONLY for tooDark). ---
  String get faceScanTipNoFace => isArabic
      ? 'حطّي وجهكِ داخل الإطار البيضاوي'
      : 'Place your face inside the oval';

  String get faceScanTipMultipleFaces => isArabic
      ? 'لازم وجه واحد بس في الكادر'
      : 'Only one face should be in the frame';

  String get faceScanTipNotCentered => isArabic
      ? 'خلّي وجهكِ في منتصف الإطار'
      : 'Center your face in the frame';

  String get faceScanTipTooSmall => isArabic
      ? 'قرّبي الكاميرا شوية من وجهكِ'
      : 'Move a little closer to the camera';

  String get faceScanTipTooLarge => isArabic
      ? 'بعّدي الكاميرا شوية عن وجهكِ'
      : 'Move a little farther from the camera';

  String get faceScanTipBadAngle => isArabic
      ? 'بُصّي للكاميرا بشكل مستقيم'
      : 'Look straight at the camera';

  String get faceScanTipTooBright => isArabic
      ? 'الإضاءة قوية جدًا — ابعدي عن الضوء المباشر'
      : 'Too much light — step away from direct light';

  String get faceScanFillLightTip => isArabic
      ? 'نوّرنا الإطار لمساعدتك — واجهي مصدر ضوء لو أمكن'
      : 'We lit up the frame to help — face a light source if you can';

  String get faceScanLiveLabel => isArabic ? 'فحص حي' : 'Live scan';

  String get faceScanCaptureNow =>
      isArabic ? 'التقاط الآن' : 'Capture now';

  String get faceScanCaptureNowSemantics => isArabic
      ? 'زر التقاط صورة الوجه'
      : 'Capture face photo button';

  String get faceScanCapturing =>
      isArabic ? 'بنلتقط الصورة…' : 'Capturing…';

  String get faceScanCaptureFailed => isArabic
      ? 'ما قدرناش نلتقط الصورة. جرّبي تاني أو استخدمي كاميرا التليفون / المعرض.'
      : 'Couldn’t capture the photo. Please try again or use your phone camera / gallery.';

  String get faceScanTryAgain =>
      isArabic ? 'حاولي تاني' : 'Try again';

  String get faceScanUsePhoneCamera =>
      isArabic ? 'استخدمي كاميرا التليفون' : 'Use phone camera';

  String get faceScanChooseGallery =>
      isArabic ? 'اختيار من المعرض' : 'Choose from gallery';

  String get faceScanRetakePhoto =>
      isArabic ? 'إعادة الالتقاط' : 'Retake';

  String get faceScanUseThisPhoto =>
      isArabic ? 'استخدمي الصورة دي' : 'Use this photo';

  String get faceScanRetryLive =>
      isArabic ? 'إعادة الفحص الحي' : 'Scan again';

  String get faceScanCameraError => isArabic
      ? 'تعذر فتح الكاميرا. تأكدي من السماح بالوصول للكاميرا.'
      : 'Could not open the camera. Please allow camera access.';

  String get faceScanAcne => isArabic ? 'صفاء البشرة' : 'Clarity';

  String get faceScanPigmentation =>
      isArabic ? 'التصبغات' : 'Pigmentation';

  String get faceScanRadiance => isArabic ? 'النضارة' : 'Radiance';

  String get faceScanOverall => isArabic ? 'التقييم العام' : 'Overall';

  String get faceScanSkinAgeLabel =>
      isArabic ? 'عمر البشرة المقدّر' : 'Estimated skin age';

  String faceScanSkinAgeValue(int years) =>
      isArabic ? 'حوالي $years سنة' : 'About $years years';

  String get faceScanHistoryTitle =>
      isArabic ? 'سجل تطور البشرة' : 'Skin progress history';

  String get faceScanError => isArabic
      ? 'تعذر تحليل صورة الوجه. حاولي مرة أخرى.'
      : 'Could not analyze the face photo. Please try again.';

  String get faceScanHomeButton =>
      isArabic ? 'فحص الوجه' : 'Face scan';

  String get skinTypeChoiceHeadline =>
      isArabic ? 'يلا نعرف نوع بشرتكِ' : 'Let’s learn your skin type';

  String get skinTypeChoiceSubtitle => isArabic
      ? 'استبيان سريع من ٥ أسئلة عن إحساس بشرتكِ وردود فعلها.'
      : 'A quick five-question quiz about how your skin feels and reacts.';

  String get skinTypeChoiceQuiz =>
      isArabic ? 'ابدئي الاستبيان' : 'Start the questionnaire';

  String get skinTypeChoiceQuizHint => isArabic
      ? '٥ أسئلة بسيطة — بدون كاميرا.'
      : 'Five short questions — no camera.';

  String get skinTypeQuizTitle =>
      isArabic ? 'استبيان نوع البشرة' : 'Skin type quiz';

  String skinTypeQuizProgress(int current, int total) => isArabic
      ? 'سؤال $current من $total'
      : 'Question $current of $total';

  String get skinTypeQuizNext => isArabic ? 'التالي' : 'Next';

  String get skinTypeQuizSeeResult =>
      isArabic ? 'شوفي النتيجة' : 'See result';

  String get skinTypeResultTitle =>
      isArabic ? 'نتيجة نوع بشرتك' : 'Your skin-type result';

  String skinTypeConfidence(int percent) => isArabic
      ? 'ثقة التحليل: $percent٪'
      : 'Analysis confidence: $percent%';

  String get skinTypeSaveToProfile =>
      isArabic ? 'احفظي في ملفك الشخصي' : 'Save to your profile';

  String get skinTypeConfirmUpdate =>
      isArabic ? 'أكّدي تحديث الملف' : 'Confirm profile update';

  String get skinTypeCompareTitle =>
      isArabic ? 'مقارنة مع ملفكِ الحالي' : 'Compared with your profile';

  String skinTypeComparePrevious(String skinType, String sensitivity) =>
      isArabic
          ? 'كنتِ مسجّلة: $skinType — $sensitivity'
          : 'Previously saved: $skinType — $sensitivity';

  String skinTypeCompareNew(String skinType, String sensitivity) => isArabic
      ? 'النتيجة الجديدة: $skinType — $sensitivity'
      : 'New result: $skinType — $sensitivity';

  String get skinTypeCompareHint => isArabic
      ? 'التحديث هيغيّر نوع البشرة والحساسية في ملفكِ. لو حابة تفضّلي القديم، اضغطي «خلي القديم».'
      : 'Updating will change skin type and sensitivity on your profile. Tap “Keep previous” to leave it as is.';

  String get skinTypeKeepPrevious =>
      isArabic ? 'خلي القديم' : 'Keep previous';

  String get skinTypeMatchesProfile => isArabic
      ? 'النتيجة مطابقة لما في ملفكِ بالفعل ✨'
      : 'This matches what’s already on your profile ✨';

  String get skinTypeSaved => isArabic
      ? 'تم تحديث نوع البشرة والحساسية في ملفكِ.'
      : 'Skin type and sensitivity updated on your profile.';

  String get skinTypeSavedShort => isArabic ? 'اتحفظ ✓' : 'Saved ✓';

  String get skinTypeSaveFailed => isArabic
      ? 'ما قدرناش نحفظ النتيجة. حاولي تاني.'
      : 'Couldn’t save the result. Please try again.';

  String get skinTypeDone => isArabic ? 'تم' : 'Done';

  String get faceShapeHomeButton =>
      isArabic ? 'شكل الوجه' : 'Face shape';

  String get faceShapeScreenTitle =>
      isArabic ? 'فحص شكل الوجه' : 'Face shape check';

  String get faceShapeSubtitle => isArabic
      ? 'التقطي سيلفي واضحة من الأمام — سيلوريا تحدد شكل وجهكِ.'
      : 'Take a clear front selfie — Ciloria will classify your face shape.';

  String get faceShapeAnalyze =>
      isArabic ? 'اكتشفي شكل وجهكِ' : 'Discover my face shape';

  String get faceShapePickCamera =>
      isArabic ? 'الكاميرا' : 'Camera';

  String get faceShapePickGallery =>
      isArabic ? 'المعرض' : 'Gallery';

  String get faceShapeShareButton =>
      isArabic ? 'شارك النتيجة' : 'Share result';

  String get faceShapeError => isArabic
      ? 'تعذّر تحليل شكل الوجه. جرّبي صورة أوضح.'
      : 'Couldn’t analyze face shape. Try a clearer photo.';

  String get faceShapeLowConfidence => isArabic
      ? 'الصورة مش واضحة كفاية لتحديد شكل وجهك بدقة، جربي تاني بإضاءة أوضح ووجه مواجه للكاميرا مباشرة'
      : 'The photo isn’t clear enough to determine your face shape accurately. Try again with brighter light and your face straight toward the camera.';

  String get faceShapeCoinsBanner => isArabic
      ? 'شكل وجهكِ اتحدد — تقدري تشاركي النتيجة'
      : 'Your face shape is ready — you can share the result';

  String get faceShapeCueLabel =>
      isArabic ? 'أبرز ملمح' : 'Key cue';

  String get faceShapeBrandMark => 'Ciloria';

  String faceShapeTitle(String shape) {
    return switch (shape.toLowerCase()) {
      'oval' => isArabic ? 'وجه بيضاوي' : 'Oval face',
      'round' => isArabic ? 'وجه دائري' : 'Round face',
      'square' => isArabic ? 'وجه مربّع' : 'Square face',
      'heart' => isArabic ? 'وجه قلبي' : 'Heart-shaped face',
      'diamond' => isArabic ? 'وجه ماسي' : 'Diamond face',
      'oblong' => isArabic ? 'وجه مستطيل' : 'Oblong face',
      _ => isArabic ? 'شكل وجهكِ' : 'Your face shape',
    };
  }

  String faceShapeDescription(String shape) {
    return switch (shape.toLowerCase()) {
      'oval' => isArabic
          ? 'توازن ناعم بين الجبهة والخدود والذقن — شكل مرن وسهل التنسيق.'
          : 'A soft balance of forehead, cheeks, and chin — versatile and easy to style.',
      'round' => isArabic
          ? 'خطوط منحنية وعرض قريب من الطول — مظهر ممتلئ وشبابي.'
          : 'Curved lines with similar width and length — full and youthful.',
      'square' => isArabic
          ? 'فك عريض وجبهة قوية بزوايا واضحة — حضور واثق.'
          : 'A strong jaw and forehead with defined angles — confident presence.',
      'heart' => isArabic
          ? 'جبهة أعرض وذقن أنعم — شكل رومانسي وبارز عند الخدود.'
          : 'A wider forehead tapering to a softer chin — romantic and cheekbone-forward.',
      'diamond' => isArabic
          ? 'عظام خد بارزة مع جبهة وذقن أضيق — توهّج هندسي أنيق.'
          : 'High cheekbones with a narrower forehead and chin — sleek and sculpted.',
      'oblong' => isArabic
          ? 'وجه أطول من عرضه مع خط فك لطيف — إطلالة ممشوقة.'
          : 'Longer than wide with a gentle jawline — elongated elegance.',
      _ => isArabic
          ? 'شكل وجهكِ فريد — استخدميه كدليل لتنسيق المكياج.'
          : 'Your face shape is unique — use it as a makeup-harmony guide.',
    };
  }

  String faceShapeWhy(String shape) {
    return switch (shape.toLowerCase()) {
      'oval' => isArabic
          ? 'لأن نسب وجهكِ متوازنة من الجبهة حتى الذقن بدون زوايا حادة.'
          : 'Because your proportions stay balanced from forehead to chin without sharp angles.',
      'round' => isArabic
          ? 'لأن عرض الخدود قريب من طول الوجه والخطوط ناعمة ومستديرة.'
          : 'Because cheek width is close to face length with soft, rounded contours.',
      'square' => isArabic
          ? 'لأن عرض الجبهة والفك متقاربان مع زوايا فك أوضح.'
          : 'Because forehead and jaw width are similar with a more angular jaw.',
      'heart' => isArabic
          ? 'لأن الجبهة أعرض نسبيًا والذقن أنحف وأدق.'
          : 'Because the forehead reads wider while the chin tapers finer.',
      'diamond' => isArabic
          ? 'لأن أوسع نقطة عند عظام الخد والجبهة والذقن أضيق.'
          : 'Because cheekbones are the widest point with a narrower forehead and chin.',
      'oblong' => isArabic
          ? 'لأن طول الوجه أوضح من عرضه والفك يبقى لطيفًا.'
          : 'Because face length stands out over width with a softer jaw.',
      _ => isArabic
          ? 'بناءً على نسب الجبهة والخدود والذقن في صورتكِ.'
          : 'Based on forehead, cheek, and chin proportions in your photo.',
    };
  }

  String faceShapeSuits(String shape) {
    return switch (shape.toLowerCase()) {
      'oval' => isArabic
          ? 'يناسبكِ أغلب قصات الحواجب والكونتور الخفيف — جرّبي لمسة برونزر على الخد.'
          : 'Most brow shapes and soft contour suit you — try a light bronzer on the cheeks.',
      'round' => isArabic
          ? 'ارفعي الحواجب قليلاً وركّزي الهايلايتر أعلى الخد لإطالة بصرية.'
          : 'Lift brows slightly and place highlighter high on the cheek for length.',
      'square' => isArabic
          ? 'ليّني الزوايا بكونتور منحني على الفك وخدود وردية ناعمة.'
          : 'Soften angles with curved jaw contour and soft rosy cheeks.',
      'heart' => isArabic
          ? 'وازني الجبهة بشعر خفيف على الجوانب وركّزي اللمعان على الذقن.'
          : 'Balance the forehead with soft side pieces and a touch of glow on the chin.',
      'diamond' => isArabic
          ? 'خفّفي عرض الخد بكونتور تحت العظمة وهايلايتر على الجبهة والذقن.'
          : 'Ease cheek width with contour under the bone and glow on forehead and chin.',
      'oblong' => isArabic
          ? 'أضيفي عرضًا بصريًا بخدود أفقية وحواجب أقصر قليلًا.'
          : 'Add visual width with horizontal blush and slightly shorter brows.',
      _ => isArabic
          ? 'اختاري مكياجًا يبرز توازن نسبكِ ويبقى لطيفًا على بشرتكِ.'
          : 'Choose makeup that balances your proportions and stays kind to your skin.',
    };
  }

  String faceShapeShareCaption(String shape) {
    final title = faceShapeTitle(shape);
    return isArabic
        ? 'شكل وجهي مع سيلوريا: $title ✨'
        : 'My face shape with Ciloria: $title ✨';
  }

  String get colorAnalysisHomeButton =>
      isArabic ? 'تحليل الألوان' : 'Color analysis';

  String get colorAnalysisScreenTitle =>
      isArabic ? 'تحليل الألوان الشخصية' : 'Personal color analysis';

  String get colorAnalysisSubtitle => isArabic
      ? 'سيلفي بإضاءة طبيعية — سيلوريا تحدّد الـ undertone وموسمك اللوني.'
      : 'A selfie in natural light — Ciloria finds your undertone and color season.';

  String get colorAnalysisReuseSelfieHint => isArabic
      ? 'هنستخدم نفس صورتك من فحص شكل الوجه. لو صورتها في إضاءة طبيعية (قرب شباك أو بره)، هتكون دقيقة لتحليل الألوان. لو صورتها بإضاءة لمبة، الأفضل نصور صورة جديدة لدقة أعلى'
      : 'We’ll use the same photo from your face-shape check. If you took it in natural light (near a window or outdoors), it should be accurate for color analysis. If it was under lamp/artificial light, a new photo is better for higher accuracy.';

  String get colorAnalysisReuseSamePhoto =>
      isArabic ? 'استخدمي نفس الصورة' : 'Use the same photo';

  String get colorAnalysisReuseTakeNew =>
      isArabic ? 'صوّري صورة جديدة' : 'Take a new photo';

  String get colorAnalysisAnalyze =>
      isArabic ? 'اكتشفي ألوانكِ' : 'Discover my colors';

  String get colorAnalysisPickCamera =>
      isArabic ? 'الكاميرا' : 'Camera';

  String get colorAnalysisPickGallery =>
      isArabic ? 'المعرض' : 'Gallery';

  String get colorAnalysisShareButton =>
      isArabic ? 'شارك النتيجة' : 'Share result';

  String get colorAnalysisError => isArabic
      ? 'تعذّر تحليل الألوان. جرّبي صورة أوضح بإضاءة طبيعية.'
      : 'Couldn’t analyze colors. Try a clearer photo in natural light.';

  String get colorAnalysisLowConfidence => isArabic
      ? 'الصورة مش واضحة كفاية لتحليل ألوانك بدقة. جربي تاني بإضاءة طبيعية أوضح (ضوء الشمس قرب نافذة) — الإضاءة الاصطناعية الصفراء أو القوية بتأثر على دقة undertone والموسم.'
      : 'The photo isn’t clear enough for accurate color analysis. Try again in brighter natural daylight near a window — artificial/yellow lighting especially throws off undertone and season accuracy.';

  String get colorAnalysisCoinsBanner => isArabic
      ? 'تحليل الألوان جاهز — تقدري تشاركي النتيجة'
      : 'Color analysis is ready — you can share the result';

  String get colorAnalysisBrandMark => 'Ciloria';

  String get colorAnalysisUndertoneHeading =>
      isArabic ? 'الـ Undertone' : 'Undertone';

  String get colorAnalysisPaletteHeading =>
      isArabic ? 'لوحة ألوانكِ' : 'Your palette';

  String get colorAnalysisVipLockedTitle => isArabic
      ? 'الموسم التفصيلي (12 موسم) لـ VIP'
      : '12-season detail is VIP';

  String get colorAnalysisVipLockedBody => isArabic
      ? 'باقتكِ الحالية تعرض الموسم الأساسي (4 مواسم). رقّي لـ VIP لتشوفي النوع الفرعي الدقيق ولوحة ألوانه الكاملة.'
      : 'Your plan shows the basic 4-season type. Upgrade to VIP for your precise 12-season subtype and its full palette.';

  String get profileColorSeasonTitle =>
      isArabic ? 'موسمك اللوني' : 'Color season';

  String colorUndertoneLabel(String undertone) {
    return switch (undertone.toLowerCase()) {
      'warm' => isArabic ? 'دافئ (Warm)' : 'Warm',
      'cool' => isArabic ? 'بارد (Cool)' : 'Cool',
      'neutral' => isArabic ? 'محايد (Neutral)' : 'Neutral',
      _ => isArabic ? 'غير محدد' : 'Unspecified',
    };
  }

  String colorSeasonBasicLabel(String season) {
    return switch (season.toLowerCase()) {
      'spring' => isArabic ? 'ربيع' : 'Spring',
      'summer' => isArabic ? 'صيف' : 'Summer',
      'autumn' => isArabic ? 'خريف' : 'Autumn',
      'winter' => isArabic ? 'شتاء' : 'Winter',
      _ => isArabic ? 'موسمك اللوني' : 'Your color season',
    };
  }

  String colorSeasonDetailedLabel(String season) {
    return switch (season.toLowerCase()) {
      'light_spring' => isArabic ? 'ربيع فاتح' : 'Light Spring',
      'true_spring' => isArabic ? 'ربيع صافٍ' : 'True Spring',
      'bright_spring' => isArabic ? 'ربيع مشرق' : 'Bright Spring',
      'light_summer' => isArabic ? 'صيف فاتح' : 'Light Summer',
      'true_summer' => isArabic ? 'صيف صافٍ' : 'True Summer',
      'soft_summer' => isArabic ? 'صيف ناعم' : 'Soft Summer',
      'soft_autumn' => isArabic ? 'خريف ناعم' : 'Soft Autumn',
      'true_autumn' => isArabic ? 'خريف صافٍ' : 'True Autumn',
      'deep_autumn' => isArabic ? 'خريف عميق' : 'Deep Autumn',
      'deep_winter' => isArabic ? 'شتاء عميق' : 'Deep Winter',
      'true_winter' => isArabic ? 'شتاء صافٍ' : 'True Winter',
      'bright_winter' => isArabic ? 'شتاء مشرق' : 'Bright Winter',
      _ => colorSeasonBasicLabel(season),
    };
  }

  String colorSeasonBasicDescription(String season) {
    return switch (season.toLowerCase()) {
      'spring' => isArabic
          ? 'ألوان دافئة ومشرقة تضيء بشرتكِ — مرجان، خوخي، وأخضر تفاحي.'
          : 'Warm, clear colors that light up your skin — coral, peach, and apple green.',
      'summer' => isArabic
          ? 'ألوان باردة وناعمة — وردي دخاني، لافندر، وأزرق رمادي هادئ.'
          : 'Cool, soft colors — dusty rose, lavender, and quiet blue-gray.',
      'autumn' => isArabic
          ? 'ألوان ترابية غنية — خردل، زيتوني، ونحاسي يدفّئ ملامحكِ.'
          : 'Rich earthy tones — mustard, olive, and copper that warm your features.',
      'winter' => isArabic
          ? 'تباين عالي وألوان نقية — أحمر جريء، كحلي، وأبيض ناصع.'
          : 'High contrast and pure hues — bold red, navy, and crisp white.',
      _ => isArabic
          ? 'لوحة تناسب توازن ألوان بشرتكِ وشعركِ.'
          : 'A palette that balances your skin and hair coloring.',
    };
  }

  String colorSeasonDetailedDescription(String season) {
    return switch (season.toLowerCase()) {
      'light_spring' => isArabic
          ? 'نسخة فاتحة من الربيع: ألوان شفافة وخفيفة بدون عمق ثقيل.'
          : 'A light Spring subtype: sheer, airy colors without heavy depth.',
      'true_spring' => isArabic
          ? 'ربيع كلاسيكي دافئ ومشرق — توهّج واضح وصافٍ.'
          : 'Classic warm, clear Spring — bright and sunny glow.',
      'bright_spring' => isArabic
          ? 'ربيع عالي التوهّج: ألوان زاهية ونظيفة مع لمسة باردة خفيفة.'
          : 'High-clarity Spring: vivid, clean colors with a hint of cool brightness.',
      'light_summer' => isArabic
          ? 'صيف فاتح وناعم: ورديات وأزرق فاتح بلطف.'
          : 'A light, soft Summer: gentle pinks and airy blues.',
      'true_summer' => isArabic
          ? 'صيف كلاسيكي بارد ومتوازن — أناقة هادئة.'
          : 'Classic cool, balanced Summer — quiet elegance.',
      'soft_summer' => isArabic
          ? 'صيف مطفأ: ألوان رمادية-وردية منخفضة التشبع.'
          : 'Muted Summer: soft gray-rose tones with low saturation.',
      'soft_autumn' => isArabic
          ? 'خريف ناعم: ترابيات لطيفة أقل حدة من الخريف العميق.'
          : 'Soft Autumn: gentle earth tones softer than deep Autumn.',
      'true_autumn' => isArabic
          ? 'خريف كلاسيكي دافئ وغني — ذهبي ونحاسي.'
          : 'Classic warm, rich Autumn — gold and copper.',
      'deep_autumn' => isArabic
          ? 'خريف عميق: درجات داكنة وكثيفة مع دفء واضح.'
          : 'Deep Autumn: dense, dark tones with clear warmth.',
      'deep_winter' => isArabic
          ? 'شتاء عميق: تباين قوي وألوان داكنة نقية.'
          : 'Deep Winter: strong contrast and pure dark hues.',
      'true_winter' => isArabic
          ? 'شتاء كلاسيكي بارد ونقي — أسود، أبيض، وأحمر جريء.'
          : 'Classic cool, clear Winter — black, white, and bold red.',
      'bright_winter' => isArabic
          ? 'شتاء مشرق: ألوان عالية التشبع مع بريق حاد.'
          : 'Bright Winter: high-saturation colors with sharp clarity.',
      _ => colorSeasonBasicDescription(season),
    };
  }

  String colorAnalysisShareCaption(String undertone, String season) {
    return isArabic
        ? 'تحليلي اللوني مع سيلوريا: $season · $undertone ✨'
        : 'My Ciloria color analysis: $season · $undertone ✨';
  }

  String get treatmentCourseStartCta =>
      isArabic ? 'بدء كورس علاجي' : 'Start treatment course';

  String get treatmentCourseVipOnly => isArabic
      ? 'الكورس العلاجي متاح لمشتركات سيلوريا VIP.'
      : 'The treatment course is available on Ciloria VIP.';

  String get treatmentCourseLoading => isArabic
      ? 'سيلوريا بتجهّز كورسكِ العلاجي…'
      : 'Ciloria is preparing your treatment course…';

  String get treatmentCourseError => isArabic
      ? 'تعذر إنشاء الكورس العلاجي. حاولي مرة أخرى.'
      : 'Could not create the treatment course. Please try again.';

  String get treatmentCourseProductsTitle => isArabic
      ? 'منتجات الكورس (منتج أو اتنين بس)'
      : 'Course products (1–2 only)';




  String get treatmentCourseActiveTitle =>
      isArabic ? 'كورس تطور البشرة ✨' : 'Skin progress course ✨';

  String treatmentCourseDayLabel(int day, int total) => isArabic
      ? 'اليوم $day من $total'
      : 'Day $day of $total';

  String treatmentCourseCheckInsLabel(int count) => isArabic
      ? '$count صورة متابعة'
      : '$count progress photos';

  String get treatmentCourseContinueCta =>
      isArabic ? 'تصوير متابعة' : 'Take progress photo';

  String get treatmentCourseEndedTitle => isArabic
      ? 'انتهت مدة الكورس العلاجي 💛'
      : 'Your treatment course has ended 💛';

  String get treatmentCourseEndedBody => isArabic
      ? 'اضغطي لمشاهدة صورة قبل وبعد ومتابعة النتيجة.'
      : 'Tap to view your before & after and see the result.';

  String get treatmentCourseEndedNeedMore => isArabic
      ? 'انتهى الكورس. لمتابعة قبل/بعد لازم تكوني صوّرتي الوجه 5 مرات على الأقل خلال الـ15 يوم.'
      : 'Course ended. Before/after unlocks after at least 5 face photos during the 15 days.';

  String get treatmentCourseCompareTitle =>
      isArabic ? 'قبل وبعد 🪞' : 'Before & after 🪞';

  String get treatmentCourseBefore => isArabic ? 'قبل' : 'Before';

  String get treatmentCourseAfter => isArabic ? 'بعد' : 'After';

  // ── Care course (كورس عناية) — PROMPT 43B ───────────────────────────
  String get careCourseStartCareCta =>
      isArabic ? 'ابدئي كورس عناية' : 'Start a care course';

  String get careCourseStartImprovementCta =>
      isArabic ? 'ابدئي كورس تحسين' : 'Start an improvement course';

  String get careCourseStartMaintenanceCta =>
      isArabic ? 'ابدئي كورس الحفاظ' : 'Start a maintenance course';

  String careCoursePreviewDuration(int weeks) => isArabic
      ? 'المدة: $weeks أسابيع'
      : 'Duration: $weeks weeks';

  String get careCourseFocusAreasTitle =>
      isArabic ? 'مناطق التركيز' : 'Focus areas';

  String get careCourseLookForLabel =>
      isArabic ? 'راقبي' : 'Look for';

  String get careCourseWeeklyOutlineTitle =>
      isArabic ? 'الخطة الأسبوعية' : 'Weekly outline';

  String get careCourseStartConfirm =>
      isArabic ? 'ابدئي الكورس' : 'Start course';

  String get careCourseScreenTitle =>
      isArabic ? 'كورس العناية' : 'Care course';

  String get careCourseNotActive => isArabic
      ? 'ما فيش كورس عناية نشط دلوقتي.'
      : 'No care course is active right now.';

  String careCourseWeekProgress(int week, int total) => isArabic
      ? 'الأسبوع $week من $total'
      : 'Week $week of $total';

  String get careCourseThisWeekTitle =>
      isArabic ? 'خطة هذا الأسبوع' : "This week's outline";

  String get careCoursePrefillRoutineCta => isArabic
      ? 'ابنِي روتين بأهداف الكورس'
      : 'Build a routine with course goals';

  String get careCourseAskChat =>
      isArabic ? 'اسألي سيلوريا عن الكورس' : 'Ask Ciloria about this course';

  String get careCourseRescanReminderNote => isArabic
      ? 'هنذكّركِ بمسح الوجه في نهاية الكورس لو تذكيرات الروتين مفعّلة.'
      : "We'll remind you to re-scan at the end of the course if routine reminders are on.";

  String get careCourseStopCta => isArabic ? 'إيقاف' : 'Stop';

  String get careCourseStopTitle =>
      isArabic ? 'إيقاف كورس العناية؟' : 'Stop care course?';

  String get careCourseStopBody => isArabic
      ? 'هيتشال من الشاشة الرئيسية، وتقدري تبدئي كورس جديد بعد مسح جديد.'
      : 'It will leave Home. You can start a new course after another scan.';

  String get careCourseStopConfirm => isArabic ? 'إيقاف الكورس' : 'Stop course';

  String get careCourseGoalsPrefillLabel =>
      isArabic ? 'أهداف الكورس' : 'Course goals';

  String get notifCareCourseRescanTitle =>
      isArabic ? 'وقت إعادة المسح 🪞' : 'Time for a re-scan 🪞';

  String get notifCareCourseRescanBody => isArabic
      ? 'كورس العناية خلص — امسحي وجهكِ وشوفي التغيّر بلطف.'
      : 'Your care course wrapped — re-scan your face and see the gentle shift.';

  String get subscriptionChooseStandard =>
      isArabic ? 'اشتركي في سيلوريا العادية الآن' : 'Subscribe to Ciloria Standard';

  String get subscriptionChooseVip =>
      isArabic ? 'اشتركي في سيلوريا VIP الآن' : 'Subscribe to Ciloria VIP';

  String get subscriptionChooseLuxury => subscriptionChooseVip;

  String get subscriptionPaymentsComingSoon => isArabic
      ? 'تعذر بدء الدفع الآن. تحققي من إعدادات Paymob أو جرّبي لاحقاً.'
      : 'Could not start checkout. Check Paymob setup or try again later.';

  String get subscriptionCheckoutError => isArabic
      ? 'تعذر إنشاء جلسة الدفع. حاولي مرة أخرى.'
      : 'Could not create the payment session. Please try again.';

  String get subscriptionStatusError => isArabic
      ? 'تعذر التحقق من حالة الاشتراك.'
      : 'Could not verify subscription status.';

  String get subscriptionPayTitle =>
      isArabic ? 'إتمام الدفع' : 'Complete payment';

  String get subscriptionActivatedCard => isArabic
      ? 'تم تفعيل اشتراك سيلوريا بنجاح ✨'
      : 'Ciloria subscription activated successfully ✨';

  String get subscriptionPaymentFailed => isArabic
      ? 'لم تكتمل عملية الدفع. يمكنك المحاولة مجدداً.'
      : 'Payment was not completed. You can try again.';

  String get subscriptionPromoTitle => isArabic
      ? 'كود الخصم / الدعوة'
      : 'Promo / invite code';

  String get subscriptionPromoHint =>
      isArabic ? 'أدخلي كود الدعوة' : 'Enter invite code';

  String get subscriptionPromoActivate =>
      isArabic ? 'تفعيل' : 'Activate';

  String get subscriptionPromoInvalid => isArabic
      ? 'الكود غير صالح. تحققي منه وحاولي مجدداً.'
      : 'Invalid code. Please check and try again.';

  String get subscriptionConfettiTitle => isArabic
      ? 'مرحباً بكِ في سيلوريا VIP ✨'
      : 'Welcome to Ciloria VIP ✨';

  String get subscriptionConfettiBody => isArabic
      ? 'تم تفعيل باقة VIP مجاناً لمدة 3 أشهر. استمتعي بكل المزايا الفاخرة.'
      : 'VIP is unlocked free for 3 months. Enjoy every premium perk.';

  String get subscriptionConfettiCta =>
      isArabic ? 'ابدئي الرحلة' : 'Start exploring';

  String subscriptionActiveLabel(String tier, DateTime? expiresAt) {
    final name = subscriptionTierLabel(tier);
    if (expiresAt == null) {
      return isArabic ? 'باقتكِ الحالية: $name' : 'Current plan: $name';
    }
    final date =
        '${expiresAt.year}-${expiresAt.month.toString().padLeft(2, '0')}-${expiresAt.day.toString().padLeft(2, '0')}';
    return isArabic
        ? 'باقتكِ الحالية: $name حتى $date'
        : 'Current plan: $name until $date';
  }

  String get profileNotificationMorningTime =>
      isArabic ? 'وقت تنبيه الصباح' : 'Morning reminder time';

  String get profileNotificationEveningTime =>
      isArabic ? 'وقت تنبيه المساء' : 'Evening reminder time';

  String get profileNotificationDailyTipTitle =>
      isArabic ? 'التنبيه اليومي (النصيحة)' : 'Daily tip reminder';

  String get profileNotificationDailyTipFixed => isArabic
      ? 'ثابت على الساعة 8:00 صباحاً'
      : 'Fixed at 8:00 AM';

  String get profileSkinTypeTitle => isArabic ? 'نوع البشرة' : 'Skin type';

  String get profileFaceShapeTitle =>
      isArabic ? 'شكل الوجه' : 'Face shape';

  String get profileSensitivityTitle =>

      isArabic ? 'مستوى الحساسية' : 'Sensitivity';

  String get profileCycleLengthTitle =>

      isArabic ? 'مدة الدورة' : 'Cycle length';

  String get profilePeriodLengthTitle =>

      isArabic ? 'مدة الطمث' : 'Period length';

  String get profileLastPeriodTitle =>

      isArabic ? 'تاريخ آخر دورة' : 'Last period date';

  String get profileUpdateSkin =>

      isArabic ? 'تحديث بيانات بشرتكِ' : 'Update skin profile';

  String get profileLogout => isArabic ? 'تسجيل الخروج' : 'Sign out';

  String get profileDeleteAccount =>
      isArabic ? 'حذف حسابي' : 'Delete my account';

  String get semanticsDeleteAccount =>
      isArabic ? 'حذف حسابي' : 'Delete my account';

  String get profileDeleteAccountTitle =>
      isArabic ? 'حذف الحساب نهائيًا؟' : 'Delete your account permanently?';

  String get profileDeleteAccountBody => isArabic
      ? 'هنحذف بيانات بشرتكِ، الروتين، الفحوصات، الشات، وسجل استخدامكِ من سيرفراتنا. القرار نهائي ومش هينفع تتراجعي عنه.\n\nمهم: لو عندكِ اشتراك نشط من متجر التطبيقات، حذف الحساب من Ciloria لا يلغي الاشتراك تلقائيًا — ألغي الاشتراك من إعدادات المتجر على جهازكِ لو حابة توقفيه.'
      : 'We’ll delete your skin profile, routines, scans, chat, and usage data from our servers. This can’t be undone.\n\nImportant: if you have an active app-store subscription, deleting your Ciloria account does not cancel that subscription — cancel it in your device’s App Store or Google Play settings if you want billing to stop.';

  String get profileDeleteAccountPasswordLabel =>
      isArabic ? 'أدخلي كلمة السر للتأكيد' : 'Re-enter your password to confirm';

  String get profileDeleteAccountConfirmCta =>
      isArabic ? 'نعم، احذفي حسابي' : 'Yes, delete my account';

  String get profileDeleteAccountPasswordRequired =>
      isArabic ? 'كلمة السر مطلوبة' : 'Password is required';

  String get profileDeleteAccountWrongPassword => isArabic
      ? 'كلمة السر مش صحيحة'
      : 'That password isn’t correct';

  String get deleteAccountError => isArabic
      ? 'ما قدرناش نحذف الحساب دلوقتي. حاولي تاني.'
      : 'We couldn’t delete the account right now. Please try again.';

  String get supportTitle => isArabic ? 'الدعم الفني' : 'Support';

  String get supportSubtitle => isArabic
      ? 'قوليلنا إيه اللي محتاجة مساعدة فيه — هنرد عليكِ على إيميلكِ.'
      : 'Tell us what you need help with — we’ll reply to your email.';

  String get supportEmailLabel => isArabic ? 'إيميلكِ' : 'Your email';

  String get supportEmailInvalid =>
      isArabic ? 'اكتبي إيميل صالح' : 'Enter a valid email';

  String get supportSubjectLabel => isArabic ? 'الموضوع' : 'Subject';

  String get supportSubjectInvalid => isArabic
      ? 'اكتبي موضوعًا أوضح شوية'
      : 'Please enter a clearer subject';

  String get supportBodyLabel => isArabic ? 'وصف المشكلة' : 'Describe the issue';

  String get supportBodyInvalid => isArabic
      ? 'اكتبي تفاصيل أكتر عن المشكلة'
      : 'Please add a bit more detail';

  String get supportSendButton => isArabic ? 'إرسال' : 'Send';

  String get supportSuccessMessage => isArabic
      ? 'وصلتنا رسالتك، هنرد عليكِ خلال 24-48 ساعة على إيميلك 🌸'
      : 'We got your message — we’ll reply to your email within 24–48 hours 🌸';

  String get supportSendError => isArabic
      ? 'تعذّر إرسال الرسالة دلوقتي. حاولي بعد شوية.'
      : 'Couldn’t send the message right now. Please try again shortly.';

  String supportMetaHint(String tier, String version) => isArabic
      ? 'هيوصل مع الرسالة: اشتراككِ ($tier) ونسخة التطبيق ($version).'
      : 'We’ll include your plan ($tier) and app version ($version).';

  String get profileAvatarTakePhoto =>
      isArabic ? 'التقاط صورة' : 'Take photo';
  String get profileAvatarChooseGallery =>
      isArabic ? 'اختيار من المعرض' : 'Choose from gallery';
  String get profileAvatarRemove =>
      isArabic ? 'إزالة الصورة' : 'Remove photo';
  String get profileAvatarSheetTitle =>
      isArabic ? 'صورتكِ الشخصية' : 'Your profile photo';

  String get profileLogoutTitle => isArabic ? 'تسجيل الخروج' : 'Sign out';

  String get profileLogoutConfirm => isArabic

      ? 'هل أنتِ متأكدة من تسجيل الخروج؟'

      : 'Are you sure you want to sign out?';

  String get cancel => isArabic ? 'إلغاء' : 'Cancel';

  /// Icon-only controls — TalkBack / VoiceOver labels (also used as tooltips).
  String get semanticsShowPassword =>
      isArabic ? 'إظهار كلمة المرور' : 'Show password';

  String get semanticsHidePassword =>
      isArabic ? 'إخفاء كلمة المرور' : 'Hide password';

  String get semanticsBack => isArabic ? 'رجوع' : 'Back';

  String get semanticsClosePayment =>
      isArabic ? 'إغلاق الدفع' : 'Close payment';

  String get unspecified => isArabic ? 'غير محدد' : 'Not set';




  String get sessionExpired => isArabic

      ? 'انتهت الجلسة. يرجى تسجيل الدخول مجدداً.'

      : 'Your session expired. Please sign in again.';

  String get onboardingPickAnswer => isArabic

      ? 'الرجاء اختيار إجابة لمساعدتكِ بشكل أفضل ✨'

      : 'Please choose an answer so we can personalize your experience ✨';

  String get onboardingStepSkinTitle =>
      isArabic ? 'ما نوع بشرتكِ؟' : 'What is your skin type?';

  String get onboardingSkinTypeNotSure =>
      isArabic ? 'مش متأكدة' : 'Not sure';

  String get onboardingStepSkinSubtitle => isArabic
      ? 'اختياركِ يساعدنا على تخصيص روتين العناية المناسب لكِ.'
      : 'Your choice helps us personalize the right skincare routine for you.';

  String get onboardingStepSensitivityTitle => isArabic
      ? 'هل بشرتكِ حساسة؟'
      : 'Is your skin sensitive?';

  String get onboardingStepSensitivitySubtitle => isArabic
      ? 'البشرة الحساسة تحتاج مكونات لطيفة وخالية من المهيجات.'
      : 'Sensitive skin benefits from gentle, non-irritating ingredients.';

  String get onboardingStepCycleTitle => isArabic
      ? 'معلومات الدورة الشهرية'
      : 'Menstrual cycle details';

  String get onboardingStepCycleSubtitle => isArabic
      ? 'هذه البيانات تساعدنا على ربط العناية بمراحل دورتكِ.'
      : 'This helps us align skincare tips with your cycle phases.';

  // ---- PROMPT 55A: sensitivity — 3 modes + trigger list ----

  String get sensitivityAllTitle =>
      isArabic ? 'أيوه، بشرتي حساسة' : 'Yes, my skin is sensitive';

  String get sensitivityAllSub => isArabic
      ? 'بتحمّر أو بتتهيّج بسهولة مع أغلب المنتجات'
      : 'I get redness or irritation easily';

  String get sensitivityNoneTitle =>
      isArabic ? 'لأ، مش حساسة' : "No, it isn't";

  String get sensitivityNoneSub => isArabic
      ? 'بشرتي بتتحمّل أغلب المنتجات'
      : 'My skin tolerates most products';

  String get sensitivitySpecificTitle =>
      isArabic ? 'حساسة من حاجات معيّنة بس' : 'Only to certain ingredients';

  String get sensitivitySpecificSub => isArabic
      ? 'في مكوّنات أو منتجات معيّنة بتضايقني'
      : 'Specific ingredients bother me';

  String get sensitivityTriggersTitle =>
      isArabic ? 'إيه اللي بيضايق بشرتك؟' : 'What bothers your skin?';

  String get sensitivityTriggersSubtitle => isArabic
      ? 'اختاري كل اللي ينطبق — هنراعيه في كل فحص.'
      : "Pick all that apply — we'll watch for them in every scan.";

  /// Full chip label for a trigger code (fragrance, vitamin_c, retinoids,
  /// acids, essential_oils).
  String sensitivityTriggerLabel(String code) => switch (code) {
        'fragrance' =>
          isArabic ? 'العطور (Parfum / Fragrance)' : 'Fragrance / parfum',
        'vitamin_c' => isArabic ? 'فيتامين C' : 'Vitamin C',
        'retinoids' => isArabic ? 'الريتينول' : 'Retinol',
        'acids' => isArabic
            ? 'أحماض التقشير (AHA/BHA)'
            : 'Exfoliating acids (AHA/BHA)',
        'essential_oils' => isArabic ? 'الزيوت العطرية' : 'Essential oils',
        _ => code,
      };

  /// Short name used in the one-line profile summary.
  String sensitivityTriggerShort(String code) => switch (code) {
        'fragrance' => isArabic ? 'العطور' : 'Fragrance',
        'vitamin_c' => isArabic ? 'فيتامين C' : 'Vitamin C',
        'retinoids' => isArabic ? 'الريتينول' : 'Retinol',
        'acids' => isArabic ? 'أحماض التقشير' : 'Exfoliating acids',
        'essential_oils' => isArabic ? 'الزيوت العطرية' : 'Essential oils',
        _ => code,
      };

  /// One-line summary on the profile page.
  String sensitivitySummary(String? mode, List<String> triggers) {
    switch (mode) {
      case 'all':
        return isArabic ? 'حساسة لأغلب المنتجات' : 'Sensitive to most products';
      case 'none':
        return isArabic ? 'مش حساسة' : 'Not sensitive';
      case 'specific':
        final names = triggers.map(sensitivityTriggerShort).join(
              isArabic ? '، ' : ', ',
            );
        if (names.isEmpty) {
          return isArabic
              ? 'حساسة من حاجات معيّنة'
              : 'Sensitive to certain ingredients';
        }
        return isArabic ? 'حساسة من: $names' : 'Sensitive to: $names';
      default:
        return unspecified;
    }
  }

  String get sensitivityEditTitle =>
      isArabic ? 'حساسية بشرتك' : 'Your skin sensitivity';

  String get sensitivityEditSave => isArabic ? 'حفظ اختيارك' : 'Save my choice';

  String get sensitivityEditSaved =>
      isArabic ? 'اتحفظ اختيارك.' : 'Your choice was saved.';

  String get sensitivityEditSaveFailed => isArabic
      ? 'مقدرناش نحفظ اختيارك. جرّبي تاني.'
      : "We couldn't save your choice. Please try again.";

  String get homeSensitivityCardBody => isArabic
      ? 'في اختيار جديد لحساسية بشرتك. لو حساسة من حاجات معيّنة بس، قولي لنا إيه هي عشان نفحص منتجاتك بدقة أكتر.'
      : "There's a new choice for your skin sensitivity. If your skin only reacts to certain things, tell us which ones so we can check your products more accurately.";

  String get homeSensitivityCardEdit =>
      isArabic ? 'عدّلي اختيارك' : 'Edit my choice';

  String get homeSensitivityCardLater =>
      isArabic ? 'مش دلوقتي' : 'Not now';

  /// Scan report: ingredient that matches one of her chosen triggers.
  String scanPersonalTriggerMatch(String name) => isArabic
      ? 'فيه $name — إنتي حددتي إنه بيضايق بشرتك.'
      : 'Contains $name — you told us it bothers your skin.';

  String get onboardingCycleLengthLabel =>
      isArabic ? 'مدة الدورة (يوم)' : 'Cycle length (days)';

  String get onboardingPeriodLengthLabel =>
      isArabic ? 'مدة الطمث (يوم)' : 'Period length (days)';

  String get onboardingLastPeriodLabel =>
      isArabic ? 'تاريخ آخر دورة' : 'Last period start date';

  String get onboardingPickDateHint => isArabic
      ? 'اضغطي لاختيار التاريخ'
      : 'Tap to choose a date';

  String get onboardingLastPeriodHelp => onboardingLastPeriodLabel;

  String get onboardingBack => isArabic ? 'رجوع' : 'Back';

  String get onboardingNext => isArabic ? 'التالي' : 'Next';

  String get onboardingFinish =>
      isArabic ? 'اكتشفي روتينكِ' : 'See my routine';

  String get onboardingCycleLengthInvalid => isArabic
      ? 'مدة الدورة يجب أن تكون بين 20 و 45 يوماً.'
      : 'Cycle length must be between 20 and 45 days.';

  String get onboardingPeriodLengthInvalid => isArabic
      ? 'مدة الطمث يجب أن تكون بين 2 و 10 أيام.'
      : 'Period length must be between 2 and 10 days.';

  String get onboardingLastPeriodRequired => isArabic
      ? 'يرجى اختيار تاريخ آخر دورة.'
      : 'Please select your last period start date.';

  String get onboardingProfileSaveFailed => isArabic
      ? 'تعذر حفظ ملف البشرة.'
      : 'Could not save your skin profile.';

  String get homeGreeting => isArabic ? 'مرحباً بكِ ✨' : 'Welcome ✨';

  String homeGreetingNamed(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return homeGreeting;
    }
    final first = trimmed.split(RegExp(r'\s+')).first;
    return isArabic ? 'مرحباً يا $first 💕' : 'Hi $first 💕';
  }

  /// Time-aware personal greeting for the Home hero (name + time of day).
  String homeGreetingForNow(String name) {
    final hour = DateTime.now().hour;
    final trimmed = name.trim();
    final first = trimmed.isEmpty
        ? ''
        : trimmed.split(RegExp(r'\s+')).first;

    if (isArabic) {
      final salam = hour < 12
          ? 'صباح الخير'
          : hour < 17
          ? 'نهاركِ سعيد'
          : hour < 22
          ? 'مساء الخير'
          : 'تصبحين على خير';
      if (first.isEmpty) {
        return '$salam 💕';
      }
      return '$salam يا $first 💕';
    }

    final salam = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : hour < 22
        ? 'Good evening'
        : 'Good night';
    if (first.isEmpty) {
      return '$salam 💕';
    }
    return '$salam, $first 💕';
  }

  String get homeSubtitle => isArabic
      ? 'روتينكِ اليومي مخصص لكِ بناءً على تحليل سيلوريا'
      : 'Your daily routine, personalized by Ciloria';

  String get homeScanOrbTitle =>
      isArabic ? 'افحصي منتجكِ' : 'Scan your product';

  String get homeScanOrbSubtitle => isArabic
      ? 'صوري قائمة المكونات… وسيلوريا تحللها بلطف'
      : 'Photograph the ingredients — Ciloria analyzes them gently';

  String get homeShortcutRoutine => isArabic ? 'الروتين' : 'Routine';


  String get cycleTimelineTitle =>
      isArabic ? 'تايملاين دورتكِ' : 'Your cycle timeline';

  String cycleTimelineDay(int day, int length) => isArabic
      ? 'اليوم $day من $length'
      : 'Day $day of $length';

  String get cyclePhaseMenstrual =>
      isArabic ? 'مرحلة الحيض' : 'Menstrual phase';
  String get cyclePhaseFollicular =>
      isArabic ? 'المرحلة الجريبية' : 'Follicular phase';
  String get cyclePhaseOvulation =>
      isArabic ? 'مرحلة التبويض' : 'Ovulation phase';
  String get cyclePhaseLuteal =>
      isArabic ? 'المرحلة الأصفرية' : 'Luteal phase';

  String get cycleHintMenstrual => isArabic
      ? 'بشرة حساسة أكتر — لطفي الروتين وركّزي على الترطيب الهادئ.'
      : 'Skin can feel more sensitive — keep the routine gentle and hydrating.';
  String get cycleHintFollicular => isArabic
      ? 'طاقة البشرة بتطلع تاني — وقت مناسب للتفتيح والفيتامينات.'
      : 'Skin energy rises again — a nice window for brightening actives.';
  String get cycleHintOvulation => isArabic
      ? 'غالباً بشرة أنضر دلوقتي — حافظي على التوازن من غير مبالغة.'
      : 'Skin often looks its brightest — keep balance without overdoing actives.';
  String get cycleHintLuteal => isArabic
      ? 'ممكن تظهر حبوب أو دهون — ثبّتي الروتين واهتمي بالتهدئة.'
      : 'Breakouts or oiliness may show up — stay consistent and soothing.';

  String routineCycleBanner(String phaseName, String reason) => isArabic
      ? 'غيّرنا روتينك شوية بسبب مرحلتك الحالية $phaseName — $reason'
      : 'We gently adjusted your routine for your current $phaseName — $reason';

  String get routineCycleReasonMenstrual => isArabic
      ? 'خفّفنا تكرار المكونات القوية وركّزنا على الترطيب اللطيف'
      : 'we dialed down strong actives and focused on gentle hydration';

  String get routineCycleReasonFollicular => isArabic
      ? 'بشرتكِ بتتحمّل أكتر، فرفعنا تكرار المكونات الفعّالة تدريجيًا'
      : 'your skin usually tolerates more, so we gently increased active frequency';

  String get routineCycleReasonOvulation => isArabic
      ? 'روتينك الأساسي فضل زي ما هو تقريبًا من غير تعديل كبير'
      : 'your baseline routine stays mostly the same with minimal change';

  String get routineCycleReasonLuteal => isArabic
      ? 'ركّزنا على تنظيف أعمق شوية وتوازن الزيوت، وتجنبنا المنتجات التقيلة'
      : 'we leaned into slightly deeper cleanse and oil balance, avoiding heavy formulas';

  String get routineCycleBannerDismiss =>
      isArabic ? 'إخفاء' : 'Dismiss';

  String get routineCycleBannerShowAgain => isArabic
      ? 'عرض ملاحظة الدورة'
      : 'Show cycle note';

  String get cycleTimelineLeftInPhase =>
      isArabic ? 'متبقي في المرحلة' : 'Left in this phase';

  String get cycleTimelineUntilPeriod =>
      isArabic ? 'لحد الدورة الجاية' : 'Until next period';

  String cycleTimelineDaysCount(int days) {
    if (isArabic) {
      if (days <= 0) {
        return 'اليوم';
      }
      if (days == 1) {
        return 'يوم واحد';
      }
      if (days == 2) {
        return 'يومان';
      }
      if (days >= 3 && days <= 10) {
        return '$days أيام';
      }
      return '$days يوم';
    }
    if (days <= 0) {
      return 'Today';
    }
    if (days == 1) {
      return '1 day';
    }
    return '$days days';
  }


  String get homeLoading => isArabic

      ? 'سيلوريا تجهّز روتينكِ...'

      : 'Ciloria is preparing your routine...';

  String get homeEmptyRoutineTitle => isArabic
      ? 'روتينكِ لسه بيتحضّر'
      : 'Your routine isn’t ready yet';

  String get homeEmptyRoutineBody => isArabic
      ? 'اضغطي إعادة المحاولة وهنجهّزلكِ روتين صباحي ومسائي مناسب لبشرتكِ.'
      : 'Tap try again and we’ll build a morning and evening routine for your skin.';

  String get routineMorningCompleteMessage => isArabic
      ? 'روتينك الصباحي خلص، عاشت الأيادي 🌸'
      : 'Morning routine done — well done 🌸';

  String get routineEveningCompleteMessage => isArabic
      ? 'روتينك المسائي خلص، عاشت الأيادي 🌙'
      : 'Evening routine done — well done 🌙';

  String routineWindowStartsAt(String time) => isArabic
      ? 'بيبدأ الساعة $time'
      : 'Starts at $time';

  String routineMorningInactiveSnack(String time) => isArabic
      ? 'دلوقتي وقت روتين المساء 🌙 روتين الصبح هيفتح الساعة $time. تحبي نكمّل روتين المساء؟'
      : 'It’s evening routine time 🌙 Morning opens at $time. Continue with evening?';

  String get routineJumpToEvening =>
      isArabic ? 'روتين المساء' : 'Evening routine';

  String routineEveningInactiveSnack(String time) => isArabic
      ? 'دلوقتي وقت روتين الصبح ☀️ روتين المساء بيبدأ الساعة $time. تحبي نكمّل روتين الصبح؟'
      : 'It’s morning routine time ☀️ Evening starts at $time. Continue with morning?';

  String get routineJumpToMorning =>
      isArabic ? 'روتين الصبح' : 'Morning routine';

  String get routineWindowGapTooShort => isArabic
      ? 'خلي بين روتين الصبح والمساء ٤ ساعات على الأقل.'
      : 'Keep at least 4 hours between morning and evening.';

  String get semanticsRoutineStepChecked =>
      isArabic ? 'خطوة مكتملة' : 'Step completed';

  String get semanticsRoutineStepUnchecked =>
      isArabic ? 'خطوة غير مكتملة' : 'Step not completed';

  String get homeMorningRoutine =>

      isArabic ? 'روتين صباحي' : 'Morning routine';

  String get homeEveningRoutine =>

      isArabic ? 'روتين مسائي' : 'Evening routine';

  String get homeExpertAdvice => isArabic
      ? 'نصيحة سيلوريا اليومية 💡'
      : 'Ciloria daily tip 💡';

  String get weatherWeekShow =>
      isArabic ? 'شوفي باقي الأسبوع' : 'See the rest of the week';

  String get weatherWeekHide =>
      isArabic ? 'إخفاء نظرة الأسبوع' : 'Hide week outlook';

  String get weatherWeekHeading => isArabic
      ? 'إيه هيأثر على بشرتكِ الأسبوع ده'
      : 'What will affect your skin this week';

  /// Short weekday label for the tip-card strip (`DateTime.weekday`: Mon=1 … Sun=7).
  String weatherWeekdayShort(int weekday) {
    if (isArabic) {
      return switch (weekday) {
        DateTime.monday => 'إثن',
        DateTime.tuesday => 'ثلا',
        DateTime.wednesday => 'أرب',
        DateTime.thursday => 'خمي',
        DateTime.friday => 'جمع',
        DateTime.saturday => 'سبت',
        DateTime.sunday => 'أحد',
        _ => '',
      };
    }
    return switch (weekday) {
      DateTime.monday => 'Mon',
      DateTime.tuesday => 'Tue',
      DateTime.wednesday => 'Wed',
      DateTime.thursday => 'Thu',
      DateTime.friday => 'Fri',
      DateTime.saturday => 'Sat',
      DateTime.sunday => 'Sun',
      _ => '',
    };
  }

  String get comfortPromptTitle =>
      isArabic ? 'بشرتك حاسة إزاي؟' : 'How does your skin feel?';

  String get comfortPromptSubtitle => isArabic
      ? 'اختياري تمامًا — تقدري تتخطي في أي وقت'
      : 'Totally optional — you can skip anytime';

  String get comfortPromptComfortable =>
      isArabic ? 'مرتاحة 🙂' : 'Comfortable 🙂';

  String get comfortPromptIrritated =>
      isArabic ? 'فيها شوية تهيج' : 'A little irritated';

  String get comfortPromptSkip => isArabic ? 'تخطي' : 'Skip';

  String get comfortAckComfortable =>
      isArabic ? 'تمام، اتسجّل!' : 'Great, noted!';

  String get comfortAckIrritated => isArabic
      ? 'سجّلنا الملاحظة وهننبهكِ لو نفس المنتج اتكرر. لو التهيج قوي أو مستمر، وقّفي المنتجات الجديدة وراجعي دكتورة جلدية.'
      : 'We noted it and will warn you if the same product keeps coming up. If irritation is strong or persistent, pause new products and see a dermatologist.';

  String get irritationNoticeTitle =>
      isArabic ? 'لاحظنا حاجة' : 'We noticed something';

  String irritationNoticeProductBody(
    String productName,
    int hits,
    int total,
  ) =>
      isArabic
          ? 'المنتج «$productName» ظهر في $hits من $total مرات قريبة من إشارات تهيج. مش تأكيد — مجرد ملاحظة هادية للمتابعة.'
          : '“$productName” showed up in $hits of $total uses near irritation signals. Not a diagnosis — just a gentle note to watch.';

  String irritationNoticeIngredientBody(
    String ingredient,
    int hits,
    int total,
  ) =>
      isArabic
          ? 'المكوّن «$ingredient» ظهر مشتركًا في منتجات ارتبطت بـ $hits من $total استخدامات قريبة من تهيج. أضفناه لقائمة مشتبهات الشخصية بهدوء.'
          : '“$ingredient” showed up across products linked in $hits of $total uses near irritation. We quietly added it to your personal watch list.';

  String get personalSuspectsTitle => isArabic
      ? 'مكونات مشتبه فيها شخصيًا'
      : 'Personal ingredient watch list';

  String get personalSuspectsEmpty => isArabic
      ? 'لسه مفيش مكونات هنا. محقق التهيج بيضيف ملاحظات بس بعد عتبة واضحة.'
      : 'Nothing here yet. The irritation detective only adds notes after a clear threshold.';

  String get irritationScanAccuracyTip => isArabic
      ? 'امسحي منتجاتك عشان دقة أعلى في اكتشاف التهيج'
      : 'Scan your products for higher irritation-detection accuracy';

  String personalSuspectScanHit(String names) => isArabic
      ? 'المنتج ده فيه مكوّن من قائمة المشتبهات الشخصية عندكِ: $names. خدي بالك بهدوء — مش حكم نهائي.'
      : 'This product includes something from your personal watch list: $names. A gentle heads-up — not a final verdict.';

  // ── Routine Safety hub ─────────────────────────────────────────────
  String get routineSafetyTitle =>
      isArabic ? 'أمان الروتين' : 'Routine Safety';

  String get routineSafetyChipCalm => isArabic
      ? 'ما لقيناش تعارض معروف في منتجاتك'
      : 'No known interaction in your logged products';

  String routineSafetyChipAmber(int n) => isArabic
      ? '$n نصيحة استخدام'
      : n == 1
          ? '1 usage tip'
          : '$n usage tips';

  String get routineSafetyChipAmberRed =>
      isArabic ? 'في اشتباه تهيج' : 'Possible irritation pattern';

  String get routineSafetyChipGrey => isArabic
      ? 'فحصي منتجاتك بالكاميرا عشان نفحص روتينك'
      : 'Scan your products with the camera so we can check your routine';

  String get routineSafetyUsageTipsSection =>
      isArabic ? 'نصائح استخدام' : 'Usage tips';

  String get routineSafetyUsageTipsEmpty => isArabic
      ? 'ما لقيناش تعارض معروف بين المنتجات اللي سجلتيها في الروتين. ده مش معناه إن الروتين كامل — إحنا بنفحص قواعد محدودة.'
      : 'No known interaction among the products in your logged routine. That doesn’t mean the routine is complete — we only check a limited set of rules.';

  String get routineSafetyNeedProducts => isArabic
      ? 'فحصي منتجاتك بالكاميرا عشان نفحص روتينك'
      : 'Scan your products with the camera so we can check your routine';

  String routineSafetyCoverageLine(int checked, int total) => isArabic
      ? 'فحصنا $checked من $total منتج.'
      : 'We checked $checked of $total products.';

  String get routineSafetySkippedScanHint => isArabic
      ? 'فحصي المنتج بالكاميرا عشان يدخل في الفحص'
      : 'Scan the product with the camera so it can be included in the check';

  String get routineSafetyVipUnlockDetail =>
      isArabic ? 'اعرفي الحل بالتفصيل' : 'See how to handle it';

  String get routineSafetySlotMorning => isArabic ? 'الصباح' : 'Morning';

  String get routineSafetySlotEvening => isArabic ? 'المساء' : 'Evening';

  String get routineSafetyIrritationSection =>
      isArabic ? 'تهيج البشرة' : 'Skin irritation';

  String get routineSafetyIrritationNeutral => isArabic
      ? 'مفيش نمط تهيج واضح لحد دلوقتي. كل ما بتسجلي استخدام وراحتك أكتر، بنعرف أدق.'
      : 'No clear irritation pattern yet. The more you log use and comfort, the clearer it gets.';

  String get routineSafetyIrritationTipLink => isArabic
      ? 'المنتج ده ظاهر كمان في نصيحة استخدام نشطة — راجعي القسم فوق.'
      : 'This product also appears in an active usage tip — see the section above.';

  String get routineSafetyIrritatedNowCta =>
      isArabic ? 'بشرتي متهيجة دلوقتي' : 'My skin is irritated now';

  String get routineSafetyFindClinicCta =>
      isArabic ? 'ابحثي عن أقرب عيادة جلدية' : 'Find a nearby dermatology clinic';

  String get routineSafetyClinicOpenFailed => isArabic
      ? 'مش قادرين نفتح تطبيق الخرائط دلوقتي. جرّبي تاني أو ابحثي يدويًا عن عيادة جلدية.'
      : 'Couldn’t open Maps right now. Try again or search manually for a dermatology clinic.';

  String get routineSafetyTipsLoadError => isArabic
      ? 'ما قدرناش نحدّث نصائح الاستخدام دلوقتي. هنحافظ على آخر نتيجة محفوظة.'
      : 'Couldn’t refresh usage tips right now. Keeping the last saved result.';

  String get routineSafetyProfileEntry =>
      isArabic ? 'أمان الروتين' : 'Routine Safety';

  String get routineSafetyProfileSubtitle => isArabic
      ? 'نصائح استخدام وملاحظات تهيج'
      : 'Usage tips and irritation notes';

  // Offline review — see docs/EXPERT_REVIEW.md. conservative guidance copy — not a diagnosis.
  String get irritationGuidanceSheetTitle => isArabic
      ? 'خطوات هادية دلوقتي'
      : 'Gentle steps for now';

  // Offline review — see docs/EXPERT_REVIEW.md.
  String get irritationGuidanceNotDiagnosis => isArabic
      ? 'ده مش تشخيص طبي، ومش بديل لزيارة دكتورة جلدية.'
      : 'This is not a medical diagnosis and not a substitute for seeing a dermatologist.';

  // Offline review — see docs/EXPERT_REVIEW.md.
  String get irritationGuidancePauseNewest => isArabic
      ? 'فكّري توقّفي مؤقتًا أحدث منتج فعّال ضفتيه للروتين.'
      : 'Consider pausing the most recently added active product in your routine.';

  // Offline review — see docs/EXPERT_REVIEW.md.
  String get irritationGuidanceKeepSimple => isArabic
      ? 'خلي الروتين بسيط: غسول لطيف + مرطب + واقي شمس.'
      : 'Keep it simple: gentle cleanser + moisturizer + sunscreen.';

  // Offline review — see docs/EXPERT_REVIEW.md.
  String get irritationGuidanceReintroduce => isArabic
      ? 'لما تهدى البشرة، رجّعي منتج واحد في كل مرة وراقبي الراحة.'
      : 'When your skin settles, reintroduce one product at a time and watch comfort.';

  // Offline review — see docs/EXPERT_REVIEW.md.
  String get irritationGuidanceRedFlags => isArabic
      ? 'لو حصل تورم في الوش أو الشفايف، حرقان أو احمرار شديد أو بينتشر، بثور، ألم، أو مفيش تحسّن بعد كام يوم — روحيلِ دكتورة جلدية.'
      : 'If you get swelling of the face or lips, severe or spreading burning/redness, blisters, pain, or no improvement after several days — see a dermatologist.';

  String get homeMorningSection =>
      isArabic ? 'الصباح ☀️' : 'Morning ☀️';

  String get homeEveningSection =>
      isArabic ? 'المساء 🌙' : 'Evening 🌙';

  String get homeOwnedProductsButton => isArabic
      ? 'ولّدي روتين من منتجاتي الحالية'
      : 'Generate a routine from my current products';

  String get homeProductsRoutineEmptyBody => isArabic
      ? 'لسه ما عملتيش روتين من منتجاتكِ. اختاري منتجاتكِ اللي عدّت الفحص ونرتّبها لكِ.'
      : "You haven't made a routine from your products yet. Pick products that passed your check and we'll arrange them for you.";

  String get routineUpdatesNote => isArabic
      ? 'روتينكِ بيتظبط لما مرحلة دورتكِ تتغيّر.'
      : 'Your routine adjusts when your cycle phase changes.';

  String get homeRoutineSourceProfile => isArabic
      ? 'روتين الملف الشخصي'
      : 'Profile routine';

  String get homeRoutineSourceProducts => isArabic
      ? 'روتين منتجاتي'
      : 'My products routine';

  String get homeSwitchToProfileRoutine => isArabic
      ? 'العودة لروتين الملف الشخصي'
      : 'Back to profile routine';

  String get homeSwitchToProductsRoutine => isArabic
      ? 'عرض روتين المنتجات المحفوظ'
      : 'Show saved products routine';

  String get homeMissingStepsTitle => isArabic
      ? 'خطوات أساسية ناقصة'
      : 'Missing essentials';

  /// Localize / sanitize a missing-essential step for the active UI language.
  ///
  /// Server/cache may still hold Arabic free-text after a language switch.
  /// In English mode never render Arabic-script steps; map known categories
  /// or fall back to a generic English line.
  String homeMissingStepLabel(String raw) {
    final step = raw.trim();
    if (step.isEmpty) return step;
    final lower = step.toLowerCase();
    final looksArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(step);
    if (!isArabic && looksArabic) {
      if (lower.contains('شمس') || lower.contains('واقي')) {
        return 'Morning sunscreen';
      }
      if (lower.contains('مرطب')) {
        return 'Moisturizer';
      }
      if (lower.contains('غسول') || lower.contains('تنظيف')) {
        return 'Cleanser';
      }
      return 'An essential routine step';
    }
    if (lower == 'sunscreen' || lower.contains('sunscreen')) {
      return isArabic ? 'واقي شمس' : 'Sunscreen';
    }
    if (lower == 'moisturizer' || lower.contains('moistur')) {
      return isArabic ? 'مرطب' : 'Moisturizer';
    }
    if (lower == 'cleanser' || lower.contains('cleanse')) {
      return isArabic ? 'غسول' : 'Cleanser';
    }
    return step;
  }




  String get ownedProductsMissingTitle => isArabic
      ? 'منتجات ناقصة في روتينكِ'
      : 'Missing items in your routine';

  String get ownedProductsMissingBody => isArabic
      ? 'سيلوريا لاحظت خطوات أساسية غير مغطاة بمنتجاتكِ الحالية. أضيفي منتجات تناسبكِ بعد فحصها، ثم أعيدي بناء الروتين.'
      : 'Ciloria noticed essential steps not covered by your current products. Add products that passed your scan, then rebuild the routine.';

  String ownedProductsMissingSummary(String labels) => isArabic
      ? 'ناقص في روتينكِ: $labels'
      : 'Missing in your routine: $labels';

  String ownedProductsMissingSummaryUncertain(String labels) => isArabic
      ? 'ممكن يكون ناقص في روتينكِ: $labels'
      : 'Might be missing in your routine: $labels';

  String get ownedProductsMissingUncertainHint =>
      isArabic ? 'ممكن يكون ناقص' : 'might be missing';

  /// PROMPT 31A — wording keyed by server reason_code (feminine Arabic).
  /// Offline review — see docs/EXPERT_REVIEW.md. missing-category reason_code copy.
  String ownedProductsMissingReason(String reasonCode, String categoryLabel) {
    switch (reasonCode) {
      case 'none_owned':
        return isArabic
            ? 'مفيش $categoryLabel في الروتين ده لسه'
            : "You don't have a $categoryLabel in this routine yet";
      case 'left_out_by_scan':
        return isArabic
            ? '$categoryLabel عندكِ ما عدّاش فحصه، عشان كده مش موجود في الروتين — وإيه تدوري عليه'
            : "Your $categoryLabel didn't pass its scan, so it isn't included — here's what to look for";
      case 'maybe_unknown':
        return isArabic
            ? 'ممكن يكون $categoryLabel ناقص — منقدرش نحدد نوع بعض منتجاتكِ'
            : "A $categoryLabel might be missing — we couldn't tell what some of your products are";
      default:
        return '';
    }
  }

  String get ownedProductsShowMore =>
      isArabic ? 'عرض المزيد' : 'Show more';

  String get ownedProductsShowLess =>
      isArabic ? 'عرض أقل' : 'Show less';

  String get ownedProductsAskCiloria => isArabic
      ? 'اسألي سيلوريا عن التفاصيل'
      : 'Ask Ciloria for details';

  String get ownedProductsWhatsMissingChip =>
      isArabic ? 'إيه الناقص؟' : "What's missing?";

  String get ownedProductsResultHeading => isArabic
      ? 'من المنتجات اللي فحصتيها'
      : 'From the products you scanned';

  String get ownedProductsEmptyEligibleBody => isArabic
      ? 'مفيش منتجات من قائمتكِ دخلت الروتين — لأنها ما عدّتش فحصكِ أو لسه من غير فحص. تقدري تسألي سيلوريا إيه تدوري عليه.'
      : 'None of your listed products made it into this routine — they didn’t pass your scan, or haven’t been scanned yet. You can ask Ciloria what to look for.';

  String ownedProductsLeftOutNote(int count) => isArabic
      ? '$count من منتجاتكِ مش في الروتين ده بسبب نتائج فحصها'
      : '$count of your products aren’t in this routine because of their scan results';

  String ownedProductsLeftOutRow(int scanId) => isArabic
      ? 'فتح تقرير الفحص #$scanId'
      : 'Open scan report #$scanId';

  /// Offline review — see docs/EXPERT_REVIEW.md. unscanned products note on owned-products result.
  String ownedProductsUnscannedNote(int count) => isArabic
      ? '$count من المنتجات لسه متعملش لهم فحص، عشان كده مش في الروتين'
      : "$count products haven't been scanned yet, so they're not in the routine";

  String get ownedProductsUnscannedScanCta =>
      isArabic ? 'افحصي منتج' : 'Scan a product';

  String get ownedProductsConflictsSection =>
      isArabic ? 'تنبيهات التعارض' : 'Conflict notes';

  String get ownedProductsConflictsSummary => isArabic
      ? 'في تنبيهات استخدام بين منتجات الروتين.'
      : 'There are usage notes between products in this routine.';

  String ownedProductsChatPrefill(String key) {
    // Server sends chat_prefill_key only — never question text.
    if (key == 'routine_from_products_missing' || key.isEmpty) {
      return isArabic
          ? 'إيه المنتجات الناقصة في روتيني؟'
          : 'What products am I missing in my routine?';
    }
    return isArabic
        ? 'إيه المنتجات الناقصة في روتيني؟'
        : 'What products am I missing in my routine?';
  }

  String routineCategoryLabel(String key) {
    return switch (key) {
      'cleansers_removers' || 'cleanser' => isArabic ? 'غسول' : 'Cleanser',
      'toners_mists' || 'toner' => isArabic ? 'تونر' : 'Toner',
      'serums_treatments' || 'treatment' || 'serum' =>
        isArabic ? 'سيروم' : 'Serum',
      'moisturizers_barrier' || 'moisturizer' =>
        isArabic ? 'مرطب' : 'Moisturizer',
      'sun_care' || 'sunscreen' => isArabic ? 'واقي شمس' : 'Sunscreen',
      'exfoliators' || 'exfoliant' => isArabic ? 'تقشير' : 'Exfoliant',
      'masks_extras' || 'mask' => isArabic ? 'ماسك' : 'Mask',
      'eye_care' => isArabic ? 'عناية العين' : 'Eye care',
      'unknown' => isArabic ? 'غير مصنّف' : 'Unclassified',
      _ => key,
    };
  }

  /// Compact chip label for history (PROMPT 41B / 46).
  String scanCategoryChipLabel(String key) {
    return switch (key) {
      'cleansers_removers' || 'cleanser' => isArabic ? 'غسول' : 'Cleanser',
      'toners_mists' || 'toner' => isArabic ? 'تونر' : 'Toner',
      'serums_treatments' || 'treatment' || 'serum' =>
        isArabic ? 'سيروم' : 'Serum',
      'moisturizers_barrier' || 'moisturizer' =>
        isArabic ? 'مرطب' : 'Moisturizer',
      'sun_care' || 'sunscreen' => isArabic ? 'واقي شمس' : 'Sunscreen',
      'exfoliators' || 'exfoliant' => isArabic ? 'مقشر' : 'Exfoliant',
      'masks_extras' || 'mask' => isArabic ? 'ماسك' : 'Mask',
      'eye_care' => isArabic ? 'كريم عين' : 'Eye care',
      _ => isArabic ? 'منتج' : 'Product',
    };
  }

  String unnamedProductCategory(String key) {
    final label = scanCategoryChipLabel(key).toLowerCase();
    if (isArabic) {
      return '${scanCategoryChipLabel(key)} بدون اسم';
    }
    return 'Unnamed $label';
  }

  String get scanRenameTitle =>
      isArabic ? 'إعادة تسمية المنتج' : 'Rename product';

  String get scanRenameHint =>
      isArabic ? 'اسم المنتج' : 'Product name';

  String get scanRenameSave => isArabic ? 'حفظ' : 'Save';

  String get scanRenameFailed => isArabic
      ? 'تعذّر حفظ الاسم. حاولي مرة أخرى.'
      : 'Couldn’t save the name. Please try again.';

  String get dialogOk => isArabic ? 'حسناً' : 'OK';

  String get scanHistoryTitle =>
      isArabic ? 'أرشيف الفحوصات' : 'Scan history';

  String get scanHistoryEmpty => isArabic
      ? 'لم تفحصي أي منتج بعد. ابدئي بفحص أول منتج من شاشة الفحص.'
      : 'No scans yet. Start from the scan screen.';

  String get scanHistoryReportTitle =>
      isArabic ? 'تقرير الفحص' : 'Scan report';

  String get scanHistoryOpen =>
      isArabic ? 'أرشيف الفحوصات' : 'Scan archive';

  String get scanBadgeSafe => isArabic ? 'عدّت الفحص' : 'Passed the check';

  String get scanBadgeCaution => isArabic ? 'حذر' : 'Caution';

  String get scanHistoryLoadError => isArabic
      ? 'تعذر تحميل أرشيف الفحوصات.'
      : 'Could not load scan history.';

  String get ownedProductsTitle => isArabic
      ? 'رف منتجاتي'
      : 'My product shelf';

  /// PROMPT 42B intro (2–3 short lines). No "safe/آمن".
  String get ownedProductsIntro => isArabic
      ? 'روتينك بيتبني من المنتجات اللي اخترتيها، ونتايج فحص وشك (لو عملتيه)، ونوع بشرتك. اختاري المنتجات اللي عايزاها في روتينك.'
      : 'Your routine is built from the products you pick, your face scan results (if you did one) and your skin type. Tap the products you want in your routine.';

  String get ownedProductsSubtitle => ownedProductsIntro;

  String get ownedProductsHint => isArabic
      ? 'مثال: غسول CeraVe، سيروم Niacinamide، مرطب La Roche...'
      : 'e.g. CeraVe cleanser, niacinamide serum, La Roche moisturizer...';

  String get ownedProductsFromArchive => isArabic
      ? 'من أرشيف الفحوصات'
      : 'From scan archive';

  String get ownedProductsNoArchive => isArabic
      ? 'لا توجد منتجات في الأرشيف بعد.'
      : 'No archived products yet.';

  String get ownedProductsBuildButton => isArabic
      ? 'بناء الروتين المخصص 🧪'
      : 'Build my custom routine 🧪';

  String get ownedProductsEmptyError => isArabic
      ? 'أضيفي منتجاً واحداً على الأقل.'
      : 'Add at least one product.';

  String get ownedProductsStep1Goals =>
      isArabic ? '١) الأهداف' : '1) Goals';

  String get ownedProductsGoalsFromFaceScan =>
      isArabic ? 'بناءً على مسح وجهكِ' : 'Based on your face scan';

  String get ownedProductsGoalsGeneral =>
      isArabic ? 'أهداف عامة' : 'General goals';

  String get ownedProductsGoalsFaceScanHint => isArabic
      ? 'اعملي مسح وجه عشان أهداف أوضح تناسب بشرتكِ.'
      : 'Do a face scan for goals tailored to your skin.';

  String get ownedProductsGoalsFaceScanCta =>
      isArabic ? 'مسح الوجه' : 'Face scan';

  String get ownedProductsGoalsMaxHint => isArabic
      ? 'اختاري حتى ٣ أهداف.'
      : 'Choose up to 3 goals.';

  String get ownedProductsGoalsLimitReached => isArabic
      ? 'اخترتِ ٣ أهداف — شيلي هدف لو حابة تختاري غيره.'
      : 'You picked 3 goals — remove one to choose another.';

  String get ownedProductsSelectAtLeastOne => isArabic
      ? 'اختاري منتج واحد على الأقل'
      : 'Choose at least one product';

  String get ownedProductsOpenOnHome => isArabic
      ? 'افتحي روتينكِ في الرئيسية'
      : 'Open your routine on Home';

  String get careCourseReadinessTitle => isArabic
      ? 'جاهزية منتجات الكورس'
      : 'Course products readiness';

  String careCourseReadinessPercent(int percent) =>
      isArabic ? '$percent٪' : '$percent%';

  String get careCourseReadinessMissingTitle => isArabic
      ? 'فئات لسه ناقصها منتج عدّى الفحص:'
      : 'Categories still missing a product that passed the check:';

  String get careCourseReadinessAllSet => isArabic
      ? 'كل الفئات المطلوبة فيها منتج عدّى الفحص.'
      : 'Every needed category has a product that passed the check.';

  String get careCourseReadinessScanCta =>
      isArabic ? 'افحصي منتج' : 'Scan a product';

  String get careCourseRescanCta => isArabic
      ? 'صوّري وجهكِ للمتابعة'
      : 'Take a follow-up face photo';

  String ownedProductsGoalLabel(String id) {
    switch (id) {
      case 'clearer_look':
        return isArabic ? 'صفاوة أوضح' : 'Clearer look';
      case 'even_tone':
        return isArabic ? 'توحيد اللون' : 'Even tone';
      case 'soft_glow':
        return isArabic ? 'إشراق لطيف' : 'Soft glow';
      case 'hydration':
        return isArabic ? 'ترطيب ثابت' : 'Steady hydration';
      case 'calm_comfort':
        return isArabic ? 'راحة وهدوء' : 'Calm comfort';
      case 'barrier_support':
        return isArabic ? 'دعم الحاجز' : 'Barrier support';
      case 'oil_balance':
        return isArabic ? 'توازن اللمعان' : 'Oil balance';
      case 'gentle_texture':
        return isArabic ? 'ملمس أنعم' : 'Gentler texture';
      default:
        return id;
    }
  }

  String get ownedProductsStep2Products =>
      isArabic ? '٢) المنتجات حسب الفئة' : '2) Products by category';

  /// Empty-category "what to look for" one-liner (PROMPT 46).
  String ownedProductsLookForHint(String key) {
    switch (key) {
      case 'cleansers_removers':
      case 'cleanser':
        return isArabic
            ? 'غسول لطيف ينظّف من غير إحساس شدّ.'
            : 'A gentle cleanser that cleans without a tight feel.';
      case 'toners_mists':
      case 'toner':
        return isArabic
            ? 'تونر أو رذاذ خفيف يهدّي بعد الغسول.'
            : 'A light toner or mist that feels calm after cleansing.';
      case 'serums_treatments':
      case 'treatment':
        return isArabic
            ? 'سيروم يركّز على هدف واحد بوضوح.'
            : 'A serum that clearly supports one focus.';
      case 'exfoliators':
      case 'exfoliant':
        return isArabic
            ? 'تقشير لطيف تستخدمينه على فترات متباعدة.'
            : 'A gentle exfoliant used on spaced evenings.';
      case 'moisturizers_barrier':
      case 'moisturizer':
        return isArabic
            ? 'مرطب يثبّت الراحة صباحًا ومساءً.'
            : 'A moisturizer that keeps comfort morning and night.';
      case 'sun_care':
      case 'sunscreen':
        return isArabic
            ? 'واقي شمس يومي مريح على البشرة.'
            : 'A daily sun product that feels comfortable on skin.';
      case 'eye_care':
        return isArabic
            ? 'عناية خفيفة حول العين من غير ثقل.'
            : 'Light eye care without a heavy feel.';
      case 'masks_extras':
      case 'mask':
        return isArabic
            ? 'ماسك إضافي للتهدئة أو الترطيب أحيانًا.'
            : 'An occasional mask for calm or moisture.';
      default:
        return isArabic
            ? 'منتج يناسب هذه الفئة ومرّ بفحصكِ.'
            : 'A product that fits this category and passed your scan.';
    }
  }

  String ownedProductsCategoryTitle(String key) {
    switch (key) {
      case 'cleansers_removers':
      case 'cleanser':
        return isArabic ? 'غسولات ومزيلات' : 'Cleansers & removers';
      case 'toners_mists':
      case 'toner':
        return isArabic ? 'تونر ورذاذ' : 'Toners & mists';
      case 'serums_treatments':
      case 'treatment':
        return isArabic ? 'سيرومات وعناية مركّزة' : 'Serums & treatments';
      case 'exfoliators':
      case 'exfoliant':
        return isArabic ? 'تقشير' : 'Exfoliators';
      case 'moisturizers_barrier':
      case 'moisturizer':
        return isArabic ? 'مرطبات ودعم الحاجز' : 'Moisturizers & barrier care';
      case 'sun_care':
      case 'sunscreen':
        return isArabic ? 'عناية الشمس' : 'Sun care';
      case 'eye_care':
        return isArabic ? 'عناية العين' : 'Eye care';
      case 'masks_extras':
      case 'mask':
        return isArabic ? 'ماسكات وإضافات' : 'Masks & extras';
      case 'unknown':
        return isArabic ? 'فئة غير معروفة' : 'Unknown category';
      default:
        return key;
    }
  }

  String get ownedProductsScanProductCta =>
      isArabic ? 'امسحي منتجًا' : 'Scan a product';

  String get ownedProductsAssignCategory =>
      isArabic ? 'اختاري فئة' : 'Assign a category';

  /// PROMPT 55B — marker next to a picked-from-history product.
  String get ownedProductsPassedMarker =>
      isArabic ? 'عدّى الفحص' : 'Passed the check';

  String get ownedProductsConcernMarker =>
      isArabic ? 'فيه مادة مقلقة' : 'Has a concerning ingredient';

  /// «7/10» next to the product name; the label is درجة الفحص.
  String ownedProductsCheckScore(int score) =>
      isArabic ? 'درجة الفحص: $score/10' : 'Check score: $score/10';

  /// No-verdict product: muted, not selectable, opens the camera.
  String get ownedProductsNoScoreCta => isArabic
      ? 'مفيش درجة — صوّري المكونات'
      : 'No score — photograph the ingredients';

  String get ownedProductsStep3Build =>
      isArabic ? '٣) بناء الروتين' : '3) Build';

  String get ownedProductsPersonalizedBy =>
      isArabic ? 'تخصيص حسب:' : 'Personalized by:';

  String get ownedProductsSourceScanHistory =>
      isArabic ? 'أرشيف الفحص' : 'scan history';

  String get ownedProductsSourceFaceScan =>
      isArabic ? 'مسح الوجه' : 'face scan';

  String get ownedProductsSourceSkinType =>
      isArabic ? 'نوع البشرة' : 'skin type';

  String get ownedProductsSourceCycle =>
      isArabic ? 'دورة الهرمونات' : 'cycle';

  String get routineFromProductsError => isArabic
      ? 'تعذر بناء الروتين من منتجاتك.'
      : 'Could not build a routine from your products.';

  String get dailyTipUpdatesAfterMidnight => isArabic
      ? 'تتجدد كل يوم بعد منتصف الليل'
      : 'Updates every day after midnight';

  String get dailyTipMayBeOutdated => isArabic
      ? 'قد تكون نصيحة الأمس — حدّثي الاتصال لتجديدها'
      : 'May be outdated — reconnect to refresh';

  String get dailyTipLoadError => isArabic
      ? 'تعذر تحميل النصيحة اليومية.'
      : 'Could not load today\'s tip.';

  String get homeRetry => isArabic ? 'إعادة المحاولة' : 'Try again';

  String get homeScanTooltip =>

      isArabic ? 'فحص المكونات' : 'Scan ingredients';

  String get homeProfileTooltip =>

      isArabic ? 'الملف الشخصي' : 'Profile';

  // PROMPT 33 — short always-visible labels under home quick-action icons.
  // Offline review — see docs/EXPERT_REVIEW.md. home quick-action short labels.
  String get homeQuickScanLabel =>
      isArabic ? 'فحص منتج' : 'Scan product';

  String get homeQuickFaceLabel =>
      isArabic ? 'فحص الوجه' : 'Face scan';

  String get homeQuickChatLabel =>
      isArabic ? 'سيلوريا' : 'Ask Ciloria';

  String get homeQuickProfileLabel =>
      isArabic ? 'حسابي' : 'Profile';

  String get skinYour => isArabic ? 'بشرتكِ' : 'Your skin';

  String skinTypeLabel(String? skinType) {

    return switch (skinType?.toLowerCase()) {

      'oily' => isArabic ? 'بشرة دهنية' : 'Oily skin',

      'dry' => isArabic ? 'بشرة جافة' : 'Dry skin',

      'combination' => isArabic ? 'بشرة مختلطة' : 'Combination skin',

      'normal' => isArabic ? 'بشرة عادية' : 'Normal skin',

      'sensitive' => isArabic ? 'بشرة حساسة' : 'Sensitive skin',

      _ => skinYour,

    };

  }

  String skinTypeShort(String? skinType) {

    return switch (skinType?.toLowerCase()) {

      'oily' => isArabic ? 'دهنية' : 'Oily',

      'dry' => isArabic ? 'جافة' : 'Dry',

      'combination' => isArabic ? 'مختلطة' : 'Combination',

      'normal' => isArabic ? 'عادية' : 'Normal',

      'sensitive' => isArabic ? 'حساسة' : 'Sensitive',

      _ => unspecified,

    };

  }

  String sensitivityLabel(String? value) {

    final normalized = value?.toLowerCase() ?? '';

    if (normalized.contains('high') ||

        normalized.contains('sensitive') ||

        normalized.contains('حساس')) {

      return isArabic ? 'حساسية عالية' : 'High sensitivity';

    }

    if (normalized.contains('medium') ||
        normalized.contains('moderate') ||
        normalized.contains('متوسط')) {
      return isArabic ? 'حساسية متوسطة' : 'Moderate sensitivity';
    }

    if (normalized.contains('low') ||

        normalized.contains('normal') ||

        normalized.contains('غير')) {

      return isArabic ? 'حساسية منخفضة' : 'Low sensitivity';

    }

    return unspecified;

  }

  String daysUnit(int? days) {

    if (days == null) {

      return '--';

    }

    return isArabic ? '$days يوم' : '$days days';

  }

  String get scanTitle => isArabic ? 'فحص المكونات' : 'Ingredient scan';

  String get scanCaptureTitle => isArabic
      ? 'صوّري المنتج بوضوح'
      : 'Photograph your product clearly';

  String get scanCaptureSubtitle => isArabic
      ? 'سيلوريا تقرأ اسم المنتج أو قائمة المكونات، وتبحث عن التركيبة الحقيقية قبل التحليل.'
      : 'Ciloria reads the product name or ingredients list, looks up the real formula, then analyzes it.';

  String get scanCameraButton =>

      isArabic ? 'تصوير بالكاميرا 📸' : 'Take photo 📸';

  String get scanGalleryButton =>

      isArabic ? 'اختيار من الاستوديو 🖼️' : 'Choose from gallery 🖼️';

  String get scanChangeImage =>

      isArabic ? 'تغيير الصورة' : 'Change image';

  String get scanStartButton =>

      isArabic ? 'ابدئي الفحص 🧪' : 'Start scan 🧪';

  String get scanAnalyzing => isArabic

      ? 'سيلوريا تقرأ المكونات\nوتحللها كيميائياً... ⏳'

      : 'Ciloria is reading and analyzing\ningredients... ⏳';

  String get scanVerdictSafe => isArabic

      ? '🟢 عدّت الفحص'

      : '🟢 Passed the check';

  String get scanVerdictUnsafe => isArabic

      ? '🔴 احذري! يحتوي مواد مقلقة'

      : '🔴 Caution — concerning ingredients';

  String scanSafetyScore(int score) => isArabic

      ? 'درجة الفحص: $score / 10'

      : 'Check score: $score / 10';

  String get scanCiloriaVerdictTitle =>

      isArabic ? 'قرار سيلوريا' : 'Ciloria verdict';

  /// SCAN-1 MAIN — final honest message when there is no usable ingredient info.
  String get scanBackLabelFinalMessage => isArabic
      ? 'مش قادرين نفحص المنتج ده دلوقتي. سجّلناه عشان نضيفه.'
      : "We can't check this product right now. We've noted it so we can add it.";

  /// SCAN-1 MAIN — more than one distinct product in the photo.
  String get scanMultipleProductsMessage => isArabic
      ? 'في أكتر من منتج في الصورة. صوّري منتج واحد في كل مرة.'
      : "There's more than one product in the photo. Photograph one product at a time.";

  /// SCAN-1 MAIN — can't read brand/name from the photo.
  String get scanCantReadProductMessage => isArabic
      ? 'مش قادرين نقرا اسم المنتج من الصورة. قرّبي من العبوة وحاولي تاني.'
      : "We can't read the product name from the photo. Get closer to the pack and try again.";

  String get scanUnknownProductMessage => isArabic
      ? 'مش قادرين نفحص المنتج ده دلوقتي. سجّلناه عشان نضيفه.'
      : "We can't check this product right now. We've noted it so we can add it.";

  /// Retired CTA — kept for compile; unused in SCAN-1 MAIN UI.
  String get scanPhotographIngredientsCta =>
      isArabic ? 'حاولي تاني' : 'Try again';

  String get scanSensitivityFullResultCta =>
      isArabic ? 'حاولي تاني' : 'Try again';

  String get profileDataSources =>
      isArabic ? 'مصادر البيانات' : 'Data sources';

  String get dataSourcesProductData => isArabic
      ? 'بيانات المنتجات: Open Beauty Facts (ODbL)'
      : 'Product data: Open Beauty Facts (ODbL)';

  String get scanAvoidTitle =>

      isArabic ? 'مواد يُفضّل تجنبها' : 'Ingredients to avoid';

  String get scanHarmfulTitle =>

      isArabic ? 'المكونات المقلقة' : 'Concerning ingredients';

  String get scanNoHarmful => isArabic

      ? 'لم يتم رصد مكونات ضارة واضحة لهذا المنتج بناءً على نوع بشرتكِ.'

      : 'No clearly harmful ingredients were found for your skin type.';

  String get scanAnotherProduct =>

      isArabic ? 'فحص منتج آخر' : 'Scan another product';

  String get scanGuidanceTitle => isArabic
      ? 'إيه تدوري عليه في منتج يناسبكِ'
      : 'What to look for in a product that suits you';

  String get scanGuidanceLookForLabel =>
      isArabic ? 'دورِي على' : 'Look for';

  String get scanGuidanceWatchOutLabel =>
      isArabic ? 'خدي بالك من' : 'Watch out for';

  String get scanGuidanceTextureLabel =>
      isArabic ? 'نصيحة عن القوام' : 'Texture tip';

  String get scanGuidanceShowWhy => isArabic ? 'ليه؟' : 'Why?';

  String get scanGuidanceHideWhy => isArabic ? 'إخفاء' : 'Hide';

  /// PROMPT 55B — header of the single personal-note card on the scan report.
  String get scanPersonalNoteTitle =>
      isArabic ? 'ملاحظة سيلوريا لبشرتك' : "Ciloria's note for your skin";

  // Deterministic fallbacks — EXACT copy of nadara_core personal_note.py, used
  // when the server sends no `personal_note`.
  String get scanPersonalNotePassed => isArabic
      ? 'بشرتك ليها طبيعتها الخاصة، فبنقيس كل منتج عليكي إنتي مش على حد تاني. المنتج ده عدّى الفحص حسب اللي حددتيه. جرّبيه على جزء صغير الأول وراقبي بشرتك كام يوم.'
      : 'Your skin is one of a kind, so we check every product against you, not anyone else. This one passed the check based on what you told us. Try it on a small area first and watch how your skin feels for a few days.';

  /// Red + a trigger she chose herself.
  String scanPersonalNoteTrigger(String ingredient) => isArabic
      ? 'بشرتك ليها طبيعتها الخاصة، وإنتي قلتي لنا إن $ingredient بيضايقها. المنتج ده فيه $ingredient، فمش متوافق مع بشرتك. دوّري على بديل من غيره.'
      : "Your skin is one of a kind, and you told us $ingredient bothers it. This product contains $ingredient, so it isn't a match for your skin. Look for an alternative without it.";

  /// Red, a flagged ingredient that is not one of her triggers.
  String scanPersonalNoteOther(String ingredient) => isArabic
      ? 'بشرتك ليها طبيعتها الخاصة، ومش كل منتج بيناسبها. المنتج ده فيه $ingredient، فمش متوافق مع بشرتك حسب فحصنا. دوّري على بديل بتركيبة أبسط.'
      : "Your skin is one of a kind and not every product suits it. This one contains $ingredient, so it isn't a match for your skin based on our check. Look for an alternative with a simpler formula.";

  /// Red with nothing named (low score / mismatch without a flagged item).
  String get scanPersonalNoteOtherNoIngredient => isArabic
      ? 'بشرتك ليها طبيعتها الخاصة، ومش كل منتج بيناسبها. المنتج ده مش متوافق مع بشرتك حسب فحصنا. دوّري على بديل بتركيبة أبسط.'
      : "Your skin is one of a kind and not every product suits it. This one isn't a match for your skin based on our check. Look for an alternative with a simpler formula.";

  /// Plain, non-clinical name of a sensitivity-trigger group ('' if unknown).
  String triggerPlainName(String code) {
    switch (code.trim().toLowerCase()) {
      case 'fragrance':
        return isArabic ? 'العطور' : 'fragrance';
      case 'vitamin_c':
        return isArabic ? 'فيتامين C' : 'vitamin C';
      case 'retinoids':
        return isArabic ? 'الريتينول' : 'retinol';
      case 'acids':
        return isArabic ? 'أحماض التقشير' : 'exfoliating acids';
      case 'essential_oils':
        return isArabic ? 'الزيوت العطرية' : 'essential oils';
      default:
        return '';
    }
  }

  String get scanGuidanceGenericLookFor => isArabic
      ? 'قائمة مكوّنات واضحة على العبوة'
      : 'A clear on-pack ingredient list';

  String get scanGuidanceGenericWhy => isArabic
      ? 'عشان تقدري تفحصي المنتج قبل الشراء.'
      : 'So you can scan the product before buying.';

  String get scanGuidanceScanNext => isArabic
      ? 'لما تلاقي منتج مناسب، امسحيه في التطبيق قبل ما تضيفه للروتين.'
      : 'When you find a product that fits, scan it in the app before adding it to your routine.';

  String get scanErrorUnclearPhoto => isArabic
      ? 'الصورة مش واضحة كفاية لقراءة المكوّنات. ثبّتي الموبايل، صوّري قائمة INCI، وفي إضاءة كويسة.'
      : 'The photo is not clear enough to read ingredients. Hold steady, show the INCI list, and use good light.';

  String get scanErrorNoInternet => isArabic
      ? 'مفيش اتصال بالإنترنت. اتأكدي من الشبكة وجرّبي تاني.'
      : 'No internet connection. Check your network and try again.';

  String get scanErrorServerBusy => isArabic
      ? 'السيرفر مشغول دلوقتي. جرّبي بعد شوية.'
      : 'The server is busy right now. Please try again in a moment.';

  String get scanErrorRateLimited => isArabic
      ? 'حاولتي كتير في دقيقة واحدة. استني دقيقة وجرّبي تاني.'
      : 'Too many tries in one minute. Wait a minute and try again.';

  String get errorRateLimitedLong => isArabic
      ? 'حاولتي كتير. جرّبي تاني بعد شوية.'
      : 'Too many tries. Please try again a bit later.';

  String get scanErrorTimeout => isArabic
      ? 'التحليل أخد وقت أطول من المتوقع. جرّبي تاني أو صوّري أوضح.'
      : 'Analysis took too long. Please try again or take a clearer photo.';

  String get scanTryAgain => isArabic ? 'حاولي تاني' : 'Try again';

  String get scanPickAnotherPhoto =>
      isArabic ? 'اختاري صورة تانية' : 'Pick another photo';

  String get scanAnalyzingProgressHint => isArabic
      ? 'بنقرأ قائمة المكوّنات… ممكن ياخد دقيقة.'
      : 'Reading the ingredient list… this can take up to a minute.';

  String profileAppVersionLabel(String version, String build) => isArabic
      ? 'سيلوريا $version (بناء $build)'
      : 'Ciloria $version (build $build)';

  // Legacy keys kept so older call sites compile during the transition.
  String get scanAlternativesTitle => scanGuidanceTitle;
  String get scanAltProductTypeLabel =>
      isArabic ? 'نوع المنتج' : 'Product type';
  String get scanAltLookForLabel => scanGuidanceLookForLabel;
  String get scanAltAvoidLabel => scanGuidanceWatchOutLabel;
  String get scanAltTexturePriceLabel => scanGuidanceTextureLabel;

  String get scanNaturalTipTitle => isArabic
      ? 'لمسة سيلوريا الطبيعية 🌿'
      : "Ciloria's natural touch 🌿";

  // PROMPT 55B — report templates never name a skin type: a mismatch reads
  // «مش متوافق مع بشرتك» / "isn't a match for your skin".
  String scanTemplateVerdictSafe(int score) => isArabic
      ? 'درجة الفحص $score/10 — التركيبة مناسبة لبشرتك بشكل عام. تقدري تكملي فيه مع روتينكِ، ولو حصل تهيج خففي الاستخدام.'
      : 'Check score $score/10 — this formula looks suitable for your skin overall. You can keep it in your routine, and ease off if irritation appears.';

  String scanTemplateVerdictMismatch(int score) => isArabic
      ? 'درجة الفحص $score/10 — المنتج ده مش متوافق مع بشرتك. دوّري على بديل بتركيبة أبسط.'
      : "Check score $score/10 — this product isn't a match for your skin. Look for an alternative with a simpler formula.";

  String scanTemplateVerdictFlags(int score, int count, String topFlag) {
    final flagBit = topFlag.trim().isEmpty
        ? ''
        : count == 1
            ? ' ($topFlag)'
            : (isArabic ? ' (أولها: $topFlag)' : ' (starting with $topFlag)');
    final found = isArabic
        ? (count <= 0 ? 'مرصدناش مكونات مقلقة' : 'رصدنا ${_arConcernCount(count)}')
        : 'we found ${_enConcernCount(count)}';
    return isArabic
        ? 'درجة الفحص $score/10 — $found لبشرتك$flagBit. راجعي القائمة تحت قبل الشراء.'
        : 'Check score $score/10 — $found for your skin$flagBit. Review the list below before buying.';
  }

  /// «مكون واحد مقلق» / «مكونين مقلقين» / «3 مكونات مقلقة» / «11 مكون مقلق».
  String _arConcernCount(int count) {
    if (count == 1) return 'مكون واحد مقلق';
    if (count == 2) return 'مكونين مقلقين';
    if (count >= 3 && count <= 10) return '$count مكونات مقلقة';
    return '$count مكون مقلق';
  }

  String _enConcernCount(int count) {
    if (count <= 0) return 'no concerning ingredients';
    if (count == 1) return '1 concerning ingredient';
    return '$count concerning ingredients';
  }

  String scanTemplateVerdictMismatchAndFlags(
    int score,
    int count,
    String topFlag,
  ) {
    final flagBit = topFlag.trim().isEmpty
        ? ''
        : count == 1
            ? ' ($topFlag)'
            : (isArabic ? ' وأبرزها $topFlag' : ', notably $topFlag');
    final withFlags = isArabic
        ? (count <= 0 ? 'ومفيش مكونات مقلقة' : 'وفيه ${_arConcernCount(count)}')
        : 'with ${_enConcernCount(count)}';
    return isArabic
        ? 'درجة الفحص $score/10 — المنتج ده مش متوافق مع بشرتك، $withFlags$flagBit. خدي بالك قبل الاستخدام.'
        : "Check score $score/10 — this product isn't a match for your skin, $withFlags$flagBit. Proceed carefully.";
  }

  String get scanTemplateNaturalTipSafe => isArabic
      ? 'لمسة لطيفة لبشرتك: بعد التنظيف، جرّبي ماء ورد أو جل ألوفيرا خفيف — بلا ليمون أو خل أو صودا.'
      : 'Gentle touch for your skin: after cleansing, try rose water or light aloe gel — skip lemon, vinegar, or baking soda.';

  /// No concerning flags — the product just isn't a match for her skin.
  String get scanTemplateNaturalTipCaution => isArabic
      ? 'لبشرتك دلوقتي: هدّي الحاجز بجل ألوفيرا أو كمادات شاي أخضر فاتر قصيرة، وقللي الأحماض مؤقتًا.'
      : 'For your skin right now: calm the barrier with aloe gel or a short lukewarm green-tea compress, and pause strong acids temporarily.';

  String get scanTemplateNaturalTipDrying => isArabic
      ? 'لبشرتك بعد مكوّن مجفف: رجّعي الترطيب والحاجز بجل ألوفيرا أو زيت جوجوبا خفيف، وابتعدي عن غسول رغوي قوي كام يوم.'
      : 'For your skin after a drying ingredient: restore moisture and barrier with aloe gel or light jojoba oil, and skip harsh foaming cleansers for a few days.';

  String get scanTemplateNaturalTipFragrance => isArabic
      ? 'لبشرتك بعد مكوّن معطر/مهيج: هدّي بجل ألوفيرا أو ماء ورد بلا عطر، وتجنبي أي منتج بريحة إضافية كام يوم.'
      : 'For your skin after a fragrance/irritant: soothe with plain aloe or unscented rose water, and avoid any extra-scented products for a few days.';

  String get scanTemplateNaturalTipComedogenic => isArabic
      ? 'لبشرتك بعد مكوّن قد يسد المسام: نظّفي بلطف بغسول كريمي خفيف، وكمادة شاي أخضر فاتر قصيرة — من غير فرك قوي.'
      : 'For your skin after a pore-clogging ingredient: cleanse gently with a creamy wash and a short lukewarm green-tea compress — no scrubbing.';

  String scanTemplateAltReason(String categoryKey) {
    // Shopping-criteria guidance only — never names or ranks products.
    return switch (categoryKey) {
      'best_overall' =>
        isArabic
            ? 'أقوى مواصفات ممكنة تناسب بشرتك — دوري عليها في الليبل واسكني المنتج.'
            : 'Strongest match criteria for your skin — check the label and scan the product.',
      'best_value' =>
        isArabic
            ? 'توازن ذكي بين الجودة والسعر لبشرتك — من غير ترشيح براند.'
            : 'A smart balance of quality and price for your skin — no brand picks.',
      'best_budget' =>
        isArabic
            ? 'مواصفات بفئة أوفر ولطيفة على بشرتك.'
            : 'Budget-tier criteria that stay gentle for your skin.',
      _ =>
        isArabic
            ? 'دليل تسوّق مناسب لبشرتك — اسكني اللي تلاقيه.'
            : 'Shopping guide for your skin — scan what you find.',
    };
  }

  String alternativeCategoryLabel(String categoryKey) {
    return switch (categoryKey) {
      'best_overall' => isArabic
          ? 'أقوى مواصفات مطابقة'
          : 'Strongest match criteria',
      'best_value' => isArabic
          ? 'توازن جودة وسعر'
          : 'Balanced quality & price',
      'best_budget' => isArabic
          ? 'مواصفات بفئة أوفر'
          : 'Budget-tier criteria',
      _ => isArabic ? 'دليل تسوّق' : 'Shopping guide',
    };
  }

  String get onboardingStepAgeTitle =>
      isArabic ? 'متى تاريخ ميلادكِ؟' : 'When is your birthday?';

  String get onboardingStepAgeSubtitle => isArabic
      ? 'هنخصص الترشيحات لعمركِ، وفي عيد ميلادكِ نبعتلكِ تهنية لطيفة 🎂'
      : 'We’ll tailor recommendations to your age, and send a sweet note on your birthday 🎂';

  String get onboardingBirthDateLabel =>
      isArabic ? 'تاريخ الميلاد' : 'Date of birth';

  String get onboardingBirthDateHint =>
      isArabic ? 'اختاري تاريخ ميلادكِ' : 'Pick your date of birth';

  String get onboardingBirthDateRequired => isArabic
      ? 'يرجى اختيار تاريخ ميلادكِ.'
      : 'Please select your date of birth.';

  String get profileAgeTitle => isArabic ? 'تاريخ الميلاد' : 'Birthday';

  String ageRangeLabel(String? code) {
    return switch (code) {
      'under_18' => isArabic ? 'أقل من 18' : 'Under 18',
      '18_24' => '18–24',
      '25_34' => '25–34',
      '35_44' => '35–44',
      '45_plus' => isArabic ? '45+' : '45+',
      _ => unspecified,
    };
  }

  String get authLoadingProfile =>

      isArabic ? 'جاري تحميل ملفكِ...' : 'Loading your profile...';

  String get routineGenerateError => isArabic

      ? 'حدث خطأ أثناء توليد الروتين.'

      : 'Something went wrong while generating your routine.';

  String get scanAnalyzeError => isArabic

      ? 'حدث خطأ أثناء تحليل الصورة.'

      : 'Something went wrong while analyzing the image.';

  String get errorInvalidServerResponse => isArabic
      ? 'استجابة غير صالحة من السيرفر.'
      : 'Invalid response from the server.';

  String get errorLoginFailed => isArabic
      ? 'فشل تسجيل الدخول. حاول مرة أخرى.'
      : 'Sign-in failed. Please try again.';

  String get errorFetchProfile => isArabic
      ? 'تعذر جلب ملف البشرة.'
      : 'Could not load your skin profile.';

  String get errorSaveProfile => isArabic
      ? 'تعذر حفظ ملف البشرة.'
      : 'Could not save your skin profile.';

  String get errorGenerateRoutine => isArabic
      ? 'تعذر توليد الروتين.'
      : 'Could not generate your routine.';



  String get errorAnalyzeProduct => isArabic
      ? 'تعذر تحليل صورة المنتج.'
      : 'Could not analyze the product image.';

  String get scanImageUnclear => isArabic
      ? 'تعذر قراءة قائمة المكونات من الصورة. حاولي تصويرها بوضوح أكبر.'
      : 'Could not read the ingredients from the photo. Try a clearer, closer shot of the ingredients list.';

  String get scanIngredientsNotFound => isArabic
      ? 'تعذر التعرف على المنتج أو مكوناته من الصورة. جرّبي تصوير أوضح لاسم المنتج أو قائمة المكونات (INCI).'
      : 'Could not identify this product or its ingredients from the photo. Try a clearer shot of the product name or INCI list.';

  String get scanIngredientListTip => isArabic
      ? 'صوّري قائمة المكونات (INCI) اللي على ظهر العبوة.'
      : 'Photograph the ingredient list (INCI) on the back of the pack.';

  String get scanImageTooLarge => isArabic
      ? 'حجم الصورة كبير جداً. برجاء رفع صورة أصغر من 8 ميجابايت.'
      : 'The photo is too large. Please use an image smaller than 8 MB.';

  String get scanImageEmpty => isArabic
      ? 'الصورة المرسلة فارغة.'
      : 'The photo was empty. Please take another shot.';

  String get errorNotFoundRoute => isArabic
      ? 'المسار المطلوب غير موجود على السيرفر.'
      : 'The requested endpoint was not found on the server.';

  String get errorServerInternal => isArabic
      ? 'خطأ داخلي في السيرفر. جرّبي تسجيل الخروج وإعادة الدخول، ثم أعيدي المحاولة.'
      : 'Server error. Try signing out, signing in again, then retry.';

  String get errorConnectionTimeout => isArabic
      ? 'انتهت مهلة الاتصال. حاول مرة أخرى.'
      : 'Connection timed out. Please try again.';

  String get errorNoConnection => isArabic
      ? 'تعذر الاتصال بالسيرفر. تحقق من الإنترنت.'
      : 'Could not reach the server. Check your internet connection.';

  String get errorUnexpected => isArabic
      ? 'حدث خطأ غير متوقع. حاول مرة أخرى.'
      : 'An unexpected error occurred. Please try again.';

  // PROMPT 31C — backend error codes (feminine Arabic).
  // Offline review — see docs/EXPERT_REVIEW.md. API error-code snackbar copy.
  String get apiErrorInvalidCredentials => isArabic
      ? 'البريد الإلكتروني أو كلمة المرور غير صحيحة'
      : 'Email or password is incorrect.';

  String get apiErrorEmailAlreadyRegistered => isArabic
      ? 'البريد الإلكتروني مسجّل مسبقًا'
      : 'Email is already registered.';

  String get apiErrorUserNotFound =>
      isArabic ? 'المستخدمة غير موجودة' : 'User not found.';

  String get apiErrorVerificationResendWait => isArabic
      ? 'استني دقيقتين قبل ما تطلبي إيميل تحقق تاني.'
      : 'Please wait two minutes before requesting another verification email.';

  String get apiErrorResetLinkInvalid => isArabic
      ? 'رابط إعادة التعيين غير صالح أو منتهي الصلاحية.'
      : 'Reset link is invalid or has expired.';

  String get apiErrorMessageRequired =>
      isArabic ? 'اكتبي رسالة.' : 'Please write a message.';

  String get apiErrorMessageTooLong =>
      isArabic ? 'الرسالة طويلة جدًا.' : 'That message is too long.';

  String get apiErrorChatInFlight => isArabic
      ? 'لسه بيرد على رسالة سابقة.'
      : 'Still answering your previous message.';

  String get apiErrorChatMinInterval => isArabic
      ? 'استني لحظة قبل ما تبعاتي تاني.'
      : 'Please wait a moment before sending again.';

  String get apiErrorContextForbidden => isArabic
      ? 'مقدرش أوصل للسياق ده.'
      : "You can't use that scan or routine context.";

  String get apiErrorPromoInvalid =>
      isArabic ? 'كود غير صالح.' : 'Invalid code.';

  String get apiErrorProfileNotFound =>
      isArabic ? 'ملف البشرة غير موجود' : 'Skin profile not found.';

  String get apiErrorInvalidBirthDate =>
      isArabic ? 'تاريخ الميلاد غير صالح.' : 'Birth date is invalid.';

  String get errorTokenMissing => isArabic
      ? 'لم يتم استلام التوكن من السيرفر.'
      : 'No authentication token was received from the server.';

  String get errorUserIdMissing => isArabic
      ? 'تعذر استخراج معرف المستخدم من التوكن.'
      : 'Could not read your user ID from the token.';

  String get errorCheckProfileFailed => isArabic
      ? 'تعذر التحقق من ملف البشرة.'
      : 'Could not verify your skin profile.';

  String get errorSaveProfileFailed => isArabic
      ? 'حدث خطأ أثناء حفظ ملف البشرة.'
      : 'Something went wrong while saving your skin profile.';

  String get loadingDefault => isArabic ? 'جاري التحميل...' : 'Loading...';

  bool isUnauthorizedError(String message, {int? statusCode}) {
    if (statusCode == 401) {
      return true;
    }
    final lower = message.toLowerCase();
    if (isArabic) {
      return message.contains('انتهت صلاحية التوكن') ||
          message.contains('توكن غير صالح') ||
          message.contains('انتهت الجلسة');
    }
    return lower.contains('session expired') ||
        lower.contains('unauthorized') ||
        lower.contains('invalid token') ||
        lower.contains('not authenticated');
  }

  bool _messageLooksArabic(String message) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(message);

  bool _messageLooksLatin(String message) =>
      RegExp(r'[a-zA-Z]').hasMatch(message);

  String localizeServerMessage(String message, {int? statusCode}) {
    if (isUnauthorizedError(message, statusCode: statusCode)) {
      return sessionExpired;
    }
    final lower = message.toLowerCase();
    if (lower.contains('paymob') ||
        lower.contains('not configured') ||
        (lower.contains('payment') && lower.contains('key'))) {
      return subscriptionCheckoutError;
    }
    if (isArabic && _messageLooksLatin(message) && !_messageLooksArabic(message)) {
      return errorUnexpected;
    }
    if (!isArabic && _messageLooksArabic(message)) {
      return errorUnexpected;
    }
    return message;
  }

  // App onboarding tour (first-launch product tour).
  String get tourSkip => isArabic ? 'تخطي' : 'Skip';
  String get tourNext => isArabic ? 'التالي' : 'Next';
  String get tourGetStarted => isArabic ? 'البدء الآن' : 'Get Started';

  String get tourWelcomeTitle =>
      isArabic ? 'مرحباً بكِ في سيلوريا ✨' : 'Welcome to Ciloria ✨';
  String get tourWelcomeBody => isArabic
      ? 'صديقتك الذكية للعناية بالبشرة: فحص منتجات، روتين يومي، ونصائح مخصصة لبشرتكِ.'
      : 'Your smart skincare companion: product scans, daily routines, and advice tailored to your skin.';

  String get tourScanTitle =>
      isArabic ? 'فحص المنتج بالكاميرا 📸' : 'Camera product scan 📸';
  String get tourScanBody => isArabic
      ? 'صوّري قائمة المكونات أو واجهة المنتج — سيلوريا تقرأ INCI أو تبحث عن التركيبة الحقيقية، ثم تحلّل المكوّنات وتورّيكِ إيه تدوري عليه.'
      : 'Photograph the INCI list or the front label — Ciloria reads ingredients or looks up the real formula, then analyzes them and shows what to look for.';

  String get tourConflictTitle =>
      isArabic ? 'كاشف تعارض المواد ⚠️' : 'Ingredient conflict checker ⚠️';
  String get tourConflictBody => isArabic
      ? 'تنبيهات لو منتج جديد يتعارض مع حاجة عندكِ في الروتين أو سجل الفحوصات — متاح في باقة VIP.'
      : 'Get alerts when a new product clashes with something already in your routine or scan history — available on VIP.';

  String get tourRoutineTitle =>
      isArabic ? 'روتينكِ اليومي 🌸' : 'Your daily routine 🌸';
  String get tourRoutineBody => isArabic
      ? 'روتين صباح ومساء مخصص من ملف بشرتكِ، مع تتبّع الخطوات وتنبيهات لطيفة.'
      : 'A morning and evening routine built from your skin profile, with step tracking and gentle reminders.';

  String get tourTipTitle =>
      isArabic ? 'نصيحة سيلوريا اليومية 💡' : 'Ciloria daily tip 💡';
  String get tourTipBody => isArabic
      ? 'كل يوم نصيحة قصيرة تناسب بشرتكِ — متاحة للمجاني ومدمجة في الصفحة الرئيسية.'
      : 'A short tip every day for your skin — free for everyone and right on your home screen.';

  String get tourShelfTitle =>
      isArabic ? 'روتين من منتجاتكِ 🧴' : 'Routine from your products 🧴';
  String get tourShelfBody => isArabic
      ? 'أدخلي اللي عندكِ في الدولاب وسيلوريا ترتّب جدول — متاح لمشتركات Standard وVIP.'
      : 'Add what you already own and Ciloria builds a schedule — available on Standard and VIP.';

  String get tourFaceTitle =>
      isArabic ? 'فحص الوجه وتطور البشرة 🪞' : 'Face scan & skin progress 🪞';
  String get tourFaceBody => isArabic
      ? 'التقطي سيلفي واضح لتتبّعي الحبوب والتصبغات والنضارة عبر الوقت — Standard وVIP.'
      : 'Take a clear selfie to track acne, pigmentation, and radiance over time — Standard and VIP.';



  String get tourProfileTitle =>
      isArabic ? 'ملف بشرتكِ 📋' : 'Your skin profile 📋';
  String get tourProfileBody => isArabic
      ? 'استبيان قصير عن نوع البشرة والحساسية والدورة — عشان كل تحليل ونصيحة تبقى مخصوصة ليكِ.'
      : 'A short questionnaire on skin type, sensitivity, and cycle — so every analysis and tip stays personal to you.';

  String get tourPlansTitle =>
      isArabic ? 'باقات الاشتراك 💎' : 'Subscription plans 💎';
  String get tourPlansBody => isArabic
      ? 'اختاري اللي يناسبكِ. تبدأي مجاناً، وترقّي لما تحتاجي مزايا أكتر.'
      : 'Pick what fits you. Start free, then upgrade when you want more.';

  String get tourPlanFreeTitle => isArabic ? 'مجاني' : 'Free';
  List<String> get tourPlanFreeFeatures => isArabic
      ? const [
          '٣ فحوصات منتجات شهرياً',
          'روتين من ملف البشرة',
          'نصيحة يومية',
        ]
      : const [
          '3 product scans per month',
          'Profile-based routine',
          'Daily tip',
        ];

  String get tourPlanStandardTitle =>
      isArabic ? 'سيلوريا العادية' : 'Ciloria Standard';
  List<String> get tourPlanStandardFeatures => isArabic
      ? const [
          'فحوصات منتجات غير محدودة',
          'تحليل مفصّل + إرشاد «إيه تدوري عليه»',
          'روتين من منتجاتكِ',
          'فحص الوجه',
          'تتبّع الروتين والتنبيهات',
          '٣ ردود يومياً من سيلوريا',
        ]
      : const [
          'Unlimited product scans',
          'Detailed analysis + what-to-look-for guidance',
          'Routine from your products',
          'Face scan',
          'Routine tracking & alerts',
          '3 Ciloria chat replies / day',
        ];

  String get tourPlanVipTitle => isArabic ? 'سيلوريا VIP' : 'Ciloria VIP';
  List<String> get tourPlanVipFeatures => isArabic
      ? const [
          'كل مزايا العادية',
          'كاشف تعارض المواد المتقدم',
          'كورس علاجي مخصّص بعد فحص الوجه',
          'معالجة أسرع (Fast-Lane AI)',
          'شارة VIP في البروفايل',
          '٢٠ رد يومياً من سيلوريا',
        ]
      : const [
          'Everything in Standard',
          'Advanced ingredient conflict checker',
          'Personalized treatment course after face scan',
          'Faster processing (Fast-Lane AI)',
          'VIP profile badge',
          '20 Ciloria chat replies / day',
        ];

  // Home showcase overlay (feature-discovery coach marks after questionnaire).
  String get showcaseGotIt => isArabic ? 'فهمتُ' : 'Got it';
  String get showcaseNext => isArabic ? 'التالي' : 'Next';

  String get showcaseScanTitle => isArabic ? 'فحص المنتج ✨' : 'Product scan ✨';
  String get showcaseScanBody => isArabic
      ? 'من زر الفحص فوق تصوّري المنتج. سيلوريا تقرأ المكونات أو تبحث عن التركيبة الحقيقية، ثم تحلّلها وتورّيكِ إيه تدوري عليه.'
      : 'Use the scan button above to photograph a product. Ciloria reads ingredients or looks up the real formula, then analyzes them and shows what to look for.';

  String get showcaseFaceTitle => isArabic ? 'فحص الوجه 🌸' : 'Face scan 🌸';
  String get showcaseFaceBody => isArabic
      ? 'التقطي سيلفي واضح لتتبّعي الحبوب والتصبغات والنضارة عبر الوقت. متاح لمشتركات Standard وVIP.'
      : 'Take a clear selfie to track acne, pigmentation, and radiance over time. Available on Standard and VIP.';



  String get showcaseRoutineTitle =>
      isArabic ? 'روتينكِ اليومي 🌸' : 'Your daily routine 🌸';
  String get showcaseRoutineBody => isArabic
      ? 'في الصفحة الرئيسية تلاقي روتين صباح ومساء مخصص من ملف بشرتكِ، مع تتبّع الخطوات وتنبيهات لطيفة.'
      : 'On Home you’ll find a morning and evening routine built from your skin profile, with step tracking and gentle reminders.';

  String get showcaseTipTitle =>
      isArabic ? 'نصيحة سيلوريا اليومية 💡' : 'Ciloria daily tip 💡';
  String get showcaseTipBody => isArabic
      ? 'كل يوم نصيحة قصيرة تناسب بشرتكِ — متاحة للمجاني ومدمجة في الصفحة الرئيسية.'
      : 'A short tip every day for your skin — free for everyone and right on your home screen.';

  String get showcaseShelfTitle =>
      isArabic ? 'روتين من منتجاتكِ 🧴' : 'Routine from your products 🧴';
  String get showcaseShelfBody => isArabic
      ? 'أدخلي اللي عندكِ في الدولاب وسيلوريا ترتّب جدول من منتجاتكِ الحالية. متاح لمشتركات Standard وVIP.'
      : 'Add what you already own and Ciloria builds a schedule from your shelf. Available on Standard and VIP.';

  String get showcaseConflictTitle =>
      isArabic ? 'كاشف تعارض المواد ⚠️' : 'Ingredient conflict checker ⚠️';
  String get showcaseConflictBody => isArabic
      ? 'تنبيهات لو منتج جديد يتعارض مع حاجة عندكِ في الروتين أو سجل الفحوصات — ميزة VIP.'
      : 'Get alerts when a new product clashes with something already in your routine or scan history — a VIP feature.';

  String get showcaseProfileTitle =>
      isArabic ? 'ملف بشرتكِ 📋' : 'Your skin profile 📋';
  String get showcaseProfileBody => isArabic
      ? 'من هنا تقدري تعدّلي نوع البشرة والحساسية والدورة، وتتابعي الاشتراك والإعدادات.'
      : 'Update skin type, sensitivity, and cycle here, and manage subscription and settings.';

  String get showcasePlansTitle =>
      isArabic ? 'باقات الاشتراك 💎' : 'Subscription plans 💎';
  String get showcasePlansBody {
    String bullets(List<String> features) =>
        features.map((f) => '• $f').join('\n');
    if (isArabic) {
      return 'تبدأي مجاناً، وترقّي لما تحتاجي مزايا أكتر.\n\n'
          'مجاني:\n${bullets(tourPlanFreeFeatures)}\n\n'
          'سيلوريا العادية:\n${bullets(tourPlanStandardFeatures)}\n\n'
          'سيلوريا VIP:\n${bullets(tourPlanVipFeatures)}';
    }
    return 'Start free, then upgrade when you want more.\n\n'
        'Free:\n${bullets(tourPlanFreeFeatures)}\n\n'
        'Ciloria Standard:\n${bullets(tourPlanStandardFeatures)}\n\n'
        'Ciloria VIP:\n${bullets(tourPlanVipFeatures)}';
  }

  // ── Chat v2 ──────────────────────────────────────────────────────────
  String get chatTitle => isArabic ? 'سيلوريا' : 'Ciloria';

  String get chatOpenTooltip =>
      isArabic ? 'اسألي سيلوريا' : 'Ask Ciloria';

  String get chatComposerHint => isArabic
      ? 'اكتبي سؤالكِ عن البشرة…'
      : 'Ask about your skin…';

  String get chatSendTooltip => isArabic ? 'إرسال' : 'Send';

  String get chatBackTooltip => isArabic ? 'رجوع' : 'Back';

  String chatRemainingToday(int remaining, int limit) => isArabic
      ? 'متبقي $remaining من $limit اليوم'
      : 'Remaining $remaining of $limit today';

  String chatResetsAtLocal(String localTime) => isArabic
      ? 'يتعافى العداد $localTime'
      : 'Resets at $localTime';

  String get chatFreeLockedTitle => isArabic
      ? 'الشات متاح مع الباقات'
      : 'Chat unlocks with a plan';

  String get chatFreeLockedBody => isArabic
      ? 'ترقّي لباقة عادية أو VIP عشان تسألي سيلوريا عن روتينكِ وبشرتكِ.'
      : 'Upgrade to Standard or VIP to ask Ciloria about your routine and skin.';

  String get chatFreeLockedCta =>
      isArabic ? 'عرض الباقات' : 'View plans';

  String get chatStandardExhaustedTitle => isArabic
      ? 'خلصتِ ردود النهارده'
      : 'You’ve used today’s replies';

  String get chatStandardExhaustedBody => isArabic
      ? 'مع VIP تقدري تسألي أكتر كل يوم — أو ارجعي بعد وقت إعادة التعيين الظاهر تحت.'
      : 'VIP gives more replies each day — or come back after the reset time below.';

  String get chatStandardExhaustedCta =>
      isArabic ? 'جرّبي VIP' : 'Try VIP';

  String get chatVipExhaustedTitle =>
      isArabic ? 'ارجعي بكرة 💛' : 'Come back tomorrow 💛';

  String get chatVipExhaustedBody => isArabic
      ? 'استهلكتِ ردود VIP لليوم. العداد يتصفّر في الوقت المحلي الظاهر.'
      : 'You’ve used today’s VIP replies. The counter resets at the local time shown.';

  String get chatRetentionNote => isArabic
      ? 'المحادثات تُحذف تلقائياً بعد ٣٠ يوماً.'
      : 'Conversations are deleted automatically after 30 days.';

  String get chatMedicalDisclaimer => isArabic
      ? 'سيلوريا ليست بديلاً عن الطبيبة.'
      : 'Ciloria is not a replacement for a doctor.';

  String get chatWaitASecond => isArabic
      ? 'استني لحظة وجرّبي تاني 💛'
      : 'Wait a second and try again 💛';

  String get chatSendError => isArabic
      ? 'ما قدرناش نبعت الرسالة. جرّبي تاني.'
      : 'Couldn’t send the message. Please try again.';

  String get chatNotSentLabel =>
      isArabic ? 'لم تُرسل' : 'Not sent';

  String get chatRetrySend => isArabic ? 'إعادة المحاولة' : 'Retry';

  String get chatStatusError => isArabic
      ? 'تعذّر تحميل حالة الشات.'
      : 'Couldn’t load chat status.';

  String get chatHistoryError => isArabic
      ? 'تعذّر تحميل المحادثة السابقة.'
      : 'Couldn’t load previous chat.';

  String get chatTypingIndicatorLabel => isArabic
      ? 'سيلوريا بتكتب…'
      : 'Ciloria is typing…';

  String get chatTypingSlowHint => isArabic
      ? 'الرد بياخد وقت أطول من المعتاد — لسه بنجهّزه.'
      : 'This is taking longer than usual — still composing.';

  String get chatAskAboutRoutine => isArabic
      ? 'اسألي سيلوريا عن الروتين'
      : 'Ask Ciloria about this routine';

  String get chatAskAboutFaceScan => isArabic
      ? 'اسألي سيلوريا عن نتيجة الفحص'
      : 'Ask Ciloria about this scan';

  String get chatAskAboutProduct => isArabic
      ? 'اسألي سيلوريا عن المنتج'
      : 'Ask Ciloria about this product';

  String get chatAskAboutTip =>
      isArabic ? 'اسألي سيلوريا' : 'Ask Ciloria';

  String get chatAskAboutSafetyHub => isArabic
      ? 'اسألي سيلوريا عن مركز الروتين'
      : 'Ask Ciloria about the safety hub';

  /// Context chip — "Talking about: …"
  String chatTalkingAbout(String label) => isArabic
      ? 'نتحدث عن: $label'
      : 'Talking about: $label';

  String get chatContextChipCloseTooltip =>
      isArabic ? 'إزالة السياق' : 'Clear context';

  String get chatContextOpenSourceTooltip =>
      isArabic ? 'فتح المصدر' : 'Open source';

  /// Greeting bubble label — AI disclosure (unchanged medical line stays above).
  String get chatAiAssistantLabel => isArabic
      ? 'سيلوريا · مساعدة بالذكاء الاصطناعي'
      : 'Ciloria · AI assistant';

  String get chatContextFaceScanLabel =>
      isArabic ? 'فحص الوجه' : 'face scan';

  String get chatContextRoutineLabel =>
      isArabic ? 'الروتين' : 'routine';

  String get chatContextSafetyHubLabel =>
      isArabic ? 'مركز سلامة الروتين' : 'routine safety hub';

  String get chatContextDailyTipLabel =>
      isArabic ? 'نصيحة اليوم' : 'daily tip';

  String get chatContextProductFallbackLabel =>
      isArabic ? 'المنتج' : 'this product';

  /// Local greeting fallbacks when the backend omits greeting (old APK/server).
  String chatContextGreetingFallback(String source, String objectName) {
    final name = objectName.trim().isEmpty
        ? chatContextProductFallbackLabel
        : objectName.trim();
    switch (source) {
      case 'product_scan':
        return isArabic
            ? 'شايفة مسح «$name». اسألي عن أي حاجة في المنتج ده.'
            : 'I can see your scan of $name. Ask me anything about this product.';
      case 'face_scan':
        return isArabic
            ? 'عندي ملخص مسح وجهكِ الأخير. تحبي تسألي عن إيه؟'
            : 'I have your latest face-scan summary. What would you like to know?';
      case 'owned_routine':
        return isArabic
            ? 'شايفة الروتين المبني من منتجاتكِ. نبص على إيه؟'
            : 'I can see the routine built from your products. What should we look at?';
      case 'safety_hub':
        return isArabic
            ? 'معاكي في مركز سلامة الروتين. تحبي نراجع إيه؟'
            : "I'm with you on the routine safety hub. What do you want to check?";
      case 'daily_tip':
        return isArabic
            ? 'بخصوص نصيحة اليوم — تحبي نتعمّق في إيه؟'
            : "About today's tip — what would you like to dig into?";
      case 'course':
        return isArabic
            ? 'شايفة كورس العناية بتاعكِ. تحبي تسألي عن الأسبوع ده؟'
            : 'I can see your care course. Want to ask about this week?';
      default:
        return isArabic
            ? 'أهلاً — موجودة لأسئلة العناية ببشرتكِ.'
            : "Hi — I'm here for your skincare questions.";
    }
  }

  List<String> chatSuggestedQuestions(String source) {
    switch (source) {
      case 'owned_routine':
        return isArabic
            ? const [
                'إيه المنتجات الناقصة في روتيني؟',
                'إزاي أنظّم خطوات الروتين لو بشرتي بتلمع؟',
                'أنقص خطوة بالليل ولا أزوّد مرطب؟',
              ]
            : const [
                'What products am I missing in my routine?',
                'How should I order these routine steps if I’m oily?',
                'Drop a night step or add more moisturizer?',
              ];
      case 'face_scan':
        return isArabic
            ? const [
                'إيه أول حاجة أركّز عليها من نتيجة الفحص؟',
                'روتين خفيف للحبوب من غير ما أجفّف بشرتي؟',
                'إمتى أكرر فحص الوجه؟',
              ]
            : const [
                'What’s the first thing to focus on from this scan?',
                'Gentle acne routine without over-drying?',
                'When should I repeat a face scan?',
              ];
      case 'product_scan':
        return isArabic
            ? const [
                'ينفع المنتج ده مع نوع بشرتي؟',
                'أحطه الصبح ولا بالليل؟',
                'لو مش مناسب، إيه أدور عليه في منتج ألطف؟',
              ]
            : const [
                'Is this product okay for my skin type?',
                'Morning or night use?',
                "If it's not a fit, what should I look for in a gentler product?",
              ];
      case 'daily_tip':
        return isArabic
            ? const [
                'وضّحيلي نصيحة اليوم أكتر',
                'أطبّق النصيحة إزاي في روتيني؟',
                'لو بشرتي حساسة، أعدّل إيه؟',
              ]
            : const [
                'Explain today’s tip a bit more',
                'How do I apply this tip in my routine?',
                'If my skin is sensitive, what should I tweak?',
              ];
      case 'safety_hub':
        return isArabic
            ? const [
                'حالة المركز معناها إيه؟',
                'قولي عن المكونات المشتبه فيها.',
                'فيه نصائح استخدام ألتزم بيها؟',
              ]
            : const [
                'What does my hub status mean?',
                'Tell me about my suspect ingredients.',
                'Any usage tips I should follow?',
              ];
      case 'course':
        return isArabic
            ? const [
                'خطة هذا الأسبوع إيه؟',
                'إزاي أطبّق أهداف الكورس في روتيني؟',
                'إمتى أعمل مسح وجه تاني؟',
              ]
            : const [
                "What's this week's outline?",
                'How do I apply course goals in my routine?',
                'When should I re-scan my face?',
              ];
      default:
        return isArabic
            ? const [
                'إيه أفضل مرطب خفيف لبشرتي؟',
                'واقي الشمس لازم كل يوم؟',
                'أعمل إيه لو بشرتي بتلمع قبل الدورة؟',
              ]
            : const [
                'What’s a light moisturizer for my skin?',
                'Do I need sunscreen every day?',
                'What if my skin gets oilier before my period?',
              ];
    }
  }

  // ── Points & rewards (PROMPT 29) ────────────────────────────────────
  String get myPointsTitle => isArabic ? 'نقاطي' : 'My points';
  String get rewardsTitle => isArabic ? 'المكافآت' : 'Rewards';
  String get pointsUnit => isArabic ? 'نقطة' : 'pts';
  String get pointsRetry => isArabic ? 'حاولي تاني' : 'Try again';
  String get pointsUnavailable => isArabic
      ? 'النقاط لسه مش جاهزة على السيرفر ده'
      : 'Points aren’t ready on this server yet';
  String get pointsLoadError =>
      isArabic ? 'تعذّر تحميل النقاط' : 'Couldn’t load points';
  String pointsLevel(int level) =>
      isArabic ? 'المستوى $level' : 'Level $level';
  String get pointsMaxLevel =>
      isArabic ? 'وصلتي لأعلى مستوى' : 'You’ve reached the top level';
  String pointsProgressRemaining(int remaining) => isArabic
      ? 'باقي $remaining نقطة للمستوى الجاي'
      : '$remaining pts to the next level';
  String pointsProgressSemantics(int remaining) => isArabic
      ? 'تقدم المستوى، باقي $remaining نقطة'
      : 'Level progress, $remaining pts remaining';
  String pointsStreakTitle(int days) =>
      isArabic ? 'سلسلتك $days يوم' : 'Your streak: $days days';
  String get pointsStreakStart => isArabic
      ? 'ابدئي سلسلتك النهارده بأي روتين'
      : 'Start your streak today with any routine';
  String get pointsStreakGrace => isArabic
      ? 'عندك يوم راحة الأسبوع ده، لو فاتك يوم السلسلة مش هتتكسر'
      : 'You have a grace day this week — missing one day won’t break your streak';
  String get pointsMissionsToday =>
      isArabic ? 'مهام النهارده' : 'Today’s missions';
  String get pointsWeekGoal => isArabic ? 'هدف الأسبوع' : 'Weekly goal';
  String pointsWeekProgress(int done, int goal) => isArabic
      ? '$done من $goal أيام روتين الأسبوع ده'
      : '$done of $goal routine days this week';
  String get pointsRecentActivity =>
      isArabic ? 'آخر نشاط' : 'Recent activity';
  String get pointsNoActivity =>
      isArabic ? 'لسه مفيش نشاط' : 'No activity yet';
  String get pointsGenericLabel => isArabic ? 'نقاط' : 'Points';
  String get pointsRoutineLabel => isArabic ? 'روتين' : 'Routine';
  String get rewardsPreparing =>
      isArabic ? 'المكافآت لسه بتتجهز' : 'Rewards are still being prepared';
  String get rewardsComingSoonBody =>
      isArabic ? 'هنضيف المكافآت دي قريبًا' : 'We’ll add these rewards soon';
  String get rewardsStillPreparingSnack =>
      isArabic ? 'المكافآت دي لسه بتتجهز' : 'These rewards aren’t ready yet';
  String get pointsNoCashValue => isArabic
      ? 'النقاط للاستخدام جوه التطبيق وملهاش قيمة نقدية.'
      : 'Points are for in-app use only and have no cash value.';

  /// Map legacy Arabic catalog titles to stable codes (PROMPT 45).
  static String? rewardCodeForArabicTitle(String title) {
    switch (title.trim()) {
      case 'كوبون خصم':
        return 'discount_coupon';
      case 'هدية للعناية بالبشرة':
        return 'skincare_gift';
      case 'كود خصم حصري':
        return 'exclusive_promo_code';
      case 'مفاجأة':
        return 'surprise';
      default:
        return null;
    }
  }

  /// Stable reward codes → UI copy (never render raw server display text in EN).
  String rewardTitleForCode(String code, {String? fallbackType}) {
    switch (code) {
      case 'discount_coupon':
        return isArabic ? 'كوبون خصم' : 'Discount coupon';
      case 'skincare_gift':
        return isArabic ? 'هدية للعناية بالبشرة' : 'Skincare gift';
      case 'exclusive_promo_code':
        return isArabic ? 'كود خصم حصري' : 'Exclusive promo code';
      case 'surprise':
        return isArabic ? 'مفاجأة' : 'Surprise';
      default:
        switch ((fallbackType ?? '').toLowerCase()) {
          case 'product':
            return isArabic ? 'هدية للعناية بالبشرة' : 'Skincare gift';
          case 'code':
            return isArabic ? 'كود خصم حصري' : 'Exclusive promo code';
          case 'coupon':
          default:
            return isArabic ? 'كوبون خصم' : 'Discount coupon';
        }
    }
  }

  String rewardDescriptionForCode(String code) {
    // Coming-soon catalog: one shared body; codes keep titles distinct.
    return rewardsComingSoonBody;
  }
  String pointsChipSemantics(int spendable, int streak) => isArabic
      ? 'رصيدك $spendable نقطة، وسلسلتك $streak يوم'
      : 'Your balance is $spendable pts, streak $streak days';
  String pointsEarnSnack(int pts, String label) =>
      isArabic ? '+$pts نقطة · $label' : '+$pts pts · $label';
  String pointsStreakMilestoneSnack(int days) =>
      isArabic ? 'مبروك! سلسلة $days أيام' : 'Congrats! $days-day streak';

  String pointsMissionLabel(String eventType) {
    switch (eventType) {
      case 'app_open':
        return isArabic ? 'افتحي التطبيق' : 'Open the app';
      case 'routine_morning':
        return isArabic ? 'روتين الصبح' : 'Morning routine';
      case 'routine_evening':
        return isArabic ? 'روتين الليل' : 'Evening routine';
      case 'scan_daily':
        return isArabic ? 'سكان النهارده' : 'Today’s scan';
      case 'routine_both_bonus':
        return isArabic ? 'اكتمل يومك' : 'Day complete';
      default:
        return pointsGenericLabel;
    }
  }

  String pointsLedgerLabel(String eventType) {
    if (eventType.startsWith('streak_')) {
      final n = eventType.substring('streak_'.length);
      return isArabic ? 'سلسلة $n أيام' : '$n-day streak';
    }
    switch (eventType) {
      case 'app_open':
        return isArabic ? 'فتحتي التطبيق' : 'Opened the app';
      case 'routine_morning':
        return isArabic ? 'روتين الصبح' : 'Morning routine';
      case 'routine_evening':
        return isArabic ? 'روتين الليل' : 'Evening routine';
      case 'routine_both_bonus':
        return isArabic ? 'اكتمل يومك' : 'Day complete';
      case 'scan_daily':
        return isArabic ? 'سكان النهارده' : 'Today’s scan';
      case 'first_scan':
        return isArabic ? 'أول سكان' : 'First scan';
      case 'profile_complete':
        return isArabic ? 'إكمال الملف' : 'Profile complete';
      case 'email_verified':
        return isArabic ? 'تأكيد الإيميل' : 'Email verified';
      case 'first_routine':
        return isArabic ? 'أول روتين' : 'First routine';
      case 'weekly_routine_goal':
        return isArabic ? 'هدف الأسبوع' : 'Weekly goal';
      default:
        return pointsGenericLabel;
    }
  }

  String pointsRelativeDay(String dayKey, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today =
        '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
    final y = n.subtract(const Duration(days: 1));
    final yesterday =
        '${y.year.toString().padLeft(4, '0')}-${y.month.toString().padLeft(2, '0')}-${y.day.toString().padLeft(2, '0')}';
    if (dayKey == today) return isArabic ? 'النهارده' : 'Today';
    if (dayKey == yesterday) return isArabic ? 'إمبارح' : 'Yesterday';
    return dayKey;
  }

  // Weather tip-card action hints
  String get weatherActionReapplySunscreen =>
      isArabic ? 'أعيدي وضع واقي الشمس' : 'Reapply sunscreen';
  String get weatherActionRicherMoisturizer =>
      isArabic ? 'مرطب أغنى شوية' : 'Use a richer moisturizer';
  String get weatherActionLighterTextures =>
      isArabic ? 'قوامات أخف' : 'Prefer lighter textures';
  String get weatherActionLightHydration =>
      isArabic ? 'ترطيب خفيف وتهوية' : 'Light hydration + breathable layers';
  String get weatherActionUsualRoutine =>
      isArabic ? 'روتينك العادي يكفي' : 'Your usual routine is fine';

  // Skin possessives / clinic search
  String get skinPossessiveFallback => isArabic ? 'عندك' : 'your';
  String get clinicMapsSearchQuery =>
      isArabic ? 'عيادات جلدية قريبة' : 'dermatology clinics near me';

  // Notifications
  String get notifMorningTitle =>
      isArabic ? 'روتين الصباح ☀️' : 'Morning routine ☀️';
  String get notifEveningTitle =>
      isArabic ? 'روتين المساء 🌙' : 'Evening routine 🌙';
  String notifMorningBody({required String greeting}) => isArabic
      ? '$greeting 💕 وقت روتين الصباح مع سيلوريا — خلي بالك ببشرتك وابدأي بخطوة لطيفة.'
      : '$greeting 💕 Time for your Ciloria morning routine — a gentle start for glowing skin.';
  String notifEveningBody({required String greeting}) => isArabic
      ? '$greeting 🌙 خلّي بشرتك ترتاح وتتجدد مع روتين المساء من سيلوريا.'
      : '$greeting 🌙 Let your skin rest and renew with Ciloria’s nighttime routine.';
  String notifMorningGreeting(String name) => name.trim().isEmpty
      ? (isArabic ? 'صباح الخير' : 'Good morning')
      : (isArabic ? 'صباح الخير يا ${name.trim()}' : 'Good morning, ${name.trim()}');
  String notifEveningGreeting(String name) => name.trim().isEmpty
      ? (isArabic ? 'مساء الهدوء' : 'Evening calm')
      : (isArabic
          ? 'مساء الهدوء يا ${name.trim()}'
          : 'Evening calm, ${name.trim()}');
  String get notifDailyTipTitle =>
      isArabic ? 'نصيحة سيلوريا اليومية 💡' : 'Ciloria daily tip 💡';
  String get notifDailyTipFallbackBody => isArabic
      ? 'نصيحتكِ اليومية من سيلوريا جاهزة — افتحي التطبيق لمعرفة ما يناسب بشرتكِ اليوم ✨'
      : 'Your Ciloria daily tip is ready — open the app to see what suits your skin today ✨';
  String get notifCourseTitle =>
      isArabic ? 'متابعة كورس البشرة 🪞' : 'Skin course check-in 🪞';
  String get notifCourseBody => isArabic
      ? 'كمّلي كورسكِ العلاجي — صوّري وجهكِ النهاردة عشان نتابع التطور ✨'
      : 'Continue your skin course — take today’s photo so we can track progress ✨';
  String get notifBirthdayTitle =>
      isArabic ? 'عيد ميلاد سعيد 🎂✨' : 'Happy Birthday 🎂✨';
  String notifBirthdayBody(String name) => name.trim().isEmpty
      ? (isArabic
          ? 'كل سنة وأنتِ أجمل 💕 بشرتك تستاهل احتفال لطيف مع سيلوريا 🌸🎉'
          : 'Wishing you a lovely day 💕 Your skin deserves a gentle Ciloria celebration 🌸🎉')
      : (isArabic
          ? 'كل سنة وأنتِ أجمل يا ${name.trim()} 💕 بشرتك تستاهل احتفال لطيف مع سيلوريا 🌸🎉'
          : 'Happy birthday, ${name.trim()} 💕 Your skin deserves a gentle Ciloria celebration 🌸🎉');

  String get conflictGuidanceFooter => isArabic
      ? 'دي نصيحة عامة، ومش بديل لرأي دكتور الجلدية.'
      : 'This is general guidance, not a substitute for a dermatologist.';

  String skinTypeResultBlurb({
    required String skinType,
    required String sensitivityLevel,
  }) {
    final type = skinType.toLowerCase();
    final sens = sensitivityLevel.toLowerCase();
    final typeLine = switch (type) {
      'oily' => isArabic
          ? 'بشرتكِ أقرب للدهنية — بتلمع بسهولة وبتحتاجي توازني الرطوبة من غير ما تثقّليها.'
          : 'Your skin leans oily — it shines easily and needs light balance without heaviness.',
      'dry' => isArabic
          ? 'بشرتكِ أقرب للجافة — محتاجة ترطيب لطيف ومستمر عشان تفضل مرتاحة ومش شدّانة.'
          : 'Your skin leans dry — it loves gentle, steady moisture so it stays soft, not tight.',
      'combination' => isArabic
          ? 'بشرتكِ مختلطة — منطقة الـ T بتلمع شوية والخدود بتحتاجوا ترطيب مختلف.'
          : 'Your skin is combination — the T-zone gets oilier while the cheeks need different care.',
      'normal' => isArabic
          ? 'بشرتكِ متوازنة وعادية — ده أساس حلو، خلّينا نحافظ عليه بروتين بسيط ومنتجات لطيفة.'
          : 'Your skin looks balanced — a simple routine will help keep that calm glow.',
      _ => isArabic
          ? 'خلّينا نراقب بشرتكِ سوا ونختار اللي يناسبها بهدوء.'
          : 'We’ll keep learning your skin together with soft, practical care.',
    };
    final sensLine = switch (sens) {
      'high' => isArabic
          ? ' وكمان حساسيتها عالية شوية، فهنفضّل المكونات الهادية ونجرّب الجديد بحذر.'
          : ' Sensitivity also looks higher, so we’ll prefer calming formulas and introduce new products carefully.',
      'medium' => isArabic
          ? ' وحساسيتها متوسطة — يعني ممكن تتهيج أحيانًا، فهنمشي خطوة خطوة.'
          : ' Sensitivity looks moderate — irritation can show up sometimes, so we’ll go step by step.',
      'low' => isArabic
          ? ' وحساسيتها منخفضة، فبتتحمّل منتجات أكتر من غير ما تتهيج بسهولة.'
          : ' Sensitivity looks low, so your skin usually handles more products without reacting quickly.',
      _ => '',
    };
    return isArabic ? 'يا قمر، $typeLine$sensLine' : '$typeLine$sensLine';
  }

  String skinAgeSupportMessage({
    required int estimatedSkinAge,
    required int? chronologicalAge,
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
      if (yearsYounger <= 0) {
        return isArabic
            ? 'بشرتك بتبان بنفس نضارة عمرك الحقيقي! استمري على كده 🌸'
            : 'Your skin looks as youthful as your age — keep it up 🌸';
      }
      return isArabic
          ? 'بشرتك بتبان أصغر من عمرك الحقيقي بـ$yearsYounger سنين! استمري على كده 🌸'
          : 'Your skin looks younger than your age by $yearsYounger years! Keep it up 🌸';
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
}

class _AppLocalizationsDelegate

    extends LocalizationsDelegate<AppLocalizations> {

  const _AppLocalizationsDelegate();

  @override

  bool isSupported(Locale locale) => true;

  @override

  Future<AppLocalizations> load(Locale locale) async {
    // Any locale other than Arabic falls back to English copy.
    if (locale.languageCode == 'ar') {
      return AppLocalizations(const Locale('ar'));
    }
    return AppLocalizations(const Locale('en'));
  }

  @override

  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) =>

      false;

}

extension AppLocalizationsContext on BuildContext {

  AppLocalizations get l10n => AppLocalizations.of(this);

}

