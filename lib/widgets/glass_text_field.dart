import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../providers/language_provider.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Какую свою клавиатуру поле показывает по касанию.
enum GlassFieldKeyboard {
  /// По `keyboardType`: число и телефон — цифровая панель, остальное —
  /// буквенная клавиатура.
  auto,

  /// Буквенная `GlassKeyboard` (RU/TM/EN) во всю ширину экрана.
  text,

  /// Цифровая панель `GlassNumpad` в правом нижнем углу.
  numpad,

  /// Своя панель стоит на самом экране (сумма на оплате и на смене): палец
  /// поле не фокусирует и ничего не выдвигает, экран узнаёт о касании из
  /// `onTouch` и сам направляет в это поле свою `GlassNumpad`.
  inline,

  /// Никакой: поле ведёт себя как обычный `TextField`.
  none,
}

/// Что сейчас показано снизу экрана. Одна клавиатура на всю кассу.
///
/// Экрану, который хочет подвинуться и не оказаться под клавиатурой, —
/// [GlassKeyboardAvoider]; тому, кто хочет закрыть её сам (ушли со страницы,
/// сохранили форму), — `GlassKeyboardController.instance.hide()`.
class GlassKeyboardController extends ChangeNotifier {
  GlassKeyboardController._();

  static final GlassKeyboardController instance = GlassKeyboardController._();

  _GlassTextFieldState? _owner;
  OverlayEntry? _entry;
  double _height = 0;

  /// Раскладка, на которой кассир остановился: следующая клавиатура
  /// открывается на ней же.
  GlassKeyboardLayout? _lastLayout;

  /// Цифровая панель встаёт в угол, противоположный полю: поле в правой
  /// шторке не должно оказаться под ней.
  bool _numpadOnLeft = false;

  static bool _isOnRightHalf(_GlassTextFieldState owner) {
    final box = owner.context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    final width = MediaQuery.maybeSizeOf(owner.context)?.width;
    if (width == null) return false;
    final center = box.localToGlobal(box.size.center(Offset.zero)).dx;
    return center > width / 2;
  }

  /// Показана ли своя клавиатура.
  bool get isShown => _owner != null;

  /// Сколько экрана снизу она занимает вместе с полем вокруг. Ноль, когда
  /// скрыта.
  double get height => _height;

  void _changed() => notifyListeners();

  /// Убирает клавиатуру. Ничего не делает, если её нет.
  void hide() {
    final owner = _owner;
    if (owner == null) return;
    _owner = null;
    _entry?.remove();
    _entry?.dispose();
    _entry = null;
    _height = 0;
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    owner._onKeyboardChanged();
    notifyListeners();
  }

  void _show(_GlassTextFieldState owner) {
    if (_owner == owner) return;
    final overlay = Overlay.maybeOf(owner.context, rootOverlay: true);
    if (overlay == null) return;

    final previous = _owner;
    _owner = owner;
    _numpadOnLeft = _isOnRightHalf(owner);
    _height = owner._numpad ? _NumpadPanel.height : _TextPanel.height;
    if (_entry == null) {
      _entry = OverlayEntry(builder: (_) => const _KeyboardHost());
      overlay.insert(_entry!);
      HardwareKeyboard.instance.addHandler(_onHardwareKey);
    }
    previous?._onKeyboardChanged();
    owner._onKeyboardChanged();
    notifyListeners();
  }

  /// Поле, по которому открыли клавиатуру, фокуса не берёт (иначе Windows
  /// выдвинула бы свою). Чтобы подключённая к кассе настоящая клавиатура и
  /// сканер всё равно писали в него, нажатия читаются здесь. Когда фокус
  /// стоит в каком-то поле по-настоящему, это его дело — не вмешиваемся.
  bool _onHardwareKey(KeyEvent event) {
    final owner = _owner;
    if (owner == null || !owner.mounted) return false;
    if (event is KeyUpEvent) return false;

    final focus = FocusManager.instance.primaryFocus?.context;
    if (focus != null &&
        (focus.widget is EditableText ||
            focus.findAncestorWidgetOfExactType<EditableText>() != null)) {
      return false;
    }

    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed || keys.isAltPressed) {
      return false;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      hide();
      return true;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      owner._done();
      return true;
    }
    if (key == LogicalKeyboardKey.backspace) {
      owner._backspace();
      return true;
    }
    final ch = event.character;
    if (ch == null || ch.isEmpty) return false;
    final code = ch.codeUnitAt(0);
    if (code < 0x20 || code == 0x7f) return false;
    owner._insert(ch);
    return true;
  }
}

