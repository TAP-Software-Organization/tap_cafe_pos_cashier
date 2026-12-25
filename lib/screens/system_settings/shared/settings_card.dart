import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_l10n.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../utils/colors.dart';
import '../../../utils/glass_layout.dart';
import '../../../utils/style.dart';
import '../../../utils/tokens.dart';
import '../../../widgets/ds/ds.dart';
import 'system_settings_section_switcher.dart';

// Набор раздела «Настройки системы» в облике «Стекло» (макет
// `GlassSettings`): карточка раздела с плитками справа, части раздела на
// волоске, строки-выключатели, поля и выбор таблетками.

/// Карточка раздела и колонка плиток справа от неё.
///
/// Красное на экране одно — первая плитка колонки («Добавить принтер»,
/// «Сохранить»). Без плиток карточка занимает всю ширину.
class SettingsTabFrame extends StatelessWidget {
  const SettingsTabFrame({
    super.key,
    required this.child,
    this.actions = const [],
  });

  final Widget child;

  /// Плитки сверху вниз (`GlassSectionAction`).
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final g = GlassLayout.of(context);
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: GlassCard(padding: EdgeInsets.zero, clip: true, child: child),
        ),
        if (actions.isNotEmpty) ...[
          SizedBox(width: g.screenPad),
          SizedBox(
            width: g.actionTileWideWidth,
            child: GlassActionColumn(children: actions),
          ),
        ],
      ],
    );
    // Внутри раздела поля даёт экран; сама по себе вкладка держит свои.
    if (SystemSettingsMasterScope.of(context)) return row;
    return Padding(
      padding: EdgeInsets.fromLTRB(g.screenPad, 0, g.screenPad, g.screenPad),
      child: row,
    );
  }
}

/// Содержимое вкладки: лента частей раздела в карточке, либо ожидание.
class SettingsTabBody extends StatelessWidget {
  const SettingsTabBody({
    super.key,
    required this.children,
    this.loading = false,
    this.actions = const [],
  });

  final List<Widget> children;
  final bool loading;
  final List<Widget> actions;

  /// Поля карточки: 18 px по макету, на узком экране — 12.
  static EdgeInsets padOf(BuildContext context) =>
      EdgeInsets.all(GlassLayout.of(context).narrow ? 12 : 18);

  @override
  Widget build(BuildContext context) {
    return SettingsTabFrame(
      actions: actions,
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: padOf(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
    );
  }
}

/// Шапка части раздела: название и серая подпись в одну строку, как
/// «Принтеры касс · У каждой кассы может быть свой принтер чеков».
class SettingsGroupHead extends StatelessWidget {
  const SettingsGroupHead({super.key, required this.title, this.hint});

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      child: Wrap(
        spacing: 12,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          Text(
            title,
            // От стиля набора, а не «голый»: шрифт кассы есть и там, где
            // тема экрана его не задала.
            style: AppStyle.body.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              height: 1.25,
            ),
          ),
          if (hint != null && hint!.isNotEmpty)
            Text(
              hint!,
              style: AppStyle.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink3,
                height: 1.4,
              ),
            ),
        ],
      ),
    );
  }
}

/// Часть раздела: шапка и её строки. Белой коробки нет — раздел стоит в
/// стеклянной карточке экрана, части делит воздух.
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    super.key,
    required this.title,
    required this.children,
    this.hint,
  });

  final String title;
  final String? hint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsGroupHead(title: title, hint: hint),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// Панель вкладки без белой коробки: шапка части (название и серая
