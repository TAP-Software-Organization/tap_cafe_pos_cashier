import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/shift.dart';
import '../services/shifts_api_service.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'glass_text_field.dart';
import 'pay_glass_kit.dart';

/// Сумма в полях смены: цифры и точка, как и раньше.
final List<TextInputFormatter> _amountOnly = [
  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
];

// Контроллеры полей создаются здесь, а закрывает их сам диалог, когда
// уходит с экрана: пока он закрывается (анимация), поле ещё рисуется, и
// закрытый раньше времени контроллер ломал бы этот последний кадр.

Future<void> showOpenShiftDialog(BuildContext context) async {
  final cashController = TextEditingController(text: '0');

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => _OpenShiftCard(cashController: cashController),
  );

  if (confirmed != true || !context.mounted) return;

  final cash = double.tryParse(cashController.text.trim()) ?? 0;
  context.read<ShiftBloc>().add(ShiftOpen(openingCash: cash < 0 ? 0 : cash));
}

/// [api] — только для тестов и снимков: откуда взять сверку смены.
Future<void> showCloseShiftDialog(
  BuildContext context, {
  ShiftsApiService? api,
}) async {
  final cashController = TextEditingController(text: '0');
  final cardController = TextEditingController();
  final notesController = TextEditingController();

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => _CloseShiftCard(
      cashController: cashController,
      cardController: cardController,
      notesController: notesController,
      api: api,
    ),
  );

  if (confirmed != true || !context.mounted) return;

  final cash = double.tryParse(cashController.text.trim()) ?? 0;
  // Empty — the terminal was not asked for (an older box) or not entered.
  final card = double.tryParse(cardController.text.trim());
  final notes = notesController.text.trim();

  context.read<ShiftBloc>().add(
    ShiftClose(
      closingCash: cash < 0 ? 0 : cash,
      notes: notes.isEmpty ? null : notes,
      countedCard: card == null || card < 0 ? null : card,
    ),
  );
}

/// Главная кнопка диалога смены. Пока смена сохраняется, нажатие ничего не
/// делает — как и раньше.
class _ShiftConfirmButton extends StatelessWidget {
  const _ShiftConfirmButton({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => BlocBuilder<ShiftBloc, ShiftState>(
    buildWhen: (previous, current) => previous.isSaving != current.isSaving,
    builder: (context, state) => GlassPrimaryButton(
      label: label,
      icon: icon,
      height: 72,
      busy: state.isSaving,
      onPressed: state.isSaving ? () {} : () => Navigator.of(context).pop(true),
    ),
  );
}

/// «Открыть смену»: слева — о чём спрашивают и поле, справа — цифровая
/// панель и красная кнопка.
class _OpenShiftCard extends StatefulWidget {
  const _OpenShiftCard({required this.cashController});

  final TextEditingController cashController;

  @override
  State<_OpenShiftCard> createState() => _OpenShiftCardState();
}

class _OpenShiftCardState extends State<_OpenShiftCard> {
  /// В поле стоит ноль, подставленный кассой: первая цифра его заменяет.
  bool _fresh = true;

  @override
  void dispose() {
    widget.cashController.dispose();
    super.dispose();
  }

  void _key(String key) {
    final c = widget.cashController;
    c.text = amountAfterKey(c.text, key, fresh: _fresh);
    setState(() => _fresh = false);
  }

  void _backspace() {
    final c = widget.cashController;
    c.text = amountAfterBackspace(c.text);
    setState(() => _fresh = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);

    return PayGlassTwoPane(
      left: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          PayGlassHeading(
            title: l10n.openShift,
            subtitle: l10n.openShiftDescription,
          ),
          const SizedBox(height: AppSpace.g8),
          PayGlassAmountField(
            controller: widget.cashController,
            label: l10n.openingCash,
            inputFormatters: _amountOnly,
            fontSize: 40,
            height: 84,
            onChanged: (_) => setState(() => _fresh = false),
            onInlineKey: (ch) {
              final key = amountKeyOf(ch);
              if (key != null) _key(key);
            },
            onInlineBackspace: _backspace,
          ),
        ],
      ),
      leftFooter: GlassPill(
        label: l10n.cancel,
        icon: Icons.close,
        tone: GlassPillTone.strong,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      right: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassNumpad(
            leftKey: '.',
            keyHeight: g.actionTileHeight,
            backspaceLabel: l10n.kbBackspace,
            blur: false,
            onKey: _key,
            onBackspace: _backspace,
            onClear: () {
              widget.cashController.clear();
              setState(() => _fresh = false);
            },
          ),
          const SizedBox(height: AppSpace.g4),
          _ShiftConfirmButton(label: l10n.openShift, icon: Icons.check),
        ],
      ),
    );
  }
}

