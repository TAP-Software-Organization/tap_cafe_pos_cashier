import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../services/cash_movements_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'glass_text_field.dart';

/// «Кассы и переводы» (Rasul, 11 Dec 2026): ящик смены и остальные кассы
/// филиала с балансом, «Передать деньги» и переводы, которые ждут решения.
///
/// Деньги уходят из кассы сразу, а в другую приходят, когда её ответственный
/// нажал «Принять». Отказ или отзыв возвращает их туда, откуда ушли. Кто
/// что может, решает бокс: кнопки берутся из его ответа (canDecide/canCancel).
class CashDesksSheet extends StatefulWidget {
  const CashDesksSheet({super.key, this.api});

  final CashMovementsApiService? api;

  @override
  State<CashDesksSheet> createState() => _CashDesksSheetState();
}

class _CashDesksSheetState extends State<CashDesksSheet> {
  late final CashMovementsApiService _api =
      widget.api ?? CashMovementsApiService();

  CashDesks _desks = CashDesks.none;
  List<CashTransfer> _transfers = const [];
  bool _loading = true;
  String? _busyId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _api.desks(),
        _api.transfers(limit: 50),
      ]);
      if (!mounted) return;
      setState(() {
        _desks = results[0] as CashDesks;
        _transfers = results[1] as List<CashTransfer>;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _decide(CashTransfer t, String action) async {
    setState(() => _busyId = t.id);
    try {
      await _api.decide(t.id, action);
      if (!mounted) return;
      context.read<ShiftBloc>().add(const ShiftFetchCurrent());
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _send({String? from, String? to}) async {
    final done = await showDsDrawer<CashTransfer>(
      context: context,
      builder: (_) => CashTransferSheet(
        api: _api,
        desks: _desks.desks,
        fromDeskId: from,
        toDeskId: to,
      ),
    );
    if (done == null || !mounted) return;
    context.read<ShiftBloc>().add(const ShiftFetchCurrent());
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final pending = _transfers.where((t) => t.pending).toList();
    final done = _transfers.where((t) => !t.pending).take(15).toList();

    return DsDrawerSheet(
      title: l10n.cashDesksMenu,
      onClose: () => Navigator.of(context).pop(),
      footer: _desks.desks.isEmpty
          ? null
          : DsButton.primary(
              label: l10n.cashTransferSend,
              icon: Icons.swap_horiz_rounded,
              expand: true,
              onPressed: () => _send(),
            ),
      child: _loading
          ? const Padding(
              padding: EdgeInsets.all(AppSpace.s6),
              child: Center(child: CircularProgressIndicator()),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s3),
                    child: Text(
                      _error!,
                      style: AppStyle.b2Regular.copyWith(
                        color: AppColors.textError,
                      ),
                    ),
                  ),
                _DeskTile(
                  icon: Icons.point_of_sale_outlined,
                  name: l10n.cashDrawer,
                  caption: l10n.cashDrawerCaption,
                  balance: _desks.drawerBalance,
                  pendingIn: _desks.drawerPendingIn,
                  pendingCount: _desks.drawerPendingInCount,
                ),
                for (final d in _desks.desks)
                  _DeskTile(
                    icon: d.isBank
                        ? Icons.account_balance_outlined
                        : Icons.lock_outline_rounded,
                    name: d.name,
                    caption: d.holderName == null
                        ? l10n.cashDeskNoHolder
                        : l10n.cashDeskHolder(d.holderName!),
                    balance: d.balance,
                    pendingIn: d.pendingIn,
                    pendingCount: d.pendingInCount,
                    mine: d.mine,
                    onSendFrom: () => _send(from: d.id),
                    onSendTo: () => _send(to: d.id),
                  ),
                if (_desks.desks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s2),
                    child: Text(
                      l10n.cashDesksNone,
                      style: AppStyle.b2Regular.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                if (pending.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s5),
                  Text(l10n.cashTransfersPending, style: AppStyle.b1Semibold),
                  const SizedBox(height: AppSpace.s2),
                  for (final t in pending)
                    _TransferTile(
                      transfer: t,
                      busy: _busyId == t.id,
                      onAccept: t.canDecide ? () => _decide(t, 'accept') : null,
                      onReject: t.canDecide ? () => _decide(t, 'reject') : null,
                      onCancel: t.canCancel ? () => _decide(t, 'cancel') : null,
                    ),
                ],
                if (done.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s5),
                  Text(l10n.cashTransfersRecent, style: AppStyle.b1Semibold),
                  const SizedBox(height: AppSpace.s2),
                  for (final t in done) _TransferTile(transfer: t),
                ],
              ],
            ),
    );
  }
}