/// Двигает содержимое, чтобы оно не оказалось под своей клавиатурой.
///
/// Пока клавиатура показана, потомки видят её высоту в
/// `MediaQuery.viewInsets.bottom` — так же, как видели бы системную. `Scaffold`,
/// диалог и шторка, которые уже умеют уступать место системной клавиатуре,
/// уступают и этой. Ставится над экраном или диалогом:
///
/// ```dart
/// GlassKeyboardAvoider(child: Scaffold(body: form))
/// ```
///
/// Без неё клавиатура просто ложится поверх нижней части экрана; что
/// набирают, видно в её собственной строке.
class GlassKeyboardAvoider extends StatelessWidget {
  const GlassKeyboardAvoider({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: GlassKeyboardController.instance,
      child: child,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final own = GlassKeyboardController.instance.height;
        final inset = own > media.viewInsets.bottom
            ? own
            : media.viewInsets.bottom;
        // MediaQuery стоит всегда, а не только при клавиатуре: иначе дерево
        // под ним пересоздавалось бы при каждом её появлении.
        return MediaQuery(
          data: media.copyWith(
            viewInsets: media.viewInsets.copyWith(bottom: inset),
          ),
          child: child!,
        );
      },
    );
  }
}

/// Текстовое поле кассы со своей экранной клавиатурой.
///
/// Касание пальцем поле **не фокусирует** — снизу экрана выезжает
/// `GlassKeyboard` (или цифровая панель) и правит [controller] напрямую.
/// Так системная клавиатура Windows не появляется вовсе, а сторож
/// `windows_osk_guard` считает касание «не по тексту» и ничего не открывает.
///
/// Мышь и настоящая клавиатура работают как в обычном поле: щелчок мышью
/// ставит фокус и курсор, свою клавиатуру не показывает. Если по полю
/// коснулись пальцем, а печатают на подключённой клавиатуре (или сканером) —
/// нажатия тоже попадают в поле.
///
/// По параметрам повторяет `DsField`, так что замена — переименование:
///
/// ```dart
/// GlassTextField(
///   label: l10n.customerName,
///   controller: _name,
///   capitalizeFirst: true,
///   onChanged: (_) => setState(() {}),
/// )
/// ```
///
/// Поиск — [GlassTextField.search].
class GlassTextField extends StatefulWidget {
  const GlassTextField({
    super.key,
    required this.controller,
    this.label = '',
    this.hintText,
    this.keyboardLabel,
    this.keyboardType,
    this.keyboard = GlassFieldKeyboard.auto,
    this.onChanged,
    this.onSubmitted,
    this.errorText,
    this.maxLength,
    this.enabled = true,
    this.inputFormatters,
    this.minLines,
    this.maxLines = 1,
    this.obscureText = false,
    this.capitalizeFirst = false,
    this.initialLayout,
    this.focusNode,
    this.autofocus = false,
    this.prefixIcon,
    this.suffixIcon,
    this.textAlign = TextAlign.start,
    this.style,
    this.keyboardOnMouse = false,
    this.width,
    this.onTouch,
    this.highlighted,
    this.contentPadding,
    this.radius = AppRadius.inner,
    this.fillColor,
    this.prefixText,
    this.textInputAction,
    this.validator,
    this.autovalidateMode,
    this.helperText,
    this.suffixText,
  }) : _search = false;

