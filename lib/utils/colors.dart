import 'package:flutter/material.dart';

class AppColors {
  // Base colors
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);

  // Primitive - Primary
  static const primary50 = Color(0xFFFFF7E6);
  static const primary100 = Color(0xFFFFE8BF);
  static const primary200 = Color(0xFFFFD48A);
  static const primary300 = Color(0xFFFFC14D);
  static const primary400 = Color(0xFFFFBF38);
  static const primary500 = Color(0xFFF5AE3B);
  static const primary600 = Color(0xFFE89B28);
  static const primary700 = Color(0xFFD98816);
  static const primary800 = Color(0xFFB56F10);
  static const primary900 = Color(0xFF8F5508);

  // Primitive - Grayscale
  static const grayscale50 = Color(0xFFFAFAFA);
  static const grayscale100 = Color(0xFFF2F2F2);
  static const grayscale200 = Color(0xFFEEEEEE);
  static const grayscale300 = Color(0xFFE6E6E6);
  static const grayscale400 = Color(0xFFBDBDBD);
  static const grayscale500 = Color(0xFF9E9E9E);
  static const grayscale600 = Color(0xFF6B6B6B);
  static const grayscale700 = Color(0xFF424242);
  static const grayscale800 = Color(0xFF323232);
  static const grayscale900 = Color(0xFF1E1E1E);

  // Primitive - Success
  static const success50 = Color(0xFFE8F5E9);
  static const success100 = Color(0xFFC8E6C9);
  static const success200 = Color(0xFFA5D6A7);
  static const success300 = Color(0xFF81C784);
  static const success400 = Color(0xFF66BB6A);
  static const success500 = Color(0xFF4CAF50);
  static const success600 = Color(0xFF43A047);
  static const success700 = Color(0xFF388E3C);
  static const success800 = Color(0xFF2E7D32);
  static const success900 = Color(0xFF1B5E20);

  // Primitive - Error
  static const error50 = Color(0xFFFDECEA);
  static const error100 = Color(0xFFF9CFCB);
  static const error200 = Color(0xFFF4A9A3);
  static const error300 = Color(0xFFEF7E75);
  static const error400 = Color(0xFFEB5A4F);
  static const error500 = Color(0xFFE53935);
  static const error600 = Color(0xFFD32F2F);
  static const error700 = Color(0xFFC62828);
  static const error800 = Color(0xFFB71C1C);
  static const error900 = Color(0xFF7F0000);

  // Primitive - Warning
  static const warning50 = Color(0xFFFFF8E1);
  static const warning100 = Color(0xFFFFECB3);
  static const warning200 = Color(0xFFFFE082);
  static const warning300 = Color(0xFFFFD54F);
  static const warning400 = Color(0xFFFFCA28);
  static const warning500 = Color(0xFFFFB300);
  static const warning600 = Color(0xFFFFA000);
  static const warning700 = Color(0xFFFF8F00);
  static const warning800 = Color(0xFFFF6F00);
  static const warning900 = Color(0xFFE65100);

  // Semantic - Text
  static const textPrimary = Color(0xFF1E1E1E);
  static const textSecondary = Color(0xFF424242);
  static const textTertiary = Color(0xFF9E9E9E);
  static const textDisabled = Color(0xFFE6E6E6);
  static const textInverse = Color(0xFFFFFFFF);
  static const textBrand = Color(0xFFF5AE3B);
  static const textSuccess = Color(0xFF4CAF50);
  static const textError = Color(0xFFE53935);
  static const textWarning = Color(0xFFFFB300);
  static const textOnBrand = Color(0xFF1E1E1E);
  static const textOnAccent = Color(0xFFFFFFFF);

  // Semantic - Foreground
  static const foregroundPrimary = Color(0xFF1E1E1E);
  static const foregroundSecondary = Color(0xFF424242);
  static const foregroundTertiary = Color(0xFF9E9E9E);
  static const foregroundDisabled = Color(0xFFE6E6E6);
  static const foregroundInverse = Color(0xFFFFFFFF);
  static const foregroundBrand = Color(0xFFF5AE3B);
  static const foregroundSuccess = Color(0xFF4CAF50);
  static const foregroundError = Color(0xFFE53935);
  static const foregroundWarning = Color(0xFFFFB300);
  static const foregroundOnBrand = Color(0xFF1E1E1E);
  static const foregroundOnAccent = Color(0xFFFFFFFF);

  // Semantic - Border
  static const borderDefault = Color(0xFFEEEEEE);
  static const borderSubtle = Color(0xFFF2F2F2);
  static const borderStrong = Color(0xFFE6E6E6);
  static const borderFocus = Color(0xFFF5AE3B);
  static const borderSuccess = Color(0xFF4CAF50);
  static const borderError = Color(0xFFE53935);
  static const borderWarning = Color(0xFFFFB300);

  // Semantic - Background
  static const backgroundDefault = Color(0xFFF2F2F2);
  static const backgroundSecondary = Color(0xFFFAFAFA);
  static const backgroundTertiary = Color(0xFFFFFFFF);
  static const backgroundInverse = Color(0xFF1E1E1E);
  static const backgroundBrand = Color(0xFFF5AE3B);
  static const backgroundBrandHover = Color(0xFFFFBF38);
  static const backgroundBrandSoft = Color(0xFFFFF7E6);
  static const backgroundSuccess = Color(0xFF4CAF50);
  static const backgroundSuccessSoft = Color(0xFFE8F5E9);
  static const backgroundError = Color(0xFFE53935);
  static const backgroundErrorSoft = Color(0xFFFDECEA);
  static const backgroundWarning = Color(0xFFFFB300);
  static const backgroundWarningSoft = Color(0xFFFFF8E1);

  // Legacy compatibility (keeping old names for backward compatibility)
  static const primary = primary400; // #FFBF38
  static const primaryShadow = primary700; // #D98816
  static const secondaryShadow = backgroundSecondary; // #FAFAFA
  static const textBlack = textPrimary; // #1E1E1E
  static const accentRed = error500; // #E53935
  static const lightBackground = backgroundDefault; // #F2F2F2
  static const cardBackground = backgroundTertiary; // #FFFFFF
  static const surfaceVariant = grayscale200; // #EEEEEE
}
