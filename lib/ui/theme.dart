import 'package:flutter/material.dart';

/// Pre–29 Jul palette (Sera era): soft blush + muted sage on off-white.
/// Token names keep later call sites compiling; values match ~Jul 20–28.
abstract final class SeraColors {
  // ── Canonical (mapped to classic Sera) ──────────────────────────────
  static const primaryPink = Color(0xFFE8B4BC);
  static const lightPink = Color(0xFFF5E4E8);
  /// Sage sampled from the Ciloria silhouette mark (darkened for AA text/buttons).
  static const sageGreen = Color(0xFF6A7763);
  static const darkSage = Color(0xFF677A5C);
  static const cream = Color(0xFFFDFCFB);
  static const textBody = Color(0xFF3A3336);

  /// Splash / native launch — classic blush (pre–Jul 30). Soft fill only.
  static const splashBackground = primaryPink;
  static const creamDark = Color(0xFFF7F3F1);
  static const creamBlush = lightPink;
  static const creamSage = sageGreenLight;
  /// Accent text/icons on cream (not soft fill).
  static const warmOrange = Color(0xFF8C6D66);

  // ── Derived / semantic ──────────────────────────────────────────────
  /// Secondary body copy — ≥4.5:1 on cream / lightPink / white / phase accents.
  static const textSecondary = Color(0xFF706669);
  static const surfaceWhite = Color(0xFFFFFFFF);
  static const inputFill = Color(0xFFF7F3F1);
  static const onPrimary = Color(0xFFFFFFFF);

  static const sageGreenLight = Color(0xFFE8EFE3);

  static const safeGreen = Color(0xFF597651);
  static const safeGreenBg = Color(0xFFEEF4EA);
  static const safeGreenBorder = Color(0xFFB8CDB0);

  static const warningRed = Color(0xFFC48A8A);
  static const warningRedBg = Color(0xFFFAF0F0);
  static const warningRedBorder = Color(0xFFE0B8B8);
  static const warningRedText = Color(0xFF9E5A5A);

  static const warningAmberBg = Color(0xFFFFF6EB);
  static const warningAmberBorder = Color(0xFFE8C49A);
  static const warningAmberText = Color(0xFF9B6631);

  static const userBubble = Color(0xFFF3E0E5);
  static const aiBubble = Color(0xFFF2F4F0);

  static const morningAccent = Color(0xFFF5EDD8);
  static const nightAccent = Color(0xFFE3EBE0);

  static const vipGold = Color(0xFF877153);
  static const vipGoldDeep = Color(0xFF8B6E4B);
  static const vipGoldSoft = Color(0xFFFFF8F2);
  /// Brand gold for routine checkmarks (alias of [vipGold]; ≥3:1 on cream).
  static const ciloriaGold = vipGold;

  // ── Legacy aliases ──────────────────────────────────────────────────
  static const blushPink = primaryPink;
  /// Primary actions + readable pink text (≥4.5:1 white-on / cream-on).
  static const blushPinkDeep = Color(0xFF815F68);
  static const blushPinkLight = lightPink;
  static const sageGreenDeep = darkSage;
  static const offWhite = cream;
  static const textPrimary = textBody;

  // ── Spacing ─────────────────────────────────────────────────────────
  static const spacingSm = 12.0;
  static const spacingMd = 20.0;
  static const spacingLg = 28.0;
  static const spacingXl = 36.0;

  static const cardPadding = EdgeInsets.all(spacingMd);

  // ── Radii (pre Design System — softer, not stadium) ─────────────────
  static const radiusSm = 14.0;
  static const radiusMd = 18.0;
  static const radiusLg = 24.0;
  static const radiusCard = radiusMd;
  static const radiusButton = radiusSm;

  // ── Shadows ─────────────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: primaryPink.withValues(alpha: 0.12),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: primaryPink.withValues(alpha: 0.12),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: blushPinkDeep.withValues(alpha: 0.28),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      ];
}

/// Shared box decorations for cards / soft surfaces.
abstract final class CiloriaDecor {
  static BorderRadius get cardRadius =>
      BorderRadius.circular(SeraColors.radiusCard);