  /// Поле поиска: лупа слева, крестик «стереть» справа, высота 48.
  const GlassTextField.search({
    super.key,
    required this.controller,
    this.hintText,
    this.keyboardLabel,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.initialLayout,
    this.focusNode,
    this.autofocus = false,
    this.keyboardOnMouse = false,
    this.width,
  }) : _search = true,
       label = '',
       keyboardType = null,
       keyboard = GlassFieldKeyboard.text,
       errorText = null,
       maxLength = null,
       inputFormatters = null,
       minLines = null,
       maxLines = 1,
       obscureText = false,
       capitalizeFirst = false,
       prefixIcon = null,
       suffixIcon = null,
       textAlign = TextAlign.start,
       style = null,
       onTouch = null,
       highlighted = null,
       contentPadding = null,
       radius = AppRadius.inner,
       fillColor = null,
       prefixText = null,
       textInputAction = null,
       validator = null,
       autovalidateMode = null,
       helperText = null,
       suffixText = null;

  final TextEditingController controller;

  /// Подпись над полем. Пустая — без строки подписи.
  final String label;
  final String? hintText;

  /// Что написать в строке клавиатуры («Имя гостя»). По умолчанию — [label],
  /// а если её нет — [hintText].
  final String? keyboardLabel;
  final TextInputType? keyboardType;
  final GlassFieldKeyboard keyboard;

  /// Текст изменился: с настоящей клавиатуры или со своей.
  final ValueChanged<String>? onChanged;

  /// «Готово» на своей клавиатуре или Enter на настоящей.
  final ValueChanged<String>? onSubmitted;
  final String? errorText;
  final int? maxLength;
  final bool enabled;

  /// Действуют и на ввод со своей клавиатуры.
  final List<TextInputFormatter>? inputFormatters;
  final int? minLines;
  final int? maxLines;

  /// Пароль: в поле точки, а строки с набранным у клавиатуры нет.
  final bool obscureText;

  /// Первая буква пустого поля — заглавная (имя гостя).
  final bool capitalizeFirst;

  /// С какой раскладки начать. По умолчанию — последняя выбранная, а до
  /// первого выбора — по языку кассы.
  final GlassKeyboardLayout? initialLayout;
  final FocusNode? focusNode;
  final bool autofocus;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final TextAlign textAlign;
  final TextStyle? style;

  /// Показывать свою клавиатуру и по щелчку мыши. Обычно не нужно: у кого
  /// мышь, у того и клавиатура.
  final bool keyboardOnMouse;

  /// Ширина поля; null — сколько даст родитель.
  final double? width;

  /// Поля коснулись (пальцем или мышью). Нужен экранам со своей панелью
  /// ([GlassFieldKeyboard.inline]): по нему решают, в какое поле она пишет.
  final VoidCallback? onTouch;

  /// Обвести поле чёрным, как то, в которое пишут. Null — поле решает само
  /// (пишет своя клавиатура или стоит фокус).
  final bool? highlighted;
  final EdgeInsetsGeometry? contentPadding;
  final double radius;
  final Color? fillColor;

  /// Неизменяемое начало поля: «+993 ».
  final String? prefixText;
  final TextInputAction? textInputAction;

  /// Проверка для `Form`: с ней поле ведёт себя как `TextFormField` —
  /// `Form.validate()` его спрашивает, ошибка показывается под полем.
  /// Получает текущий текст контроллера. Явный [errorText] важнее.
  final FormFieldValidator<String>? validator;
  final AutovalidateMode? autovalidateMode;

  /// Пояснение под полем — видно и когда поле заполнено.
  final String? helperText;

  /// Неизменяемый хвост поля: «%».
  final String? suffixText;

  final bool _search;

  @override
  State<GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<GlassTextField> {
  static final Object _tapGroup = Object();

  FocusNode? _ownFocus;
  bool _mouseOver = false;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  GlassKeyboardController get _keyboard => GlassKeyboardController.instance;

  bool get _active => _keyboard._owner == this;

  GlassFieldKeyboard get _kind {
    if (widget.keyboard != GlassFieldKeyboard.auto) return widget.keyboard;
    final type = widget.keyboardType;
    if (type != null &&
        (type.index == TextInputType.number.index ||
            type.index == TextInputType.phone.index)) {
      return GlassFieldKeyboard.numpad;
    }
    return GlassFieldKeyboard.text;
  }

  bool get _numpad => _kind == GlassFieldKeyboard.numpad;

  bool get _usesKeyboard => widget.enabled && _kind != GlassFieldKeyboard.none;

  bool get _inline => _kind == GlassFieldKeyboard.inline;

  String? get _keyboardLabel {
    final own = widget.keyboardLabel;
    if (own != null) return own;
    if (widget.label.isNotEmpty) return widget.label;
    return widget.hintText;
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onText);
  }