enum _CloseTarget { cash, card }

/// «Закрыть смену»: пересчёт кассы. Слева — наличные и итог терминала со
/// сверкой и заметка, справа — цифровая панель и красная кнопка.
class _CloseShiftCard extends StatefulWidget {
  const _CloseShiftCard({
    required this.cashController,
    required this.cardController,
    required this.notesController,
    this.api,
  });

  final TextEditingController cashController;
  final TextEditingController cardController;
  final TextEditingController notesController;
  final ShiftsApiService? api;

  @override
  State<_CloseShiftCard> createState() => _CloseShiftCardState();
}

class _CloseShiftCardState extends State<_CloseShiftCard> {
  _CloseTarget _target = _CloseTarget.cash;

  /// В поле наличных стоит ноль, подставленный кассой.
  bool _cashFresh = true;

  @override
  void dispose() {
    widget.cashController.dispose();
    widget.cardController.dispose();
    widget.notesController.dispose();
    super.dispose();
  }

  TextEditingController get _field => _target == _CloseTarget.cash
      ? widget.cashController
      : widget.cardController;

  void _touched() {
    if (_target == _CloseTarget.cash) _cashFresh = false;
  }

  void _key(String key) {
    final fresh = _target == _CloseTarget.cash && _cashFresh;
    _field.text = amountAfterKey(_field.text, key, fresh: fresh);
    setState(_touched);
  }

  void _backspace() {
    _field.text = amountAfterBackspace(_field.text);
    setState(_touched);
  }

  void _clear() {
    _field.clear();
    setState(_touched);
  }

  /// Клавиша настоящей клавиатуры — та же клавиша панели.
  void _hardwareKey(String ch) {
    final key = amountKeyOf(ch);
    if (key != null) _key(key);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);

    return PayGlassTwoPane(
      maxWidth: 1000,
      left: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          PayGlassHeading(
            title: l10n.closeShift,
            subtitle: l10n.closeShiftDescription,
          ),
          const SizedBox(height: AppSpace.g7),
          // Ожидаемые наличные и разница (фаза 2 бухгалтерии). От бокса,
          // который их не считает, ничего не приходит — остаётся одно поле.
          // С бокса 1.1.20 — ещё итог терминала по картам (сверка смены).
          ExpectedCashPanel(
            cashController: widget.cashController,
            cardController: widget.cardController,
            api: widget.api,
            cardActive: _target == _CloseTarget.card,
            onCardTouch: () => setState(() => _target = _CloseTarget.card),
            onCardChanged: (_) => setState(() {}),
            onCardKey: _hardwareKey,
            onCardBackspace: _backspace,
            cashField: PayGlassAmountField(
              controller: widget.cashController,
              label: l10n.closingCash,
              inputFormatters: _amountOnly,
              fontSize: 26,
              height: 62,
              active: _target == _CloseTarget.cash,
              onTouch: () => setState(() => _target = _CloseTarget.cash),
              onChanged: (_) => setState(() => _cashFresh = false),
              onInlineKey: _hardwareKey,
              onInlineBackspace: _backspace,
            ),
          ),
          const SizedBox(height: AppSpace.g5),
          GlassTextField(
            controller: widget.notesController,
            label: l10n.shiftNotes,
            minLines: 1,
            maxLines: 3,
          ),
        ],
      ),
      leftFooter: GlassPill(
        label: l10n.cancel,
        icon: Icons.close,
        tone: GlassPillTone.strong,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      right: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassNumpad(
            leftKey: '.',
            keyHeight: g.actionTileHeight,
            backspaceLabel: l10n.kbBackspace,
            blur: false,
            onKey: _key,
            onBackspace: _backspace,
            onClear: _clear,
          ),
          const SizedBox(height: AppSpace.g4),
          _ShiftConfirmButton(label: l10n.closeShift, icon: Icons.lock_outline),
        ],
      ),
    );
  }
}

