import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../providers/language_provider.dart';
import '../../services/reports_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'report_glass.dart';
import 'report_kit.dart';
import 'sales_report.dart';
import 'shift_cash_report.dart' show rpSigned;

/// «Общий отчёт» — один лист о периоде: выручка и деньги, оплаты, типы
/// заказа, гости, блюда, сотрудники, отмены и долги, касса.
///
/// Своих цифр у него нет (Расул, 25 дек 2026). Он спрашивает у бокса те же
/// отчёты, что стоят в списке ниже — «Продажи», «Блюда», «Сотрудники»,
/// «Отмены», «Долги», «Касса» — теми же запросами, и показывает из них то,
/// что они уже посчитали. Чего отчёт не прислал, того на листе нет: блок с
/// нулями вместо неизвестного читался бы как «ничего не было».
class ComplexReport extends StatelessWidget {
  const ComplexReport({
    super.key,
    required this.api,
    required this.period,
    required this.reloadKey,
  });

  final ReportsApiService api;
  final ReportPeriod period;
  final Object reloadKey;

  /// Как у отчёта «Касса»: смены выбираются по дню открытия, часы их не
  /// режут.
  Map<String, String> get _cashQuery => {
    for (final e in period.query.entries)
      if (!e.key.startsWith('time')) e.key: e.value,
  };

  /// Отчёт, без которого лист всё равно читается. Старый бокс его не знает
  /// (404) — блока просто нет. Любая другая беда (сеть, отказ, сбой бокса)
  /// — не «нет», а «не загрузилось»: блок говорит об этом и на экране, и на
  /// листе, иначе лист выглядел бы полным.
  static Future<ComplexPart> _maybe(Future<ReportJson> ask) async {
    try {
      return ComplexPart(await ask);
    } on BoxTooOld {
      return const ComplexPart(null);
    } catch (_) {
      return const ComplexPart.failed();
    }
  }

  Future<ComplexData> _load() async {
    // Продажи — основа листа: без них показывать нечего, и ошибка уходит на
    // экран как у любого отчёта. Остальное — что пришло.
    final sales = api.fetchPeriodReport('sales', query: period.query);
    final rest = Future.wait([
      _maybe(api.fetchPeriodReport('dishes', query: period.query)),
      _maybe(api.fetchPeriodReport('staff', query: period.query)),
      _maybe(api.fetchPeriodReport('cancellations', query: period.query)),
      // Долг — остаток на сейчас, а не продажа периода: тот же запрос, что
      // у отчёта «Долги».
      _maybe(api.fetchReport('debts', query: const {'status': 'open'})),
      _maybe(api.fetchReport('shift-cash', query: _cashQuery)),
    ]);
    final s = await sales;
    final r = await rest;
    return ComplexData(
      sales: s,
      dishes: r[0],
      staff: r[1],
      cancellations: r[2],
      debts: r[3],
      cash: r[4],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ReportLoader<ComplexData>(
      reloadKey: reloadKey,
      load: _load,
      builder: (context, d) => ComplexBody(d),
    );
  }
}

/// Ответ одного отчёта: пришёл, бокс его не знает ([data] пуст) или не
/// загрузился ([failed]).
class ComplexPart {
  const ComplexPart(this.data) : failed = false;
  const ComplexPart.failed() : data = null, failed = true;

  final ReportJson? data;
  final bool failed;
}

/// Ответы отчётов, из которых собран лист.
class ComplexData {
  const ComplexData({
    required this.sales,
    this.dishes = const ComplexPart(null),
    this.staff = const ComplexPart(null),
    this.cancellations = const ComplexPart(null),
    this.debts = const ComplexPart(null),
    this.cash = const ComplexPart(null),
  });

  final ReportJson sales;
  final ComplexPart dishes;
  final ComplexPart staff;
  final ComplexPart cancellations;
  final ComplexPart debts;
  final ComplexPart cash;
}

/// Строка карточки: подпись, тихое число рядом и значение.
class _Row {
  const _Row(
    this.label,
    this.value, {
    this.sub,
    this.color,
    this.strong = false,
    this.screenLabel,
    this.screenSub,
  });

  final String label;
  final String value;
  final String? sub;

