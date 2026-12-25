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
import 'pay_glass_kit.dart';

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
          : GlassPrimaryButton(
              label: l10n.cashTransferSend,
              icon: Icons.swap_horiz,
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
                    padding: const EdgeInsets.only(bottom: AppSpace.g5),
                    child: PayGlassNote(message: _error!),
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
                    icon: d.isBank ? Icons.credit_card : Icons.lock_outline,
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
                    padding: const EdgeInsets.only(top: AppSpace.g3),
                    child: Text(
                      l10n.cashDesksNone,
                      style: AppStyle.label.copyWith(
                        color: AppColors.ink3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (pending.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.g7),
                  _SectionTitle(l10n.cashTransfersPending),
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
                  const SizedBox(height: AppSpace.g7),
                  _SectionTitle(l10n.cashTransfersRecent),
                  for (final t in done) _TransferTile(transfer: t),
                ],
              ],
            ),
    );
  }
}

/// Заголовок группы в листе: «Ждут решения», «Недавние».
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: AppSpace.g3),
    child: Text(
      text,
      style: AppStyle.body.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

const TextStyle _quiet = TextStyle(
  fontFamily: AppStyle.fontFamily,
  fontSize: 13,
  height: 17 / 13,
  fontWeight: FontWeight.w600,
  color: AppColors.ink3,
);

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
      margin: const EdgeInsets.only(bottom: AppSpace.g3),
      padding: const EdgeInsets.all(AppSpace.g6),
      decoration: BoxDecoration(
        color: AppColors.soft,
        // Своя касса обведена чёрным, как выбранное.
        border: mine ? Border.all(color: AppColors.selected, width: 2) : null,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.soft2,
                  shape: BoxShape.circle,
                ),
                child: GlassGlyph.of(icon, size: 20, color: AppColors.ink2),
              ),
              const SizedBox(width: AppSpace.g5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.body.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _quiet,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.g3),
              Text(
                balance == null ? '—' : Money.format(balance!),
                maxLines: 1,
                softWrap: false,
                style: AppStyle.sum.copyWith(
                  color: low ? AppColors.tintInk : AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (pendingCount > 0) ...[
            const SizedBox(height: AppSpace.g3),
            Align(
              alignment: Alignment.centerLeft,
              child: GlassChip(
                label: l10n.cashOnTheWay(Money.format(pendingIn), pendingCount),
                kind: GlassChipKind.wait,
              ),
            ),
          ],
          if (onSendFrom != null || onSendTo != null) ...[
            const SizedBox(height: AppSpace.g4),
            Wrap(
              spacing: AppSpace.g3,
              runSpacing: AppSpace.g3,
              children: [
                if (onSendFrom != null)
                  GlassPill(
                    label: l10n.cashSendFrom,
                    tone: GlassPillTone.strong,
                    height: AppLayout.touchMin,
                    blur: false,
                    onPressed: onSendFrom,
                  ),
                if (onSendTo != null)
                  GlassPill(
                    label: l10n.cashSendTo,
                    tone: GlassPillTone.strong,
                    height: AppLayout.touchMin,
                    blur: false,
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
        // Тире, а не «→»: стрелки нет в шрифте кассы (рисовался бы квадрат).
        '${t.fromName ?? l10n.cashDrawer} – ${t.toName ?? l10n.cashDrawer}';
    final status = switch (t.status) {
      'ACCEPTED' => l10n.cashTransferAccepted,
      'REJECTED' => l10n.cashTransferRejected,
      'CANCELLED' => l10n.cashTransferCancelled,
      _ => l10n.cashTransferWaiting,
    };
    final who = [
      t.createdByName,
      t.decidedByName,
    ].whereType<String>().join(' – ');
    Widget pill(String label, VoidCallback? onTap, {bool main = false}) {
      final button = GlassPill(
        label: label,
        // «Принять» — чёрная: красная в листе одна, «Передать деньги».
        tone: main ? GlassPillTone.selected : GlassPillTone.strong,
        height: AppLayout.touchMin,
        blur: false,
        onPressed: busy ? null : onTap,
      );
      // Пока бокс отвечает, на «Принять» — крутилка, а не просто серая
      // кнопка: видно, что нажатие принято.
      return main
          ? PayGlassBusy(busy: busy, dark: true, child: button)
          : button;
    }

    final actions = [
      if (onAccept != null) pill(l10n.cashTransferAccept, onAccept, main: true),
      if (onReject != null) pill(l10n.cashTransferReject, onReject),
      if (onCancel != null) pill(l10n.cashTransferCancel, onCancel),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpace.g3),
      padding: const EdgeInsets.all(AppSpace.g6),
      decoration: BoxDecoration(
        color: t.pending ? AppColors.waitSoft : AppColors.soft,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  route,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.g3),
              Text(
                Money.format(t.amount),
                maxLines: 1,
                softWrap: false,
                style: AppStyle.sum.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [
              status,
              if (who.isNotEmpty) who,
              if (t.comment != null) t.comment!,
            ].join(' · '),
            style: _quiet.copyWith(
              color: t.pending ? AppColors.waitInk : AppColors.ink3,
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpace.g4),
            Wrap(
              spacing: AppSpace.g3,
              runSpacing: AppSpace.g3,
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
      footer: GlassPrimaryButton(
        label: l10n.cashTransferSendAmount(Money.format(_value)),
        icon: Icons.swap_horiz,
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
            const SizedBox(height: AppSpace.g1),
            Text(
              l10n.cashTransferTooMuch(Money.format(_fromDesk!.balance)),
              style: _quiet.copyWith(color: AppColors.tintInk),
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
          Text(l10n.cashTransferHint, style: _quiet),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.g5),
            PayGlassNote(message: _error!),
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
