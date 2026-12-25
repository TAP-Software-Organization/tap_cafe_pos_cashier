import 'dart:async';

import 'package:flutter/material.dart';
import 'glass_icons.dart';

import '../../l10n/app_localizations.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import 'glass_controls.dart';
import 'glass_surface.dart';

/// Раскладка экранной клавиатуры.
enum GlassKeyboardLayout {
  ru('РУ', 'АБВ'),
  tm('TM', 'ABÇ'),
  en('EN', 'ABC');

  const GlassKeyboardLayout(this.code, this.lettersKey);

  /// Что написано на клавише смены языка.
  final String code;

  /// Что написано на клавише возврата от знаков к буквам.
  final String lettersKey;
}

/// Подписи клавиатуры. Буквы от языка кассы не зависят, а «Готово»,
/// «Пробел» и имена клавиш-значков — зависят.
class GlassKeyboardLabels {
  const GlassKeyboardLabels({
    this.done = 'Done',
    this.space = 'Space',
    this.clearAll = 'Clear all',
    this.hide = 'Hide keyboard',
    this.shift = 'Capitals',
    this.backspace = 'Backspace',
    this.switchLanguage = 'Switch language',
    this.cursorLeft = 'Cursor left',
    this.cursorRight = 'Cursor right',
  });

  /// Подписи на языке кассы: `GlassKeyboardLabels.of(l10nOf(context))`.
  factory GlassKeyboardLabels.of(AppLocalizations l10n) => GlassKeyboardLabels(
    done: l10n.kbDone,
    space: l10n.kbSpace,
    clearAll: l10n.kbClearAll,
    hide: l10n.kbHide,
    shift: l10n.kbShift,
    backspace: l10n.kbBackspace,
    switchLanguage: l10n.kbSwitchLanguage,
    cursorLeft: l10n.kbCursorLeft,
    cursorRight: l10n.kbCursorRight,
  );

  final String done;
  final String space;
  final String clearAll;
  final String hide;
  final String shift;
  final String backspace;
  final String switchLanguage;
  final String cursorLeft;
  final String cursorRight;
}

enum _Shift { off, once, locked }

/// Своя экранная клавиатура кассы: три раскладки — русская, туркменская,
/// английская.
///
/// Системная клавиатура Windows на кассе не вызывается: текст набирают этой.
/// Цифры (сумма, количество, телефон) — не ею, а `GlassNumpad`.
///
/// Клавиатура правит [controller] на месте: вставляет на место курсора,
/// заменяет выделенное, стирает, двигает курсор стрелками. Фокус она не
/// берёт и к полям сама не привязывается — экран показывает её, когда нужен
/// текст, и отдаёт ей контроллер того, что вводят.
///
/// Над клавишами — поле с подписью [label], что вводим, чтобы не терять
/// контекст (`showField: false`, если поле у экрана своё).
///
/// ```dart
/// GlassKeyboard(
///   controller: _search,
///   label: l10n.search,
///   labels: GlassKeyboardLabels.of(l10n),
///   onDone: _closeKeyboard,
///   onHide: _closeKeyboard,
/// )
/// ```
///
/// Высота постоянная: 370 px с полем, 308 без; ширину берёт у родителя.
/// «ё» — долгим нажатием на «е».
class GlassKeyboard extends StatefulWidget {
  const GlassKeyboard({
    super.key,
    required this.controller,
    this.label,
    this.labels = const GlassKeyboardLabels(),
    this.initialLayout = GlassKeyboardLayout.ru,
    this.layouts = GlassKeyboardLayout.values,
    this.onLayoutChanged,
    this.onDone,
    this.onHide,
    this.onChanged,
    this.showField = true,
    this.capitalizeFirst = false,
    this.maxLength,
    this.blur,
  }) : assert(layouts.length > 0);

  final TextEditingController controller;