/// What should be in the drawer, and how far the counted sum is from it.
///
/// Asks the box afresh when the dialog opens — an expense written a minute
/// ago on another till must be in the figure — and follows the counted sum
/// as it is typed. Shows nothing when the box does not count it (an older
/// box) or cannot be reached: the close itself does not depend on it.
class ExpectedCashPanel extends StatefulWidget {
  const ExpectedCashPanel({
    super.key,
    required this.cashController,
    this.cardController,
    this.api,
    this.initial,
    this.cashField,
    this.cardActive = false,
    this.onCardTouch,
    this.onCardChanged,
    this.onCardKey,
    this.onCardBackspace,
  });

  final TextEditingController cashController;

  /// The card terminal's total. Asked for only when the box says what the
  /// terminal should show and there were card payments; left empty otherwise.
  final TextEditingController? cardController;
  final ShiftsApiService? api;

  /// For tests and previews: the shift to show without asking the box.
  final Shift? initial;

  /// Поле «наличные в кассе», если его рисует эта же панель — тогда оно
  /// стоит над «ожидается» и рядом с полем терминала, как на макете. Без
  /// него панель показывает только сверку (поле у экрана своё).
  final Widget? cashField;

  /// Цифровая панель диалога пишет в поле терминала.
  final bool cardActive;

  /// Поля терминала коснулись — панель диалога переключается на него.
  final VoidCallback? onCardTouch;

  /// В поле терминала набрали с настоящей клавиатуры.
  final ValueChanged<String>? onCardChanged;

  /// Клавиша и Backspace настоящей клавиатуры, когда поля терминала
  /// коснулись пальцем: диалог обрабатывает их как клавиши своей панели.
  final ValueChanged<String>? onCardKey;
  final VoidCallback? onCardBackspace;

  @override
  State<ExpectedCashPanel> createState() => _ExpectedCashPanelState();
}

class _ExpectedCashPanelState extends State<ExpectedCashPanel> {
  Shift? _shift;
  bool _expanded = false;

  /// Поле наличных стоит в дереве в разных местах до и после прихода
  /// сверки. Общий ключ переносит его целиком: фокус и набранное остаются.
  final GlobalKey _cashFieldKey = GlobalKey();

  Widget? get _cashField => widget.cashField == null
      ? null
      : KeyedSubtree(key: _cashFieldKey, child: widget.cashField!);

  @override
  void initState() {
    super.initState();
    _shift = widget.initial;
    widget.cashController.addListener(_onCash);
    widget.cardController?.addListener(_onCash);
    if (_shift == null) _load();
  }

  @override
  void dispose() {
    widget.cashController.removeListener(_onCash);
    widget.cardController?.removeListener(_onCash);
    super.dispose();
  }