  @override
  void didUpdateWidget(GlassTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
      if (_active) _keyboard._changed();
    }
    if (_active && !_usesKeyboard) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_keyboard._owner == this) _keyboard.hide();
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    if (_active) {
      // Убираем после кадра: сообщать слушателям посреди разборки дерева
      // нельзя.
      final keyboard = _keyboard;
      final self = this;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (keyboard._owner == self) keyboard.hide();
      });
    }
    _ownFocus?.dispose();
    super.dispose();
  }

  /// Состояние поля формы — когда у поля есть `validator`.
  FormFieldState<String>? _form;

  void _onText() {
    if (!mounted) return;
    // Форма узнаёт о правке, откуда бы она ни пришла: с настоящей
    // клавиатуры, со своей или из кода.
    final form = _form;
    if (form != null && form.value != widget.controller.text) {
      form.didChange(widget.controller.text);
    }
    // Крестик поиска появляется и исчезает вместе с текстом.
    if (widget._search) setState(() {});
  }

  void _onKeyboardChanged() {
    if (mounted) setState(() {});
  }

  // ------------------------------------------------------------- касание

  void _onTouch(TapDownDetails details) {
    widget.onTouch?.call();
    final mouse =
        details.kind == PointerDeviceKind.mouse ||
        details.kind == PointerDeviceKind.trackpad;
    if (mouse) {
      // Мышь, которая не успела «навестись»: ведём себя как обычное поле.
      _focus.requestFocus();
      final end = widget.controller.text.length;
      widget.controller.selection = TextSelection.collapsed(offset: end);
      if (!widget.keyboardOnMouse) return;
    }
    _open();
  }

  void _open() {
    if (!_usesKeyboard || _inline) return;
    // Курсор — в конец: поле без фокуса своего курсора не показывает, а
    // клавиатура пишет туда, где он стоит.
    final c = widget.controller;
    if (!c.selection.isValid) {
      c.selection = TextSelection.collapsed(offset: c.text.length);
    }
    _keyboard._show(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_active) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: const Duration(milliseconds: 150),
      );
    });
  }

  // ------------------------------------------------------------- правка

  (int, int) get _range {
    final v = widget.controller.value;
    final len = v.text.length;
    final s = v.selection;
    if (!s.isValid) return (len, len);
    return (s.start.clamp(0, len), s.end.clamp(0, len));
  }

  /// Ставит новое значение, пропустив его через [GlassTextField.inputFormatters]
  /// и [GlassTextField.maxLength], и сообщает экрану.
  void _apply(TextEditingValue old, TextEditingValue next) {
    var value = next;
    for (final f in widget.inputFormatters ?? const <TextInputFormatter>[]) {
      value = f.formatEditUpdate(old, value);
    }
    final limit = widget.maxLength;
    if (limit != null && value.text.characters.length > limit) value = old;
    final changed = value.text != old.text;
    if (widget.controller.value != value) widget.controller.value = value;
    if (changed) widget.onChanged?.call(value.text);
  }

  void _insert(String s) {
    final old = widget.controller.value;
    final (start, end) = _range;
    final text = old.text.replaceRange(start, end, s);
    _apply(
      old,
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: start + s.length),
      ),
    );
  }

  void _backspace() {
    final old = widget.controller.value;
    final (start, end) = _range;
    if (start != end) {
      _apply(
        old,
        TextEditingValue(
          text: old.text.replaceRange(start, end, ''),
          selection: TextSelection.collapsed(offset: start),
        ),
      );
      return;
    }
    if (start == 0) return;
    final before = old.text
        .substring(0, start)
        .characters
        .skipLast(1)
        .toString();
    _apply(
      old,
      TextEditingValue(
        text: before + old.text.substring(start),
        selection: TextSelection.collapsed(offset: before.length),
      ),
    );
  }

  void _clear() {
    final old = widget.controller.value;
    if (old.text.isEmpty) return;
    _apply(old, TextEditingValue.empty);
  }

  /// Значение до нажатия клавиши своей клавиатуры — чтобы прогнать правку
  /// через форматтеры так же, как её прогнал бы `TextField`.
  TextEditingValue? _beforeKey;

  void _rememberBeforeKey() => _beforeKey = widget.controller.value;

  /// `GlassKeyboard` уже записала новое значение в контроллер; здесь оно
  /// проходит форматтеры и уходит экрану.
  void _onKeyboardText(String _) {
    final now = widget.controller.value;
    final old = _beforeKey ?? now;
    _beforeKey = now;
    var value = now;
    for (final f in widget.inputFormatters ?? const <TextInputFormatter>[]) {
      value = f.formatEditUpdate(old, value);
    }
    if (value != now) {
      widget.controller.value = value;
      _beforeKey = value;
    }
    if (value.text != old.text) widget.onChanged?.call(value.text);
  }

  void _done() {
    final text = widget.controller.text;
    _keyboard.hide();
    widget.onSubmitted?.call(text);
  }

  // ------------------------------------------------------------- вид

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(widget.radius),
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final validator = widget.validator;
    if (validator == null) {
      _form = null;
      return _buildField(context, widget.errorText);
    }
    return FormField<String>(
      initialValue: widget.controller.text,
      autovalidateMode: widget.autovalidateMode,
      enabled: widget.enabled,
      validator: (_) => validator(widget.controller.text),
      builder: (state) {
        _form = state;
        return _buildField(context, widget.errorText ?? state.errorText);
      },
    );
  }

  Widget _buildField(BuildContext context, String? errorText) {
    final search = widget._search;
    final enabled = widget.enabled;
    final active = widget.highlighted ?? _active;
    final textStyle =
        widget.style ?? AppStyle.body.copyWith(color: AppColors.ink);

    // Поле, в которое пишут, обведено чёрным — и когда пишут своей
    // клавиатурой, а фокуса у поля нет.
    final resting = active
        ? _border(AppColors.borderFocus, 2)
        : _border(AppColors.borderDefault);

    // Значок справа лежит не в самом поле, а поверх него: касание по нему
    // не должно считаться касанием по тексту.
    Widget? suffix = widget.suffixIcon;
    if (search && widget.controller.text.isNotEmpty) {
      suffix = IconButton(
        icon: const GlassGlyph.of(Icons.close, size: 18, color: AppColors.ink3),
        onPressed: _clear,
      );
    }
    final hasSuffix = suffix != null;

    final field = TextField(
      controller: widget.controller,
      focusNode: _focus,
      autofocus: widget.autofocus,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      enabled: enabled,
      maxLength: widget.maxLength,
      inputFormatters: widget.inputFormatters,
      minLines: widget.obscureText ? null : widget.minLines,
      maxLines: widget.obscureText ? 1 : widget.maxLines,
      obscureText: widget.obscureText,
      textAlign: widget.textAlign,
      style: textStyle,
      cursorColor: AppColors.brand,
      decoration: InputDecoration(
        isDense: true,
        counterText: '',
        filled: true,
        fillColor:
            widget.fillColor ?? (enabled ? AppColors.solid : AppColors.soft),
        hintText: widget.hintText,
        hintStyle: textStyle.copyWith(color: AppColors.textFaint),
        helperText: widget.helperText,
        helperMaxLines: 2,
        helperStyle: AppStyle.caption.copyWith(color: AppColors.ink3),
        suffixText: widget.suffixText,
        suffixStyle: textStyle.copyWith(color: AppColors.ink3),
        prefixText: widget.prefixText,
        prefixStyle: textStyle.copyWith(color: AppColors.ink3),
        errorText: errorText,
        errorStyle: AppStyle.caption.copyWith(color: AppColors.textError),
        errorMaxLines: 2,
        prefixIcon: search
            ? const GlassGlyph.of(Icons.search, size: 20, color: AppColors.ink3)
            : widget.prefixIcon,
        prefixIconConstraints: search
            ? const BoxConstraints(minWidth: 42)
            : null,
        suffixIcon: hasSuffix ? const SizedBox(width: 48, height: 48) : null,
        contentPadding:
            widget.contentPadding ??
            EdgeInsets.symmetric(
              horizontal: search ? 0 : AppSpace.g6,
              vertical: 14,
            ),
        border: resting,
        enabledBorder: resting,
        disabledBorder: _border(AppColors.borderDefault),
        focusedBorder: widget.highlighted == false
            ? resting
            : _border(AppColors.borderFocus, 2),
        errorBorder: _border(AppColors.textError, active ? 2 : 1),
        focusedErrorBorder: _border(AppColors.textError, 2),
      ),
    );

    // Палец до самого поля не доходит: касание ловит слой над ним. Мышь,
    // наведённая на поле, проходит насквозь — щелчок ставит курсор, как в
    // обычном поле.
    final passThrough = !_usesKeyboard || _mouseOver;

    Widget input = Stack(
      children: [
        field,
        if (!passThrough)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: _onTouch,
              // Пустой onTap держит жест за этим слоем, чтобы касание не
              // ушло родителю (строке списка, карточке).
              onTap: () {},
            ),
          ),
        if (hasSuffix)
          Positioned(
            top: 0,
            right: 0,
            width: 48,
            height: 48,
            child: Center(child: suffix),
          ),
      ],
    );

    if (_usesKeyboard) {
      input = MouseRegion(
        onEnter: (_) => setState(() => _mouseOver = true),
        onExit: (_) => setState(() => _mouseOver = false),
        child: Listener(
          // Мышь прошла насквозь и щёлкнула по полю: клавиатуру показываем
          // только если так просили.
          onPointerDown: (e) {
            if (!_mouseOver) return;
            widget.onTouch?.call();
            if (widget.keyboardOnMouse) _open();
          },
          child: input,
        ),
      );
    }

    input = TapRegion(
      groupId: _tapGroup,
      // Клавиатура уходит, когда палец подняли мимо поля и мимо неё: по
      // нажатию раньше времени кнопка под пальцем успела бы сдвинуться.
      onTapUpOutside: (_) {
        if (_active) _keyboard.hide();
      },
      child: input,
    );

    Widget result;
    if (search) {
      result = SizedBox(
        width: widget.width,
        height: AppLayout.control,
        child: input,
      );
    } else {
      result = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.label.isNotEmpty) ...[
            Text(
              widget.label,
              style: AppStyle.caption.copyWith(
                color: AppColors.ink2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpace.g2),
          ],
          input,
        ],
      );
      if (widget.width != null) {
        result = SizedBox(width: widget.width, child: result);
      }
    }
    return result;
  }
}