  /// Что вводим: «Найти блюдо», «Имя гостя».
  final String? label;
  final GlassKeyboardLabels labels;
  final GlassKeyboardLayout initialLayout;

  /// Какие раскладки есть и в каком порядке их листает клавиша языка.
  final List<GlassKeyboardLayout> layouts;
  final ValueChanged<GlassKeyboardLayout>? onLayoutChanged;

  /// «Готово». Null — клавиша серая.
  final VoidCallback? onDone;

  /// «Скрыть клавиатуру» в строке поля. Null — клавиши нет.
  final VoidCallback? onHide;

  /// Текст изменился с клавиатуры (не от движения курсора).
  final ValueChanged<String>? onChanged;
  final bool showField;

  /// Первая буква пустого поля — заглавная (имя гостя).
  final bool capitalizeFirst;
  final int? maxLength;
  final bool? blur;

  /// Высота клавиатуры с полем и без.
  static const double heightWithField = 370;
  static const double heightKeysOnly = 308;

  @override
  State<GlassKeyboard> createState() => GlassKeyboardState();
}

class GlassKeyboardState extends State<GlassKeyboard> {
  static const _letters = <GlassKeyboardLayout, List<List<String>>>{
    GlassKeyboardLayout.ru: [
      ['й', 'ц', 'у', 'к', 'е', 'н', 'г', 'ш', 'щ', 'з', 'х', 'ъ'],
      ['ф', 'ы', 'в', 'а', 'п', 'р', 'о', 'л', 'д', 'ж', 'э'],
      ['я', 'ч', 'с', 'м', 'и', 'т', 'ь', 'б', 'ю'],
    ],
    GlassKeyboardLayout.tm: [
      ['ä', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p', 'ň', 'ö'],
      ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l', 'ş', 'ü'],
      ['z', 'ý', 'ç', 'ž', 'b', 'n', 'm'],
    ],
    GlassKeyboardLayout.en: [
      ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'],
      ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'],
      ['z', 'x', 'c', 'v', 'b', 'n', 'm'],
    ],
  };

  static const _symbols = <List<String>>[
    ['!', '@', '#', '№', '%', '&', '*', '(', ')', '+', '=', '?'],
    [':', ';', '"', "'", '«', '»', '_', '~', '<', '>', '^'],
    ['[', ']', '{', '}', r'\', '|', '°', r'$', '€'],
  ];

  /// Вторая буква под долгим нажатием.
  static const _alternates = <String, String>{'е': 'ё'};

  late GlassKeyboardLayout _layout;
  _Shift _shift = _Shift.off;
  bool _symbolsOn = false;
  Timer? _repeat;
  final ScrollController _fieldScroll = ScrollController();
  final GlobalKey _caretKey = GlobalKey();

  /// Текущая раскладка — экрану, который хочет её запомнить.
  GlassKeyboardLayout get layout => _layout;

  @override
  void initState() {
    super.initState();
    _layout = widget.layouts.contains(widget.initialLayout)
        ? widget.initialLayout
        : widget.layouts.first;
    widget.controller.addListener(_onControllerChanged);
    _autoCapitalize();
  }

  @override
  void didUpdateWidget(GlassKeyboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _autoCapitalize();
    }
    if (!widget.layouts.contains(_layout)) _layout = widget.layouts.first;
  }

  @override
  void dispose() {
    _repeat?.cancel();
    widget.controller.removeListener(_onControllerChanged);
    _fieldScroll.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    setState(_autoCapitalize);
    if (widget.showField) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealCaret());
    }
  }

  void _autoCapitalize() {
    if (widget.capitalizeFirst &&
        widget.controller.text.isEmpty &&
        _shift == _Shift.off) {
      _shift = _Shift.once;
    }
  }

  void _revealCaret() {
    final ctx = _caretKey.currentContext;
    if (!mounted || ctx == null || !_fieldScroll.hasClients) return;
    Scrollable.ensureVisible(ctx, alignment: 0.9);
  }

  // ------------------------------------------------------------- правка

  /// Где курсор: начало и конец выделения. У контроллера, которого ещё не
  /// касались, выделения нет — тогда курсор в конце.
  (int, int) get _range {
    final v = widget.controller.value;
    final len = v.text.length;
    final s = v.selection;
    if (!s.isValid) return (len, len);
    return (s.start.clamp(0, len), s.end.clamp(0, len));
  }

  void _set(String text, int cursor, {bool changed = true}) {
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor),
    );
    if (changed) widget.onChanged?.call(text);
  }

  /// Вставляет [s] на место курсора, заменяя выделенное.
  void insert(String s) {
    final text = widget.controller.text;
    final (start, end) = _range;
    final next = text.replaceRange(start, end, s);
    final limit = widget.maxLength;
    if (limit != null && next.characters.length > limit) return;
    _set(next, start + s.length);
  }

  /// Стирает выделенное или знак перед курсором.
  void backspace() {
    final text = widget.controller.text;
    final (start, end) = _range;
    if (start != end) {
      _set(text.replaceRange(start, end, ''), start);
      return;
    }
    if (start == 0) return;
    final before = text.substring(0, start).characters.skipLast(1).toString();
    _set(before + text.substring(start), before.length);
  }

  void clear() {
    if (widget.controller.text.isEmpty) return;
    _set('', 0);
  }

  void _moveCursor(int direction) {
    final text = widget.controller.text;
    final (start, end) = _range;
    int next;
    if (start != end) {
      next = direction < 0 ? start : end;
    } else if (direction < 0) {
      next = text.substring(0, start).characters.skipLast(1).toString().length;
    } else {
      final after = text.substring(start).characters;
      next = after.isEmpty ? start : start + after.first.length;
    }
    _set(text, next, changed: false);
  }

  void _typeLetter(String ch) {
    final upper = _shift != _Shift.off;
    insert(upper ? ch.toUpperCase() : ch);
    if (_shift == _Shift.once) setState(() => _shift = _Shift.off);
  }

  void _toggleShift() {
    setState(() {
      _shift = switch (_shift) {
        _Shift.off => _Shift.once,
        _Shift.once => _Shift.locked,
        _Shift.locked => _Shift.off,
      };
    });
  }

  void _nextLayout() {
    final all = widget.layouts;
    if (all.length < 2) return;
    setState(() {
      _layout = all[(all.indexOf(_layout) + 1) % all.length];
      _symbolsOn = false;
    });
    widget.onLayoutChanged?.call(_layout);
  }

  void _startRepeat() {
    _repeat?.cancel();
    _repeat = Timer.periodic(
      const Duration(milliseconds: 70),
      (_) => backspace(),
    );
  }

  void _stopRepeat() {
    _repeat?.cancel();
    _repeat = null;
  }

  // ------------------------------------------------------------- вид

  static const double _gap = AppSpace.g2;

  Widget _row(List<Widget> cells) {
    final children = <Widget>[];
    for (var i = 0; i < cells.length; i++) {
      if (i > 0) children.add(const SizedBox(width: _gap));
      children.add(cells[i]);
    }
    return SizedBox(
      height: AppLayout.key,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  /// Пустое место по краям короткого ряда. Доли — в половинках клавиши.
  Widget _pad(int halves) => Expanded(flex: halves, child: const SizedBox());

  Widget _char(String ch, {int flex = 2, String? value}) {
    final alt = _alternates[ch];
    return Expanded(
      flex: flex,
      child: _Key(
        onTap: () => insert(value ?? ch),
        onLongPress: alt == null ? null : () => insert(alt),
        child: Text(ch, style: _keyText),
      ),
    );
  }

  Widget _letter(String ch) {
    final upper = _shift != _Shift.off;
    final shown = upper ? ch.toUpperCase() : ch;
    final alt = _alternates[ch];
    return Expanded(
      flex: 2,
      child: _Key(
        onTap: () => _typeLetter(ch),
        onLongPress: alt == null ? null : () => _typeLetter(alt),
        child: Text(shown, style: _keyText),
      ),
    );
  }

  Widget _service({
    required Widget child,
    required VoidCallback? onTap,
    required String semantics,
    String? semanticsValue,
    int flex = 3,
    bool active = false,
  }) {
    return Expanded(
      flex: flex,
      // Имя клавиши — то, что она делает; то, что на ней нарисовано
      // (значок, «РУ»), читалке не нужно и в имя не подмешивается.
      child: Semantics(
        button: true,
        label: semantics,
        value: semanticsValue,
        toggled: active ? true : null,
        excludeSemantics: true,
        child: _Key(service: true, active: active, onTap: onTap, child: child),
      ),
    );
  }

  static TextStyle get _keyText =>
      AppStyle.h4Medium.copyWith(fontSize: 21, height: 1, color: AppColors.ink);

  static TextStyle get _serviceText => AppStyle.body.copyWith(
    fontWeight: FontWeight.w700,
    height: 1,
    color: AppColors.ink,
  );

  Widget _field() {
    final labels = widget.labels;
    final text = widget.controller.text;
    final (start, end) = _range;
    final textStyle = AppStyle.h4Bold.copyWith(
      fontSize: 22,
      height: 26 / 22,
      color: AppColors.ink,
    );

    return SizedBox(
      height: 56,
      child: Row(
        children: [
          if (widget.label != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(
                  widget.label!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.label.copyWith(color: AppColors.ink3),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: BorderRadius.circular(AppRadius.tile),
                // Поле, в которое пишут, обведено чёрным.
                border: Border.all(color: AppColors.selected, width: 2),
              ),
              child: SingleChildScrollView(
                controller: _fieldScroll,
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(text.substring(0, start), style: textStyle),
                    if (start != end)
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Color(0x33E5231A),
                        ),
                        child: Text(
                          text.substring(start, end),
                          style: textStyle,
                        ),
                      ),
                    Container(
                      key: _caretKey,
                      width: 2,
                      height: 26,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    Text(text.substring(end), style: textStyle),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 48,
            height: AppLayout.key,
            child: Semantics(
              button: true,
              label: labels.clearAll,
              child: _Key(
                service: true,
                onTap: clear,
                child: const GlassGlyph.of(
                  Icons.close,
                  size: 24,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          if (widget.onHide != null) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 48,
              height: AppLayout.key,
              child: Semantics(
                button: true,
                label: labels.hide,
                child: _Key(
                  service: true,
                  onTap: widget.onHide,
                  child: const GlassGlyph.of(
                    Icons.keyboard_arrow_down,
                    size: 26,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final labels = widget.labels;
    final rows = _symbolsOn ? _symbols : _letters[_layout]!;
    Widget cell(String ch) => _symbolsOn ? _char(ch) : _letter(ch);

    // Ряды 12, 11 и 9 клавиш занимают одну ширину: короткий ряд добирает её
    // пустыми местами по краям (доли — в половинках клавиши).
    final pad1 = 12 - rows[0].length;
    final pad2 = 12 - rows[1].length;
    final pad3 = 9 - rows[2].length;

    // Что будет дальше, в порядке переключения: на «TM» написано
    // «EN · РУ».
    final all = widget.layouts;
    final at = all.indexOf(_layout);
    final others = [
      for (var i = 1; i < all.length; i++) all[(at + i) % all.length].code,
    ].join(' · ');

    return GlassSurface(
      radius: AppRadius.card,
      padding: const EdgeInsets.all(12),
      blur: widget.blur,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showField) ...[_field(), const SizedBox(height: _gap)],
          _row([
            for (final d in '1234567890'.characters) _char(d),
            _char('−', value: '-'),
            _char('/'),
          ]),
          const SizedBox(height: _gap),
          _row([
            if (pad1 > 0) _pad(pad1),
            for (final ch in rows[0]) cell(ch),
            if (pad1 > 0) _pad(pad1),
          ]),
          const SizedBox(height: _gap),
          _row([
            if (pad2 > 0) _pad(pad2),
            for (final ch in rows[1]) cell(ch),
            if (pad2 > 0) _pad(pad2),
          ]),
          const SizedBox(height: _gap),
          _row([
            _service(
              semantics: labels.shift,
              active: !_symbolsOn && _shift != _Shift.off,
              onTap: _symbolsOn ? null : _toggleShift,
              child: GlassGlyph.of(
                _shift == _Shift.locked
                    ? Icons.keyboard_capslock
                    : Icons.arrow_upward,
                size: 24,
              ),
            ),
            if (pad3 > 0) _pad(pad3),
            for (final ch in rows[2]) cell(ch),
            if (pad3 > 0) _pad(pad3),
            Expanded(
              flex: 3,
              child: Semantics(
                button: true,
                label: labels.backspace,
                child: GestureDetector(
                  onLongPressStart: (_) => _startRepeat(),
                  onLongPressEnd: (_) => _stopRepeat(),
                  onLongPressCancel: _stopRepeat,
                  child: _Key(
                    service: true,
                    onTap: backspace,
                    child: const GlassGlyph.of(
                      Icons.backspace_outlined,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ]),
          const SizedBox(height: _gap),
          _row([
            _service(
              semantics: _symbolsOn ? _layout.lettersKey : '?123',
              onTap: () => setState(() => _symbolsOn = !_symbolsOn),
              child: Text(
                _symbolsOn ? _layout.lettersKey : '?123',
                style: _serviceText,
              ),
            ),
            _service(
              semantics: labels.switchLanguage,
              semanticsValue: _layout.code,
              onTap: widget.layouts.length > 1 ? _nextLayout : null,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _layout.code,
                    style: AppStyle.b1Bold.copyWith(
                      height: 1.1,
                      color: AppColors.ink,
                    ),
                  ),
                  if (others.isNotEmpty)
                    Text(
                      others,
                      maxLines: 1,
                      style: AppStyle.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: AppColors.ink3,
                      ),
                    ),
                ],
              ),
            ),
            _char(','),
            Expanded(
              flex: 10,
              child: _Key(
                onTap: () => insert(' '),
                child: Text(
                  labels.space,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _serviceText,
                ),
              ),
            ),
            _char('.'),
            _service(
              flex: 2,
              semantics: labels.cursorLeft,
              onTap: () => _moveCursor(-1),
              child: const GlassGlyph.of(Icons.chevron_left, size: 24),
            ),
            _service(
              flex: 2,
              semantics: labels.cursorRight,
              onTap: () => _moveCursor(1),
              child: const GlassGlyph.of(Icons.chevron_right, size: 24),
            ),
            Expanded(
              flex: 4,
              child: GlassPrimaryButton(
                label: labels.done,
                icon: Icons.check,
                height: AppLayout.key,
                radius: AppRadius.inner,
                onPressed: widget.onDone,
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

/// Клавиша. Буква — плотное стекло; служебная — серая.
class _Key extends StatelessWidget {
  const _Key({
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.service = false,
    this.active = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool service;

  /// Нажатая служебная: включённые заглавные.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final fg = active
        ? AppColors.onSelected
        : (onTap == null ? AppColors.textFaint : AppColors.ink);
    return GlassSurface(
      level: active
          ? GlassLevel.selected
          : (service ? GlassLevel.soft : GlassLevel.strong),
      color: service && !active ? AppColors.soft2 : null,
      shadow: active ? const [] : null,
      radius: AppRadius.inner,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Center(
        child: IconTheme.merge(
          data: IconThemeData(color: fg),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: fg),
            child: child,
          ),
        ),
      ),
    );
  }
}
