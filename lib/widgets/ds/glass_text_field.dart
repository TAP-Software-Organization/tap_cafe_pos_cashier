import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import 'glass_controls.dart';
import 'glass_icons.dart';
import 'glass_keyboard.dart';
import 'glass_numpad.dart';
import 'glass_surface.dart';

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
  /// `onTouch` и сам направляет в это поле свою `GlassNumpad`. Настоящая
  /// клавиатура (USB-блок, сканер) после касания пишет в это же поле — см.
  /// [GlassTextField.onInlineKey].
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

  /// Показана ли своя клавиатура. У поля со своей панелью на экране
  /// ([GlassFieldKeyboard.inline]) её нет, хотя настоящая клавиатура пишет
  /// в него.
  bool get isShown => _entry != null;

  /// Сколько экрана снизу она занимает вместе с полем вокруг. Ноль, когда
  /// скрыта.
  double get height => _height;

  /// Набирают ли сейчас в поле с этим [controller] своей клавиатурой.
  ///
  /// Своя клавиатура фокуса полю не даёт, поэтому `focusNode.hasFocus` на
  /// вопрос «поле сейчас правят?» отвечает «нет». Экран, который подставляет
  /// в поле значение извне (корзина, чужая правка), спрашивает здесь — иначе
  /// он переписал бы текст посреди набора:
  ///
  /// ```dart
  /// if (!focus.hasFocus && !GlassKeyboardController.instance.isEditing(c)) …
  /// ```
  ///
  /// Поле со своей панелью на экране ([GlassFieldKeyboard.inline]) сюда не
  /// входит: оно остаётся «владельцем» настоящей клавиатуры и после набора,
  /// а панель экрана правит контроллер сама.
  bool isEditing(TextEditingController controller) {
    final owner = _owner;
    return owner != null &&
        owner.mounted &&
        _entry != null &&
        identical(owner.widget.controller, controller);
  }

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

  /// Делает [owner] тем полем, в которое пишут. [panel] — выдвинуть свою
  /// клавиатуру; без неё (поле со своей панелью на экране) поле только
  /// получает нажатия настоящей клавиатуры.
  void _show(_GlassTextFieldState owner, {bool panel = true}) {
    if (_owner == owner) return;
    OverlayState? overlay;
    if (panel) {
      overlay = Overlay.maybeOf(owner.context, rootOverlay: true);
      if (overlay == null) return;
    }

    final previous = _owner;
    if (previous == null) {
      HardwareKeyboard.instance.addHandler(_onHardwareKey);
    }
    _owner = owner;
    if (panel) {
      _numpadOnLeft = _isOnRightHalf(owner);
      _height = owner._numpad ? _NumpadPanel.height : _TextPanel.height;
      if (_entry == null) {
        _entry = OverlayEntry(builder: (_) => const _KeyboardHost());
        overlay!.insert(_entry!);
      }
    } else {
      _entry?.remove();
      _entry?.dispose();
      _entry = null;
      _height = 0;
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
    final key = event.logicalKey;
    if (keys.isControlPressed || keys.isMetaPressed) {
      // Вставка из буфера: поле без фокуса само её не увидит.
      if (key == LogicalKeyboardKey.keyV && event is KeyDownEvent) {
        _paste(owner);
        return true;
      }
      return false;
    }
    if (keys.isAltPressed) return false;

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
      owner._hardwareBackspace();
      return true;
    }
    final ch = event.character;
    if (ch == null || ch.isEmpty) return false;
    final code = ch.codeUnitAt(0);
    if (code < 0x20 || code == 0x7f) return false;
    owner._hardwareInsert(ch);
    return true;
  }

  Future<void> _paste(_GlassTextFieldState owner) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) return;
    if (_owner != owner || !owner.mounted) return;
    // Одной строкой: перенос из буфера в поле суммы или телефона не нужен.
    owner._hardwareInsert(text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim());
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
    // Выше уже стоит такая же (экран заказа и окно поверх него): место под
    // клавиатуру отдано. Вторая сдвинула бы содержимое ещё раз — `Scaffold`
    // между ними высоту клавиатуры уже «съел», и здесь её снова не видно.
    //
    // Общей обёртки на всю кассу (в `MaterialApp.builder`) нет намеренно:
    // экраны-карточки (вход, первый запуск) поднимает `GlassKeyboardLift`, и
    // с общей обёрткой они уезжали бы дважды. Обёртку ставит сам экран.
    if (context.dependOnInheritedWidgetOfExactType<_GlassKeyboardAvoided>() !=
        null) {
      return child;
    }
    return _GlassKeyboardAvoided(
      child: ListenableBuilder(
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
      ),
    );
  }
}

