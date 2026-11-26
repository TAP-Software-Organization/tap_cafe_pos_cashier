import 'package:flutter/material.dart';

// Kept in step by hand with the copy in the sibling app: the guest tablet
// and the till are meant to look like one product, so a token changed here
// is changed there too.
/// AlignUI palette, ported from the design the apps were drawn against.
///
/// The scale names are unchanged from the previous theme so every screen picks
/// the new palette up without edits; only the values moved.
///
/// Where the source design put small text on a light fill it did not reach
/// WCAG AA, so the text tones here come from a darker step of the same ramp.
/// The measured pairs are noted next to the tokens that changed.
class AppColors {
  // Base colors
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);

  // Primitive - Primary (brand red, keyed to the app icon #FF352B)
  static const primary50 = Color(0xFFFFECEB);
  static const primary100 = Color(0xFFFFD7D5);
  static const primary200 = Color(0xFFFFC3C0);
  static const primary300 = Color(0xFFFF9C97);
  static const primary400 = Color(0xFFFF6F68);
  static const primary500 = Color(0xFFFF352B);
  static const primary600 = Color(0xFFE61A0F);
  static const primary700 = Color(0xFFD2170E);
  static const primary800 = Color(0xFFBB150C);
  static const primary900 = Color(0xFF99110A);
  static const primary950 = Color(0xFF730D08);

  // Primitive - Grayscale (AlignUI gray)
  static const grayscale50 = Color(0xFFF7F7F7);
  static const grayscale100 = Color(0xFFF5F5F5);
  static const grayscale200 = Color(0xFFEBEBEB);
  static const grayscale300 = Color(0xFFD1D1D1);
  static const grayscale400 = Color(0xFFA3A3A3);
  static const grayscale500 = Color(0xFF7B7B7B);
  static const grayscale600 = Color(0xFF5C5C5C);
  static const grayscale700 = Color(0xFF333333);
  static const grayscale800 = Color(0xFF262626);
  static const grayscale900 = Color(0xFF1C1C1C);

  // Primitive - Slate (cool neutral, for surfaces that sit next to colour)
  static const slate50 = Color(0xFFF5F7FA);
  static const slate100 = Color(0xFFF2F5F8);
  static const slate200 = Color(0xFFE1E4EA);
  static const slate300 = Color(0xFFCACFD8);
  static const slate400 = Color(0xFF99A0AE);
  static const slate500 = Color(0xFF717784);
  static const slate600 = Color(0xFF525866);

  // Primitive - Success (AlignUI green)
  static const success50 = Color(0xFFE3F7EC);
  static const success100 = Color(0xFFD0FBE9);
  static const success200 = Color(0xFFC2F5DA);
  static const success300 = Color(0xFF84EBB4);
  static const success400 = Color(0xFF3EE089);
  static const success500 = Color(0xFF1FC16B);
  static const success600 = Color(0xFF1DAF61);
  static const success700 = Color(0xFF178C4E);
  static const success800 = Color(0xFF1A7544);
  static const success900 = Color(0xFF16643B);

  // Primitive - Error (AlignUI red)
  static const error50 = Color(0xFFFFEBEC);
  static const error100 = Color(0xFFFFD5D8);
  static const error200 = Color(0xFFFFC0C5);
  static const error300 = Color(0xFFFF97A0);
  static const error400 = Color(0xFFFF6875);
  static const error500 = Color(0xFFFB3748);
  static const error600 = Color(0xFFE93544);
  static const error700 = Color(0xFFD02533);
  static const error800 = Color(0xFFAD1F2B);
  static const error900 = Color(0xFF8B1822);

  // Primitive - Warning (AlignUI yellow)
  static const warning50 = Color(0xFFFFFAEB);
  static const warning100 = Color(0xFFFFEFCC);
  static const warning200 = Color(0xFFFFECC0);
  static const warning300 = Color(0xFFFFE097);
  static const warning400 = Color(0xFFFFD268);
  static const warning500 = Color(0xFFF6B51E);
  static const warning600 = Color(0xFFE6A819);
  static const warning700 = Color(0xFFC99A2C);
  static const warning800 = Color(0xFFA78025);
  static const warning900 = Color(0xFF86661D);

  // Primitive - Info (AlignUI blue; the kit's nominal primary, kept for
  // states that must not be confused with the orange brand)
  static const info50 = Color(0xFFEBF1FF);
  static const info100 = Color(0xFFD5E2FF);
  static const info200 = Color(0xFFC0D5FF);
  static const info300 = Color(0xFF97B5FF);
  static const info400 = Color(0xFF6895FF);
  static const info500 = Color(0xFF335CFF);
  static const info600 = Color(0xFF3559E9);
  static const info700 = Color(0xFF2547D0);
  static const info800 = Color(0xFF1B35A3);
  static const info900 = Color(0xFF162876);

  // Primitive - Feature (AlignUI purple)
  static const feature500 = Color(0xFF7D52F4);
  static const feature700 = Color(0xFF5B2CC9);
  static const feature800 = Color(0xFF4C25A7);

  // Semantic - Text
  static const textPrimary = Color(0xFF171717); // 17.9:1 on white
  static const textSecondary = Color(0xFF5C5C5C); // 6.69:1 on white
  /// Readable metadata. AlignUI's own step here (#A3A3A3) is 2.52:1, and the
  /// next one down (#7B7B7B) is 4.23:1 — still short. #717171 is the lightest
  /// grey that clears AA on white *and* on the page background.
  static const textTertiary = Color(0xFF717171);

  /// Decoration only — placeholders, inactive icons, never load-bearing text.
  static const textFaint = Color(0xFFA3A3A3);
  static const textDisabled = Color(0xFFD1D1D1);
  static const textInverse = Color(0xFFFFFFFF);
  static const textBrand = primary800; // 4.93:1 on white
  static const textSuccess = success800; // 5.16:1 on the green badge fill
  static const textError = error700; // 4.60:1 on the red badge fill
  static const textWarning = warning900; // 4.92:1 on the yellow badge fill
  static const textInfo = info600;
  static const textOnBrand = Color(0xFFFFFFFF);
  static const textOnAccent = Color(0xFFFFFFFF);

  // Semantic - Foreground
  static const foregroundPrimary = textPrimary;
  static const foregroundSecondary = textSecondary;
  static const foregroundTertiary = textTertiary;
  static const foregroundFaint = textFaint;
  static const foregroundDisabled = textDisabled;
  static const foregroundInverse = textInverse;
  static const foregroundBrand = primary800;
  static const foregroundSuccess = success800;
  static const foregroundError = error700;
  static const foregroundWarning = warning900;
  static const foregroundOnBrand = textOnBrand;
  static const foregroundOnAccent = textOnAccent;

  // Semantic - Border
  static const borderDefault = Color(0xFFEBEBEB); // stroke-soft-200
  static const borderSubtle = Color(0xFFF5F5F5);
  static const borderStrong = Color(0xFFD1D1D1); // stroke-sub-300
  static const borderFocus = primary500;

  /// The ring on a brand-tinted surface — a chosen chip, a highlighted card.
  /// Lighter than [borderFocus], which is the brand at full strength and
  /// belongs to the field that currently has the keyboard.
  static const borderBrand = primary200;
  static const borderSuccess = success500;
  static const borderError = error500;
  static const borderWarning = warning500;

  // Semantic - Background
  static const backgroundDefault = Color(0xFFF7F7F7); // bg-weak-50
  static const backgroundSecondary = Color(0xFFF5F5F5); // bg-soft-100
  static const backgroundTertiary = Color(0xFFFFFFFF); // bg-white-0
  static const backgroundSub = Color(0xFFEBEBEB); // bg-sub-200
  static const backgroundInverse = Color(0xFF1C1C1C); // bg-strong-900
  static const backgroundSurface = Color(0xFF333333); // bg-surface-700

  /// Fill for a solid brand button carrying white text.
  ///
  /// #FA7319, the design's own value. White on it is 2.9:1 — under AA — and
  /// the handoff takes that deliberately for large, bold labels on solid
  /// fills, which is all this is used for. Small orange text on white uses
  /// [textBrand] (#B75310, 4.93:1) instead, and must keep doing so.
  ///
  /// It was #B75310 here for a while, which put two different oranges on one
  /// screen: the category pill and the "call a waiter" button against the
  /// dish cards' own strips.
  static const backgroundBrand = primary500;
  static const backgroundBrandHover = primary600;

  /// Same value as [backgroundBrand]; kept as its own name for fills that
  /// carry no text at all — badges, indicator dots, thin accents.
  static const accentBrand = primary500;

  static const backgroundBrandSoft = primary50;
  static const backgroundSuccess = success500;
  static const backgroundSuccessSoft = Color(
    0xFFE4F8ED,
  ); // green @ 12% on white
  static const backgroundError = error500;
  static const backgroundErrorSoft = Color(0xFFFFEBED); // red @ 10% on white
  static const backgroundWarning = warning500;
  static const backgroundWarningSoft = Color(
    0xFFFEF5DF,
  ); // yellow @ 14% on white
  static const backgroundInfoSoft = Color(0xFFE7EBFF); // blue @ 12% on white

  // Semantic - Table floor (the till's floor plan only; the guest tablet has
  // no floor, so these have no twin in the sibling app).
  //
  // The status block at the left of a table card: a pale tint of the status
  // colour, with the number in the status colour itself. A solid block was
  // too heavy on a floor looked at all shift. Muted hues on purpose: the
  // brand red, the amber and a grey "free" were too bright, and the grey
  // read as disabled. Booked is violet, not orange: an orange beside the
  // brick of a busy table read as the same status at a glance.
  //
  // The tints are the status colour at 12% over white, kept opaque so they
  // do not shift with whatever sits behind the card. Ratios are WCAG 2.1.

  /// Status colour: the 40 px number and a name with no number in it. Large
  /// text, so 3:1 is the bar.
  static const tableBusy = Color(0xFFB9473A); // brick, 4.41:1 on its tint
  static const tableBooked = Color(0xFF7A4FC4); // violet, 4.75:1 on its tint
  static const tableFree = Color(0xFF2E8A5F); // green, 3.69:1 on its tint

  /// Block background, the status colour at 12% over white.
  static const tableBusyTint = Color(0xFFF7E9E7);
  static const tableBookedTint = Color(0xFFEFEAF8);
  static const tableFreeTint = Color(0xFFE6F1EC);

  /// Small text on the tint — the word over the number, a banquet's tables,
  /// a name shrunk to fit. A step darker than the status colour, which on
  /// busy and free is under 4.5:1 there.
  static const tableBusyLabel = Color(0xFFB44539); // 4.61:1 on its tint
  static const tableBookedLabel = Color(0xFF6A42B0); // 5.89:1 on its tint
  static const tableFreeLabel = Color(0xFF287852); // 4.66:1 on its tint

  /// The status word on the white two thirds of a card — on a busy one only
  /// while a seated party has no bill yet — and a held table's booking time.
  /// A step darker than the status colours; booked and busy share the tone
  /// they use on their tints.
  static const tableBookedText = tableBookedLabel; // 6.96:1 on white
  static const tableBusyText = tableBusyLabel; // 5.45:1 on white
  static const tableFreeText = Color(0xFF2A7F57); // 4.92:1 on white

  // Legacy compatibility (keeping old names for backward compatibility)
  static const primary = backgroundBrand;
  static const primaryShadow = primary900;
  static const secondaryShadow = backgroundSecondary;
  static const textBlack = textPrimary;
  static const accentRed = error500;
  static const lightBackground = backgroundDefault;
  static const cardBackground = backgroundTertiary;
  static const surfaceVariant = grayscale200;
}
