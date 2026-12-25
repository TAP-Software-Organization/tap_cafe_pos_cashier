import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../l10n/role_names.dart';
import '../services/debts_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'glass_text_field.dart';
import 'pay_glass_kit.dart';
import 'staff_name.dart';

enum _Kind { customer, staff }

/// «В долг»: the bill closes with nothing taken, and the rest is owed by a
/// customer of the branch or one of the staff.
///
/// The cashier picks who from the branch's own lists — a guest not in the
/// book yet is written into it here, name and phone, so the next tab finds
/// them. Returns true once the box has closed the order.
///
/// With [transfer] the same picker moves an existing debt instead (box
/// 1.1.27): what is still owed goes to the person picked here — guest or
/// staff, either way — or, for an unlinked debt, it is linked again. The
/// reason is required: it goes into the journal.
class DebtCloseSheet extends StatefulWidget {
  const DebtCloseSheet({
    super.key,
    required this.orderId,
    required this.orderLabel,
    required this.amount,
    this.transfer,
    DebtsApiService? api,
  }) : _api = api;

  final String orderId;
  final String orderLabel;

  /// What will be owed: the bill less what was already paid.
  final double amount;

  /// The debt to move; null — close [orderId] on a tab.
  final Debt? transfer;

  final DebtsApiService? _api;

  @override
  State<DebtCloseSheet> createState() => _DebtCloseSheetState();
}

class _DebtCloseSheetState extends State<DebtCloseSheet> {
  late final DebtsApiService _api = widget._api ?? DebtsApiService();
  final TextEditingController _search = TextEditingController();
  final TextEditingController _newName = TextEditingController();
  final TextEditingController _newPhone = TextEditingController();
  final TextEditingController _note = TextEditingController();

  _Kind _kind = _Kind.customer;
  List<Debtor> _customers = const [];
  List<Debtor> _staff = const [];