  /// Подпись и тихое число на экране, когда макет называет их иначе, чем
  /// лист: лист печатается прежними словами.
  final String? screenLabel;
  final String? screenSub;
  final Color? color;
  final bool strong;
}

class _Card {
  const _Card(this.title, this.rows, {this.unit});

  final String title;

  /// Что значит тихое число в строках: «заказов», «штук».
  final String? unit;
  final List<_Row> rows;
}

/// Сколько строк блюд и сотрудников входит в карточку.
const _top = 5;

class ComplexBody extends StatelessWidget {
  const ComplexBody(this.d, {super.key});

  final ComplexData d;

  List<_Card> _cards(AppLocalizations l10n) {
    final lang = LanguageProvider.instance.lang;
    final s = d.sales.o('summary');
    final cards = <_Card>[];

    // Оплаты: что приняла касса по способам, и что ушло в долг и вернулось.
    // Касса оплат не принимала — как и «Продажи», показываем способ, который
    // выбрал гость, и называем карточку этим словом.
    final till = d.sales.l('payments');
    cards.add(
      _Card(till.isNotEmpty ? l10n.repGlassPayments : l10n.rpPaymentsPlanned, [
        for (final r in till)
          _Row(rpMethodLabel(l10n, r.s('method')), rpMoney(r.n('amount'))),
        if (till.isEmpty)
          for (final r in d.sales.l('plannedPayments'))
            _Row(rpMethodLabel(l10n, r.s('method')), rpMoney(r.n('revenue'))),
        _Row(
          l10n.rpOnTab,
          rpMoney(s.n('onTab')),
          sub: '${s.i('onTabOrders')}',
          // Карточка без единицы в заголовке: число подписано словом.
          screenSub: l10n.rpOrdersCount(s.i('onTabOrders')),
          color: s.n('onTab') > 0 ? AppColors.tintInk : null,
        ),
        _Row(
          l10n.rpDebtsRepaid,
          rpMoney(s.n('debtsRepaid')),
          color: s.n('debtsRepaid') > 0 ? AppColors.ok : null,
        ),
        _Row(l10n.rpRefunds, rpMoney(s.n('refunds'))),
      ]),
    );

    final channels = d.sales.l('channels');
    if (channels.isNotEmpty) {
      cards.add(
        _Card(l10n.repGlassOrderTypes, unit: l10n.repGlassUnitOrders, [
          for (final r in channels)
            _Row(
              rpChannelLabel(l10n, r.s('type')),
              rpMoney(r.n('revenue')),
              sub: '${r.i('orders')}',
            ),
          _Row(
            l10n.repGlassAllSections,
            rpMoney(s.n('revenue')),
            sub: '${s.i('orders')}',
            strong: true,
          ),
        ]),
      );
    }

    // «Проценты» — так их складывает и отчёт «Продажи» в «Откуда выручка».
    final charges = d.sales.o('sources').l('charges');
    cards.add(
      _Card(l10n.repGlassOrdersGuests, [
        _Row(
          l10n.rpGuests,
          '${s.i('guests')}',
          screenLabel: l10n.repGlassGuestsCount,
        ),
        _Row(l10n.reportAverageCheck, rpMoney(s.n('avgCheck'))),
        if (charges.isNotEmpty)
          _Row(l10n.rpSourceCharges, rpMoney(rpSum(charges, 'amount'))),
        _Row(l10n.reportDiscounts, rpMoney(s.n('discounts'))),
        if (s.n('deliveryFees') != 0)
          _Row(l10n.repGlassDeliveryFee, rpMoney(s.n('deliveryFees'))),
      ]),
    );

    // Не загрузившийся отчёт — карточка с одной строкой об этом.
    _Row failed([String? what]) => _Row(
      what == null ? l10n.rpLoadFailed : '$what: ${l10n.rpLoadFailed}',
      '',
      color: AppColors.tintInk,
    );

    final dishes = d.dishes.data?.l('items') ?? const <ReportJson>[];
    if (d.dishes.failed) {
      cards.add(_Card(l10n.rpDishes, [failed()]));
    } else if (dishes.isNotEmpty) {
      cards.add(
        _Card(l10n.rpDishes, unit: l10n.repGlassUnitPieces, [
          for (final r in dishes.take(_top))
            _Row(r.name(lang), rpMoney(r.n('revenue')), sub: '${r.i('qty')}'),
        ]),
      );
    }

    final waiters = d.staff.data?.l('waiters') ?? const <ReportJson>[];
    if (d.staff.failed) {
      cards.add(_Card(l10n.staff, [failed()]));
    } else if (waiters.isNotEmpty) {
      cards.add(
        _Card(l10n.staff, unit: l10n.repGlassUnitOrders, [
          for (final r in waiters.take(_top - 1))
            _Row(
              r.s('name') ?? r.s('phone') ?? l10n.rpNobodyRecorded,
              rpMoney(r.n('revenue')),
              sub: '${r.i('orders')}',
            ),
          // Итог — тот же, что в подвале таблицы официантов.
          _Row(
            l10n.repGlassAllSections,
            rpMoney(rpSum(waiters, 'revenue')),
            sub: '${rpSum(waiters, 'orders').round()}',
            strong: true,
          ),
        ]),
      );
    }

    final lost = d.cancellations.data?.o('totals');
    final debts = d.debts.data;
    if (lost != null ||
        debts != null ||
        d.cancellations.failed ||
        d.debts.failed) {
      cards.add(
        _Card(l10n.repGlassCancelsDebts, [
          if (lost != null) ...[
            _Row(
              l10n.rpCancelledOrders,
              rpMoney(lost.n('ordersAmount')),
              sub: '${lost.i('orders')}',
              color: lost.n('ordersAmount') > 0 ? AppColors.tintInk : null,
            ),
            _Row(
              l10n.rpLinesOff,
              rpMoney(lost.n('linesAmount')),
              sub: '${lost.i('lines')}',
              color: lost.n('linesAmount') > 0 ? AppColors.tintInk : null,
            ),
            _Row(l10n.rpOnTheHouse, rpMoney(lost.n('writeOffsAmount'))),
          ],
          if (d.cancellations.failed) failed(l10n.rpCancellationsTab),
          if (d.debts.failed) failed(l10n.debtsTab),
          if (debts != null)
            _Row(
              l10n.rpOwedToCafe,
              rpMoney(debts.n('totalOwed')),
              sub: '${debts.i('openCount')}',
            ),
        ]),
      );
    }
    return cards;
  }