class _DeskTile extends StatelessWidget {
  const _DeskTile({
    required this.icon,
    required this.name,
    required this.caption,
    required this.balance,
    required this.pendingIn,
    required this.pendingCount,
    this.mine = false,
    this.onSendFrom,
    this.onSendTo,
  });

  final IconData icon;
  final String name;
  final String caption;
  final double? balance;
  final double pendingIn;
  final int pendingCount;
  final bool mine;
  final VoidCallback? onSendFrom;
  final VoidCallback? onSendTo;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final low = (balance ?? 0) < 0;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.s2),
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        border: Border.all(
          color: mine ? AppColors.success500 : AppColors.borderDefault,
        ),
        borderRadius: BorderRadius.circular(AppRadius.r12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GlassGlyph.of(icon, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Text(
                  name,
                  style: AppStyle.b1Semibold,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                balance == null ? '—' : Money.format(balance!),
                style: AppStyle.b1Bold.copyWith(
                  color: low ? AppColors.textError : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s1),
          Text(
            caption,
            style: AppStyle.b3Regular.copyWith(color: AppColors.textTertiary),
          ),
          if (pendingCount > 0) ...[
            const SizedBox(height: AppSpace.s1),
            Text(
              l10n.cashOnTheWay(Money.format(pendingIn), pendingCount),
              style: AppStyle.b3Medium.copyWith(color: AppColors.warning700),
            ),
          ],
          if (onSendFrom != null || onSendTo != null) ...[
            const SizedBox(height: AppSpace.s2),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                if (onSendFrom != null)
                  DsButton(
                    label: l10n.cashSendFrom,
                    size: DsButtonSize.sm,
                    onPressed: onSendFrom,
                  ),
                if (onSendTo != null)
                  DsButton(
                    label: l10n.cashSendTo,
                    size: DsButtonSize.sm,
                    onPressed: onSendTo,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TransferTile extends StatelessWidget {
  const _TransferTile({
    required this.transfer,
    this.busy = false,
    this.onAccept,
    this.onReject,
    this.onCancel,
  });

  final CashTransfer transfer;
  final bool busy;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final t = transfer;
    final route =
        '${t.fromName ?? l10n.cashDrawer} → ${t.toName ?? l10n.cashDrawer}';
    final status = switch (t.status) {
      'ACCEPTED' => l10n.cashTransferAccepted,
      'REJECTED' => l10n.cashTransferRejected,
      'CANCELLED' => l10n.cashTransferCancelled,
      _ => l10n.cashTransferWaiting,
    };
    final who = [
      t.createdByName,
      t.decidedByName,
    ].whereType<String>().join(' → ');
    final actions = [
      if (onAccept != null)
        DsButton.primary(
          label: l10n.cashTransferAccept,
          size: DsButtonSize.sm,
          busy: busy,
          onPressed: busy ? null : onAccept,
        ),
      if (onReject != null)
        DsButton(
          label: l10n.cashTransferReject,
          size: DsButtonSize.sm,
          onPressed: busy ? null : onReject,
        ),
      if (onCancel != null)
        DsButton(
          label: l10n.cashTransferCancel,
          size: DsButtonSize.sm,
          onPressed: busy ? null : onCancel,
        ),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.s2),
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: t.pending ? AppColors.warning600.withValues(alpha: 0.06) : null,
        border: Border.all(color: AppColors.borderDefault),
        borderRadius: BorderRadius.circular(AppRadius.r12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  route,
                  style: AppStyle.b2Medium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(Money.format(t.amount), style: AppStyle.b1Bold),
            ],
          ),
          const SizedBox(height: AppSpace.s1),
          Text(
            [
              status,
              if (who.isNotEmpty) who,
              if (t.comment != null) t.comment!,
            ].join(' · '),
            style: AppStyle.b3Regular.copyWith(color: AppColors.textTertiary),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s2),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: actions,
            ),
          ],
        ],
      ),
    );
  }
}

