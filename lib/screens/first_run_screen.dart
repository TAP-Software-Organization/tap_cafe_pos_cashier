import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../dev/dev_server_panel.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../providers/setup_provider.dart';
import '../utils/colors.dart';
import '../utils/phone_input_formatter.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../widgets/glass_text_field.dart';
import '../widgets/pay_glass_kit.dart';
import '../widgets/zakazet_brand.dart';

/// The screen a box shows before it belongs to anybody.
///
/// It stands in front of the login rather than behind it on purpose: a box out
/// of the carton has no data and no staff, so there is nobody to log in as.
/// The owner's account on the remote server is the only credential in
/// existence at this point.
class FirstRunScreen extends StatefulWidget {
  const FirstRunScreen({super.key});

  @override
  State<FirstRunScreen> createState() => _FirstRunScreenState();
}

class _FirstRunScreenState extends State<FirstRunScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  /// The owner has read what binding the box does and said yes to it. Asked
  /// once, before the credentials are sent — not as a dialog over the button,
  /// which people dismiss without reading.
  bool _understood = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Цифры номера без кода страны — то, что лежит в поле под маской.
  String get _localDigits => _username.text.replaceAll(RegExp(r'\D'), '');

  bool get _canSubmit =>
      _understood &&
      _localDigits.length == TurkmenLocalPhoneFormatter.localDigitsLength &&
      _password.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final setup = context.watch<SetupProvider>();

    return GlassBackground(
      child: Scaffold(
        // Фон-сияние рисует GlassBackground вокруг экрана.
        backgroundColor: Colors.transparent,
        // The same badge the login screen carries. Without it this screen can
        // strand a development build: it is shown precisely when the box cannot
        // be reached or has no branch, and until now there was no way from here
        // to see which box that even was, let alone point at another.
        floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
        // On a shipped build too: this screen is shown precisely when the box
        // cannot be reached, and the person looking at it is the one who has to
        // say where the box went.
        floatingActionButton: ValueListenableBuilder<String>(
          valueListenable: ApiConfig.changes,
          builder: (context, host, _) => DevServerChip(
            host: host,
            onTap: () => showDevServerPanel(
              context,
              current: host,
              source: ApiConfig.source,
              onSave: (value) async {
                await ApiConfig.setBaseUrl(value);
                // A different box is a different answer to "does this
                // belong to anyone" — ask it again rather than leave the
                // old box's verdict on screen.
                if (context.mounted) {
                  await context.read<SetupProvider>().check();
                }
              },
            ),
          ),
        ),
        body: GlassKeyboardLift(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppLayout.screenPad),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580),
                // Та же стеклянная карточка, что у входа.
                child: GlassCard(
                  padding: const EdgeInsets.all(36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: switch (setup.stage) {
                      SetupStage.needsBranch => _branchStep(context, setup),
                      SetupStage.done => _doneStep(context, setup),
                      _ => _ownerStep(context, setup, l10n),
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _ownerStep(
    BuildContext context,
    SetupProvider setup,
    AppLocalizations l10n,
  ) {
    final busy = setup.stage == SetupStage.working;
    // The same form serves two arrivals: a box out of the carton, and a till
    // that already belongs to somebody and is being handed over. Telling the
    // second one "this box does not belong to a branch yet" is simply untrue,
    // and it is the arrival where being wrong about that matters most.
    final handover = setup.canCancel;
    return [
      const Align(
        alignment: Alignment.centerLeft,
        child: ZakazetLogo(height: 44),
      ),
      const SizedBox(height: AppSpace.g6),
      PayGlassHeading(
        title: handover ? l10n.setupHandoverTitle : l10n.setupTitle,
        subtitle: handover ? l10n.setupHandoverSubtitle : l10n.setupSubtitle,
      ),
      const SizedBox(height: AppSpace.g7),

      // The warning comes before the fields, not after them: by the time
      // somebody has typed a password they have decided, and a caution read
      // after the decision is decoration.
      Container(
        padding: const EdgeInsets.all(AppSpace.g6),
        decoration: BoxDecoration(
          color: AppColors.waitSoft,
          borderRadius: BorderRadius.circular(AppRadius.inner),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const GlassGlyph(
              GlassIcons.alert,
              size: 20,
              color: AppColors.waitInk,
            ),
            const SizedBox(width: AppSpace.g5),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.setupWipeWarning,
                    style: AppStyle.label.copyWith(
                      color: AppColors.waitInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if ((setup.pendingOutbox ?? 0) > 0) ...[
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      l10n.setupUnsentCount(setup.pendingOutbox!),
                      style: AppStyle.label.copyWith(
                        color: AppColors.waitInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.g6),

      // Оба поля — со своей экранной клавиатурой: телефон набирают цифровой
      // панелью, пароль — буквенной.
      GlassTextField(
        controller: _username,
        enabled: !busy,
        label: l10n.setupOwnerLogin,
        keyboardType: TextInputType.phone,
        // Это номер телефона, а не произвольный логин: бокс отправляет
        // набранное на сервер полем `phone`. Маска та же, что на экране
        // входа и в листе доставки, — номер всюду выглядит одинаково, и
        // забыть код страны больше нельзя.
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          TurkmenLocalPhoneFormatter(),
        ],
        onChanged: (_) => setState(() {}),
        prefixText: '+993 ',
        hintText: '## ######',
      ),
      const SizedBox(height: AppSpace.s3),
      GlassTextField(
        controller: _password,
        enabled: !busy,
        label: l10n.setupOwnerPassword,
        keyboard: GlassFieldKeyboard.text,
        obscureText: _obscure,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _canSubmit && !busy ? _submit(context) : null,
        suffixIcon: IconButton(
          icon: GlassGlyph.of(
            _obscure
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: AppColors.ink3,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
      const SizedBox(height: AppSpace.s3),

      // «Понимаю»: квадрат-галочка, нажимается вся строка.
      Semantics(
        checked: _understood,
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const ValueKey('setup-understood'),
            onTap: busy
                ? null
                : () => setState(() => _understood = !_understood),
            borderRadius: BorderRadius.circular(AppRadius.inner),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppLayout.control),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _understood ? AppColors.selected : AppColors.soft2,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: _understood
                        ? const GlassGlyph(
                            GlassIcons.check,
                            size: 16,
                            color: AppColors.onSelected,
                          )
                        : null,
                  ),
                  const SizedBox(width: AppSpace.g5),
                  Expanded(
                    child: Text(
                      l10n.setupWipeConfirm,
                      style: AppStyle.label.copyWith(
                        color: AppColors.ink2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      if (setup.error != null) ...[
        const SizedBox(height: AppSpace.s3),
        DsAlertBanner(
          tone: DsTone.error,
          // Short enough for one line, because that is all the title gets.
          // A whole sentence used to go here and was cut off mid-word — the
          // refusal that mattered most, "a manager has to sign in", reached
          // the till as "Only the owner or a manager can hand this till…".
          title: setup.needsLogin
              ? l10n.setupNeedsLoginTitle
              : setup.needsManager
              ? l10n.setupNeedsManagerTitle
              : setup.wrongCredentials
              ? l10n.setupWrongCredentials
              : l10n.setupFailed,
          message: setup.needsLogin
              ? l10n.setupNeedsLogin
              : setup.needsManager
              ? l10n.setupNeedsManager
              : setup.wrongCredentials
              ? null
              : setup.error,
          // Stays until it is dismissed. This is the only account anyone gets
          // of why nothing happened, and six seconds with your back turned to
          // the till is not enough to read it.
          duration: Duration.zero,
          onDismissed: () {},
        ),
      ],

      const SizedBox(height: AppSpace.g7),
      GlassPrimaryButton(
        label: l10n.setupBind,
        icon: Icons.check,
        busy: busy,
        onPressed: _canSubmit && !busy ? () => _submit(context) : null,
      ),
      // Only when there is somewhere to go back to. A box that belongs to
      // nobody has no login behind this screen.
      if (setup.canCancel && !busy) ...[
        const SizedBox(height: AppSpace.g3),
        GlassPill(
          label: l10n.setupCancel,
          icon: Icons.arrow_back,
          tone: GlassPillTone.strong,
          expand: true,
          onPressed: () => context.read<SetupProvider>().finish(),
        ),
      ],
      if (busy) ...[
        const SizedBox(height: AppSpace.s3),
        Text(
          l10n.setupWorking,
          textAlign: TextAlign.center,
          style: AppStyle.caption.copyWith(
            color: AppColors.ink3,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ];
  }

  List<Widget> _branchStep(BuildContext context, SetupProvider setup) {
    final l10n = l10nOf(context);
    return [
      PayGlassHeading(
        title: l10n.setupPickBranch,
        subtitle: l10n.setupPickBranchHint,
      ),
      const SizedBox(height: AppSpace.g7),
      for (final branch in setup.branches)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.g3),
          child: Material(
            color: AppColors.soft,
            borderRadius: BorderRadius.circular(AppRadius.inner),
            child: InkWell(
              onTap: () =>
                  context.read<SetupProvider>().provision(branchId: branch.id),
              borderRadius: BorderRadius.circular(AppRadius.inner),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.soft2,
                        shape: BoxShape.circle,
                      ),
                      child: const GlassGlyph(
                        GlassIcons.home,
                        size: 20,
                        color: AppColors.ink2,
                      ),
                    ),
                    const SizedBox(width: AppSpace.g5),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            branch.name,
                            style: AppStyle.body.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if ((branch.tenantName ?? '').isNotEmpty)
                            Text(
                              branch.tenantName!,
                              style: AppStyle.caption.copyWith(
                                color: AppColors.ink3,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const GlassGlyph(
                      GlassIcons.chevR,
                      size: 20,
                      color: AppColors.ink3,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      const SizedBox(height: AppSpace.g5),
      GlassPill(
        label: l10n.setupBackToOwner,
        icon: Icons.arrow_back,
        tone: GlassPillTone.strong,
        expand: true,
        onPressed: () => context.read<SetupProvider>().backToOwner(),
      ),
    ];
  }

  List<Widget> _doneStep(BuildContext context, SetupProvider setup) {
    final l10n = l10nOf(context);
    return [
      Center(
        child: Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.okSoft,
            shape: BoxShape.circle,
          ),
          child: const GlassGlyph(
            GlassIcons.check,
            size: 34,
            color: AppColors.ok,
          ),
        ),
      ),
      const SizedBox(height: AppSpace.g7),
      Text(
        l10n.setupBound(setup.branchName ?? ''),
        textAlign: TextAlign.center,
        style: AppStyle.title.copyWith(
          color: AppColors.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: AppSpace.g3),
      Text(
        l10n.setupBoundHint,
        textAlign: TextAlign.center,
        style: AppStyle.label.copyWith(
          color: AppColors.ink2,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: AppSpace.g8),
      GlassPrimaryButton(
        label: l10n.setupContinue,
        icon: Icons.check,
        // Binding ended every session on the box, this one included. Signed
        // out here, or the dashboard comes back holding a dead token.
        onPressed: () async {
          final setup = context.read<SetupProvider>();
          await context.read<AuthProvider>().logout();
          setup.finish();
        },
      ),
    ];
  }

  void _submit(BuildContext context) {
    context.read<SetupProvider>().provision(
      // С кодом страны: поле держит только местные цифры, а сервер ищет
      // владельца по полному номеру.
      username: normalizeTurkmenPhone(_username.text),
      password: _password.text,
    );
  }
}
