import 'package:flutter/material.dart';

/// Палитра стиля «Стекло» (Zakazet, утверждён 25 дек 2026).
///
/// Значения — из `design-system/tokens.json`. Сверху новые имена, как они
/// названы в дизайн-системе: ими пишутся новые экраны. Ниже — прежние
/// шкалы и смысловые имена: сотни мест в кассе берут цвет по ним, поэтому
/// имена оставлены, а значения переназначены на тот же стиль. Так вся касса
/// меняет облик разом, и ни один экран не приходится трогать ради цвета.
///
/// Раньше этот файл держали «в ногу» с копией в планшете-меню. Планшет
/// в «Стекло» ещё не переведён, так что сейчас копии расходятся намеренно.
class AppColors {
  // ------------------------------------------------------------ «Стекло»

  /// Основа фона под сиянием. Сплошной заливкой экран не красят: поверх
  /// всегда три пятна `aurora*` (см. `GlassBackground`).
  static const ground = Color(0xFFEDEFF5);
  static const auroraWarm = Color(0xFFFFB9AC);
  static const auroraCool = Color(0xFFB9D0FF);
  static const auroraViolet = Color(0xFFD6C2FF);

  /// Стекло: карточка, плитка, таблетка, шторка. Всегда с размытием фона.
  static const glass = Color(0x80FFFFFF); // rgba(255,255,255,.5)

  /// Плотное стекло внутри карточки: строка гостя, клавиша.
  static const glassStrong = Color(0xA8FFFFFF); // .66

  /// Светлая кромка стекла, 1 px внутрь. Других рамок у стекла нет.
  static const glassEdge = Color(0xE6FFFFFF); // .9
  static const glassStrongEdge = Color(0xF2FFFFFF); // .95

  /// Запасная заливка стекла там, где размытие выключено: слабый
  /// POS-компьютер, длинный список.
  static const glassFallback = Color(0xDBFFFFFF); // .86

  /// Непрозрачный белый: выбранный пункт шторки, поле ввода.
  static const solid = Color(0xFFFFFFFF);

  /// Углубление без стекла: шапка списка, выключенная кнопка.
  static const soft = Color(0xFFF3F4F7);

  /// Серый чип, полоса прокрутки, заглушка фото.
  static const soft2 = Color(0xFFE7E9EE);

  /// Волосок между строками списка. Единственная линия в системе.
  static const hair = Color(0xFFE6E8EC);

  /// Основной текст и цифры. На стекле 15,9 : 1.
  static const ink = Color(0xFF171717);

  /// Второй текст. Единственный серый, который можно класть прямо на фон.
  static const ink2 = Color(0xFF4A4D54);

  /// Третий текст: вес, время, пояснение. Только на стекле.
  static const ink3 = Color(0xFF5E6169);

  /// Красный Zakazet в интерфейсе: одно главное действие на экран.
  static const brand = Color(0xFFE5231A);
  static const brandTop = Color(0xFFEE3A2E);
  static const brandBottom = Color(0xFFD8170C);
  static const onBrand = Color(0xFFFFFFFF);

  /// Цвет самого знака Zakazet. В интерфейсе не используется.
  static const logoRed = Color(0xFFFF352B);

  /// Бледно-красная подложка: чип «Стоп», подсказка об ошибке.
  static const tint = Color(0xFFFFECEB);

  /// Красный текст — только опасное: отменить, отказать, удалить.
  static const tintInk = Color(0xFFBB150C);

  /// Выбранное: вкладка, фильтр, подсказка следующего шага. Чёрное.
  static const selected = Color(0xE6171717); // rgba(23,23,23,.9)
  static const onSelected = Color(0xFFFFFFFF);

  /// Счётчик на выбранной (чёрной) вкладке.
  static const onSelectedMuted = Color(0xB3FFFFFF); // .7

  /// Зелёный: «на связи», «готовится», «оплачено».
  static const ok = Color(0xFF127A42);
  static const okSoft = Color(0xFFE3F7EC);

  // Цветной блок слева в плитке стола и строке заказа, и текст на нём.
  static const stateFree = Color(0xFFD8F1E3);
  static const stateFreeInk = Color(0xFF17703F);
  static const stateBusy = Color(0xFFFFC4BE);
  static const stateBusyInk = Color(0xFFA3140B);
  static const stateWait = Color(0xFFFFDF9E);
  static const stateWaitInk = Color(0xFF6B4300);
  static const stateBooked = Color(0xFFDDD1F6);
  static const stateBookedInk = Color(0xFF4E2C96);
  static const stateGame = Color(0xFFC3E7E2);
  static const stateGameInk = Color(0xFF0B5E57);