  /// Everyone the box offered with no search — so «офиц» finds the waiters
  /// by the role's name in the app's language, which the box does not know.
  List<Debtor> _allStaff = const [];
  Debtor? _chosen;
  bool _creating = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _newName.dispose();
    _newPhone.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final query = _search.text;
      final found = await _api.debtors(query: query);
      if (!mounted) return;
      setState(() {
        _customers = found.customers;
        _staff = found.staff;
        if (query.trim().isEmpty) _allStaff = found.staff;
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

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  bool get _moving => widget.transfer != null;

  bool get _ready =>
      !_busy &&
      (!_moving || _note.text.trim().isNotEmpty) &&
      (_creating
          ? _kind == _Kind.customer && _newName.text.trim().isNotEmpty
          : _chosen != null);

  /// The box's hits plus anyone whose role matches the search.
  List<Debtor> _staffShown(BuildContext context) {
    final query = _search.text;
    if (query.trim().isEmpty) return _staff;
    final ids = {for (final d in _staff) d.id};
    return [
      ..._staff,
      for (final d in _allStaff)
        if (!ids.contains(d.id) &&
            staffMatches(
              context,
              query,
              name: d.name,
              phone: d.phone,
              roles: d.roles,
            ))
          d,
    ];
  }

  /// The person the debt is on now is not offered as where to move it.
  List<Debtor> _shown(List<Debtor> list) {
    final current = widget.transfer;
    if (current == null || !current.linked || current.debtorId == null) {
      return list;
    }
    final kind = _kind == _Kind.staff ? 'STAFF' : 'CUSTOMER';
    if (current.debtorKind != kind) return list;
    return list.where((d) => d.id != current.debtorId).toList();
  }

  Future<void> _confirm() async {
    final l10n = l10nOfRead(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final kind = _kind == _Kind.staff ? 'STAFF' : 'CUSTOMER';
      if (_moving) {
        await _api.transfer(
          debtId: widget.transfer!.id,
          debtorKind: kind,
          debtorId: _creating ? null : _chosen?.id,
          newCustomerName: _creating ? _newName.text : null,
          newCustomerPhone: _creating ? _newPhone.text : null,
          reason: _note.text,
        );
      } else {
        await _api.closeAsDebt(
          orderId: widget.orderId,
          debtorKind: kind,
          debtorId: _creating ? null : _chosen?.id,
          newCustomerName: _creating ? _newName.text : null,
          newCustomerPhone: _creating ? _newPhone.text : null,
          note: _note.text,
        );
      }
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
    final list = _shown(
      _kind == _Kind.customer ? _customers : _staffShown(context),
    );
    final moving = widget.transfer;

    return DsDrawerSheet(
      title: moving == null
          ? l10n.putOnTab
          : moving.linked
          ? l10n.debtMoveTitle
          : l10n.debtLinkTitle,
      subtitle: widget.orderLabel,
      onClose: () => Navigator.of(context).pop(false),
      footer: GlassPrimaryButton(
        label: moving == null
            ? l10n.debtConfirm(Money.format(widget.amount))
            : l10n.debtMoveConfirm(Money.format(widget.amount)),
        icon: Icons.check,
        busy: _busy,
        onPressed: _ready ? _confirm : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassTabs<_Kind>(
            tabs: [
              GlassTab(value: _Kind.customer, label: l10n.debtorCustomers),
              GlassTab(value: _Kind.staff, label: l10n.debtorStaff),
            ],
            fill: true,
            blur: false,
            moreLabel: l10n.glassMore,
            value: _kind,
            onChanged: (k) => setState(() {
              _kind = k;
              _chosen = null;
              if (k == _Kind.staff) _creating = false;
            }),
          ),
          const SizedBox(height: AppSpace.s4),
          if (_creating) ...[
            GlassTextField(
              label: l10n.debtCustomerName,
              controller: _newName,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpace.s3),
            GlassTextField(
              label: l10n.debtCustomerPhone,
              controller: _newPhone,
              hintText: '+993',
              keyboardType: TextInputType.phone,
              // Номер здесь пишут как есть, с «+»: на цифровой панели плюса
              // нет, поэтому клавиатура буквенная (цифры — её верхний ряд).
              keyboard: GlassFieldKeyboard.text,
            ),
            const SizedBox(height: AppSpace.s2),
            Align(
              alignment: Alignment.centerLeft,
              child: GlassPill(
                label: l10n.back,
                tone: GlassPillTone.strong,
                height: AppLayout.touchMin,
                blur: false,
                icon: Icons.arrow_back,
                onPressed: () => setState(() => _creating = false),
              ),
            ),
          ] else ...[
            GlassTextField(
              label: l10n.debtorSearch,
              controller: _search,
              onChanged: _onSearch,
            ),
            const SizedBox(height: AppSpace.s3),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(AppSpace.s4),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (list.isEmpty)
              Text(
                l10n.debtorNone,
                style: AppStyle.label.copyWith(
                  color: AppColors.ink3,
                  fontWeight: FontWeight.w600,
                ),
              )
            else
              for (final d in list) _row(d),
            if (_kind == _Kind.customer) ...[
              const SizedBox(height: AppSpace.s2),
              Align(
                alignment: Alignment.centerLeft,
                child: GlassPill(
                  label: l10n.debtNewCustomer,
                  tone: GlassPillTone.strong,
                  height: AppLayout.touchMin,
                  blur: false,
                  icon: Icons.add,
                  onPressed: () => setState(() {
                    _creating = true;
                    _chosen = null;
                    _newName.text = _search.text.trim();
                  }),
                ),
              ),
            ],
          ],
          const SizedBox(height: AppSpace.s4),
          if (moving != null) ...[
            Text(
              l10n.debtMoveHint,
              style: AppStyle.caption.copyWith(
                color: AppColors.ink3,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpace.s3),
          ],
          GlassTextField(
            label: moving == null ? l10n.debtNote : l10n.debtReason,
            controller: _note,
            maxLength: 250,
            onChanged: moving == null ? null : (_) => setState(() {}),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.g5),
            PayGlassNote(message: _error!),
          ],
        ],
      ),
    );
  }

  Widget _row(Debtor d) {
    final chosen = _chosen?.id == d.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.g3),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: _busy ? null : () => setState(() => _chosen = d),
          borderRadius: BorderRadius.circular(AppRadius.inner),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.soft,
              borderRadius: BorderRadius.circular(AppRadius.inner),
            ),
            // Выбранный обведён чёрным, как строка в «Долгах».
            foregroundDecoration: chosen
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.inner),
                    border: Border.all(color: AppColors.selected, width: 2),
                  )
                : null,
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: chosen ? AppColors.selected : AppColors.soft2,
                    shape: BoxShape.circle,
                  ),
                  child: GlassGlyph(
                    chosen
                        ? GlassIcons.check
                        : (_kind == _Kind.staff
                              ? GlassIcons.users
                              : GlassIcons.user),
                    size: 20,
                    color: chosen ? AppColors.onSelected : AppColors.ink2,
                  ),
                ),
                const SizedBox(width: AppSpace.g5),
                Expanded(
                  child: StaffNameText(
                    name: d.name,
                    roles: d.roles,
                    style: AppStyle.body.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    twoLines: true,
                  ),
                ),
                if (d.phone != null) ...[
                  const SizedBox(width: AppSpace.g3),
                  Text(
                    d.phone!,
                    maxLines: 1,
                    style: AppStyle.caption.copyWith(
                      color: AppColors.ink2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Open «В долг» for an order. True when the order was closed as a debt.
Future<bool> showDebtCloseSheet(
  BuildContext context, {
  required String orderId,
  required String orderLabel,
  required double amount,
}) async {
  final done = await showDsDrawer<bool>(
    context: context,
    builder: (_) => DebtCloseSheet(
      orderId: orderId,
      orderLabel: orderLabel,
      amount: amount,
    ),
  );
  return done ?? false;
}

/// «Перенести» / «Привязать» a debt (box 1.1.27). True when the box moved it.
Future<bool> showDebtTransferSheet(
  BuildContext context, {
  required Debt debt,
}) async {
  final l10n = l10nOfRead(context);
  final label = [
    if (debt.orderNumber != null) '#${debt.orderNumber}',
    debt.linked ? debt.debtorName : l10n.debtUnlinked,
  ].join(' · ');
  final done = await showDsDrawer<bool>(
    context: context,
    builder: (_) => DebtCloseSheet(
      orderId: debt.orderId,
      orderLabel: label,
      amount: debt.remaining,
      transfer: debt,
    ),
  );
  return done ?? false;
}
