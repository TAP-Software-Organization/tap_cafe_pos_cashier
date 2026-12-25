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
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/debt_close_sheet.dart';
import '../widgets/ds/ds.dart';
import '../widgets/glass_text_field.dart';
import '../widgets/order_view_sheet.dart';
import '../widgets/pay_glass_kit.dart';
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

  /// Долг, с которым работают панель справа и плитки. Выбирает только
  /// касание строки: сам собой долг не выбирается никогда — иначе после
  /// платежа панель оказалась бы заряжена чужим долгом, и одно лишнее
  /// касание провело бы настоящий платёж.
  String? _selectedId;

  Debt? _selected(List<Debt> debts) {
    for (final d in debts) {
      if (d.id == _selectedId) return d;
    }
    return null;
  }

  /// Идёт запрос погашения: выбор строки, фильтры и плитки ждут ответа.
  bool _paying = false;

  /// Что только что приняли — подтверждение в пустой панели.
  String? _taken;

  /// Чем кончился последний запрос погашения, если не удался.
  String? _payError;

  void _select(Debt debt) {
    if (_paying) return;
    setState(() {
      _selectedId = debt.id;
      _taken = null;
      _payError = null;
    });
  }

  /// Принимает деньги за [debt]. Запрос живёт здесь, а не в панели: ответ
  /// (и ошибка) не теряются, что бы ни стало с панелью за это время.
  Future<void> _repay(Debt debt, String type, double amount) async {
    if (_paying) return;
    setState(() {
      _paying = true;
      _payError = null;
      _taken = null;
    });
    try {
      await _api.repay(debtId: debt.id, type: type, amount: amount);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _paying = false;
        _payError = apiErrorMessage(error);
      });
      return;
    }
    if (!mounted) return;
    // Деньги приняты: выбор сброшен, панель снова пустая.
    setState(() {
      _paying = false;
      _selectedId = null;
      _taken = Money.format(amount);
    });
    await _load();
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown(context);
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);
    final pad = g.screenPad;
    final canMove =
        widget.canMove ??
        (context.watch<AuthProvider>().user?.canPutOnTab ?? false);
    final selected = _selected(shown.debts);
    final open = selected != null && selected.isOpen;

    final Widget list;
    if (_loading) {
      list = const Center(child: CircularProgressIndicator());
    } else if (shown.debts.isEmpty) {
      list = Center(
        child: Text(
          l10n.debtsEmpty,
          style: AppStyle.body.copyWith(color: AppColors.ink3),
        ),
      );
    } else {
      list = RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: shown.debts.length,
          separatorBuilder: (_, _) => const GlassHair(),
          itemBuilder: (_, i) => _DebtRow(
            key: ValueKey('debt-row-${shown.debts[i].id}'),
            debt: shown.debts[i],
            selected: shown.debts[i].id == selected?.id,
            onTap: () => _select(shown.debts[i]),
          ),
        ),
      );
    }

    // Действия над выбранным долгом — плитками справа, с прежними
    // условиями: перенос и отвязка — только с правом и только у
    // непогашенного; отвязать можно лишь того, кто на ком-то.
    final tiles = <Widget>[
      if (canMove && open)
        GlassActionTile.wide(
          label: selected.linked ? l10n.debtMove : l10n.debtLink,
          icon: Icons.swap_horiz,
          onPressed: () => _move(selected),
        ),
      if (canMove && open && selected.linked)
        GlassActionTile.wide(
          label: l10n.debtUnlink,
          icon: Icons.block,
          onPressed: () => _unlink(selected),
        ),
      if (selected != null && selected.orderId.isNotEmpty)
        GlassActionTile.wide(
          label: l10n.debtOrder,
          icon: Icons.receipt_long_outlined,
          onPressed: () => showOrderViewSheet(
            context,
            orderId: selected.orderId,
            backLabel: l10n.debtsTab,
          ),
        ),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Пока идёт запрос погашения, фильтры и поиск ждут.
                AbsorbPointer(
                  absorbing: _paying,
                  child: Row(
                    children: [
                      Flexible(
                        flex: g.narrow ? 3 : 5,
                        child: GlassTabs<String>(
                          tabs: [
                            GlassTab(value: 'open', label: l10n.debtsOpen),
                            GlassTab(value: 'closed', label: l10n.debtsClosed),
                            GlassTab(value: 'all', label: l10n.debtsAll),
                          ],
                          value: _status,
                          moreLabel: l10n.glassMore,
                          onChanged: (v) {
                            setState(() => _status = v);
                            _load();
                          },
                        ),
                      ),
                      SizedBox(width: pad),
                      Flexible(
                        flex: g.narrow ? 4 : 7,
                        child: GlassTabs<String>(
                          tabs: [
                            GlassTab(value: '', label: l10n.debtsAll),
                            GlassTab(
                              value: 'CUSTOMER',
                              label: l10n.debtorCustomers,
                            ),
                            GlassTab(value: 'STAFF', label: l10n.debtorStaff),
                            GlassTab(value: 'NONE', label: l10n.debtUnlinked),
                          ],
                          value: _kind ?? '',
                          moreLabel: l10n.glassMore,
                          onChanged: (v) {
                            setState(() => _kind = v.isEmpty ? null : v);
                            _load();
                          },
                        ),
                      ),
                      // На узком экране поиску в этом ряду места нет (вкладки
                      // ушли бы в «Ещё») — он стоит в карточке списка.
                      if (!g.narrow) ...[
                        SizedBox(width: pad),
                        Expanded(
                          flex: 5,
                          child: GlassTextField.search(
                            controller: _search,
                            hintText: l10n.debtorSearch,
                            onChanged: _onSearch,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: pad),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: GlassCard(
                          padding: const EdgeInsets.all(AppSpace.g6),
                          clip: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (g.narrow)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: GlassTextField.search(
                                    controller: _search,
                                    hintText: l10n.debtorSearch,
                                    onChanged: _onSearch,
                                  ),
                                ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  6,
                                  10,
                                  10,
                                ),
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        l10n.debtsTotalOwed(
                                          Money.format(shown.total),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppStyle.title.copyWith(
                                          fontSize: 20,
                                          color: AppColors.ink,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    // На узком экране подсказке места нет:
                                    // сумма важнее.
                                    if (!g.narrow) ...[
                                      const SizedBox(width: AppSpace.g5),
                                      Expanded(
                                        child: Text(
                                          l10n.payGlassDebtsTapHint,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.right,
                                          style: AppStyle.caption.copyWith(
                                            color: AppColors.ink3,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (_error != null)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpace.g3,
                                  ),
                                  child: PayGlassNote(message: _error!),
                                ),
                              Expanded(child: list),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(width: pad),
                      SizedBox(
                        width: g.narrow ? g.checkWidth : 396,
                        child: _RepayPanel(
                          // Другой долг или другой остаток — панель с начала.
                          key: ValueKey(
                            selected == null
                                ? 'none'
                                : '${selected.id}:${selected.remaining}:${selected.isOpen}',
                          ),
                          debt: selected,
                          paying: _paying,
                          error: _payError,
                          taken: _taken,
                          onPay: (type, amount) =>
                              _repay(selected!, type, amount),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (tiles.isNotEmpty) ...[
            SizedBox(width: pad),
            SizedBox(
              width: g.actionTileWideWidth,
              child: AbsorbPointer(
                absorbing: _paying,
                child: GlassActionColumn(children: tiles),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DebtRow extends StatelessWidget {
  const _DebtRow({
    super.key,
    required this.debt,
    required this.selected,
    required this.onTap,
  });

  final Debt debt;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final when = debt.createdAt == null
        ? ''
        : DateFormat('dd.MM.yyyy HH:mm').format(debt.createdAt!);
    final quiet = AppStyle.caption.copyWith(
      color: AppColors.ink3,
      fontWeight: FontWeight.w600,
    );
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          // Выбранная строка обведена чёрным, как поле, в которое пишут.
          foregroundDecoration: selected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.r14),
                  border: Border.all(color: AppColors.selected, width: 2),
                )
              : null,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: debt.linked ? AppColors.soft2 : AppColors.waitSoft,
                  shape: BoxShape.circle,
                ),
                child: GlassGlyph(
                  !debt.linked
                      ? GlassIcons.alert
                      : debt.isStaff
                      ? GlassIcons.users
                      : GlassIcons.user,
                  size: 20,
                  color: debt.linked ? AppColors.ink2 : AppColors.waitInk,
                ),
              ),
              const SizedBox(width: AppSpace.g5),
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
                      style: AppStyle.body.copyWith(
                        color: debt.linked ? AppColors.ink : AppColors.waitInk,
                        fontWeight: FontWeight.w700,
                      ),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: quiet,
                    ),
                    if (debt.history.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          debtHistoryLine(debt.history.last, l10n),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: quiet.copyWith(color: AppColors.ink2),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.g5),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Money.format(debt.amount),
                    maxLines: 1,
                    softWrap: false,
                    style: AppStyle.sum.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (!debt.isOpen)
                    Text(
                      l10n.debtsClosed,
                      maxLines: 1,
                      style: quiet.copyWith(color: AppColors.ok),
                    )
                  else if (debt.repaidAmount > 0)
                    Text(
                      l10n.debtRemaining(Money.format(debt.remaining)),
                      maxLines: 1,
                      softWrap: false,
                      style: quiet.copyWith(color: AppColors.ink2),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Справа: погашение выбранного долга — наличными или картой, в смену,
/// открытую сейчас. Можно принять часть.
class _RepayPanel extends StatefulWidget {
  const _RepayPanel({
    super.key,
    required this.debt,
    required this.paying,
    required this.onPay,
    this.error,
    this.taken,
  });

  /// Null — долг не выбран.
  final Debt? debt;

  /// Запрос погашения идёт (его ведёт экран).
  final bool paying;

  /// Принять деньги: способ и сумма.
  final Future<void> Function(String type, double amount) onPay;

  /// Чем кончился последний запрос, если не удался.
  final String? error;

  /// Сумма только что принятого платежа — для подтверждения в пустой панели.
  final String? taken;

  @override
  State<_RepayPanel> createState() => _RepayPanelState();
}

class _RepayPanelState extends State<_RepayPanel> {
  late final TextEditingController _amount = TextEditingController(
    // Начальное значение поля — два знака как есть (это ввод, не показ).
    text: widget.debt == null ? '' : widget.debt!.remaining.toStringAsFixed(2),
  );
  String _type = 'CASH';

  /// Нажатие принято и запрос уходит. Ставится до первого await: два касания
  /// одного кадра оба застают кнопку живой.
  bool _sent = false;

  /// В поле стоит остаток, подставленный кассой: первая цифра панели
  /// начинает сумму заново.
  bool _fresh = true;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  bool get _busy => _sent || widget.paying;

  double get _value => double.tryParse(_amount.text.replaceAll(',', '.')) ?? 0;

  bool get _ok =>
      !_busy && _value > 0 && _value <= widget.debt!.remaining + 0.001;

  Future<void> _take() async {
    if (!_ok || _busy) return;
    _sent = true;
    setState(() {});
    await widget.onPay(_type, double.parse(_value.toStringAsFixed(2)));
    // Удалось — панели уже нет (выбор сброшен); нет — можно повторить.
    if (mounted) setState(() => _sent = false);
  }

  void _key(String key) {
    if (_busy) return;
    _amount.text = amountAfterKey(_amount.text, key, fresh: _fresh);
    setState(() => _fresh = false);
  }

  void _backspace() {
    if (_busy) return;
    _amount.text = amountAfterBackspace(_amount.text);
    setState(() => _fresh = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final debt = widget.debt;

    if (debt == null) {
      final taken = widget.taken;
      return GlassCard(
        key: const ValueKey('debt-panel-empty'),
        padding: const EdgeInsets.all(18),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Подтверждение принятого: деньги записаны, панель пустая.
              if (taken != null) ...[
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.okSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const GlassGlyph(
                    GlassIcons.check,
                    size: 26,
                    color: AppColors.ok,
                  ),
                ),
                const SizedBox(height: AppSpace.g5),
                Text(
                  l10n.payGlassDebtTaken(taken),
                  textAlign: TextAlign.center,
                  style: AppStyle.sum.copyWith(
                    color: AppColors.ok,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpace.g3),
              ],
              if (widget.error != null) ...[
                PayGlassNote(message: widget.error!),
                const SizedBox(height: AppSpace.g3),
              ],
              Text(
                l10n.payGlassDebtPick,
                textAlign: TextAlign.center,
                style: AppStyle.body.copyWith(color: AppColors.ink3),
              ),
            ],
          ),
        ),
      );
    }

    final left = Text(
      debt.isOpen
          ? l10n.debtRemaining(Money.format(debt.remaining))
          : l10n.debtsClosed,
      maxLines: 1,
      softWrap: false,
      style: AppStyle.label.copyWith(
        color: debt.isOpen ? AppColors.ink : AppColors.ok,
        fontWeight: FontWeight.w800,
      ),
    );
    final title = Text(
      l10n.debtRepayTitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppStyle.sum.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
      ),
    );
    final who = Text(
      debt.linked ? debt.debtorName : l10n.debtUnlinked,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppStyle.label.copyWith(
        color: AppColors.ink2,
        fontWeight: FontWeight.w600,
      ),
    );
    // На широком остаток стоит справа от заголовка, как на макете; на узком
    // — во второй строке, рядом с именем, чтобы заголовок не обрезался.
    final header = GlassLayout.of(context).narrow
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              Row(
                children: [
                  Expanded(child: who),
                  const SizedBox(width: AppSpace.g3),
                  left,
                ],
              ),
            ],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [title, who],
                ),
              ),
              const SizedBox(width: AppSpace.g4),
              left,
            ],
          );

    if (!debt.isOpen) {
      return GlassCard(
        padding: const EdgeInsets.all(18),
        child: Align(alignment: Alignment.topCenter, child: header),
      );
    }

    Widget method(String type, String label, GlassIcons glyph) {
      final on = _type == type;
      final fg = on ? AppColors.onSelected : AppColors.ink;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on ? true : null,
          child: GlassSurface(
            level: on ? GlassLevel.selected : GlassLevel.strong,
            radius: AppRadius.tile,
            height: 64,
            onTap: _busy ? null : () => setState(() => _type = type),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GlassGlyph(glyph, size: 22, color: fg),
                const SizedBox(width: AppSpace.g3),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.body.copyWith(
                      color: fg,
                      fontWeight: on ? FontWeight.w800 : FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: LayoutBuilder(
        builder: (context, box) {
          // Клавиши панели берут высоту, какая осталась: на низком окне
          // (710) они ниже, но не ниже зоны нажатия.
          const fixed = 44 + 64 + 20 + 62 + 34 + 64 + 12 * 6;
          final keyHeight = ((box.maxHeight - fixed - 24) / 4)
              .clamp(44.0, 56.0)
              .toDouble();
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  header,
                  const SizedBox(height: AppSpace.g5),
                  Row(
                    children: [
                      method('CASH', l10n.paymentCash, GlassIcons.cash),
                      const SizedBox(width: AppSpace.g3),
                      method('CARD', l10n.paymentCard, GlassIcons.card),
                    ],
                  ),
                  const SizedBox(height: AppSpace.g5),
                  PayGlassAmountField(
                    controller: _amount,
                    label: l10n.paymentReceived,
                    fontSize: 26,
                    height: 62,
                    onChanged: (_) => setState(() => _fresh = false),
                    onInlineKey: (ch) {
                      final key = amountKeyOf(ch);
                      if (key != null) _key(key);
                    },
                    onInlineBackspace: _backspace,
                  ),
                  const SizedBox(height: AppSpace.g2),
                  if (widget.error != null)
                    PayGlassNote(message: widget.error!, maxLines: 2)
                  else
                    Text(
                      l10n.payGlassDebtPartHint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.caption.copyWith(
                        color: AppColors.ink3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  const SizedBox(height: AppSpace.g5),
                  GlassNumpad(
                    leftKey: '.',
                    keyHeight: keyHeight,
                    gap: AppSpace.g3,
                    backspaceLabel: l10n.kbBackspace,
                    blur: false,
                    onKey: _key,
                    onBackspace: _backspace,
                    onClear: () {
                      if (_busy) return;
                      _amount.clear();
                      setState(() => _fresh = false);
                    },
                  ),
                  const SizedBox(height: AppSpace.g5),
                  GlassPrimaryButton(
                    label: l10n.paymentTake(Money.format(_value)),
                    icon: Icons.check,
                    busy: _busy,
                    onPressed: _ok ? _take : null,
                  ),
                ],
              ),
            ),
          );
        },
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
    // Не «→»: стрелки нет в шрифте кассы, вместо неё рисовался бы пустой
    // квадрат. На печать эта строка не идёт.
    '$what: ${who(h.from)} – ${who(h.to)}',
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
      footer: GlassPrimaryButton(
        label: l10n.debtUnlink,
        icon: Icons.block,
        busy: _busy,
        onPressed: !_busy && _reason.text.trim().isNotEmpty ? _go : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.debtRemaining(Money.format(widget.debt.remaining)),
            style: AppStyle.sum.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpace.g3),
          Text(
            l10n.debtUnlinkHint,
            style: AppStyle.label.copyWith(
              color: AppColors.ink2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          GlassTextField(
            label: l10n.debtReason,
            controller: _reason,
            maxLength: 250,
            onChanged: (_) => setState(() {}),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.g5),
            PayGlassNote(message: _error!),
          ],
        ],
      ),
    );
  }
}