  // Чипы состояния: текст и подложка.
  static const booked = Color(0xFF6A42B0);
  static const bookedSoft = Color(0xFFEFEAF8);
  static const time = Color(0xFF0B6E66);
  static const timeSoft = Color(0xFFD9F2EF);
  static const waitSoft = Color(0xFFFFF1CC);
  static const waitInk = Color(0xFF7A4E00);

  /// Заглушка на месте фото блюда.
  static const photoTop = Color(0xFFEEF0F4);
  static const photoBottom = Color(0xFFDFE3E9);

  // ------------------------------------------- прежние имена, новые значения

  // Base colors
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);

  // Primitive - Primary. Красный интерфейса: 500 — `brand`, 400 и 600 —
  // верх и низ градиента главной кнопки, 800 — `tintInk`.
  static const primary50 = Color(0xFFFFECEB);
  static const primary100 = Color(0xFFFFD7D5);
  static const primary200 = Color(0xFFFFC4BE);
  static const primary300 = Color(0xFFFF9C97);
  static const primary400 = Color(0xFFEE3A2E);
  static const primary500 = Color(0xFFE5231A);
  static const primary600 = Color(0xFFD8170C);
  static const primary700 = Color(0xFFC9150B);
  static const primary800 = Color(0xFFBB150C);
  static const primary900 = Color(0xFFA3140B);
  static const primary950 = Color(0xFF730D08);

  // Primitive - Grayscale. Холодные серые: 100 — `soft`, 200 — `soft2`,
  // 600 — `ink3`.
  static const grayscale50 = Color(0xFFF7F8FA);
  static const grayscale100 = Color(0xFFF3F4F7);
  static const grayscale200 = Color(0xFFE7E9EE);
  static const grayscale300 = Color(0xFFCDD1D8);
  static const grayscale400 = Color(0xFF9AA0AA);
  static const grayscale500 = Color(0xFF747983);
  static const grayscale600 = Color(0xFF5E6169);
  static const grayscale700 = Color(0xFF34363B);
  static const grayscale800 = Color(0xFF26272B);
  static const grayscale900 = Color(0xFF1C1C1F);

  // Primitive - Slate (cool neutral, for surfaces that sit next to colour)
  static const slate50 = Color(0xFFF5F7FA);
  static const slate100 = Color(0xFFF2F5F8);
  static const slate200 = Color(0xFFE1E4EA);
  static const slate300 = Color(0xFFCACFD8);
  static const slate400 = Color(0xFF99A0AE);
  static const slate500 = Color(0xFF717784);
  static const slate600 = Color(0xFF525866);

  // Primitive - Success. 800 — `ok`, 50 — `okSoft`.
  static const success50 = Color(0xFFE3F7EC);
  static const success100 = Color(0xFFD8F1E3);
  static const success200 = Color(0xFFC2F5DA);
  static const success300 = Color(0xFF84EBB4);
  static const success400 = Color(0xFF3EE089);
  static const success500 = Color(0xFF1FA45F);
  static const success600 = Color(0xFF178F51);
  static const success700 = Color(0xFF148548);
  static const success800 = Color(0xFF127A42);
  static const success900 = Color(0xFF17703F);

  // Primitive - Error. Опасное — того же красного, что и бренд: 700 —
  // `tintInk`, 50 — `tint`.
  static const error50 = Color(0xFFFFECEB);
  static const error100 = Color(0xFFFFD7D5);
  static const error200 = Color(0xFFFFC4BE);
  static const error300 = Color(0xFFFF9C97);
  static const error400 = Color(0xFFEE3A2E);
  static const error500 = Color(0xFFE5231A);
  static const error600 = Color(0xFFD8170C);
  static const error700 = Color(0xFFBB150C);
  static const error800 = Color(0xFFA3140B);
  static const error900 = Color(0xFF8B1109);

  // Primitive - Warning. 100 — `waitSoft`, 200 — `stateWait`, 900 — текст
  // на жёлтой подложке.
  static const warning50 = Color(0xFFFFF7E0);
  static const warning100 = Color(0xFFFFF1CC);
  static const warning200 = Color(0xFFFFDF9E);
  static const warning300 = Color(0xFFFFD277);
  static const warning400 = Color(0xFFFFD268);
  static const warning500 = Color(0xFFF6A609);
  static const warning600 = Color(0xFFDD9200);
  static const warning700 = Color(0xFFC99A2C);
  static const warning800 = Color(0xFF8A5A00);
  static const warning900 = Color(0xFF7A4E00);

  // Primitive - Info. Синий в «Стекле» есть только в сиянии; шкала
  // оставлена для мест, которые ещё не переведены.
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
  static const feature700 = Color(0xFF6A42B0);
  static const feature800 = Color(0xFF4E2C96);

  // Semantic - Text
  static const textPrimary = Color(0xFF171717); // ink, 15.9:1 на стекле
  static const textSecondary = Color(0xFF4A4D54); // ink-2, 7.5:1 на стекле
  /// ink-3: вес, время, пояснение. На стекле 5,5 : 1; на голый фон не
  /// класть (там 3,9 : 1).
  static const textTertiary = Color(0xFF5E6169);

  /// Decoration only — placeholders, inactive icons, never load-bearing text.
  static const textFaint = Color(0xFF8E939C);
  static const textDisabled = Color(0xFFC4C8CF);
  static const textInverse = Color(0xFFFFFFFF);
  static const textBrand = primary800; // tint-ink, 5.8:1 на стекле
  static const textSuccess = success800; // ok, 4.8:1 на стекле
  static const textError = error700; // tint-ink
  static const textWarning = warning900; // #7A4E00 на wait-soft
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
  static const borderDefault = Color(0xFFE6E8EC); // hair
  static const borderSubtle = Color(0xFFF3F4F7);
  static const borderStrong = Color(0xFFCDD1D8);

  /// Кольцо выбранного и поля, в которое сейчас пишут. Чёрное: в «Стекле»
  /// выбранное не красное.
  static const borderFocus = Color(0xFF171717);

  /// The ring on a brand-tinted surface — a chosen chip, a highlighted card.
  static const borderBrand = primary200;
  static const borderSuccess = success500;
  static const borderError = error500;
  static const borderWarning = warning500;

  // Semantic - Background
  static const backgroundDefault = Color(0xFFEDEFF5); // ground
  static const backgroundSecondary = Color(0xFFF3F4F7); // soft
  static const backgroundTertiary = Color(0xFFFFFFFF); // solid
  static const backgroundSub = Color(0xFFE7E9EE); // soft-2
  static const backgroundInverse = Color(0xFF171717); // ink
  static const backgroundSurface = Color(0xFF34363B);

  /// Заливка красной кнопки с белой подписью: `brand` (#E5231A). Белый
  /// текст на нём 4,6 : 1. Мелкий красный текст на светлом — [textBrand].
  static const backgroundBrand = primary500;
  static const backgroundBrandHover = primary600;

  /// Same value as [backgroundBrand]; kept as its own name for fills that
  /// carry no text at all — badges, indicator dots, thin accents.
  static const accentBrand = primary500;

  static const backgroundBrandSoft = primary50;
  static const backgroundSuccess = success800; // ok: белый текст 5,4 : 1
  static const backgroundSuccessSoft = Color(0xFFE3F7EC); // ok-soft
  static const backgroundError = error500;
  static const backgroundErrorSoft = Color(0xFFFFECEB); // tint
  static const backgroundWarning = warning500;
  static const backgroundWarningSoft = Color(0xFFFFF1CC); // wait-soft
  static const backgroundInfoSoft = Color(0xFFE7EBFF); // blue @ 12% on white

  // Semantic - Table floor: цветной блок слева в плитке стола. Значения —
  // `state-*` из дизайн-системы: занято — красноватый, бронь — фиолетовый,
  // свободно — зелёный; номер и подпись на блоке — пара `-ink` того же тона
  // (контраст 5,1–6,8 : 1). Блоки непрозрачные: цвет состояния не должен
  // плыть от того, что лежит под карточкой.

  /// Цвет состояния: крупный номер и название без номера.
  static const tableBusy = Color(0xFFA3140B); // state-busy-ink
  static const tableBooked = Color(0xFF4E2C96); // state-booked-ink
  static const tableFree = Color(0xFF17703F); // state-free-ink

  /// Заливка блока.
  static const tableBusyTint = Color(0xFFFFC4BE); // state-busy
  static const tableBookedTint = Color(0xFFDDD1F6); // state-booked
  static const tableFreeTint = Color(0xFFD8F1E3); // state-free

  /// Мелкий текст на блоке: слово над номером, столы банкета.
  static const tableBusyLabel = Color(0xFFA3140B);
  static const tableBookedLabel = Color(0xFF4E2C96);
  static const tableFreeLabel = Color(0xFF17703F);

  /// Слово состояния на светлой части карточки и время брони.
  static const tableBookedText = tableBookedLabel;
  static const tableBusyText = tableBusyLabel;
  static const tableFreeText = Color(0xFF17703F);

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
