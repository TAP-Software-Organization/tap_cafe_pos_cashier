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
import '../utils/phone_input_formatter.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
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
    _readVersion();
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

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final authProvider = context.watch<AuthProvider>();
    final isPinLogin = _loginMethod == LoginMethod.pin;
    final setup = context.watch<SetupProvider>();
    final stoppedBecause = setup.suspended;
    final handoverNeedsManager = setup.handoverNeedsManager;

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
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
            child: SizedBox(
              width: 340,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      const ZakazetLogo(height: 40),
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        l10n.signInTitle,
                        style: AppStyle.h4Semibold.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s1),
                      Text(
                        l10n.signInSubtitle,
                        style: AppStyle.paraSm.copyWith(
                          color: AppColors.textTertiary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                  if (stoppedBecause != null) ...[
                    const SizedBox(height: AppSpace.s4),
                    _StoppedNotice(reason: stoppedBecause),
                  ],
                  const SizedBox(height: AppSpace.s5),
                  TextField(
                    controller: _phoneController,
                    focusNode: _phoneFocusNode,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      TurkmenLocalPhoneFormatter(),
                    ],
                    textInputAction: TextInputAction.next,
                    style: AppStyle.paraMd.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    cursorColor: AppColors.accentBrand,
                    onSubmitted: (_) {
                      if (!isPinLogin) _passwordFocusNode.requestFocus();
                    },
                    decoration: InputDecoration(
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.backgroundTertiary,
                      prefixText: '+993 ',
                      prefixStyle: AppStyle.paraMd.copyWith(
                        color: AppColors.textTertiary,
                      ),
                      hintText: '## ######',
                      hintStyle: AppStyle.paraMd.copyWith(
                        color: AppColors.textFaint,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 15,
                      ),
                      border: _inputBorder(AppColors.borderDefault),
                      enabledBorder: _inputBorder(AppColors.borderDefault),
                      focusedBorder: _inputBorder(AppColors.accentBrand),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  if (isPinLogin) ...[
                    _PinDots(filled: _pin.length),
                    if (_pinTooShort) ...[
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        l10n.pinFourDigits,
                        style: AppStyle.paraXs.copyWith(
                          color: AppColors.textError,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: AppSpace.s4),
                    _Keypad(
                      onKey: _pressKey,
                      clearLabel: l10n.clearEntry,
                      deleteLabel: l10n.deleteDigit,
                    ),
                  ] else
                    TextField(
                      controller: _passwordController,
                      focusNode: _passwordFocusNode,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      style: AppStyle.paraMd.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      cursorColor: AppColors.accentBrand,
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.backgroundTertiary,
                        hintText: l10n.enterPassword,
                        hintStyle: AppStyle.paraMd.copyWith(
                          color: AppColors.textFaint,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 15,
                        ),
                        border: _inputBorder(AppColors.borderDefault),
                        enabledBorder: _inputBorder(AppColors.borderDefault),
                        focusedBorder: _inputBorder(AppColors.accentBrand),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.textFaint,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpace.s4),
                  DsButton.primary(
                    label: authProvider.isLoading
                        ? l10n.signingIn
                        : l10n.signInAction,
                    busy: authProvider.isLoading,
                    expand: true,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpace.s3),
                  // The design only draws the PIN path. Password sign-in stays
                  // reachable because accounts that have no PIN would otherwise
                  // be locked out.
                  Center(
                    child: DsButton(
                      label: isPinLogin
                          ? l10n.usePasswordInstead
                          : l10n.usePinInstead,
                      variant: DsButtonVariant.ghost,
                      size: DsButtonSize.sm,
                      onPressed: () => _switchLoginMethod(
                        isPinLogin ? LoginMethod.password : LoginMethod.pin,
                      ),
                    ),
                  ),
                  // Handing the till to another branch. Deliberately quiet and
                  // at the very bottom: it is a once-in-the-life-of-a-box move
                  // that wipes everything, not a way to sign in.
                  //
                  // Only where the box would take it. This request carries no
                  // token — there is nobody signed in on this screen — and a box
                  // that still has a cafe on it wants a manager. It refused every
                  // press, which read as a dead button, and the way out was to
                  // sign in and use System settings, which nothing said. So a
                  // working box gets that sentence instead of the button.
                  const SizedBox(height: AppSpace.s2),
                  if (!handoverNeedsManager)
                    Center(
                      child: DsButton(
                        label: l10n.loginOtherTenant,
                        variant: DsButtonVariant.ghost,
                        size: DsButtonSize.sm,
                        onPressed: () =>
                            context.read<SetupProvider>().openSetup(),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s4,
                      ),
                      child: Text(
                        l10n.loginHandoverInSettings,
                        textAlign: TextAlign.center,
                        style: AppStyle.paraXs.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),

                  // Последней строкой и самым бледным, что есть: читают её раз
                  // в полгода, когда по телефону выясняют, что стоит на кассе.
                  if (_version != null) ...[
                    const SizedBox(height: AppSpace.s3),
                    Center(
                      child: Text(
                        _version!,
                        style: AppStyle.paraXs.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.r10),
    borderSide: BorderSide(color: color),
  );
}

class _PinDots extends StatelessWidget {
  const _PinDots({required this.filled});

  final int filled;

  /// Four slots until a longer PIN needs them, so the common case matches the
  /// design instead of always showing six mostly-empty dots.
  int get length => filled > _kPinMinLength ? filled : _kPinMinLength;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: i < filled
                    ? AppColors.accentBrand
                    : AppColors.backgroundSub,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onKey,
    required this.clearLabel,
    required this.deleteLabel,
  });

  final ValueChanged<String> onKey;
  final String clearLabel;
  final String deleteLabel;

  static const List<String> _keys = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    'clear',
    '0',
    'back',
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      crossAxisSpacing: AppSpace.s2,
      mainAxisSpacing: AppSpace.s2,
      childAspectRatio: 108 / 54,
      children: [
        for (final key in _keys)
          _KeypadKey(
            value: key,
            onTap: () => onKey(key),
            semanticLabel: key == 'clear'
                ? clearLabel
                : key == 'back'
                ? deleteLabel
                : null,
          ),
      ],
    );
  }
}

class _KeypadKey extends StatelessWidget {
  const _KeypadKey({
    required this.value,
    required this.onTap,
    this.semanticLabel,
  });

  final String value;
  final VoidCallback onTap;
  final String? semanticLabel;

  bool get _isDigit => value != 'clear' && value != 'back';

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: AppColors.backgroundTertiary,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: Center(
            child: _isDigit
                ? Text(
                    value,
                    style: AppStyle.h5Semibold.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  )
                : Icon(
                    value == 'clear' ? Icons.clear : Icons.backspace_outlined,
                    size: 20,
                    color: AppColors.textTertiary,
                  ),
          ),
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
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: AppColors.backgroundWarningSoft,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        border: Border.all(color: AppColors.borderWarning),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10nOf(context).loginTillStopped,
            style: AppStyle.labelSm.copyWith(color: AppColors.textWarning),
          ),
          const SizedBox(height: AppSpace.s1),
          Text(
            reason,
            style: AppStyle.paraXs.copyWith(color: AppColors.textWarning),
          ),
        ],
      ),
    );
  }
}
