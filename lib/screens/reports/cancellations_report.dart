import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../providers/language_provider.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/tokens.dart';
import 'report_glass.dart';
import 'report_kit.dart';

/// «Отмены» — the cabinet's CancellationsReport: cancelled orders, lines taken
/// off bills and why, and bills written off on the house.
class CancellationsReport extends StatelessWidget {
  const CancellationsReport({
    super.key,
    required this.api,
    required this.period,
    required this.reloadKey,
  });

  final ReportsApiService api;
  final ReportPeriod period;
  final Object reloadKey;

  @override
  Widget build(BuildContext context) {
    return ReportLoader(
      reloadKey: reloadKey,
      load: () => api.fetchPeriodReport('cancellations', query: period.query),
      builder: (context, d) => _CancellationsBody(d),
    );
  }
}

String _reason(AppLocalizations l10n, String? reason) => switch (reason) {
  'GUEST_CHANGED_MIND' => l10n.cancelReasonGuestChangedMind,
  'TOO_SLOW' => l10n.cancelReasonTooSlow,
  'WRONG_ITEM' => l10n.cancelReasonWrongItem,
  'QUALITY' => l10n.cancelReasonQuality,
  'OUT_OF_STOCK' => l10n.cancelReasonOutOfStock,
  'OTHER' => l10n.cancelReasonOther,
  _ => l10n.rpNotStated,
};

String _num(ReportJson r) =>
    '#${r.s('publicNumber') ?? r.s('number') ?? r.s('orderNumber') ?? ''}';

class _CancellationsBody extends StatefulWidget {
  const _CancellationsBody(this.d);

  final ReportJson d;

  @override
  State<_CancellationsBody> createState() => _CancellationsBodyState();
}

/// Строка общего списка отмен: что, почему, когда, кто, сколько.
class _Lost {
  const _Lost({
    required this.kind,
    required this.what,
    required this.sub,
    required this.reason,
    required this.at,
    required this.by,
    required this.amount,
    this.note,
    this.atNote,
  });

  /// 0 — снятая позиция, 1 — отменённый заказ, 2 — за счёт заведения.
  final int kind;
  final String what;
  final String sub;
  final String reason;
  final String? note;
  final DateTime? at;
  final String? atNote;
  final String by;
  final double amount;
}

class _CancellationsBodyState extends State<_CancellationsBody> {
  /// Вкладка списка: -1 — все, иначе вид отмены.
  int _kind = -1;