  static BoxDecoration card({
    Color? color,
    BorderRadius? borderRadius,
    Border? border,
    List<BoxShadow>? boxShadow,
    Gradient? gradient,
  }) {
    return BoxDecoration(
      color: gradient == null ? (color ?? SeraColors.surfaceWhite) : null,
      gradient: gradient,
      borderRadius: borderRadius ?? cardRadius,
      border: border,
      boxShadow: boxShadow ?? SeraColors.cardShadow,
    );
  }

  static BoxDecoration softFill({
    Color? color,
    BorderRadius? borderRadius,
  }) {
    return BoxDecoration(
      color: color ?? SeraColors.lightPink.withValues(alpha: 0.55),
      borderRadius: borderRadius ?? cardRadius,
    );
  }
}

@immutable
class SeraThemeExtension extends ThemeExtension<SeraThemeExtension> {
  const SeraThemeExtension({
    required this.cardFill,
    required this.safeGreen,
    required this.safeGreenBg,
    required this.safeGreenBorder,
    required this.warningRed,
    required this.warningRedBg,
    required this.warningRedBorder,
    required this.warningRedText,
    required this.userBubble,
    required this.aiBubble,
    required this.morningAccent,
    required this.nightAccent,
  });

  final Color cardFill;
  final Color safeGreen;
  final Color safeGreenBg;
  final Color safeGreenBorder;
  final Color warningRed;
  final Color warningRedBg;
  final Color warningRedBorder;
  final Color warningRedText;
  final Color userBubble;
  final Color aiBubble;
  final Color morningAccent;
  final Color nightAccent;

  static const light = SeraThemeExtension(
    cardFill: SeraColors.blushPinkLight,
    safeGreen: SeraColors.safeGreen,
    safeGreenBg: SeraColors.safeGreenBg,
    safeGreenBorder: SeraColors.safeGreenBorder,
    warningRed: SeraColors.warningRed,
    warningRedBg: SeraColors.warningRedBg,
    warningRedBorder: SeraColors.warningRedBorder,
    warningRedText: SeraColors.warningRedText,
    userBubble: SeraColors.userBubble,
    aiBubble: SeraColors.aiBubble,
    morningAccent: SeraColors.morningAccent,
    nightAccent: SeraColors.nightAccent,
  );

  @override
  SeraThemeExtension copyWith({
    Color? cardFill,
    Color? safeGreen,
    Color? safeGreenBg,
    Color? safeGreenBorder,
    Color? warningRed,
    Color? warningRedBg,
    Color? warningRedBorder,
    Color? warningRedText,
    Color? userBubble,
    Color? aiBubble,
    Color? morningAccent,
    Color? nightAccent,
  }) {
    return SeraThemeExtension(
      cardFill: cardFill ?? this.cardFill,
      safeGreen: safeGreen ?? this.safeGreen,
      safeGreenBg: safeGreenBg ?? this.safeGreenBg,
      safeGreenBorder: safeGreenBorder ?? this.safeGreenBorder,
      warningRed: warningRed ?? this.warningRed,
      warningRedBg: warningRedBg ?? this.warningRedBg,
      warningRedBorder: warningRedBorder ?? this.warningRedBorder,
      warningRedText: warningRedText ?? this.warningRedText,
      userBubble: userBubble ?? this.userBubble,
      aiBubble: aiBubble ?? this.aiBubble,
      morningAccent: morningAccent ?? this.morningAccent,
      nightAccent: nightAccent ?? this.nightAccent,
    );
  }

  @override
  SeraThemeExtension lerp(SeraThemeExtension? other, double t) {
    if (other is! SeraThemeExtension) {
      return this;
    }
    return SeraThemeExtension(
      cardFill: Color.lerp(cardFill, other.cardFill, t)!,
      safeGreen: Color.lerp(safeGreen, other.safeGreen, t)!,
      safeGreenBg: Color.lerp(safeGreenBg, other.safeGreenBg, t)!,
      safeGreenBorder: Color.lerp(safeGreenBorder, other.safeGreenBorder, t)!,
      warningRed: Color.lerp(warningRed, other.warningRed, t)!,
      warningRedBg: Color.lerp(warningRedBg, other.warningRedBg, t)!,
      warningRedBorder: Color.lerp(warningRedBorder, other.warningRedBorder, t)!,
      warningRedText: Color.lerp(warningRedText, other.warningRedText, t)!,
      userBubble: Color.lerp(userBubble, other.userBubble, t)!,
      aiBubble: Color.lerp(aiBubble, other.aiBubble, t)!,
      morningAccent: Color.lerp(morningAccent, other.morningAccent, t)!,
      nightAccent: Color.lerp(nightAccent, other.nightAccent, t)!,
    );
  }
}

