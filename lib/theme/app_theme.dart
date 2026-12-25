import 'package:flutter/material.dart';

import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';

/// Тема Material для стиля «Стекло».
///
/// Свои виджеты кассы (`Ds*`, `Glass*`) красятся токенами напрямую. Тема —
/// для всего остального, что касса берёт у Material как есть: диалоги,
/// поля ввода, всплывающие сообщения, выключатели, календарь. Через неё
/// они получают тот же шрифт, те же скругления и то же правило цвета:
/// красная — одна главная кнопка, выбранное — чёрное, красный текст —
/// только опасное.
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    const ink = AppColors.ink;
    const ink2 = AppColors.ink2;
    const ink3 = AppColors.ink3;
    const brand = AppColors.brand;

    final pill = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.pill),
    );
    final buttonText = AppStyle.body;

    // Кнопки системных окон выбора даты и времени — те же таблетки, что у
    // окна подтверждения: отмена светлая, «ОК» чёрная.
    final pickerCancel = TextButton.styleFrom(
      foregroundColor: ink,
      backgroundColor: AppColors.soft,
      minimumSize: const Size(96, AppLayout.control),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      shape: pill,
      textStyle: buttonText.copyWith(fontWeight: FontWeight.w700),
    );
    final pickerConfirm = TextButton.styleFrom(
      foregroundColor: AppColors.onSelected,
      backgroundColor: AppColors.selected,
      minimumSize: const Size(96, AppLayout.control),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      shape: pill,
      textStyle: buttonText.copyWith(fontWeight: FontWeight.w800),
    );

    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.inner),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppStyle.fontFamily,
      // Знаки, которых в Nunito нет (стрелка «→»), — из InterDisplay.
      fontFamilyFallback: AppStyle.fontFamilyFallback,
      colorScheme: const ColorScheme.light(
        primary: brand,
        onPrimary: AppColors.onBrand,
        primaryContainer: AppColors.tint,
        onPrimaryContainer: AppColors.tintInk,
        secondary: ink,
        onSecondary: AppColors.onSelected,
        secondaryContainer: AppColors.soft2,
        onSecondaryContainer: ink,
        tertiary: AppColors.ok,
        onTertiary: Colors.white,
        surface: AppColors.solid,
        onSurface: ink,
        onSurfaceVariant: ink2,
        surfaceContainerLowest: AppColors.solid,
        surfaceContainerLow: AppColors.solid,
        surfaceContainer: AppColors.soft,
        surfaceContainerHigh: AppColors.soft,
        surfaceContainerHighest: AppColors.soft2,
        error: AppColors.tintInk,
        onError: Colors.white,
        errorContainer: AppColors.tint,
        onErrorContainer: AppColors.tintInk,
        outline: AppColors.borderStrong,
        outlineVariant: AppColors.hair,
        // Material 3 подмешивает основной цвет в поверхности по мере их
        // подъёма. Белая карточка от этого розовела.
        surfaceTint: Colors.transparent,
        inverseSurface: ink,
        onInverseSurface: Colors.white,
      ),
      // Основа фона под сиянием. Экран, который ещё не положил под себя
      // `GlassBackground`, остаётся ровного цвета этой основы.
      scaffoldBackgroundColor: AppColors.ground,
      canvasColor: AppColors.solid,
      dividerColor: AppColors.hair,
      splashFactory: InkRipple.splashFactory,
      // На кассе под Windows экраны сменяются сразу. Обычный переход
      // масштабирует два полных экрана несколько кадров подряд — самое тяжёлое,
      // что касса рисует, и на старом компьютере он шёл рывками.
      pageTransitionsTheme: const PageTransitionsTheme(
        // Остальные платформы не названы — у них остаётся переход Flutter.
        builders: {TargetPlatform.windows: _InstantPageTransitions()},
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.ground,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppStyle.title.copyWith(color: ink),
      ),
      cardTheme: CardThemeData(
        color: AppColors.solid,
        elevation: 0,
        shadowColor: const Color(0x1A282C50),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
      ),
      // Залитая кнопка Material — главное действие: красная, таблеткой.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brand,
          foregroundColor: AppColors.onBrand,
          disabledBackgroundColor: AppColors.soft,
          disabledForegroundColor: AppColors.textDisabled,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(64, AppLayout.control),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand,
          foregroundColor: AppColors.onBrand,
          disabledBackgroundColor: AppColors.soft,
          disabledForegroundColor: AppColors.textDisabled,
          minimumSize: const Size(64, AppLayout.control),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      // Текстовая и контурная — обычные действия: тёмная подпись. Красный
      // текст значит «опасно», и его ставят на месте, а не темой.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size(64, AppLayout.touchMin),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          backgroundColor: AppColors.solid,
          side: const BorderSide(color: AppColors.hair),
          minimumSize: const Size(64, AppLayout.control),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: ink2),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: brand,
        foregroundColor: AppColors.onBrand,
        elevation: 0,
        highlightElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.solid,
        hintStyle: AppStyle.b2Regular.copyWith(color: AppColors.textFaint),
        labelStyle: AppStyle.b2Regular.copyWith(color: ink3),
        floatingLabelStyle: AppStyle.b2Medium.copyWith(color: ink2),
        errorStyle: AppStyle.caption.copyWith(color: AppColors.tintInk),
        border: field(AppColors.hair),
        enabledBorder: field(AppColors.hair),
        disabledBorder: field(AppColors.hair),
        // Поле, в которое пишут, обведено чёрным, а не красным.
        focusedBorder: field(AppColors.borderFocus, 2),
        errorBorder: field(AppColors.tintInk),
        focusedErrorBorder: field(AppColors.tintInk, 2),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: brand,
        selectionColor: Color(0x33E5231A),
        selectionHandleColor: brand,
      ),
      iconTheme: const IconThemeData(color: ink2, size: 24),
      textTheme: TextTheme(
        displayLarge: AppStyle.h1Bold.copyWith(color: ink),
        displayMedium: AppStyle.h2Bold.copyWith(color: ink),
        displaySmall: AppStyle.h3Bold.copyWith(color: ink),
        headlineLarge: AppStyle.h3Semibold.copyWith(color: ink),
        headlineMedium: AppStyle.h4Semibold.copyWith(color: ink),
        headlineSmall: AppStyle.h5Semibold.copyWith(color: ink),
        titleLarge: AppStyle.h5Semibold.copyWith(color: ink),
        titleMedium: AppStyle.b1Medium.copyWith(color: ink),
        titleSmall: AppStyle.b2Medium.copyWith(color: ink),
        bodyLarge: AppStyle.b1Regular.copyWith(color: ink),
        bodyMedium: AppStyle.b2Regular.copyWith(color: ink),
        bodySmall: AppStyle.b3Regular.copyWith(color: ink2),
        labelLarge: AppStyle.b2Medium.copyWith(color: ink),
        labelMedium: AppStyle.b3Medium.copyWith(color: ink),
        labelSmall: AppStyle.b3Medium.copyWith(color: ink2),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.hair,
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.solid,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: const Color(0x33282C50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        titleTextStyle: AppStyle.title.copyWith(color: ink),
        contentTextStyle: AppStyle.b2Regular.copyWith(color: ink2),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.solid,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.card),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.solid,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: const Color(0x33282C50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.inner),
        ),
        textStyle: AppStyle.b2Medium.copyWith(color: ink),
      ),
      // Сообщение внизу — чёрная плашка, как всё «выбранное и важное».
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: AppStyle.b2Medium.copyWith(color: Colors.white),
        actionTextColor: Colors.white,
        elevation: 0,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.selected,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        textStyle: AppStyle.caption.copyWith(color: Colors.white),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: ink,
        linearTrackColor: AppColors.soft2,
        circularTrackColor: Colors.transparent,
      ),
      // Выключатель: включён — зелёный, как «на связи» и «в продаже».
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? (states.contains(WidgetState.disabled)
                    ? AppColors.success300
                    : AppColors.ok)
              : AppColors.soft2,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? (states.contains(WidgetState.disabled)
                    ? AppColors.textDisabled
                    : ink)
              : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: const BorderSide(color: AppColors.borderStrong, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? ink
              : AppColors.borderStrong,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: ink2,
        textColor: ink,
        titleTextStyle: AppStyle.b1Medium.copyWith(color: ink),
        subtitleTextStyle: AppStyle.b3Regular.copyWith(color: ink3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.inner),
        ),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: const WidgetStatePropertyAll(AppColors.borderStrong),
        radius: const Radius.circular(AppRadius.pill),
        thickness: const WidgetStatePropertyAll(6),
      ),
      // Системные выбор даты и времени: белая карточка 30, выбранное —
      // чёрное (красного в них нет вовсе), кнопки — таблетки: отмена светлая,
      // «ОК» чёрная.
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.solid,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shadowColor: const Color(0x33282C50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        headerBackgroundColor: AppColors.solid,
        headerForegroundColor: ink,
        headerHelpStyle: AppStyle.label.copyWith(
          color: ink2,
          fontWeight: FontWeight.w600,
        ),
        headerHeadlineStyle: AppStyle.title.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
        dividerColor: AppColors.hair,
        weekdayStyle: AppStyle.caption.copyWith(
          color: ink3,
          fontWeight: FontWeight.w600,
        ),
        dayStyle: AppStyle.label.copyWith(fontWeight: FontWeight.w700),
        dayForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onSelected
              : (states.contains(WidgetState.disabled)
                    ? AppColors.textDisabled
                    : ink),
        ),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? ink
              : Colors.transparent,
        ),
        dayOverlayColor: const WidgetStatePropertyAll(AppColors.soft2),
        todayForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onSelected
              : ink,
        ),
        todayBackgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? ink
              : Colors.transparent,
        ),
        todayBorder: const BorderSide(color: ink, width: 1.5),
        yearStyle: AppStyle.body.copyWith(fontWeight: FontWeight.w700),
        yearForegroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onSelected
              : (states.contains(WidgetState.disabled)
                    ? AppColors.textDisabled
                    : ink),
        ),
        yearBackgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? ink
              : Colors.transparent,
        ),
        yearOverlayColor: const WidgetStatePropertyAll(AppColors.soft2),
        // Выбор периода (отчёты) открывается во весь экран.
        rangePickerBackgroundColor: AppColors.solid,
        rangePickerSurfaceTintColor: Colors.transparent,
        rangePickerElevation: 0,
        rangePickerHeaderBackgroundColor: AppColors.solid,
        rangePickerHeaderForegroundColor: ink,
        rangePickerHeaderHelpStyle: AppStyle.label.copyWith(
          color: ink2,
          fontWeight: FontWeight.w600,
        ),
        rangePickerHeaderHeadlineStyle: AppStyle.title.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w800,
        ),
        rangeSelectionBackgroundColor: AppColors.soft2,
        rangeSelectionOverlayColor: const WidgetStatePropertyAll(
          AppColors.soft2,
        ),
        cancelButtonStyle: pickerCancel,
        confirmButtonStyle: pickerConfirm,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: AppColors.solid,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        helpTextStyle: AppStyle.label.copyWith(
          color: ink2,
          fontWeight: FontWeight.w600,
        ),
        // Часы и минуты: то, что правят, — чёрное.
        hourMinuteShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.inner),
        ),
        hourMinuteColor: WidgetStateColor.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? ink : AppColors.soft,
        ),
        hourMinuteTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onSelected
              : ink,
        ),
        timeSelectorSeparatorColor: const WidgetStatePropertyAll(ink),
        dayPeriodShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.inner),
        ),
        dayPeriodBorderSide: const BorderSide(color: AppColors.hair),
        dayPeriodColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? ink
              : Colors.transparent,
        ),
        dayPeriodTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onSelected
              : ink,
        ),
        dialBackgroundColor: AppColors.soft,
        dialHandColor: ink,
        dialTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.onSelected
              : ink,
        ),
        dialTextStyle: AppStyle.body.copyWith(fontWeight: FontWeight.w700),
        entryModeIconColor: ink2,
        cancelButtonStyle: pickerCancel,
        confirmButtonStyle: pickerConfirm,
      ),
      // Чип Material: выбранный — чёрный, а не красный.
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.solid,
        selectedColor: AppColors.ink,
        disabledColor: AppColors.soft,
        checkmarkColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        side: const BorderSide(color: AppColors.hair),
        // Подпись выбранного чипа светлеет вместе с галочкой: на тёмном
        // фоне чёрные буквы не читаются.
        labelStyle: AppStyle.b2Medium.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? Colors.white : ink,
          ),
        ),
        secondaryLabelStyle: AppStyle.b2Medium.copyWith(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: pill,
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