  /// «Касса»: что отчёт кассы прислал итогом за период. Знаков между
  /// ячейками нет: внесения, авансы и изъятия в ряд не входят, и равенство
  /// из четырёх чисел было бы неправдой.
  List<RpStripCell> _till(AppLocalizations l10n) {
    if (d.cash.failed) {
      return [
        RpStripCell(
          label: l10n.rpLoadFailed,
          value: '—',
          color: AppColors.tintInk,
        ),
      ];
    }
    final cash = d.cash.data;
    // Смен в периоде нет — и кассы нет: нули тут читались бы как «в кассе
    // пусто».
    if (cash == null || cash.l('shifts').isEmpty) return const [];
    final t = cash.o('totals');
    final shifts = cash.l('shifts');
    // «На открытие» и «должно быть» — у одной смены. У нескольких это разные
    // ящики в разные дни: остаток, перешедший из смены в смену, в сумме
    // посчитался бы несколько раз.
    final one = shifts.length == 1 ? shifts.single : null;
    return [
      if (one != null && one.has('openingCash'))
        RpStripCell(
          label: l10n.repGlassOpeningCash,
          value: rpSigned(one.n('openingCash')),
        ),
      if (t.o('system').has('cash'))
        RpStripCell(
          label: l10n.paymentCash,
          value: rpMoney(t.o('system').n('cash')),
        ),
      // Со знаком, как в отчёте «Касса»: расход — минус.
      if (t.o('till').has('expenses'))
        RpStripCell(
          label: l10n.drawerExpenses,
          value: rpSigned(-t.o('till').n('expenses')),
        ),
      if (one != null && one.o('expected').has('cash'))
        RpStripCell(
          label: l10n.repGlassExpectedCash,
          value: rpMoney(one.o('expected').n('cash')),
          color: AppColors.ok,
        ),
      if (t.has('realMoney'))
        RpStripCell(label: l10n.rpRealMoney, value: rpMoney(t.n('realMoney'))),
    ];
  }