/// подпись), справа от неё — действие, ниже содержимое. Параметры как у
/// прежней `DsPanel`, замена — переименование.
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
  });

  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final head = title == null
        ? null
        : SettingsGroupHead(title: title!, hint: subtitle);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (head != null && trailing == null) head,
          if (trailing != null)
            Row(
              children: [
                Expanded(child: head ?? const SizedBox.shrink()),
                const SizedBox(width: 12),
                trailing!,
              ],
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// Строка со значением: значок в мягкой плашке, название и серая вторая
/// строка, справа — действие. 64 px на волоске, как строка принтера.
class SettingsInfoRow extends StatelessWidget {
  const SettingsInfoRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.titleColor = AppColors.ink,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color titleColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hair)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.soft2,
              borderRadius: BorderRadius.circular(AppRadius.inner),
            ),
            child: GlassGlyph.of(icon, size: 22, color: AppColors.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppStyle.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink3,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

/// Серое поле набора: подпись 14/700 сверху, значение 16/700 в мягкой
/// коробке 56 px; то, в которое пишут, обведено чёрным.
class _SettingsInput extends StatelessWidget {
  const _SettingsInput({
    required this.controller,
    required this.label,
    this.suffix,
    this.hintText,
    this.errorText,
    this.enabled = true,
    this.numeric = false,
    this.maxLength,
    this.inputFormatters,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? suffix;
  final String? hintText;
  final String? errorText;
  final bool enabled;
  final bool numeric;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder edge(Color color, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.inner),
      borderSide: BorderSide(color: color, width: w),
    );
    final hasError = errorText != null;
    final idle = hasError
        ? edge(AppColors.tintInk, 2)
        : edge(Colors.transparent, 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppStyle.label.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.ink2,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 56,
          child: TextField(
            controller: controller,
            enabled: enabled,
            maxLength: maxLength,
            inputFormatters: inputFormatters,
            keyboardType: numeric
                ? const TextInputType.numberWithOptions(decimal: true)
                : null,
            onChanged: onChanged,
            cursorColor: AppColors.brand,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: hintText,
              hintStyle: AppStyle.body.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.ink3,
              ),
              suffixText: suffix,
              suffixStyle: AppStyle.label.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink3,
              ),
              filled: true,
              fillColor: AppColors.soft,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 17,
              ),
              border: idle,
              enabledBorder: idle,
              disabledBorder: idle,
              focusedBorder: edge(AppColors.selected, 2),
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              errorText!,
              style: AppStyle.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.tintInk,
              ),
            ),
          ),
      ],
    );
  }
}

/// A labelled number box. Empty reads as "not set", which for a fee is zero
/// and for a limit is no limit at all — the caller decides which.
class SettingsNumberField extends StatelessWidget {
  const SettingsNumberField({
    super.key,
    required this.controller,
    required this.label,
    this.suffix,
    this.width = 200,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? suffix;
  final double width;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: _SettingsInput(
        controller: controller,
        label: label,
        suffix: suffix,
        numeric: true,
        onChanged: onChanged,
      ),
    );
  }
}

/// Текстовое поле набора: название, адрес, порт. Ширину задаёт родитель.
class SettingsTextField extends StatelessWidget {
  const SettingsTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.suffix,
    this.errorText,
    this.enabled = true,
    this.numeric = false,
    this.maxLength,
    this.inputFormatters,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final String? suffix;
  final String? errorText;
  final bool enabled;
  final bool numeric;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => _SettingsInput(
    controller: controller,
    label: label,
    hintText: hintText,
    suffix: suffix,
    errorText: errorText,
    enabled: enabled,
    numeric: numeric,
    maxLength: maxLength,
    inputFormatters: inputFormatters,
    onChanged: onChanged,
  );
}

/// Строка-выключатель: название, серая подпись под ним, выключатель справа;
/// строки делит волосок. Новая настройка «да/нет» — ещё одна такая строка.
class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.hint,
  });

  final String label;
  final String? hint;
  final bool value;

  /// Null — строка видна, но не нажимается (идёт сохранение).
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hair)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppStyle.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (hint != null)
                  Text(
                    hint!,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink3,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          DsSwitch(value: value, onChanged: onChanged, semanticLabel: label),
        ],
      ),
    );
  }
}

/// Выбор одного из нескольких таблетками; выбранная — чёрная.
class SettingsChoice<T> extends StatelessWidget {
  const SettingsChoice({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.label,
    this.hint,
  });

  /// Значение и подпись таблетки.
  final List<(T, String)> items;
  final T? value;

