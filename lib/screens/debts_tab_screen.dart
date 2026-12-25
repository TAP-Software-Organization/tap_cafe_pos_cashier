import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../l10n/role_names.dart';
import '../models/app_permissions.dart';
import '../providers/auth_provider.dart';
import '../services/debts_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/debt_close_sheet.dart';
import '../widgets/ds/ds.dart';
import '../widgets/glass_text_field.dart';
import '../widgets/order_view_sheet.dart';
import '../widgets/staff_name.dart';

/// «Долги»: bills closed «В долг», who owes them, and the button that takes
/// the money when it comes — cash or card, into the shift open now.
///
/// Box 1.1.27: with `orders.debt` an open debt can be moved to someone else
/// («Перенести») or taken off its person («Отвязать») — it then shows as
/// «Без привязки» and can be linked again or repaid as it is.
class DebtsTabScreen extends StatefulWidget {
  const DebtsTabScreen({super.key, this.api, this.canMove});

  final DebtsApiService? api;

  /// Override for tests; null — the signed-in user's `orders.debt`.
  final bool? canMove;

  @override
  State<DebtsTabScreen> createState() => _DebtsTabScreenState();
}

class _DebtsTabScreenState extends State<DebtsTabScreen> {
  late final DebtsApiService _api = widget.api ?? DebtsApiService();
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  String _status = 'open';
  String? _kind;
  List<Debt> _debts = const [];

