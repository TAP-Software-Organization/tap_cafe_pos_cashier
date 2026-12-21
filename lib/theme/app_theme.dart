import 'package:flutter/material.dart';

import '../utils/style.dart';

/// Application-wide Material [ThemeData] definitions.
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    // The brand red, the same one the app icon is painted in.
    const brandRed = Color(0xFFFF352B);
    const lightBackground = Color(0xFFF2F2F2);
    const cardBackground = Colors.white;
    const textPrimary = Color(0xFF212121);
    const textSecondary = Color(0xFF757575);
    const surfaceVariant = Color(0xFFF0F0F0);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'InterDisplay',
      colorScheme: const ColorScheme.light(
        primary: brandRed,
        secondary: Color(0xFFFF6B35),
        surface: cardBackground,
        error: Color(0xFFD32F2F),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimary,
        surfaceContainerHighest: surfaceVariant,
      ),
      scaffoldBackgroundColor: lightBackground,
      // На кассе под Windows экраны сменяются сразу. Обычный переход
      // масштабирует два полных экрана несколько кадров подряд — самое тяжёлое,
      // что касса рисует, и на старом компьютере он шёл рывками.
      pageTransitionsTheme: const PageTransitionsTheme(
        // Остальные платформы не названы — у них остаётся переход Flutter.
        builders: {TargetPlatform.windows: _InstantPageTransitions()},
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: cardBackground,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brandRed,
          foregroundColor: Colors.white,
          elevation: 2,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brandRed,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brandRed,
          side: const BorderSide(color: brandRed, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: brandRed, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      iconTheme: const IconThemeData(color: textSecondary, size: 24),
      textTheme: TextTheme(
        displayLarge: AppStyle.h1Bold.copyWith(color: textPrimary),
        displayMedium: AppStyle.h2Bold.copyWith(color: textPrimary),
        displaySmall: AppStyle.h3Bold.copyWith(color: textPrimary),
        headlineLarge: AppStyle.h3Semibold.copyWith(color: textPrimary),
        headlineMedium: AppStyle.h4Semibold.copyWith(color: textPrimary),
        headlineSmall: AppStyle.h5Semibold.copyWith(color: textPrimary),
        titleLarge: AppStyle.h5Semibold.copyWith(color: textPrimary),
        titleMedium: AppStyle.b1Medium.copyWith(color: textPrimary),
        titleSmall: AppStyle.b2Medium.copyWith(color: textPrimary),
        bodyLarge: AppStyle.b1Regular.copyWith(color: textPrimary),
        bodyMedium: AppStyle.b2Regular.copyWith(color: textPrimary),
        bodySmall: AppStyle.b3Regular.copyWith(color: textSecondary),
        labelLarge: AppStyle.b2Medium.copyWith(color: textPrimary),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.grey.shade300,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: brandRed,
        checkmarkColor: Colors.white,
        // Подпись выбранного чипа светлеет вместе с галочкой: на красном
        // фоне чёрные буквы (Расул, 15 дек 2026) читаются хуже галочки,
        // которая рядом с ними уже белая.
        labelStyle: TextStyle(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : textPrimary,
          ),
        ),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

class _InstantPageTransitions extends PageTransitionsBuilder {
  const _InstantPageTransitions();

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}