  /// Null — выбор виден, но не нажимается.
  final ValueChanged<T>? onChanged;
  final String? label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: AppStyle.label.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.ink2,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (item, text) in items)
              GlassPill(
                label: text,
                selected: item == value,
                tone: item == value
                    ? GlassPillTone.selected
                    : GlassPillTone.strong,
                height: AppLayout.touchMin,
                horizontalPadding: 16,
                blur: false,
                onPressed: onChanged == null ? null : () => onChanged!(item),
              ),
          ],
        ),
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SettingsNote(hint!),
          ),
      ],
    );
  }
}

/// Серая пояснительная строка под полем.
class SettingsNote extends StatelessWidget {
  const SettingsNote(this.text, {super.key, this.color = AppColors.ink3});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppStyle.caption.copyWith(fontWeight: FontWeight.w600, color: color),
  );
}

/// Кнопка внутри части раздела: чёрная — «Сохранить» этой части, белая —
/// всё остальное. Красной здесь не бывает: красное на экране одно, и это
/// плитка справа.
class SettingsButton extends StatelessWidget {
  const SettingsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.danger = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool danger;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => GlassPill(
    label: label,
    icon: icon,
    tone: primary
        ? GlassPillTone.selected
        : danger
        ? GlassPillTone.danger
        : GlassPillTone.strong,
    height: AppLayout.control,
    blur: false,
    onPressed: onPressed,
  );
}