// --------------------------------------------------------------- клавиатура

GlassKeyboardLabels _labels() {
  final lang = LanguageProvider.instance.lang;
  final locale = lang == 'tm' ? const Locale('tk') : Locale(lang);
  try {
    return GlassKeyboardLabels.of(lookupAppLocalizations(locale));
  } catch (_) {
    return const GlassKeyboardLabels();
  }
}

GlassKeyboardLayout _layoutForLanguage() =>
    switch (LanguageProvider.instance.lang) {
      'ru' => GlassKeyboardLayout.ru,
      'tm' || 'tk' => GlassKeyboardLayout.tm,
      _ => GlassKeyboardLayout.en,
    };

/// То, что лежит в общем слое поверх всех экранов и диалогов.
class _KeyboardHost extends StatelessWidget {
  const _KeyboardHost();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: GlassKeyboardController.instance,
    builder: (context, _) => _panel(),
  );

  Widget _panel() {
    final owner = GlassKeyboardController.instance._owner;
    if (owner == null || !owner.mounted) return const SizedBox.shrink();

    return Align(
      alignment: !owner._numpad
          ? Alignment.bottomCenter
          : (GlassKeyboardController.instance._numpadOnLeft
                ? Alignment.bottomLeft
                : Alignment.bottomRight),
      child: TapRegion(
        groupId: _GlassTextFieldState._tapGroup,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: const EdgeInsets.all(AppLayout.screenPad),
            child: owner._numpad
                ? _NumpadPanel(owner: owner)
                : _TextPanel(owner: owner),
          ),
        ),
      ),
    );
  }
}