extension SeraThemeContext on BuildContext {
  SeraThemeExtension get sera =>
      Theme.of(this).extension<SeraThemeExtension>()!;

  SeraThemeExtension get ciloria => sera;
}

abstract final class SeraTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary: SeraColors.blushPinkDeep,
      onPrimary: SeraColors.onPrimary,
      primaryContainer: SeraColors.blushPinkLight,
      onPrimaryContainer: SeraColors.textPrimary,
      secondary: SeraColors.sageGreen,
      onSecondary: SeraColors.onPrimary,
      secondaryContainer: SeraColors.sageGreenLight,
      onSecondaryContainer: SeraColors.sageGreenDeep,
      surface: SeraColors.surfaceWhite,
      onSurface: SeraColors.textPrimary,
      onSurfaceVariant: SeraColors.textSecondary,
      error: SeraColors.warningRedText,
      onError: SeraColors.onPrimary,
      errorContainer: SeraColors.warningRedBg,
      onErrorContainer: SeraColors.warningRedText,
    );

    final softRect = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SeraColors.radiusSm),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'NotoSansArabic',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: SeraColors.offWhite,
      extensions: const [SeraThemeExtension.light],
      appBarTheme: const AppBarTheme(
        backgroundColor: SeraColors.offWhite,
        foregroundColor: SeraColors.blushPinkDeep,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'NotoSansArabic',
          color: SeraColors.blushPinkDeep,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontWeight: FontWeight.bold,
          color: SeraColors.textPrimary,
        ),
        titleLarge: TextStyle(
          fontWeight: FontWeight.bold,
          color: SeraColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontWeight: FontWeight.w600,
          color: SeraColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          color: SeraColors.textPrimary,
          height: 1.5,
        ),
        bodySmall: TextStyle(
          color: SeraColors.textSecondary,
          height: 1.4,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SeraColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: SeraColors.spacingMd,
          vertical: SeraColors.spacingSm + 2,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          borderSide: const BorderSide(
            color: SeraColors.blushPink,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          borderSide: const BorderSide(
            color: SeraColors.warningRedBorder,
          ),
        ),
        labelStyle: const TextStyle(color: SeraColors.textSecondary),
        hintStyle: const TextStyle(color: SeraColors.textSecondary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: SeraColors.blushPinkDeep,
          foregroundColor: SeraColors.onPrimary,
          elevation: 2,
          shadowColor: SeraColors.blushPinkDeep.withValues(alpha: 0.35),
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: SeraColors.spacingLg,
            vertical: SeraColors.spacingSm + 2,
          ),
          shape: softRect,
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SeraColors.blushPinkDeep,
          foregroundColor: SeraColors.onPrimary,
          elevation: 2,
          shadowColor: SeraColors.blushPinkDeep.withValues(alpha: 0.3),
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: SeraColors.spacingLg,
            vertical: SeraColors.spacingSm + 2,
          ),
          shape: softRect,
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SeraColors.blushPinkDeep,
          side: BorderSide(
            color: SeraColors.blushPink.withValues(alpha: 0.6),
          ),
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(
            horizontal: SeraColors.spacingMd,
            vertical: SeraColors.spacingSm + 2,
          ),
          shape: softRect,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: SeraColors.blushPinkDeep,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: SeraColors.sageGreenDeep,
        foregroundColor: SeraColors.onPrimary,
        elevation: 4,
        extendedPadding: EdgeInsets.symmetric(horizontal: SeraColors.spacingMd),
      ),
      cardTheme: CardThemeData(
        color: SeraColors.surfaceWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SeraColors.radiusMd),
        ),
        shadowColor: SeraColors.blushPink.withValues(alpha: 0.12),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: SeraColors.textPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: SeraColors.blushPinkDeep,
      ),
      dividerTheme: DividerThemeData(
        color: SeraColors.blushPink.withValues(alpha: 0.2),
        thickness: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SeraColors.blushPinkLight,
        selectedColor: SeraColors.blushPink,
        labelStyle: const TextStyle(color: SeraColors.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SeraColors.radiusSm),
          side: BorderSide(
            color: SeraColors.blushPink.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}
