import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'glass_text_field.dart';

// Общие части экранов группы «Оплата, смена, вход, люди» в стиле «Стекло»:
// набор суммы цифровой панелью, крупное поле суммы, карточка-диалог с двумя
// колонками, чип «сходится / недостача».

/// Что станет с текстом суммы после клавиши цифровой панели.
///
/// Панель только набирает текст — тот же, что набрала бы настоящая
/// клавиатура; что он значит, считает экран. Правила набора:
///  * [fresh] — в поле стоит число, которое подставила касса (ноль, остаток):
///    первая клавиша начинает его заново;
///  * точка одна, после неё не больше двух знаков;
///  * всего не больше [maxLength] знаков.
String amountAfterKey(
  String text,
  String key, {
  bool fresh = false,
  int maxLength = 10,
}) {
  var next = fresh ? '' : text;
  if (key == '.' || key == ',') {
    if (next.contains('.') || next.contains(',')) return next;
    return next.isEmpty ? '0.' : '$next.';
  }
  final dot = next.indexOf(RegExp('[.,]'));
  if (dot >= 0 && next.length - dot > 2) return next;
  if (next.length + key.length > maxLength) return next;
  // Ноль впереди целой части не копится: «0» + «5» — это «5».
  if (next == '0') next = '';
  return next + key;
}

/// Текст без последнего знака.
String amountAfterBackspace(String text) =>
    text.isEmpty ? text : text.characters.skipLast(1).toString();

/// Крупное поле суммы, в которое пишет цифровая панель экрана.
///
/// Это настоящее поле ввода: с подключённой клавиатуры в него печатают как
/// раньше. Палец его не фокусирует (панель уже на экране) — только сообщает
/// экрану через [onTouch], что писать теперь сюда.
class PayGlassAmountField extends StatelessWidget {
  const PayGlassAmountField({
    super.key,
    required this.controller,
    this.label = '',
    this.hintText,
    this.active = true,
    this.onTouch,
    this.onChanged,
    this.inputFormatters,
    this.fontSize = 36,
    this.height = 72,
    this.textAlign = TextAlign.right,
    this.maxLength,
    this.decimal = true,
    this.onInlineKey,
    this.onInlineBackspace,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;

  /// Панель пишет сюда: поле обведено чёрным.
  final bool active;
  final VoidCallback? onTouch;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final double fontSize;
  final double height;
  final TextAlign textAlign;
  final int? maxLength;
  final bool decimal;

  /// Знак и Backspace настоящей клавиатуры, когда поля коснулись пальцем:
  /// экран обрабатывает их теми же функциями, что клавиши своей панели.
  final ValueChanged<String>? onInlineKey;
  final VoidCallback? onInlineBackspace;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final line = fontSize * 1.22;
    return GlassTextField(
      controller: controller,
      label: label,
      hintText: hintText,
      keyboard: GlassFieldKeyboard.inline,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      textAlign: textAlign,
      style: AppStyle.total.copyWith(
        fontSize: fontSize,
        height: line / fontSize,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 18,
        vertical: ((height - line) / 2).clamp(6, 40).toDouble(),
      ),
      radius: AppRadius.tile,
      fillColor: AppColors.soft,
      highlighted: active,
      onTouch: onTouch,
      onChanged: onChanged,
      onInlineKey: onInlineKey,
      onInlineBackspace: onInlineBackspace,
      onSubmitted: onSubmitted,
    );
  }
}

/// Клавиша настоящей клавиатуры для поля суммы: цифра или разделитель
/// (запятая — тоже точка); всё остальное — null, такая клавиша не нужна.
String? amountKeyOf(String ch) {
  if (ch.length != 1) return null;
  if (ch == '.' || ch == ',') return '.';
  final code = ch.codeUnitAt(0);
  return code >= 0x30 && code <= 0x39 ? ch : null;
}

/// Кнопка, пока идёт её запрос: на месте подписи — крутилка, нажатия не
/// принимаются. Размер кнопки не меняется.
class PayGlassBusy extends StatelessWidget {
  const PayGlassBusy({
    super.key,
    required this.busy,
    required this.child,
    this.dark = false,
  });

  final bool busy;

