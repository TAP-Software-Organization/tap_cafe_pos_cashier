import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../dev/dev_server_panel.dart';
import '../l10n/app_l10n.dart';
import '../providers/auth_provider.dart';
import '../providers/setup_provider.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/phone_input_formatter.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../widgets/glass_text_field.dart';
import '../widgets/pay_glass_kit.dart';
import '../widgets/zakazet_brand.dart';

/// Shortest PIN the server accepts, and the number of dots the keypad shows
/// when nothing longer has been typed. The design draws four.
const int _kPinMinLength = 4;

/// Longest PIN the server accepts (`@Length(4, 6)` on the login DTO). The dot
/// row grows past four rather than silently swallowing the fifth digit, which
/// would lock out anyone whose PIN is longer than the mock's.
const int _kPinMaxLength = 6;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  /// Digits entered on the keypad. Held here rather than in a controller
  /// because there is no text field for them — the dots are the display.
  String _pin = '';

  LoginMethod _loginMethod = LoginMethod.pin;
  bool _obscurePassword = true;
  bool _pinTooShort = false;

  /// What is actually installed on this machine, read from the build itself.
  ///
  /// Null until it is known, and stays null where nothing can answer — in a
  /// widget test there is no platform channel. The line is then simply absent
  /// rather than showing a number nobody can trust.
  String? _version;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_onPhoneChanged);
    _readVersion();
  }

  bool _phoneWasComplete = false;

  /// Номер набран целиком (панелью или с клавиатуры) — дальше набирают PIN,
  /// и панель переходит на него сама.
  void _onPhoneChanged() {
    final complete = _phoneComplete;
    if (complete &&
        !_phoneWasComplete &&
        _typingPhone &&
        _loginMethod == LoginMethod.pin &&
        mounted) {
      setState(() => _typingPhone = false);
    }
    _phoneWasComplete = complete;
  }

  /// The version belongs on this screen because it is the only one everybody
  /// sees before signing in. Until now the number lived in «Программы и
  /// компоненты» on Windows and nowhere at all on a tablet, and it had not
  /// moved since October — so a till that had just been updated looked exactly
  /// like one that had not, and nobody could say over the phone what was on it.
  Future<void> _readVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _version = 'v${info.version} (${info.buildNumber})');
    } catch (_) {
      // No platform to ask. Nothing to show, and nothing worth failing over.
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _phoneFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _switchLoginMethod(LoginMethod method) {
    if (_loginMethod == method) return;
    setState(() {
      _loginMethod = method;
      _obscurePassword = true;
      _pin = '';
      _pinTooShort = false;
    });
    context.read<AuthProvider>().clearError();
  }

  void _pressKey(String key) {
    setState(() {
      _pinTooShort = false;
      switch (key) {
        case 'clear':
          _pin = '';
        case 'back':
          if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
        default:
          if (_pin.length < _kPinMaxLength) _pin += key;
      }
    });
    context.read<AuthProvider>().clearError();
  }

  Future<void> _submit() async {
    // Read, not watch: this runs from a tap handler, outside a build.
    final l10n = l10nOfRead(context);
    final messenger = ScaffoldMessenger.of(context);
    final authProvider = context.read<AuthProvider>();
    authProvider.clearError();

    final localDigits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (localDigits.length != TurkmenLocalPhoneFormatter.localDigitsLength) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.enterPhoneNumber)));
      return;
    }

    final String credential;
    if (_loginMethod == LoginMethod.pin) {
      if (_pin.length < _kPinMinLength) {
        setState(() => _pinTooShort = true);
        return;
      }
      credential = _pin;
    } else {
      credential = _passwordController.text;
      if (credential.isEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.enterPassword)));
        return;
      }
    }

    final success = await authProvider.login(
      phone: normalizeTurkmenPhone(localDigits),
      credential: credential,
      method: _loginMethod,
    );

    if (!mounted) return;

    if (success) {
      // Dashboard bootstraps shift / menu / orders / socket once it mounts.
      return;
    }

    // A rejected PIN must not stay on screen for the next attempt.
    setState(() => _pin = '');
    final error = authProvider.errorMessage;
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  // ------------------------------------------------- цифровая панель экрана

  /// Панель пишет в телефон (иначе — в PIN). При входе по паролю она пишет
  /// только в телефон: пароль набирают буквенной клавиатурой.
  bool _typingPhone = true;

  String get _phoneDigits =>
      _phoneController.text.replaceAll(RegExp(r'\D'), '');

  bool get _phoneComplete =>
      _phoneDigits.length == TurkmenLocalPhoneFormatter.localDigitsLength;

  void _setPhoneDigits(String digits) {
    final text = TurkmenLocalPhoneFormatter.format(digits);
    _phoneController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// Клавиша панели: в телефон или в PIN — куда смотрит обводка.
  void _pressPad(String key) {
    final toPhone = _typingPhone || _loginMethod != LoginMethod.pin;
    if (!toPhone) {
      _pressKey(key);
      return;
    }
    final digits = _phoneDigits;
    switch (key) {
      case 'clear':
        _setPhoneDigits('');
      case 'back':
        if (digits.isNotEmpty) {
          _setPhoneDigits(digits.substring(0, digits.length - 1));
        }
      default:
        _setPhoneDigits(digits + key);
    }
    setState(() {});
    context.read<AuthProvider>().clearError();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final authProvider = context.watch<AuthProvider>();
    final isPinLogin = _loginMethod == LoginMethod.pin;
    final setup = context.watch<SetupProvider>();
    final stoppedBecause = setup.suspended;
    final handoverNeedsManager = setup.handoverNeedsManager;
    final g = GlassLayout.of(context);
    final phoneActive = _typingPhone || !isPinLogin;

    final left = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: ZakazetLogo(height: 44),
        ),
        const SizedBox(height: AppSpace.g6),
        PayGlassHeading(title: l10n.signInTitle, subtitle: l10n.signInSubtitle),
        if (stoppedBecause != null) ...[
          const SizedBox(height: AppSpace.g6),
          _StoppedNotice(reason: stoppedBecause),
        ],
        const SizedBox(height: AppSpace.g7),
        GlassTextField(
          controller: _phoneController,
          focusNode: _phoneFocusNode,
          label: l10n.phone,
          keyboard: GlassFieldKeyboard.inline,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            TurkmenLocalPhoneFormatter(),
          ],
          textInputAction: TextInputAction.next,
          prefixText: '+993 ',
          hintText: '## ######',
          style: AppStyle.title.copyWith(color: AppColors.ink),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 17,
          ),
          radius: AppRadius.tile,
          fillColor: AppColors.soft,
          highlighted: phoneActive,
          onTouch: () => setState(() => _typingPhone = true),
          // Настоящая клавиатура пишет так же, как панель экрана: телефон,
          // а за ним PIN.
          onInlineKey: (ch) {
            if (ch.length == 1 && RegExp(r'[0-9]').hasMatch(ch)) _pressPad(ch);
          },
          onInlineBackspace: () => _pressPad('back'),
          onSubmitted: (_) {
            if (!isPinLogin) _passwordFocusNode.requestFocus();
          },
        ),
        const SizedBox(height: AppSpace.g6),
        if (isPinLogin) ...[
          Text(
            l10n.payGlassPin,
            style: AppStyle.caption.copyWith(
              color: AppColors.ink2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpace.g2),
          _PinDots(
            filled: _pin.length,
            active: !phoneActive,
            onTap: () => setState(() => _typingPhone = false),
          ),
          if (_pinTooShort) ...[
            const SizedBox(height: AppSpace.g2),
            Text(
              l10n.pinFourDigits,
              style: AppStyle.caption.copyWith(color: AppColors.textError),
            ),
          ],
        ] else
          GlassTextField(
            controller: _passwordController,
            focusNode: _passwordFocusNode,
            keyboard: GlassFieldKeyboard.text,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            hintText: l10n.enterPassword,
            style: AppStyle.title.copyWith(color: AppColors.ink),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 17,
            ),
            radius: AppRadius.tile,
            fillColor: AppColors.soft,
            suffixIcon: IconButton(
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: GlassGlyph.of(
                _obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: AppColors.ink3,
              ),
            ),
          ),
        const SizedBox(height: AppSpace.g7),
        // Макет рисует только вход по PIN. Вход по паролю остаётся: иначе
        // те, у кого PIN нет, не вошли бы вовсе.
        Align(
          alignment: Alignment.centerLeft,
          child: GlassPill(
            label: isPinLogin ? l10n.usePasswordInstead : l10n.usePinInstead,
            icon: isPinLogin ? Icons.lock_outline : Icons.keyboard_outlined,
            tone: GlassPillTone.strong,
            onPressed: () => _switchLoginMethod(
              isPinLogin ? LoginMethod.password : LoginMethod.pin,
            ),
          ),
        ),
        // Передача кассы другому филиалу. Тихо и в самом низу: это делают
        // раз в жизни бокса, и это стирает всё, а не способ войти.
        //
        // Только там, где бокс это примет. Запрос идёт без токена — на этом
        // экране никто не вошёл, — а бокс, на котором ещё есть кафе, хочет
        // управляющего. Он отказывал на каждое нажатие, и кнопка казалась
        // мёртвой. Поэтому рабочий бокс получает вместо кнопки фразу, где
        // это делается.
        const SizedBox(height: AppSpace.g3),
        if (!handoverNeedsManager)
          Align(
            alignment: Alignment.centerLeft,
            child: GlassPill(
              label: l10n.loginOtherTenant,
              icon: Icons.swap_horiz,
              tone: GlassPillTone.strong,
              onPressed: () => context.read<SetupProvider>().openSetup(),
            ),
          )
        else
          Text(
            l10n.loginHandoverInSettings,
            style: AppStyle.caption.copyWith(color: AppColors.ink3),
          ),

        // Последней строкой и самым бледным, что есть: читают её раз в
        // полгода, когда по телефону выясняют, что стоит на кассе.
        if (_version != null) ...[
          const SizedBox(height: AppSpace.g5),
          Text(
            _version!,
            style: AppStyle.caption.copyWith(color: AppColors.ink3),
          ),
        ],
      ],
    );

    final right = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Keypad(
          onKey: _pressPad,
          keyHeight: g.actionTileHeight,
          clearLabel: l10n.clearEntry,
          deleteLabel: l10n.deleteDigit,
        ),
        const SizedBox(height: AppSpace.g4),
        GlassPrimaryButton(
          label: authProvider.isLoading ? l10n.signingIn : l10n.signInAction,
          icon: Icons.check,
          height: 72,
          busy: authProvider.isLoading,
          onPressed: _submit,
        ),
      ],
    );

    return GlassBackground(
      child: Scaffold(
        // Фон-сияние рисует GlassBackground вокруг экрана.
        backgroundColor: Colors.transparent,
        // The address matters most here: a console pointed at the wrong server
        // fails at the login, which is exactly where there was no way to change
        // it — reaching the one in the header meant getting past this screen.
        //
        // Shown on a shipped build too, not only in development. A cafe changes
        // its router and every till in the room is pointed at an address that no
        // longer exists; the person standing in front of it is the one who has
        // to move it, and they have a release build in their hands.
        floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
        floatingActionButton: ValueListenableBuilder<String>(
          valueListenable: ApiConfig.changes,
          builder: (context, host, _) => DevServerChip(
            host: host,
            onTap: () => showDevServerPanel(
              context,
              current: host,
              source: ApiConfig.source,
              onSave: ApiConfig.setBaseUrl,
            ),
          ),
        ),
        // Карточка поднимается, если поле пароля оказалось бы под своей
        // клавиатурой.
        body: GlassKeyboardLift(
          child: PayGlassTwoPane(backdrop: false, left: left, right: right),
        ),
      ),
    );
  }
}