/// «Передать деньги»: откуда, куда, сколько. '' — ящик смены.
class CashTransferSheet extends StatefulWidget {
  const CashTransferSheet({
    super.key,
    required this.api,
    required this.desks,
    this.fromDeskId,
    this.toDeskId,
  });

  final CashMovementsApiService api;
  final List<CashDesk> desks;
  final String? fromDeskId;
  final String? toDeskId;

  @override
  State<CashTransferSheet> createState() => _CashTransferSheetState();
}

class _CashTransferSheetState extends State<CashTransferSheet> {
  late String _from = widget.fromDeskId ?? '';
  late String _to =
      widget.toDeskId ??
      (widget.fromDeskId != null
          ? ''
          : (widget.desks.isNotEmpty ? widget.desks.first.id : ''));
  final _amount = TextEditingController();
  final _comment = TextEditingController();
  final String _id = newMovementId();
  bool _busy = false;
  String? _error;

  double get _value => double.tryParse(_amount.text.trim()) ?? 0;

  CashDesk? get _fromDesk {
    for (final d in widget.desks) {
      if (d.id == _from) return d;
    }
    return null;
  }

  bool get _tooMuch => _fromDesk != null && _value > _fromDesk!.balance;

  bool get _ready =>
      !_busy &&
      _value > 0 &&
      _from != _to &&
      (_from.isNotEmpty || _to.isNotEmpty) &&
      !_tooMuch;

  @override
  void dispose() {
    _amount.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final done = await widget.api.transfer(
        id: _id,
        fromDeskId: _from.isEmpty ? null : _from,
        toDeskId: _to.isEmpty ? null : _to,
        amount: _value,
        comment: _comment.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(done);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  List<DsPickerOption<String>> _options(String drawer) => [
    DsPickerOption(value: '', label: drawer),
    for (final d in widget.desks)
      DsPickerOption(
        value: d.id,
        label: d.name,
        caption: Money.format(d.balance),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return DsDrawerSheet(
      title: l10n.cashTransferSend,
      onClose: () => Navigator.of(context).pop(),
      footer: DsButton.primary(
        label: l10n.cashTransferSendAmount(Money.format(_value)),
        expand: true,
        busy: _busy,
        onPressed: _ready ? _save : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsPickerField<String>(
            label: l10n.cashTransferFrom,
            hint: l10n.cashDrawer,
            selected: _from,
            options: _options(l10n.cashDrawer),
            onSelected: (v) => setState(() => _from = v),
          ),
          const SizedBox(height: AppSpace.s3),
          DsPickerField<String>(
            label: l10n.cashTransferTo,
            hint: l10n.cashDrawer,
            selected: _to,
            options: _options(l10n.cashDrawer),
            onSelected: (v) => setState(() => _to = v),
          ),
          const SizedBox(height: AppSpace.s3),
          GlassTextField(
            label: l10n.cashAmount,
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}')),
              TextInputFormatter.withFunction(
                (_, next) =>
                    next.copyWith(text: next.text.replaceAll(',', '.')),
              ),
            ],
            onChanged: (_) => setState(() {}),
          ),
          if (_tooMuch) ...[
            const SizedBox(height: AppSpace.s1),
            Text(
              l10n.cashTransferTooMuch(Money.format(_fromDesk!.balance)),
              style: AppStyle.b3Regular.copyWith(color: AppColors.textError),
            ),
          ],
          const SizedBox(height: AppSpace.s3),
          GlassTextField(
            label: l10n.cashComment,
            controller: _comment,
            maxLength: 500,
            minLines: 1,
            maxLines: 3,
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            l10n.cashTransferHint,
            style: AppStyle.b3Regular.copyWith(color: AppColors.textTertiary),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s3),
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            ),
          ],
        ],
      ),
    );
  }
}

/// Открывает «Кассы и переводы».
Future<void> showCashDesksSheet(BuildContext context) => showDsDrawer<void>(
  context: context,
  builder: (_) => const CashDesksSheet(),
);