  /// Равенство кассы одной смены: «на открытие + наличные − расходы = должно
  /// быть». Числа — те, что отчёт «Касса» показывает у этой смены, и сложены
  /// они так же, как их складывает бокс. Внесения, авансы и изъятия встают в
  /// ряд, когда они были. Знаки рисуются, только если числа и правда
  /// сходятся: у закрытой смены «должно быть» записано при закрытии и может
  /// отличаться — тогда равенства нет, и полоса остаётся числами без знаков.
  List<RgStep>? _equation(AppLocalizations l10n) {
    final shifts = d.cash.data?.l('shifts') ?? const <ReportJson>[];
    if (shifts.length != 1) return null;
    final one = shifts.single;
    final sys = one.o('system');
    final till = one.o('till');
    final exp = one.o('expected');
    if (!one.has('openingCash') ||
        !sys.has('cash') ||
        !till.has('expenses') ||
        !exp.has('cash')) {
      return null;
    }
    final opening = one.n('openingCash');
    final cash = sys.n('cash');
    final cashIn = till.n('cashIn');
    final expenses = till.n('expenses');
    final advances = till.n('advances');
    final cashOut = till.n('cashOut');
    final expected = exp.n('cash');
    // Отрицательное слагаемое со знаком перед ним читалось бы как «+ −50».
    if ([
      opening,
      cash,
      cashIn,
      expenses,
      advances,
      cashOut,
    ].any((v) => v < 0)) {
      return null;
    }
    final sum = opening + cash + cashIn - expenses - advances - cashOut;
    if ((sum - expected).abs() >= 0.005) return null;
    return [
      RgStep(l10n.repGlassAtOpening, rpMoney(opening)),
      RgStep(l10n.paymentCash, rpMoney(cash), op: '+'),
      if (cashIn != 0) RgStep(l10n.drawerCashIn, rpMoney(cashIn), op: '+'),
      RgStep(l10n.drawerExpenses, rpMoney(expenses), op: '−'),
      if (advances != 0)
        RgStep(l10n.drawerAdvances, rpMoney(advances), op: '−'),
      if (cashOut != 0) RgStep(l10n.drawerCashOut, rpMoney(cashOut), op: '−'),
      RgStep(
        l10n.repGlassExpectedCash,
        rpMoney(expected),
        op: '=',
        color: AppColors.ok,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final s = d.sales.o('summary');
    final cards = _cards(l10n);
    final till = _till(l10n);
    final equation = _equation(l10n);
    // Полоса кассы: равенство одной смены, а когда его нет — те же числа,
    // что на листе, без знаков между ними.
    final steps =
        equation ??
        [for (final c in till) RgStep(c.label, c.value, color: c.color)];
    // «Реальные деньги» в равенство не входят, но кассир сверяет именно это
    // число: в режиме равенства оно стоит отдельной ячейкой за чертой. Число
    // то же, что на листе.
    final totals = d.cash.data?.o('totals');
    final real = equation != null && totals != null && totals.has('realMoney')
        ? RgStep(l10n.rpRealMoney, rpMoney(totals.n('realMoney')))
        : null;

    final top = <Widget>[
      // Лист: те же цифры простыми строками, по порядку экрана.
      RpPaperOnly(
        child: Column(
          children: [
            RpKpiGrid(
              children: [
                RpKpi(
                  label: l10n.reportTurnover,
                  value: rpMoney(s.n('revenue')),
                ),
                RpKpi(label: l10n.rpOrders, value: '${s.i('orders')}'),
                RpKpi(
                  label: l10n.rpMoneyReceived,
                  value: rpMoney(s.n('moneyIn')),
                ),
              ],
            ),
            for (final c in cards)
              RpPanel(
                title: c.title,
                child: Column(
                  children: [
                    for (final r in c.rows)
                      RpLine(
                        r.sub == null ? r.label : '${r.label} · ${r.sub}',
                        r.value,
                        strong: r.strong,
                      ),
                  ],
                ),
              ),
            if (till.isNotEmpty)
              RpPanel(
                title: l10n.repGlassTill,
                child: Column(
                  children: [for (final c in till) RpLine(c.label, c.value)],
                ),
              ),
          ],
        ),
      ),
      SizedBox(
        height: 96,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Hero(
                label: l10n.reportTurnover,
                value: rpMoney(s.n('revenue')),
                note:
                    '${l10n.salesRevenueHint} · '
                    '${l10n.rpOrdersCount(s.i('orders'))}',
              ),
            ),
            const SizedBox(width: AppSpace.g4),
            Expanded(
              child: _Hero(
                label: l10n.rpMoneyReceived,
                value: rpMoney(s.n('moneyIn')),
                note: l10n.rpMoneyReceivedHint,
                color: AppColors.ok,
              ),
            ),
          ],
        ),
      ),
      _CardGrid(cards),
    ];
    // Полоса кассы занимает остаток экрана, как на макете; без неё лист —
    // просто колонка карточек.
    if (steps.isEmpty) return RpBody(children: top);
    return LayoutBuilder(
      builder: (context, c) {
        // Шесть шагов равенства и число за чертой в один ряд на экране 1024
        // не входят: тогда полоса в две строки и выше.
        final twoRows = !_TillStrip.fits(
          context,
          c.maxWidth,
          title: l10n.repGlassTill,
          steps: steps,
          tail: real,
        );
        return RgFill(
          minFill: twoRows ? 112 : 66,
          children: [
            ...top,
            _TillStrip(
              title: l10n.repGlassTill,
              steps: steps,
              tail: real,
              twoRows: twoRows,
            ),
          ],
        );
      },
    );
  }
}