/// Стеклянное окно формы: заголовок, лист с полями и строка кнопок.
class SettingsFormWindow extends StatefulWidget {
  const SettingsFormWindow({
    super.key,
    required this.title,
    required this.children,
    required this.buttons,
    this.subtitle,
    this.leadingButton,
    this.maxWidth = 620,
    this.busy = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  /// Кнопки справа внизу: отмена и главное действие окна.
  final List<Widget> buttons;

  /// Кнопка слева внизу — удаление.
  final Widget? leadingButton;
  final double maxWidth;

  /// Идёт сохранение: окно не закрывается («назад»), пока оно не
  /// кончилось. Кнопки выключает сама форма.
  final bool busy;

  @override
  State<SettingsFormWindow> createState() => _SettingsFormWindowState();
}

/// Окно открывают с `barrierDismissible: false`: ни касание мимо, ни Esc
/// его не закрывают. Остаётся системное «назад» — во время сохранения оно
/// не действует, а если поля уже трогали, спрашивает «Выйти без
/// сохранения?», чтобы набранное не терялось молча. «Отмена» закрывает сразу — это
/// сказанное словами решение.
class _SettingsFormWindowState extends State<SettingsFormWindow> {
  /// Поля окна трогали — касанием или клавишей.
  bool _touched = false;

  void _touch() {
    if (!_touched) setState(() => _touched = true);
  }

  Future<void> _askToLeave() async {
    final l10n = l10nOfRead(context);
    final navigator = Navigator.of(context);
    final leave = await showConfirmDialog(
      context: context,
      title: l10n.discardChangesTitle,
      message: l10n.discardChangesMessage,
      cancelLabel: l10n.keepEditing,
      confirmLabel: l10n.discardChanges,
    );
    if (leave == true && mounted && !widget.busy) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    final subtitle = widget.subtitle;
    final children = widget.children;
    final buttons = widget.buttons;
    final leadingButton = widget.leadingButton;
    final maxWidth = widget.maxWidth;
    return PopScope(
      canPop: !widget.busy && !_touched,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || widget.busy) return;
        _askToLeave();
      },
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppSpace.g7),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: GlassSurface(
            level: GlassLevel.solid,
            radius: AppRadius.card,
            padding: const EdgeInsets.all(AppSpace.g7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: AppStyle.sum.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle,
                      style: AppStyle.label.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink2,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpace.g6),
                Flexible(
                  // Что в полях что-то меняли, окно узнаёт по касанию или
                  // клавише внутри них — формам об этом говорить не нужно.
                  child: Focus(
                    canRequestFocus: false,
                    skipTraversal: true,
                    onKeyEvent: (_, event) {
                      if (event.logicalKey != LogicalKeyboardKey.escape) {
                        _touch();
                      }
                      return KeyEventResult.ignored;
                    },
                    child: Listener(
                      onPointerDown: (_) => _touch(),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: children,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.g7),
                Row(
                  children: [
                    ?leadingButton,
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: AppSpace.g3,
                        runSpacing: AppSpace.g3,
                        children: buttons,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Строка принтера по макету `GlassSettings`: значок в мягкой плашке,
/// название с пометками и серая вторая строка, ширина бумаги, состояние,
/// «Проверить» и карандаш. 64 px, строки делит волосок.
class SettingsPrinterRow extends StatelessWidget {
  const SettingsPrinterRow({
    super.key,
    required this.icon,
    required this.name,
    required this.sub,
    required this.stateLabel,
    required this.stateKind,
    required this.editTooltip,
    required this.testLabel,
    this.badges = const [],
    this.paper = '',
    this.subWarns = false,
    this.off = false,
    this.showTest = true,
    this.onTest,
    this.onEdit,
    this.last = false,
  });

  final GlassIcons icon;
  final String name;
  final List<String> badges;
  final String sub;

  /// Вторая строка — предупреждение (блюда не печатаются).
  final bool subWarns;

  /// «80 мм»; пусто — бокс ширины бумаги не знает.
  final String paper;
  final String stateLabel;
  final GlassChipKind stateKind;

  /// Отключённый принтер: название и значок серые.
  final bool off;
  final bool showTest;
  final String testLabel;
  final VoidCallback? onTest;
  final String editTooltip;
  final VoidCallback? onEdit;
  final bool last;

  /// Уже этой ширины «Проверить» остаётся значком, а состоянию хватает
  /// места по подписи.
  static const double compactBelow = 760;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < compactBelow;
        return Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            border: last
                ? null
                : const Border(bottom: BorderSide(color: AppColors.hair)),
          ),
          child: Row(
            children: [
              Container(
                width: AppLayout.touchMin,
                height: AppLayout.touchMin,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.soft2,
                  borderRadius: BorderRadius.circular(AppRadius.inner),
                ),
                child: GlassGlyph(
                  icon,
                  size: 22,
                  color: off ? AppColors.ink3 : AppColors.ink,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppStyle.body.copyWith(
                              fontWeight: FontWeight.w700,
                              color: off ? AppColors.ink3 : AppColors.ink,
                            ),
                          ),
                        ),
                        for (final badge in badges) ...[
                          const SizedBox(width: 8),
                          GlassChip(label: badge),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.caption.copyWith(
                        fontWeight: subWarns
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: subWarns ? AppColors.waitInk : AppColors.ink3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 52,
                child: Text(
                  paper,
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: AppStyle.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: compact ? 104 : 176,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: GlassChip(label: stateLabel, kind: stateKind),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: compact ? AppLayout.touchMin : 136,
                child: !showTest
                    ? null
                    : Align(
                        alignment: Alignment.centerRight,
                        child: compact
                            ? GlassIconButton(
                                icon: Icons.print_outlined,
                                tooltip: testLabel,
                                size: AppLayout.touchMin,
                                level: GlassLevel.strong,
                                blur: false,
                                onPressed: onTest,
                              )
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                child: GlassPill(
                                  label: testLabel,
                                  icon: Icons.print_outlined,
                                  tone: GlassPillTone.strong,
                                  height: AppLayout.touchMin,
                                  horizontalPadding: AppSpace.g6,
                                  blur: false,
                                  onPressed: onTest,
                                ),
                              ),
                      ),
              ),
              const SizedBox(width: 12),
              GlassIconButton(
                icon: Icons.edit_outlined,
                tooltip: editTooltip,
                size: AppLayout.touchMin,
                level: GlassLevel.strong,
                blur: false,
                onPressed: onEdit,
              ),
            ],
          ),
        );
      },
    );
  }
}