  void _onCash() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    try {
      final shift = await (widget.api ?? ShiftsApiService())
          .fetchCurrentShift();
      if (mounted) setState(() => _shift = shift);
    } catch (_) {
      // Closing the shift does not need the figure.
    }
  }

  @override
  Widget build(BuildContext context) {
    final expected = _shift?.expectedCash;
    // Бокс сверку не считает (или недоступен): остаётся одно поле, если оно
    // здесь, — закрытие смены от сверки не зависит.
    if (expected == null) return _cashField ?? const SizedBox.shrink();
    final l10n = l10nOf(context);
    final counted = double.tryParse(widget.cashController.text.trim()) ?? 0;
    final diff = double.parse((counted - expected).toStringAsFixed(2));
    final drawer = _shift?.drawer;
    final expectedCard = _shift?.expectedCard;
    final askCard =
        widget.cardController != null &&
        expectedCard != null &&
        (expectedCard != 0 || (drawer?.cardPayments ?? 0) != 0);
    final cardText = widget.cardController?.text.trim() ?? '';
    final countedCard = askCard ? double.tryParse(cardText) : null;
    final cardDiff = countedCard == null
        ? null
        : double.parse((countedCard - expectedCard!).toStringAsFixed(2));

    final cashColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.cashField != null) ...[
          _cashField!,
          const SizedBox(height: AppSpace.g3),
        ],
        // «Из чего сумма»: касание раскрывает, из чего сложилось ожидаемое.
        InkWell(
          onTap: drawer == null
              ? null
              : () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: _line(
            l10n.expectedCash,
            Money.format(expected),
            trailing: drawer == null
                ? null
                : GlassGlyph.of(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 20,
                    color: AppColors.ink3,
                  ),
          ),
        ),
        const SizedBox(height: AppSpace.g3),
        PayGlassDiffChip(
          key: const ValueKey('cash-difference'),
          label: _diffLabel(l10n, diff),
          kind: _diffKind(diff),
        ),
      ],
    );

    final cardColumn = !askCard
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              PayGlassAmountField(
                key: const ValueKey('counted-card'),
                controller: widget.cardController!,
                label: l10n.countedCard,
                hintText: Money.amount(expectedCard),
                inputFormatters: _amountOnly,
                fontSize: 26,
                height: 62,
                active: widget.cardActive,
                onTouch: widget.onCardTouch,
                onChanged: widget.onCardChanged,
                onInlineKey: widget.onCardKey,
                onInlineBackspace: widget.onCardBackspace,
              ),
              const SizedBox(height: AppSpace.g3),
              _line(l10n.expectedCard, Money.format(expectedCard)),
              const SizedBox(height: AppSpace.g3),
              if (cardDiff != null)
                PayGlassDiffChip(
                  key: const ValueKey('card-difference'),
                  label: _diffLabel(l10n, cardDiff),
                  kind: _diffKind(cardDiff),
                )
              else
                // Пока итог терминала не набран, на месте разницы —
                // подсказка, откуда его взять.
                SizedBox(
                  height: 34,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.countedCardHint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.caption.copyWith(
                        color: AppColors.ink3,
                        height: 16 / 13,
                      ),
                    ),
                  ),
                ),
            ],
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (cardColumn == null)
          cashColumn
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cashColumn),
              const SizedBox(width: AppSpace.g5),
              Expanded(child: cardColumn),
            ],
          ),
        if (_expanded && drawer != null) ...[
          const SizedBox(height: AppSpace.g3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.inner),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in _breakdown(l10n, drawer))
                  _line(row.$1, row.$2, quiet: true),
              ],
            ),
          ),
        ],
      ],
    );
  }

  static PayGlassDiffKind _diffKind(double diff) => diff == 0
      ? PayGlassDiffKind.match
      : (diff < 0 ? PayGlassDiffKind.short : PayGlassDiffKind.over);

  static String _diffLabel(AppLocalizations l10n, double diff) => diff == 0
      ? l10n.cashMatches
      : '${diff < 0 ? l10n.cashShort : l10n.cashOver} '
            '${diff > 0 ? '+' : ''}${Money.format(diff)}';

  /// Only the parts that moved: a shift with no advances does not list them.
  static List<(String, String)> _breakdown(
    AppLocalizations l10n,
    ShiftDrawer d,
  ) {
    String plus(double v) => '+${Money.format(v)}';
    String minus(double v) => '−${Money.format(v)}';
    return [
      (l10n.drawerOpening, Money.format(d.openingCash)),
      if (d.cashPayments + d.deliveryFeesCash != 0)
        (l10n.drawerCashPayments, plus(d.cashPayments + d.deliveryFeesCash)),
      // Курьеры оставили доставку себе: в ящик она не пришла.
      if (d.deliveryFeesCash != 0)
        (l10n.drawerDeliveryToCouriers, minus(d.deliveryFeesCash)),
      if (d.cashRefunds != 0) (l10n.drawerCashRefunds, minus(d.cashRefunds)),
      if (d.debtRepaidCash != 0)
        (l10n.drawerDebtRepaid, plus(d.debtRepaidCash)),
      if (d.cashIn != 0) (l10n.drawerCashIn, plus(d.cashIn)),
      if (d.expenses != 0) (l10n.drawerExpenses, minus(d.expenses)),
      if (d.salaryAdvances != 0) (l10n.drawerAdvances, minus(d.salaryAdvances)),
      if (d.cashOut != 0) (l10n.drawerCashOut, minus(d.cashOut)),
    ];
  }

  Widget _line(
    String label,
    String value, {
    Widget? trailing,
    bool quiet = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.caption.copyWith(
                color: AppColors.ink3,
                height: 16 / 13,
              ),
            ),
          ),
          const SizedBox(width: AppSpace.g3),
          Text(
            value,
            maxLines: 1,
            style: AppStyle.label.copyWith(
              color: quiet ? AppColors.ink2 : AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 2), trailing],
        ],
      ),
    );
  }
}