/// Отметка «место под свою клавиатуру уже отдано выше по дереву».
class _GlassKeyboardAvoided extends InheritedWidget {
  const _GlassKeyboardAvoided({required super.child});

  @override
  bool updateShouldNotify(_GlassKeyboardAvoided oldWidget) => false;
}

/// Поднимает содержимое ровно настолько, чтобы поле, в которое пишут, не
/// оказалось под своей буквенной клавиатурой. Для экранов-карточек посреди
/// окна (вход, первый запуск), которым нечего листать:
///
/// ```dart
/// GlassKeyboardLift(child: card)
/// ```
///
/// Цифровая панель встаёт в угол, противоположный полю, и обычно ничего не
/// закрывает; поднимаем только когда поле по ширине заходит под неё (узкое
/// окно, карточка посреди экрана).
class GlassKeyboardLift extends StatefulWidget {
  const GlassKeyboardLift({super.key, required this.child});

  final Widget child;

  @override
  State<GlassKeyboardLift> createState() => _GlassKeyboardLiftState();
}

class _GlassKeyboardLiftState extends State<GlassKeyboardLift> {
  static const double _margin = 12;

  double _lift = 0;
  final GlobalKey _inner = GlobalKey();

  @override
  void initState() {
    super.initState();
    GlassKeyboardController.instance.addListener(_onKeyboard);
  }

  @override
  void dispose() {
    GlassKeyboardController.instance.removeListener(_onKeyboard);
    super.dispose();
  }

