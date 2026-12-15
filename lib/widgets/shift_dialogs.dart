import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/shift.dart';
import '../services/shifts_api_service.dart';
import '../utils/money.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import 'buttons.dart';
import '../utils/tokens.dart';

Future<void> showOpenShiftDialog(BuildContext context) async {
  final cashController = TextEditingController(text: '0');

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 423,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.r16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10nOf(ctx).openShift, style: AppStyle.h3Semibold),
              const SizedBox(height: 8),
              Text(
                l10nOf(ctx).openShiftDescription,
                style: AppStyle.h5Regular.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: cashController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(
                  labelText: l10nOf(ctx).openingCash,
                  fillColor: AppColors.backgroundSecondary,
                  filled: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                style: AppStyle.b2Medium,
              ),
              const SizedBox(height: 24),
              BlocBuilder<ShiftBloc, ShiftState>(
                buildWhen: (previous, current) =>
                    previous.isSaving != current.isSaving,
                builder: (context, state) {
                  return AppButton.primary(
                    onPressed: state.isSaving
                        ? () {}
                        : () => Navigator.of(ctx).pop(true),
                    text: l10nOf(ctx).openShift,
                    style: AppStyle.b1Semibold,
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 16,
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              AppButton.secondary(
                onPressed: () => Navigator.of(ctx).pop(false),
                text: l10nOf(ctx).cancel,
                style: AppStyle.b1Semibold,
                color: AppColors.backgroundSecondary,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  if (confirmed != true || !context.mounted) {
    cashController.dispose();
    return;
  }

  final cash = double.tryParse(cashController.text.trim()) ?? 0;
  cashController.dispose();
  context.read<ShiftBloc>().add(ShiftOpen(openingCash: cash < 0 ? 0 : cash));
}

Future<void> showCloseShiftDialog(BuildContext context) async {
  final cashController = TextEditingController(text: '0');
  final cardController = TextEditingController();
  final notesController = TextEditingController();

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 423,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.92,
          ),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.r16),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10nOf(ctx).closeShift, style: AppStyle.h3Semibold),
                const SizedBox(height: 8),
                Text(
                  l10nOf(ctx).closeShiftDescription,
                  style: AppStyle.h5Regular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: cashController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: InputDecoration(
                    labelText: l10nOf(ctx).closingCash,
                    fillColor: AppColors.backgroundSecondary,
                    filled: true,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                  style: AppStyle.b2Medium,
                ),
                // Ожидаемые наличные и разница (фаза 2 бухгалтерии). От бокса,
                // который их не считает, ничего не приходит — и здесь пусто.
                // С бокса 1.1.20 — ещё итог терминала по картам (сверка смены).
                ExpectedCashPanel(
                  cashController: cashController,
                  cardController: cardController,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10nOf(ctx).shiftNotes,
                    alignLabelWithHint: true,
                    fillColor: AppColors.backgroundSecondary,
                    filled: true,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                  style: AppStyle.b2Medium,
                ),
                const SizedBox(height: 24),
                BlocBuilder<ShiftBloc, ShiftState>(
                  buildWhen: (previous, current) =>
                      previous.isSaving != current.isSaving,
                  builder: (context, state) {
                    return AppButton.primary(
                      onPressed: state.isSaving
                          ? () {}
                          : () => Navigator.of(ctx).pop(true),
                      text: l10nOf(ctx).closeShift,
                      style: AppStyle.b1Semibold,
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 16,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                AppButton.secondary(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  text: l10nOf(ctx).cancel,
                  style: AppStyle.b1Semibold,
                  color: AppColors.backgroundSecondary,
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 16,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  if (confirmed != true || !context.mounted) {
    cashController.dispose();
    cardController.dispose();
    notesController.dispose();
    return;
  }

  final cash = double.tryParse(cashController.text.trim()) ?? 0;
  // Empty — the terminal was not asked for (an older box) or not entered.
  final card = double.tryParse(cardController.text.trim());
  final notes = notesController.text.trim();
  cashController.dispose();
  cardController.dispose();
  notesController.dispose();

  context.read<ShiftBloc>().add(
    ShiftClose(
      closingCash: cash < 0 ? 0 : cash,
      notes: notes.isEmpty ? null : notes,
      countedCard: card == null || card < 0 ? null : card,
    ),
  );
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
  });

  final TextEditingController cashController;

  /// The card terminal's total. Asked for only when the box says what the
  /// terminal should show and there were card payments; left empty otherwise.
  final TextEditingController? cardController;
  final ShiftsApiService? api;

  /// For tests and previews: the shift to show without asking the box.
  final Shift? initial;

  @override
  State<ExpectedCashPanel> createState() => _ExpectedCashPanelState();
}

class _ExpectedCashPanelState extends State<ExpectedCashPanel> {
  Shift? _shift;
  bool _expanded = false;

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
    if (expected == null) return const SizedBox.shrink();
    final l10n = l10nOf(context);
    final counted = double.tryParse(widget.cashController.text.trim()) ?? 0;
    final diff = double.parse((counted - expected).toStringAsFixed(2));
    final diffColor = _diffColor(diff);
    final diffLabel = _diffLabel(l10n, diff);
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

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.backgroundSecondary,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: drawer == null
                  ? null
                  : () => setState(() => _expanded = !_expanded),
              child: _line(
                l10n.expectedCash,
                Money.format(expected),
                style: AppStyle.b1Semibold,
                trailing: drawer == null
                    ? null
                    : Icon(
                        _expanded ? Icons.expand_less : Icons.expand_more,
                        size: 18,
                        color: AppColors.textTertiary,
                      ),
              ),
            ),
            if (_expanded && drawer != null) ...[
              const SizedBox(height: 6),
              for (final row in _breakdown(l10n, drawer))
                _line(
                  row.$1,
                  row.$2,
                  style: AppStyle.b2Regular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
            const SizedBox(height: 6),
            _line(
              l10n.cashDifference,
              diffLabel,
              style: AppStyle.b1Semibold.copyWith(color: diffColor),
              key: const ValueKey('cash-difference'),
            ),
            if (askCard) ...[
              const SizedBox(height: 12),
              _line(
                l10n.expectedCard,
                Money.format(expectedCard),
                style: AppStyle.b1Semibold,
              ),
              const SizedBox(height: 6),
              TextField(
                key: const ValueKey('counted-card'),
                controller: widget.cardController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(
                  labelText: l10n.countedCard,
                  helperText: l10n.countedCardHint,
                  fillColor: AppColors.white,
                  filled: true,
                  isDense: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.borderSubtle),
                  ),
                ),
                style: AppStyle.b2Medium,
              ),
              if (cardDiff != null) ...[
                const SizedBox(height: 6),
                _line(
                  l10n.cardDifference,
                  _diffLabel(l10n, cardDiff),
                  style: AppStyle.b1Semibold.copyWith(
                    color: _diffColor(cardDiff),
                  ),
                  key: const ValueKey('card-difference'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  static Color _diffColor(double diff) => diff == 0
      ? AppColors.textSuccess
      : (diff < 0 ? AppColors.textError : AppColors.textWarning);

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
    required TextStyle style,
    Widget? trailing,
    Key? key,
  }) {
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
          if (trailing != null) ...[const SizedBox(width: 4), trailing],
        ],
      ),
    );
  }
}