class _TextPanel extends StatelessWidget {
  const _TextPanel({required this.owner});

  final _GlassTextFieldState owner;

  static const double height =
      GlassKeyboard.heightWithField + AppLayout.screenPad * 2;

  @override
  Widget build(BuildContext context) {
    final field = owner.widget;
    final keyboard = GlassKeyboardController.instance;
    return Listener(
      // До того как клавиша поправит контроллер, запоминаем, что в нём было.
      onPointerDown: (_) => owner._rememberBeforeKey(),
      child: GlassKeyboard(
        // Другое поле — другая клавиатура: с начала, а не с половины набора.
        key: ObjectKey(owner),
        controller: field.controller,
        label: owner._keyboardLabel,
        labels: _labels(),
        initialLayout:
            field.initialLayout ?? keyboard._lastLayout ?? _layoutForLanguage(),
        onLayoutChanged: (l) => keyboard._lastLayout = l,
        showField: !field.obscureText,
        capitalizeFirst: field.capitalizeFirst,
        maxLength: field.maxLength,
        onChanged: owner._onKeyboardText,
        onDone: owner._done,
        onHide: keyboard.hide,
        // Под клавиатурой может оказаться что угодно; размытие целого
        // экрана под ней старому POS не по силам.
        blur: false,
      ),
    );
  }
}