  void _onKeyboard() {
    // После кадра: поле и клавиатура должны успеть встать на места.
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _measure() {
    if (!mounted) return;
    final keyboard = GlassKeyboardController.instance;
    final owner = keyboard._owner;
    var lift = 0.0;
    if (owner != null &&
        owner.mounted &&
        keyboard.isShown &&
        owner.context.findAncestorStateOfType<_GlassKeyboardLiftState>() ==
            this) {
      final box = owner.context.findRenderObject();
      final outer = context.findRenderObject();
      final inner = _inner.currentContext?.findRenderObject();
      if (box is RenderBox &&
          box.hasSize &&
          outer is RenderBox &&
          inner is RenderBox &&
          (!owner._numpad || _underNumpad(box))) {
        // Где низ поля был бы без подъёма: место поля внутри содержимого
        // плюс место самого содержимого — сдвиг (и его анимация) в расчёт
        // не попадает.
        final bottom =
            outer.localToGlobal(Offset.zero).dy +
            box.localToGlobal(Offset(0, box.size.height), ancestor: inner).dy;
        final screen = MediaQuery.sizeOf(context).height;
        final over = bottom - (screen - keyboard.height) + _margin;
        if (over > 0) lift = over;
      }
    }
    if (lift != _lift) setState(() => _lift = lift);
  }

  /// Заходит ли поле по ширине под цифровую панель. Панель стоит в углу,
  /// противоположном полю, но на узком окне (1024) карточка посреди экрана
  /// шире свободного места — край поля оказывался под панелью.
  bool _underNumpad(RenderBox box) {
    final screen = MediaQuery.sizeOf(context).width;
    final left = box.localToGlobal(Offset.zero).dx;
    final right = left + box.size.width;
    const pad = AppLayout.screenPad;
    return GlassKeyboardController.instance._numpadOnLeft
        ? left < pad + _NumpadPanel.width
        : right > screen - pad - _NumpadPanel.width;
  }

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 150),
    curve: Curves.easeOut,
    transform: Matrix4.translationValues(0, -_lift, 0),
    child: KeyedSubtree(key: _inner, child: widget.child),
  );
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
    this.onInlineKey,
    this.onInlineBackspace,
    this.frame,
    this.hintStyle,
    this.prefixStyle,
    this.prefixIconConstraints,
    this.textCapitalization = TextCapitalization.none,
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
       suffixText = null,
       onInlineKey = null,
       onInlineBackspace = null,
       frame = null,
       hintStyle = null,
       prefixStyle = null,
       prefixIconConstraints = null,
       textCapitalization = TextCapitalization.none;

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

  /// Поле со своей панелью на экране ([GlassFieldKeyboard.inline]): знак с
  /// настоящей клавиатуры, когда поле не в фокусе. Экран обрабатывает его
  /// так же, как клавишу своей панели (первая цифра заменяет подставленную
  /// сумму и т. п.). Null — знак просто вставляется в поле.
  final ValueChanged<String>? onInlineKey;

  /// То же для Backspace. Null — стирается последний знак.
  final VoidCallback? onInlineBackspace;

  /// Своя рамка поля. С ней поле рисует только набор — без заливки и без
  /// обводки, — а плашку вокруг строит экран: `frame(context, active, field)`,
  /// где `active` — «в это поле сейчас пишут» (своя клавиатура, фокус или
  /// [highlighted]). Так экраны со своим обликом поля (экран заказа, окна
  /// заказа) получают клавиатуру, не теряя вида из макета. Касание ловится
  /// по всей площади `field`, поэтому высоту ему задают через
  /// [contentPadding]. Подпись, ошибка и пояснение в этом режиме — дело
  /// экрана.
  final Widget Function(BuildContext context, bool active, Widget field)? frame;

  /// Стиль подсказки; по умолчанию — стиль текста, бледнее.
  final TextStyle? hintStyle;

  /// Стиль [prefixText]; по умолчанию — стиль текста, серый.
  final TextStyle? prefixStyle;
  final BoxConstraints? prefixIconConstraints;

  /// Для системной клавиатуры; своей заглавную первую букву задаёт
  /// [capitalizeFirst].
  final TextCapitalization textCapitalization;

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
    _focus.addListener(_onFocus);
  }

  /// Своей рамке ([GlassTextField.frame]) надо знать и про настоящий фокус.
  void _onFocus() {
    if (mounted && widget.frame != null) setState(() {});
  }

  @override
  void didUpdateWidget(GlassTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onText);
      widget.controller.addListener(_onText);
      if (_active) _keyboard._changed();
    }
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocus)?.removeListener(_onFocus);
      if (widget.focusNode != null) {
        _ownFocus?.dispose();
        _ownFocus = null;
      }
      _focus.addListener(_onFocus);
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
    _focus.removeListener(_onFocus);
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

  /// Фокус, оставшийся в другом поле, перехватил бы настоящую клавиатуру:
  /// экранная писала бы сюда, а она — туда. Снимаем его.
  void _dropForeignFocus() {
    final focus = FocusManager.instance.primaryFocus;
    if (focus == null || focus == _focus) return;
    final ctx = focus.context;
    if (ctx == null) return;
    if (ctx.widget is EditableText ||
        ctx.findAncestorWidgetOfExactType<EditableText>() != null) {
      focus.unfocus();
    }
  }

  void _open() {
    if (!_usesKeyboard) return;
    _dropForeignFocus();
    if (_inline) {
      // Панель уже на экране — выдвигать нечего; поле только становится
      // тем, куда пишет настоящая клавиатура.
      _keyboard._show(this, panel: false);
      return;
    }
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

  /// Знаки с настоящей клавиатуры (и из буфера), когда поле не в фокусе.
  void _hardwareInsert(String s) {
    final onKey = widget.onInlineKey;
    if (_inline && onKey != null) {
      for (final ch in s.characters) {
        onKey(ch);
      }
      return;
    }
    _insert(s);
  }

  void _hardwareBackspace() {
    final onBack = widget.onInlineBackspace;
    if (_inline && onBack != null) {
      onBack();
      return;
    }
    _backspace();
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
    if (!_inline) _keyboard.hide();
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
    final frame = widget.frame;
    final bare = frame != null;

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
      textCapitalization: widget.textCapitalization,
      style: textStyle,
      cursorColor: AppColors.brand,
      decoration: bare
          ? InputDecoration(
              // Только набор: плашку, обводку и подпись рисует `frame`.
              isCollapsed: true,
              counterText: '',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              contentPadding:
                  widget.contentPadding ??
                  const EdgeInsets.symmetric(vertical: 8),
              hintText: widget.hintText,
              hintStyle:
                  widget.hintStyle ??
                  textStyle.copyWith(color: AppColors.textFaint),
              hintMaxLines: widget.maxLines == 1 ? 1 : null,
              prefixText: widget.prefixText,
              prefixStyle:
                  widget.prefixStyle ??
                  textStyle.copyWith(color: AppColors.ink3),
              suffixText: widget.suffixText,
              suffixStyle: textStyle.copyWith(color: AppColors.ink3),
              prefixIcon: widget.prefixIcon,
              prefixIconConstraints: widget.prefixIconConstraints,
              suffixIcon: hasSuffix
                  ? const SizedBox(width: 48, height: 48)
                  : null,
            )
          : InputDecoration(
              isDense: true,
              counterText: '',
              filled: true,
              fillColor:
                  widget.fillColor ??
                  (enabled ? AppColors.solid : AppColors.soft),
              hintText: widget.hintText,
              hintStyle:
                  widget.hintStyle ??
                  textStyle.copyWith(color: AppColors.textFaint),
              helperText: widget.helperText,
              helperMaxLines: 2,
              helperStyle: AppStyle.caption.copyWith(color: AppColors.ink3),
              suffixText: widget.suffixText,
              suffixStyle: textStyle.copyWith(color: AppColors.ink3),
              prefixText: widget.prefixText,
              prefixStyle:
                  widget.prefixStyle ??
                  textStyle.copyWith(color: AppColors.ink3),
              errorText: errorText,
              errorStyle: AppStyle.caption.copyWith(color: AppColors.textError),
              errorMaxLines: 2,
              prefixIcon: search
                  ? const GlassGlyph.of(
                      Icons.search,
                      size: 20,
                      color: AppColors.ink3,
                    )
                  : widget.prefixIcon,
              prefixIconConstraints: search
                  ? const BoxConstraints(minWidth: 42)
                  : widget.prefixIconConstraints,
              suffixIcon: hasSuffix
                  ? const SizedBox(width: 48, height: 48)
                  : null,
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

    if (bare) {
      input = frame(
        context,
        widget.highlighted ?? (_active || _focus.hasFocus),
        input,
      );
    }

    input = TapRegion(
      groupId: _tapGroup,
      // Клавиатура уходит, когда палец подняли мимо поля и мимо неё: по
      // нажатию раньше времени кнопка под пальцем успела бы сдвинуться.
      onTapUpOutside: (_) {
        // Поле со своей панелью на экране остаётся тем, куда пишет настоящая
        // клавиатура: касание клавиши панели — это касание «мимо поля».
        if (_active && !_inline) _keyboard.hide();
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
    final keys = Listener(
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
    if (!field.obscureText) return keys;
    // Пароль: своей строки с набранным у клавиатуры нет, а само поле может
    // оказаться под ней. Строка над клавишами показывает набранное точками,
    // «глаз» — как было у системного поля.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SecretStrip(
          key: ObjectKey(owner),
          controller: field.controller,
          label: owner._keyboardLabel,
          labels: _labels(),
        ),
        const SizedBox(height: _SecretStrip.gap),
        keys,
      ],
    );
  }
}

/// Строка набранного пароля над клавишами: точки и кнопка «показать».
/// Вместе с отступом занимает ровно столько, сколько строка с набранным у
/// самой клавиатуры, — высота панели от пароля не зависит.
class _SecretStrip extends StatefulWidget {
  const _SecretStrip({
    super.key,
    required this.controller,
    required this.label,
    required this.labels,
  });

  final TextEditingController controller;
  final String? label;
  final GlassKeyboardLabels labels;

  static const double gap = 6;
  static const double height =
      GlassKeyboard.heightWithField - GlassKeyboard.heightKeysOnly - gap;

  @override
  State<_SecretStrip> createState() => _SecretStripState();
}

class _SecretStripState extends State<_SecretStrip> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final lang = LanguageProvider.instance.lang;
    AppLocalizations? l10n;
    try {
      l10n = lookupAppLocalizations(
        lang == 'tm' ? const Locale('tk') : Locale(lang),
      );
    } catch (_) {}
    return GlassSurface(
      height: _SecretStrip.height,
      radius: AppRadius.tile,
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      blur: false,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final text = widget.controller.text;
          return Row(
            children: [
              if (label != null) ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.label.copyWith(color: AppColors.ink3),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  _shown ? text : '•' * text.characters.length,
                  key: const ValueKey('glass-keyboard-secret'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.title.copyWith(
                    color: AppColors.ink,
                    letterSpacing: _shown ? null : 3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GlassIconButton(
                icon: _shown
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                tooltip: _shown
                    ? (l10n?.payGlassHidePassword ?? 'Hide')
                    : (l10n?.payGlassShowPassword ?? 'Show'),
                level: GlassLevel.soft,
                size: AppLayout.touchMin,
                blur: false,
                onPressed: () => setState(() => _shown = !_shown),
              ),
            ],
          );
        },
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
    // Точка — только у `TextInputType.numberWithOptions(decimal: true)`.
    // `TextInputType.number` — это `numberWithOptions()` с `decimal: false`:
    // целое (штуки, приоритет), точки на панели нет, как нет её у телефона.
    final type = field.keyboardType;
    final decimal =
        type != null &&
        type.index == TextInputType.number.index &&
        type.decimal == true;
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