/// Главное число листа: подпись 14/700, число 38/800, пояснение 13/600.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.label,
    required this.value,
    required this.note,
    this.color = AppColors.ink,
  });

  final String label;
  final String value;
  final String note;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return RgCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RgText(label, size: 14, color: AppColors.ink2, lh: 18),
          const SizedBox(height: 2),
          RgNum(
            value,
            size: 38,
            weight: rgW8,
            color: color,
            lh: 42,
            right: false,
          ),
          const SizedBox(height: 2),
          RgText(note, size: 13, weight: rgW6, color: AppColors.ink3, lh: 17),
        ],
      ),
    );
  }
}

/// Полоса «Касса»: слово, затем числа в ряд; у равенства перед числом знак,
/// а число, которое в равенство не входит, стоит за чертой.
class _TillStrip extends StatelessWidget {
  const _TillStrip({
    required this.title,
    required this.steps,
    this.tail,
    this.twoRows = false,
  });

  final String title;
  final List<RgStep> steps;
  final RgStep? tail;
  final bool twoRows;

  static const _pad = 20.0;
  static const _gap = AppSpace.g6;
  static const _divider = 1.0 + 2 * _gap;

  static double _width(BuildContext context, String text, TextStyle style) {
    final p = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = p.width;
    p.dispose();
    return w;
  }

  static double _cellWidth(BuildContext context, RgStep s) {
    final label = _width(context, s.label, rgStyle(13, rgW6, lh: 17));
    final value = _width(context, s.value, rgStyle(18, rgW8, lh: 22));
    return label > value ? label : value;
  }

  /// Входит ли полоса в одну строку шириной [width] без обрезанных подписей.
  static bool fits(
    BuildContext context,
    double width, {
    required String title,
    required List<RgStep> steps,
    RgStep? tail,
  }) {
    var need = 2 * _pad + _width(context, title, rgStyle(15, rgW8));
    for (final s in steps) {
      need += _gap + _cellWidth(context, s);
      if (s.op != null) {
        need += _gap + _width(context, s.op!, rgStyle(20, rgW6, lh: 24));
      }
    }
    if (tail != null) need += _divider + _cellWidth(context, tail);
    return need <= width;
  }