  /// Кнопка чёрная: крутилка белая на чёрном.
  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!busy) return child;
    return Stack(
      alignment: Alignment.center,
      children: [
        // Сама кнопка держит размер, но не видна и не нажимается.
        IgnorePointer(child: Opacity(opacity: 0, child: child)),
        Positioned.fill(
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: dark ? AppColors.selected : AppColors.solid,
              shape: const StadiumBorder(),
            ),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: dark ? AppColors.onSelected : AppColors.ink2,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Каким цветом сказать о расхождении.
enum PayGlassDiffKind { match, short, over }

/// Таблетка 34 px под полем пересчёта: «Сходится», «Недостача −20,00».
class PayGlassDiffChip extends StatelessWidget {
  const PayGlassDiffChip({super.key, required this.label, required this.kind});

  final String label;
  final PayGlassDiffKind kind;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      PayGlassDiffKind.match => (AppColors.okSoft, AppColors.ok),
      PayGlassDiffKind.short => (AppColors.tint, AppColors.tintInk),
      PayGlassDiffKind.over => (AppColors.waitSoft, AppColors.waitInk),
    };
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(17),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: AppStyle.label.copyWith(
            color: fg,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// Плашка-сообщение внутри карточки: ошибка (красный текст на розовом) или
/// предупреждение (на жёлтом).
class PayGlassNote extends StatelessWidget {
  const PayGlassNote({
    super.key,
    required this.message,
    this.danger = true,
    this.icon,
    this.maxLines = 4,
  });

  final String message;
  final bool danger;
  final IconData? icon;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AppColors.tintInk : AppColors.waitInk;
    return Container(
      padding: const EdgeInsets.all(AppSpace.g5),
      decoration: BoxDecoration(
        color: danger ? AppColors.tint : AppColors.waitSoft,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlassGlyph.of(
            icon ?? (danger ? Icons.error_outline : Icons.error_outline),
            size: 20,
            color: fg,
          ),
          const SizedBox(width: AppSpace.g3),
          Expanded(
            child: Text(
              message,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.label.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Карточка посреди экрана из двух колонок, как на макетах `GlassLogin` и
/// `GlassShiftOpen`: слева — о чём речь и поле, справа — цифровая панель и
/// главная кнопка.
///
/// Ширина — до 900 px, но не шире экрана; высоту задаёт правая колонка, а
/// левая под неё подстраивается (и листается, если не вошла).
class PayGlassTwoPane extends StatelessWidget {
  const PayGlassTwoPane({
    super.key,
    required this.left,
    required this.right,
    this.leftFooter,
    this.maxWidth = 900,
    this.rightWidth = 348,
    this.backdrop = true,
  });

  /// Заголовок, пояснение, поля. Листается, если не помещается.
  final Widget left;

  /// Прижато к низу левой колонки: «Отмена».
  final Widget? leftFooter;

  /// Панель и главная кнопка. Задаёт высоту карточки.
  final Widget right;
  final double maxWidth;
  final double rightWidth;

  /// Положить под карточку фон-сияние во весь экран, как на макете: диалог
  /// читается как отдельный экран, а не как окно над затемнённым. Касание
  /// мимо карточки закрывает его, как закрывало касание по затемнению.
  final bool backdrop;

  @override
  Widget build(BuildContext context) {
    final card = _card(context);
    if (!backdrop) return card;
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: const GlassBackground(),
        ),
        card,
      ],
    );
  }

  Widget _card(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final narrow = size.width < 1200;
    final pad = narrow ? 24.0 : 36.0;
    final gap = narrow ? 20.0 : 36.0;
    final rightW = narrow ? rightWidth - 48 : rightWidth;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppLayout.screenPad),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Material(
            type: MaterialType.transparency,
            child: GlassCard(
              padding: EdgeInsets.all(pad),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: SingleChildScrollView(child: left)),
                          if (leftFooter != null) ...[
                            const SizedBox(height: AppSpace.g5),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: leftFooter!,
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(width: gap),
                    SizedBox(width: rightW, child: right),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Заголовок карточки-диалога и пояснение под ним.
class PayGlassHeading extends StatelessWidget {
  const PayGlassHeading({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        title,
        style: AppStyle.total.copyWith(
          fontSize: 26,
          height: 32 / 26,
          color: AppColors.ink,
        ),
      ),
      if (subtitle != null && subtitle!.isNotEmpty) ...[
        const SizedBox(height: AppSpace.g2),
        Text(subtitle!, style: AppStyle.body.copyWith(color: AppColors.ink2)),
      ],
    ],
  );
}