  @override
  Widget build(BuildContext context) {
    final d = widget.d;
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final t = d.o('totals');
    final orders = d.l('orders');
    final items = d.l('items');
    final writeOffs = d.l('writeOffs');
    int counted(String key, List<ReportJson> list) =>
        t.has(key) ? t.i(key) : list.length;
    final nLines = counted('lines', items);
    final nOrders = counted('orders', orders);
    final nWriteOffs = counted('writeOffs', writeOffs);

    String no(ReportJson r) =>
        r.s('publicNumber') ?? r.s('number') ?? r.s('orderNumber') ?? '';
    final old = DateTime(2000);
    // Один список вместо трёх таблиц, как на макете; вкладки возвращают
    // прежние три. Свежие сверху.
    final all = <_Lost>[
      for (final r in items)
        _Lost(
          kind: 0,
          what: '${r.i('qty')} × ${r.name(lang)}',
          sub: '${l10n.repGlassLineOff} · ${l10n.repGlassOrderLower(no(r))}',
          reason: _reason(l10n, r.s('reason')),
          note: r.s('note'),
          at: r.at('at'),
          by: r.s('by') ?? '—',
          amount: r.n('amount'),
        ),
      for (final r in orders)
        _Lost(
          kind: 1,
          what: l10n.repGlassOrderNo(no(r)),
          sub: l10n.repGlassCancelledOrder,
          reason: r.s('reason') ?? '—',
          at: r.at('createdAt'),
          atNote: l10n.repGlassCreated,
          by: r.s('by') ?? '—',
          amount: r.n('total'),
        ),
      for (final r in writeOffs)
        _Lost(
          kind: 2,
          what: l10n.repGlassOrderNo(no(r)),
          sub: l10n.rpOnTheHouse,
          reason: r.s('reason') ?? '—',
          at: r.at('at'),
          by: r.s('by') ?? '—',
          amount: r.n('amount'),
        ),
    ]..sort((a, b) => (b.at ?? old).compareTo(a.at ?? old));
    final shown = _kind < 0 ? all : all.where((e) => e.kind == _kind).toList();
    final reasons = d.l('itemReasons');
    final top = reasons.fold<double>(
      0,
      (m, r) => r.n('amount') > m ? r.n('amount') : m,
    );
    final lost =
        t.n('ordersAmount') + t.n('linesAmount') + t.n('writeOffsAmount');

    Widget part(String label, String value, String hint) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        RgText(label, size: 13, weight: rgW6, color: AppColors.ink3, lh: 17),
        RgNum(value, size: 19, weight: rgW8, lh: 24, right: false),
        RgText(hint, size: 13, weight: rgW6, color: AppColors.ink3, lh: 16),
      ],
    );
    Widget plus() => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text('+', style: rgStyle(20, rgW6, color: AppColors.ink3)),
    );

    final hero = RgCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RgText(l10n.rpLostTotal, size: 16, color: AppColors.ink2, lh: 20),
          RgNum(
            rpMoney(lost),
            size: 52,
            weight: rgW8,
            color: AppColors.tintInk,
            lh: 58,
            right: false,
          ),
          const SizedBox(height: 6),
          // Ширина слагаемого — по его подписи: поровну «Отменённые
          // заказы» в свою треть не входили и обрезались.
          Row(
            key: const ValueKey('cancel-parts'),
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (final (i, (label, value, hint)) in [
                (
                  l10n.rpCancelledOrders,
                  rpMoney(t.n('ordersAmount')),
                  l10n.rpOrdersCount(t.i('orders')),
                ),
                (
                  l10n.rpLinesOff,
                  rpMoney(t.n('linesAmount')),
                  l10n.rpLinesCount(t.i('lines')),
                ),
                (
                  l10n.rpOnTheHouse,
                  rpMoney(t.n('writeOffsAmount')),
                  l10n.rpBillsCount(t.i('writeOffs')),
                ),
              ].indexed) ...[
                if (i > 0) plus(),
                Expanded(
                  flex: [
                    label.length * 10,
                    value.length * 15,
                    hint.length * 10,
                  ].reduce((a, b) => a > b ? a : b),
                  child: part(label, value, hint),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    final why = RgCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RgHead(
            title: l10n.rpWhyLinesOff,
            sub: l10n.repGlassLinesAndSum,
            subRight: true,
          ),
          const SizedBox(height: AppSpace.g4),
          Expanded(
            child: reasons.isEmpty
                ? RgText(
                    l10n.rpNoData,
                    size: 14,
                    weight: rgW6,
                    color: AppColors.ink3,
                  )
                : ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final r in reasons)
                        SizedBox(
                          height: 27,
                          child: Row(
                            children: [
                              Expanded(
                                flex: 164,
                                child: RgText(
                                  _reason(l10n, r.s('reason')),
                                  size: 14,
                                  color: AppColors.ink2,
                                ),
                              ),
                              SizedBox(
                                width: 28,
                                child: RgNum(
                                  '${r.i('lines')}',
                                  size: 13,
                                  weight: rgW6,
                                  color: AppColors.ink3,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 100,
                                child: RgBar(
                                  share: top <= 0 ? 0 : r.n('amount') / top,
                                  height: 14,
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 84,
                                child: RgNum(
                                  rpMoney(r.n('amount')),
                                  weight: rgW8,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );

    return RgFill(
      // На экране 1024 карточки стоят одна под другой; списку оставлено
      // столько, чтобы отчёт не листался целиком из-за десятка пикселей.
      minFill: 280,
      children: [
        // Прежний экран — листу: четыре цифры, причины и три таблицы.
        RpPaperOnly(
          child: RpBody(
            children: [
              RpKpiGrid(
                children: [
                  RpKpi(
                    label: l10n.rpCancelledOrders,
                    value: rpPaperMoney(t.n('ordersAmount')),
                    hint: l10n.rpOrdersCount(t.i('orders')),
                  ),
                  RpKpi(
                    label: l10n.rpLinesOff,
                    value: rpPaperMoney(t.n('linesAmount')),
                    hint: l10n.rpLinesCount(t.i('lines')),
                  ),
                  RpKpi(
                    label: l10n.rpOnTheHouse,
                    value: rpPaperMoney(t.n('writeOffsAmount')),
                    hint: l10n.rpBillsCount(t.i('writeOffs')),
                  ),
                  RpKpi(
                    label: l10n.rpLostTotal,
                    value: rpPaperMoney(
                      t.n('ordersAmount') +
                          t.n('linesAmount') +
                          t.n('writeOffsAmount'),
                    ),
                  ),
                ],
              ),
              RpPanel(
                title: l10n.rpWhyLinesOff,
                child: RpBarList(
                  rows: [
                    for (final r in d.l('itemReasons'))
                      RpBar(
                        label: _reason(l10n, r.s('reason')),
                        value: r.n('amount'),
                        sub: '${r.i('lines')}',
                      ),
                  ],
                ),
              ),
              RpPanel(
                title: l10n.rpCancelledOrders,
                child: RpTable(
                  empty: l10n.rpNoCancelledOrders,
                  columns: [
                    RpCol(l10n.rpOrder),
                    RpCol(l10n.rpPlaced),
                    RpCol(l10n.rpReason, flex: 4),
                    RpCol(l10n.rpCancelledBy, flex: 3),
                    RpCol(l10n.rpAmount, numeric: true),
                  ],
                  rows: [
                    for (final r in orders)
                      [
                        RpStrong(_num(r)),
                        rpWhen(r.at('createdAt')),
                        r.s('reason') ?? '—',
                        r.s('by') ?? '—',
                        rpPaperMoney(r.n('total')),
                      ],
                  ],
                  totals: [
                    l10n.rpTotal,
                    null,
                    null,
                    null,
                    rpPaperMoney(rpSum(orders, 'total')),
                  ],
                ),
              ),
              RpPanel(
                title: l10n.rpLinesOff,
                child: RpTable(
                  empty: l10n.rpNoLinesOff,
                  columns: [
                    RpCol(l10n.rpDish, flex: 4),
                    RpCol(l10n.rpOrder),
                    RpCol(l10n.rpReason, flex: 4),
                    RpCol(l10n.rpWhen),
                    RpCol(l10n.rpBy, flex: 2),
                    RpCol(l10n.rpAmount, numeric: true),
                  ],
                  rows: [
                    for (final r in items)
                      [
                        RpTwoLine(
                          '${r.i('qty')}× ${r.name(lang)}',
                          null,
                          bold: true,
                        ),
                        _num(r),
                        RpTwoLine(_reason(l10n, r.s('reason')), r.s('note')),
                        rpWhen(r.at('at')),
                        r.s('by') ?? '—',
                        rpPaperMoney(r.n('amount')),
                      ],
                  ],
                  totals: [
                    l10n.rpTotal,
                    null,
                    null,
                    null,
                    null,
                    rpPaperMoney(rpSum(items, 'amount')),
                  ],
                ),
              ),
              RpPanel(
                title: l10n.rpOnTheHouse,
                child: RpTable(
                  empty: l10n.rpNoWriteOffs,
                  columns: [
                    RpCol(l10n.rpOrder),
                    RpCol(l10n.rpWhen),
                    RpCol(l10n.rpReason, flex: 4),
                    RpCol(l10n.rpBy, flex: 3),
                    RpCol(l10n.rpAmount, numeric: true),
                  ],
                  rows: [
                    for (final r in writeOffs)
                      [
                        RpStrong(_num(r)),
                        rpWhen(r.at('at')),
                        r.s('reason') ?? '—',
                        r.s('by') ?? '—',
                        rpPaperMoney(r.n('amount')),
                      ],
                  ],
                  totals: [
                    l10n.rpTotal,
                    null,
                    null,
                    null,
                    rpPaperMoney(rpSum(writeOffs, 'amount')),
                  ],
                ),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, box) => box.maxWidth < 700
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Одна под другой — своей высоты, а не 196, как в ряд:
                    // иначе списку под ними остаётся полторы строки.
                    SizedBox(
                      key: const ValueKey('cancel-hero'),
                      height: 164,
                      child: hero,
                    ),
                    const SizedBox(height: AppSpace.g4),
                    SizedBox(
                      key: const ValueKey('cancel-why'),
                      height: (74.0 + 27 * reasons.length).clamp(104.0, 196.0),
                      child: why,
                    ),
                  ],
                )
              : SizedBox(
                  height: 196,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 110, child: hero),
                      const SizedBox(width: AppSpace.g4),
                      Expanded(flex: 100, child: why),
                    ],
                  ),
                ),
        ),
        RgCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RgPills<int>(
                key: const ValueKey('cancel-kinds'),
                flat: true,
                height: 40,
                value: _kind,
                onChanged: (v) => setState(() => _kind = v),
                pills: [
                  // Счётчики — из итогов бокса, как и главное число: список
                  // бокс может прислать не весь, а итог считает по всем.
                  // Старый бокс итога не присылает — тогда длина списка, а
                  // не ноль над непустым списком.
                  RgPill(
                    -1,
                    l10n.repGlassAll,
                    count: '${nLines + nOrders + nWriteOffs}',
                  ),
                  RgPill(0, l10n.rpLinesOff, count: '$nLines'),
                  RgPill(1, l10n.rpCancelledOrders, count: '$nOrders'),
                  RgPill(2, l10n.rpOnTheHouse, count: '$nWriteOffs'),
                ],
              ),
              const SizedBox(height: AppSpace.g3),
              Expanded(
                child: RgTable(
                  empty: switch (_kind) {
                    0 => l10n.rpNoLinesOff,
                    1 => l10n.rpNoCancelledOrders,
                    2 => l10n.rpNoWriteOffs,
                    _ => l10n.rpNoData,
                  },
                  rowHeight: 56,
                  headHeight: 20,
                  gap: 12,
                  minFlexWidth: 180,
                  columns: [
                    RgCol(l10n.repGlassWhat),
                    RgCol(l10n.rpReason, width: 250),
                    RgCol(l10n.rpWhen, width: 96),
                    RgCol(l10n.rpBy, width: 90),
                    RgCol(l10n.rpAmount, width: 92, right: true),
                  ],
                  rows: [
                    for (final e in shown)
                      RgRow([
                        RgTwo(e.what, e.sub),
                        RgTwo(e.reason, e.note, color: AppColors.ink2),
                        RgTwo(
                          rpWhen(e.at),
                          e.atNote,
                          size: 14,
                          weight: rgW6,
                          color: AppColors.ink2,
                        ),
                        RgText(
                          e.by,
                          size: 14,
                          weight: rgW6,
                          color: AppColors.ink2,
                        ),
                        RgNum(rpMoney(e.amount), size: 16, weight: rgW8),
                      ]),
                  ],
                  // «Итого» под списком — сумма выбранной вкладки, из тех
                  // же итогов бокса.
                  total: [
                    RgText(l10n.rpTotal, weight: rgW8),
                    null,
                    null,
                    null,
                    RgNum(
                      key: const ValueKey('cancel-total'),
                      rpMoney(switch (_kind) {
                        0 => t.n('linesAmount'),
                        1 => t.n('ordersAmount'),
                        2 => t.n('writeOffsAmount'),
                        _ =>
                          t.n('ordersAmount') +
                              t.n('linesAmount') +
                              t.n('writeOffsAmount'),
                      }),
                      size: 16,
                      weight: rgW8,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