  /// Ячейка шириной по своему тексту; тесно — ужимаются все в равной доле,
  /// а не длинная подпись одна.
  Widget _cell(BuildContext context, RgStep s) {
    return Flexible(
      flex: _cellWidth(context, s).ceil().clamp(1, 100000),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RgText(
            s.label,
            size: 13,
            weight: rgW6,
            color: AppColors.ink3,
            lh: 17,
          ),
          const SizedBox(height: 1),
          RgNum(
            s.value,
            size: 18,
            weight: rgW8,
            color: s.color,
            lh: 22,
            right: false,
          ),
        ],
      ),
    );
  }

  /// Шаги одной строки: знак, затем подпись с числом.
  List<Widget> _line(
    BuildContext context,
    Iterable<RgStep> part, {
    required bool lead,
  }) {
    final out = <Widget>[];
    for (final s in part) {
      if (out.isNotEmpty || lead) out.add(const SizedBox(width: _gap));
      if (s.op != null) {
        out
          ..add(
            Text(
              s.op!,
              style: rgStyle(20, rgW6, color: AppColors.ink3, lh: 24),
            ),
          )
          ..add(const SizedBox(width: _gap));
      }
      out.add(_cell(context, s));
    }
    return out;
  }

  List<Widget> _tail(BuildContext context) {
    final t = tail;
    if (t == null) return const [];
    return [
      Container(
        key: const ValueKey('complex-till-divider'),
        width: 1,
        height: 36,
        margin: const EdgeInsets.symmetric(horizontal: _gap),
        color: AppColors.hair,
      ),
      KeyedSubtree(
        key: const ValueKey('complex-till-real'),
        child: _cell(context, t),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final name = RgText(title, weight: rgW8);
    final half = (steps.length + 1) ~/ 2;
    return RgCard(
      key: const ValueKey('complex-till'),
      padding: const EdgeInsets.symmetric(horizontal: _pad, vertical: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: !twoRows
            ? Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  name,
                  ..._line(context, steps, lead: true),
                  ..._tail(context),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      name,
                      ..._line(context, steps.take(half), lead: true),
                    ],
                  ),
                  const SizedBox(height: AppSpace.g3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ..._line(context, steps.skip(half), lead: false),
                      ..._tail(context),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

/// Карточки листа сеткой: три в ряд, на узком экране — две.
class _CardGrid extends StatelessWidget {
  const _CardGrid(this.cards);

  final List<_Card> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // Три карточки в ряд — на широком экране; на 1024 и в окне 1138
        // их две, иначе названия строк обрезаются до «Шашлы…».
        final perRow = c.maxWidth >= 800 ? 3 : 2;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var from = 0; from < cards.length; from += perRow) ...[
              if (from > 0) const SizedBox(height: AppSpace.g4),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = from; i < from + perRow; i++) ...[
                      if (i > from) const SizedBox(width: AppSpace.g4),
                      Expanded(
                        child: i < cards.length
                            ? _CardView(cards[i])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CardView extends StatelessWidget {
  const _CardView(this.card);

  final _Card card;

  @override
  Widget build(BuildContext context) {
    final narrow = GlassLayout.of(context).narrow;
    return RgCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 24,
            child: Row(
              children: [
                Expanded(child: RgText(card.title, weight: rgW8, lh: 19)),
                if (card.unit != null)
                  RgText(
                    card.unit!,
                    size: 13,
                    weight: rgW6,
                    color: AppColors.ink3,
                  ),
              ],
            ),
          ),
          for (var i = 0; i < card.rows.length; i++) ...[
            if (i > 0) const GlassHair(),
            _line(card.rows[i], narrow: narrow),
          ],
        ],
      ),
    );
  }

  /// Строка макета: подпись 14/600 серым (итог — 800 чёрным), тихое число
  /// 13/600, значение 15/800.
  Widget _line(_Row r, {required bool narrow}) {
    final sub = r.screenSub ?? r.sub;
    // Ширина значения ограничена: карточка на экране 1024 около 200 px, и
    // подпись должна остаться хотя бы началом.
    return SizedBox(
      height: 31,
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: RgText(
                    r.screenLabel ?? r.label,
                    size: 14,
                    weight: r.strong ? rgW8 : rgW6,
                    color: r.strong
                        ? AppColors.ink
                        : (r.value.isEmpty ? r.color : null) ?? AppColors.ink2,
                  ),
                ),
                if (sub != null)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpace.g3),
                    // Число без уменьшения: мельче 13 px текста на кассе нет.
                    child: Text(
                      sub,
                      maxLines: 1,
                      softWrap: false,
                      style: rgStyle(13, rgW6, color: AppColors.ink3),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g4),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: narrow ? 96 : 130),
            child: RgNum(
              r.value,
              weight: rgW8,
              color: r.color ?? AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