  /// The unsearched list while a search is on — for matches by role.
  List<Debt> _every = const [];
  double _totalOwed = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = _search.text;
      final res = await _api.list(
        status: _status,
        debtorKind: _kind,
        query: query,
      );
      // The box searches names and phones; «официант» finds staff debts by
      // the role's name in the app's language, which only the till knows —
      // the whole list is kept and matched on the screen (see [_shown]).
      var every = const <Debt>[];
      if (query.trim().isNotEmpty && _kind != 'CUSTOMER' && _kind != 'NONE') {
        every = (await _api.list(status: _status, debtorKind: _kind)).debts;
      }
      if (!mounted) return;
      setState(() {
        _debts = res.debts;
        _every = every;
        _totalOwed = res.totalOwed;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _loading = false;
      });
    }
  }

  /// The box's hits plus staff debts whose role matches the search, and
  /// what they add to the total.
  ({List<Debt> debts, double total}) _shown(BuildContext context) {
    final query = _search.text;
    if (query.trim().isEmpty || _every.isEmpty) {
      return (debts: _debts, total: _totalOwed);
    }
    final ids = {for (final d in _debts) d.id};
    final byRole = [
      for (final d in _every)
        if (!ids.contains(d.id) &&
            d.isStaff &&
            d.debtorRoles.isNotEmpty &&
            staffMatches(context, query, name: '', roles: d.debtorRoles))
          d,
    ];
    return (
      debts: [..._debts, ...byRole],
      total:
          _totalOwed +
          byRole
              .where((d) => d.isOpen)
              .fold<double>(0, (sum, d) => sum + d.remaining),
    );
  }

  Future<void> _repay(Debt debt) async {
    final changed = await showDsDrawer<bool>(
      context: context,
      builder: (_) => _RepaySheet(debt: debt, api: _api),
    );
    if (changed ?? false) await _load();
  }

  Future<void> _move(Debt debt) async {
    final moved = await showDebtTransferSheet(context, debt: debt);
    if (moved) await _load();
  }

  Future<void> _unlink(Debt debt) async {
    final changed = await showDsDrawer<bool>(
      context: context,
      builder: (_) => _UnlinkSheet(debt: debt, api: _api),
    );
    if (changed ?? false) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown(context);
    final l10n = l10nOf(context);
    final canMove =
        widget.canMove ??
        (context.watch<AuthProvider>().user?.canPutOnTab ?? false);
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpace.s3,
            runSpacing: AppSpace.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DsSegment<String>(
                items: [
                  DsSegmentItem(value: 'open', label: l10n.debtsOpen),
                  DsSegmentItem(value: 'closed', label: l10n.debtsClosed),
                  DsSegmentItem(value: 'all', label: l10n.debtsAll),
                ],
                value: _status,
                onChanged: (v) {
                  setState(() => _status = v);
                  _load();
                },
              ),
              DsSegment<String>(
                items: [
                  DsSegmentItem(value: '', label: l10n.debtsAll),
                  DsSegmentItem(value: 'CUSTOMER', label: l10n.debtorCustomers),
                  DsSegmentItem(value: 'STAFF', label: l10n.debtorStaff),
                  DsSegmentItem(value: 'NONE', label: l10n.debtUnlinked),
                ],
                value: _kind ?? '',
                onChanged: (v) {
                  setState(() => _kind = v.isEmpty ? null : v);
                  _load();
                },
              ),
              SizedBox(
                width: 260,
                child: GlassTextField(
                  label: '',
                  controller: _search,
                  hintText: l10n.debtorSearch,
                  onChanged: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 300), _load);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            l10n.debtsTotalOwed(Money.format(shown.total)),
            style: AppStyle.b1Semibold,
          ),
          const SizedBox(height: AppSpace.s3),
          if (_error != null)
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : shown.debts.isEmpty
                ? Center(
                    child: Text(
                      l10n.debtsEmpty,
                      style: AppStyle.b2Regular.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      itemCount: shown.debts.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpace.s2),
                      itemBuilder: (_, i) => _DebtRow(
                        debt: shown.debts[i],
                        onRepay: () => _repay(shown.debts[i]),
                        onOpenOrder: shown.debts[i].orderId.isEmpty
                            ? null
                            : () => showOrderViewSheet(
                                context,
                                orderId: shown.debts[i].orderId,
                              ),
                        onMove: canMove ? () => _move(shown.debts[i]) : null,
                        onUnlink: canMove && shown.debts[i].linked
                            ? () => _unlink(shown.debts[i])
                            : null,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DebtRow extends StatelessWidget {
  const _DebtRow({
    required this.debt,
    required this.onRepay,
    this.onOpenOrder,
    this.onMove,
    this.onUnlink,
  });

  final Debt debt;
  final VoidCallback onRepay;

  /// Открыть заказ, из которого вырос долг.
  final VoidCallback? onOpenOrder;

  /// «Перенести» («Привязать» for an unlinked debt); null — no right.
  final VoidCallback? onMove;

  /// «Отвязать»; null — no right, or nobody to unlink from.
  final VoidCallback? onUnlink;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final when = debt.createdAt == null
        ? ''
        : DateFormat('dd.MM.yyyy HH:mm').format(debt.createdAt!);
    return InkWell(
      onTap: onOpenOrder,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s4),
        decoration: BoxDecoration(
          color: AppColors.backgroundSecondary,
          borderRadius: BorderRadius.circular(AppRadius.r12),
        ),
        child: Row(
          children: [
            Icon(
              !debt.linked
                  ? Icons.link_off
                  : debt.isStaff
                  ? Icons.badge_outlined
                  : Icons.person_outline,
              color: debt.linked
                  ? AppColors.textSecondary
                  : AppColors.textWarning,
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StaffNameText(
                    name: !debt.linked
                        ? l10n.debtUnlinked
                        : debt.debtorPhone == null
                        ? debt.debtorName
                        : '${debt.debtorName} · ${debt.debtorPhone}',
                    roles: debt.linked ? debt.debtorRoles : const [],
                    style: AppStyle.b1Medium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (debt.orderNumber != null)
                        '${l10n.debtOrder} #${debt.orderNumber}',
                      when,
                      if (debt.note != null && debt.note!.isNotEmpty)
                        debt.note!,
                    ].join(' · '),
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  if (debt.history.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        debtHistoryLine(debt.history.last, l10n),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.paraXs.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(Money.format(debt.amount), style: AppStyle.b1Semibold),
                if (debt.repaidAmount > 0)
                  Text(
                    l10n.debtRemaining(Money.format(debt.remaining)),
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: AppSpace.s3),
            if (debt.isOpen) ...[
              if (onMove != null) ...[
                DsButton(
                  label: debt.linked ? l10n.debtMove : l10n.debtLink,
                  size: DsButtonSize.sm,
                  icon: debt.linked ? Icons.swap_horiz : Icons.link,
                  onPressed: onMove,
                ),
                const SizedBox(width: AppSpace.s2),
              ],
              if (onUnlink != null) ...[
                DsButton(
                  label: l10n.debtUnlink,
                  size: DsButtonSize.sm,
                  icon: Icons.link_off,
                  onPressed: onUnlink,
                ),
                const SizedBox(width: AppSpace.s2),
              ],
              DsButton.primary(
                label: l10n.debtRepay,
                size: DsButtonSize.sm,
                onPressed: onRepay,
              ),
            ] else
              Text(
                l10n.debtsClosed,
                style: AppStyle.b2Regular.copyWith(
                  color: AppColors.textSuccess,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RepaySheet extends StatefulWidget {
  const _RepaySheet({required this.debt, required this.api});

  final Debt debt;
  final DebtsApiService api;

  @override
  State<_RepaySheet> createState() => _RepaySheetState();
}

class _RepaySheetState extends State<_RepaySheet> {
  late final TextEditingController _amount = TextEditingController(
    text: Money.amount(widget.debt.remaining),
  );
  String _type = 'CASH';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  double get _value => double.tryParse(_amount.text.replaceAll(',', '.')) ?? 0;

  bool get _ok =>
      !_busy && _value > 0 && _value <= widget.debt.remaining + 0.001;

  Future<void> _take() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.repay(
        debtId: widget.debt.id,
        type: _type,
        amount: double.parse(_value.toStringAsFixed(2)),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return DsDrawerSheet(
      title: l10n.debtRepayTitle,
      subtitle: widget.debt.linked ? widget.debt.debtorName : l10n.debtUnlinked,
      onClose: () => Navigator.of(context).pop(false),
      footer: DsButton.primary(
        label: l10n.paymentTake(Money.format(_value)),
        expand: true,
        busy: _busy,
        onPressed: _ok ? _take : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.debtRemaining(Money.format(widget.debt.remaining)),
            style: AppStyle.b1Semibold,
          ),
          const SizedBox(height: AppSpace.s4),
          DsSegment<String>(
            items: [
              DsSegmentItem(value: 'CASH', label: l10n.paymentCash),
              DsSegmentItem(value: 'CARD', label: l10n.paymentCard),
            ],
            value: _type,
            onChanged: (v) => setState(() => _type = v),
          ),
          const SizedBox(height: AppSpace.s4),
          GlassTextField(
            label: l10n.paymentReceived,
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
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

/// One line of a debt's history: «Перенесён: Waiter → Мерген · причина».
String debtHistoryLine(DebtHistoryRow h, AppLocalizations l10n) {
  String who(DebtorRef? r) =>
      r == null ? l10n.debtUnlinked : (r.name.isEmpty ? '—' : r.name);
  final what = switch (h.action) {
    'debt.unlinked' => l10n.debtHistoryUnlinked,
    'debt.linked' => l10n.debtHistoryLinked,
    _ => l10n.debtHistoryMoved,
  };
  return [
    '$what: ${who(h.from)} → ${who(h.to)}',
    if (h.reason != null && h.reason!.isNotEmpty) h.reason!,
    if (h.actorName != null && h.actorName!.isNotEmpty) h.actorName!,
  ].join(' · ');
}

/// «Отвязать»: the debt stays the order's, owed by nobody yet. The reason is
/// required — it goes into the journal.
class _UnlinkSheet extends StatefulWidget {
  const _UnlinkSheet({required this.debt, required this.api});

  final Debt debt;
  final DebtsApiService api;

  @override
  State<_UnlinkSheet> createState() => _UnlinkSheetState();
}

class _UnlinkSheetState extends State<_UnlinkSheet> {
  final TextEditingController _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final l10n = l10nOfRead(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.unlink(debtId: widget.debt.id, reason: _reason.text);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is DebtMoveNotOnBox
            ? l10n.debtMoveUpdateBox(DebtMoveNotOnBox.version)
            : apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return DsDrawerSheet(
      title: l10n.debtUnlinkTitle,
      subtitle: widget.debt.debtorName,
      onClose: () => Navigator.of(context).pop(false),
      footer: DsButton.primary(
        label: l10n.debtUnlink,
        expand: true,
        busy: _busy,
        onPressed: !_busy && _reason.text.trim().isNotEmpty ? _go : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.debtRemaining(Money.format(widget.debt.remaining)),
            style: AppStyle.b1Semibold,
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            l10n.debtUnlinkHint,
            style: AppStyle.b2Regular.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpace.s4),
          GlassTextField(
            label: l10n.debtReason,
            controller: _reason,
            maxLength: 250,
            onChanged: (_) => setState(() {}),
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