/// Поле PIN: точки вместо цифр. Обведено чёрным, когда панель пишет в него.
class _PinDots extends StatelessWidget {
  const _PinDots({required this.filled, this.active = false, this.onTap});

  final int filled;
  final bool active;
  final VoidCallback? onTap;

  /// Four slots until a longer PIN needs them, so the common case matches the
  /// design instead of always showing six mostly-empty dots.
  int get length => filled > _kPinMinLength ? filled : _kPinMinLength;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: AppColors.soft,
          borderRadius: BorderRadius.circular(AppRadius.tile),
          border: Border.all(
            color: active ? AppColors.selected : AppColors.borderDefault,
            width: active ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            for (var i = 0; i < length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: i < filled ? AppColors.ink : AppColors.soft2,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Цифры 1–9 сверху вниз, как на телефоне: PIN и номер набирают так.
class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onKey,
    required this.clearLabel,
    required this.deleteLabel,
    this.keyHeight = AppLayout.actionTileHeight,
  });

  final ValueChanged<String> onKey;
  final String clearLabel;
  final String deleteLabel;
  final double keyHeight;

  static const List<List<String>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['clear', '0', 'back'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < _rows.length; r++) ...[
          if (r > 0) const SizedBox(height: AppSpace.g4),
          Row(
            children: [
              for (var c = 0; c < 3; c++) ...[
                if (c > 0) const SizedBox(width: AppSpace.g4),
                Expanded(
                  child: _KeypadKey(
                    value: _rows[r][c],
                    height: keyHeight,
                    onTap: () => onKey(_rows[r][c]),
                    semanticLabel: _rows[r][c] == 'clear'
                        ? clearLabel
                        : _rows[r][c] == 'back'
                        ? deleteLabel
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _KeypadKey extends StatelessWidget {
  const _KeypadKey({
    required this.value,
    required this.onTap,
    required this.height,
    this.semanticLabel,
  });

  final String value;
  final VoidCallback onTap;
  final double height;
  final String? semanticLabel;

  bool get _isDigit => value != 'clear' && value != 'back';

  @override
  Widget build(BuildContext context) {
    final child = GlassSurface(
      level: _isDigit ? GlassLevel.strong : GlassLevel.soft,
      radius: AppRadius.tile,
      height: height,
      onTap: onTap,
      child: Center(
        child: _isDigit
            ? Text(
                value,
                style: AppStyle.h3Medium.copyWith(
                  fontSize: 26,
                  height: 1,
                  color: AppColors.ink,
                ),
              )
            : GlassGlyph.of(
                value == 'clear' ? Icons.clear : Icons.backspace_outlined,
                size: 24,
                color: AppColors.ink2,
              ),
      ),
    );

    return semanticLabel == null
        ? child
        : Semantics(button: true, label: semanticLabel, child: child);
  }
}

/// This box has stopped syncing. The till still takes orders, so the login is
/// the one place everybody passes where the reason can be seen.
class _StoppedNotice extends StatelessWidget {
  const _StoppedNotice({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.g5),
      decoration: BoxDecoration(
        color: AppColors.waitSoft,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10nOf(context).loginTillStopped,
            style: AppStyle.label.copyWith(
              color: AppColors.waitInk,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpace.g1),
          Text(
            reason,
            style: AppStyle.caption.copyWith(color: AppColors.waitInk),
          ),
        ],
      ),
    );
  }
}