class _NumpadPanel extends StatelessWidget {
  const _NumpadPanel({required this.owner});

  final _GlassTextFieldState owner;

  static const double _key = 64;
  static const double _gap = AppSpace.g3;
  static const double width = 372;
  static const double height =
      AppLayout.screenPad * 2 +
      12 * 2 +
      AppLayout.control +
      _gap +
      _key * 4 +
      _gap * 3 +
      _gap +
      AppLayout.key;

  @override
  Widget build(BuildContext context) {
    final field = owner.widget;
    final labels = _labels();
    // Точка есть у любого числового поля, кроме телефона и явного
    // «без дробей»: где дроби не нужны, их отсеет форматтер поля.
    final type = field.keyboardType;
    final decimal =
        type != null &&
        type.index == TextInputType.number.index &&
        type.decimal != false;
    final label = owner._keyboardLabel;

    return ListenableBuilder(
      listenable: field.controller,
      builder: (context, _) {
        final text = field.controller.text;
        final shown = field.obscureText ? '•' * text.characters.length : text;
        return GlassSurface(
          width: width,
          radius: AppRadius.card,
          padding: const EdgeInsets.all(12),
          blur: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: AppLayout.control,
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    if (label != null)
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppStyle.label.copyWith(color: AppColors.ink3),
                        ),
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: Text(
                        shown,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: AppStyle.title.copyWith(color: AppColors.ink),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GlassIconButton(
                      icon: Icons.keyboard_arrow_down,
                      tooltip: labels.hide,
                      level: GlassLevel.soft,
                      onPressed: GlassKeyboardController.instance.hide,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: _gap),
              GlassNumpad(
                keyHeight: _key,
                gap: _gap,
                leftKey: decimal ? '.' : null,
                backspaceLabel: labels.backspace,
                blur: false,
                onKey: owner._insert,
                onBackspace: owner._backspace,
                onClear: owner._clear,
              ),
              const SizedBox(height: _gap),
              GlassPrimaryButton(
                label: labels.done,
                icon: Icons.check,
                height: AppLayout.key,
                radius: AppRadius.inner,
                onPressed: owner._done,
              ),
            ],
          ),
        );
      },
    );
  }
}
