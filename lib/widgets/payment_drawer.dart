import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/app_permissions.dart';
import '../models/pos_order.dart';
import '../providers/providers.dart';
import '../screens/table_time/table_time_billing.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/photo_decode.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'debt_close_sheet.dart';
import 'dish_photo_placeholder.dart';
import 'ds/ds.dart';
import 'pay_glass_kit.dart';
import 'glass_text_field.dart';

enum _Method { cash, card }

/// В какое поле пишет цифровая панель экрана.
enum _Target { received, lastFour }

/// Takes money against a bill, one payment at a time.
///
/// A table splitting the bill pays part in cash and part on a card, so the
/// screen is built around **what is still owed** rather than the total. The
/// drawer stays open after each payment and shows the new remainder, because
/// the second half is what happens next — it used to close, leaving the
/// cashier to find the order again and work out what was left.
///
/// A bill can also be closed without the rest of the money ever arriving: the
/// owner ate on the house, a guest walked out. That is not a payment and is
/// not pretended to be one — it is a write-off with a reason and an author.
class PaymentDrawer extends StatefulWidget {
  const PaymentDrawer({super.key, required this.order});

  final PosOrder order;

  @override
  State<PaymentDrawer> createState() => _PaymentDrawerState();
}

class _PaymentDrawerState extends State<PaymentDrawer> {
  /// How much the guest handed over by the chosen method. The one number the
  /// cashier types — what lands on the bill and what comes back as change are
  /// worked out from it.
  final TextEditingController _receivedController = TextEditingController();
  final TextEditingController _lastFour = TextEditingController();
  final TextEditingController _writeOff = TextEditingController();

  _Method _method = _Method.cash;
  bool _busy = false;
  String? _error;

  /// True while the cashier is writing off the rest instead of taking it.
  bool _closingShort = false;

  /// What has already been taken, so a split bill can be read back.
  List<Map<String, dynamic>> _payments = const [];

  /// Tracks the order as it is paid down — the widget is handed one snapshot
  /// and the drawer outlives several payments.
  late PosOrder _order = widget.order;

  @override
  void initState() {
    super.initState();
    // В поле — два знака как есть: это ввод, а не показ суммы.
    _receivedController.text = _suggested.toStringAsFixed(2);
    _loadPayments();
  }

  @override
  void dispose() {
    _receivedController.dispose();
    _lastFour.dispose();
    _writeOff.dispose();
    super.dispose();
  }

  Future<void> _loadPayments() async {
    try {
      final rows = await context.read<OrderProvider>().paymentsFor(_order.id);
      if (mounted) setState(() => _payments = rows);
    } catch (_) {
      // The list is a convenience; failing to load it must not stop the
      // cashier taking the money.
    }
  }

  double get _due => _order.amountDue;

  /// What to put in the field to begin with.
  ///
  /// The last printed bill, when it asked for less than the whole remainder —
  /// a table splitting the bill is paying for the paper in their hand, not for
  /// the table's whole tab.
  double get _suggested {
    final asked = _order.billAmount;
    if (asked == null || asked <= 0 || asked >= _due) return _due;
    return asked;
  }

  /// What the guest handed over.
  double get _received =>
      double.tryParse(_receivedText.replaceAll(',', '.')) ?? 0;
  String get _receivedText => _receivedController.text;

  /// What of it the bill can take. Cash over the remainder comes back as
  /// change; a card is never charged more than is owed.
  double get _applied => _received > _due ? _due : _received;

  /// Only cash makes change — a card is charged the exact amount.
  double get _change =>
      _method == _Method.cash && _received > _due ? _received - _due : 0;

  bool get _cardOverpaid => _method == _Method.card && _received > _due + 0.001;

  bool get _canTake => !_busy && _received > 0 && !_cardOverpaid;

  bool get _canWriteOff => !_busy && _writeOff.text.trim().length >= 3;

  void _setReceived(double value) {
    _receivedController.text = value.toStringAsFixed(2);
    // Подставленную сумму первая же цифра панели заменяет целиком.
    _fresh = true;
    _target = _Target.received;
    setState(() {});
  }

  // ------------------------------------------------- цифровая панель экрана
  //
  // Панель только набирает текст в то же поле, в которое пишет и настоящая
  // клавиатура; что из набранного получается (сколько пойдёт в счёт, сдача),
  // считают те же геттеры выше.

  _Target _target = _Target.received;

  /// В поле стоит сумма, которую подставила касса (остаток, «Половина»), а
  /// не набрал кассир: первая цифра начинает её заново.
  bool _fresh = true;

  static final RegExp _separator = RegExp('[.,]');

  void _numKey(String key) {
    if (_target == _Target.lastFour) {
      if (key == '.' || _lastFour.text.length >= 4) return;
      _lastFour.text = _lastFour.text + key;
      setState(() {});
      return;
    }
    var text = _fresh ? '' : _receivedController.text;
    if (key == '.') {
      if (text.contains(_separator)) return;
      text = text.isEmpty ? '0.' : '$text.';
    } else {
      final dot = text.indexOf(_separator);
      if (dot >= 0 && text.length - dot > 2) return;
      if (text.length >= 10) return;
      text += key;
    }
    _fresh = false;
    _receivedController.text = text;
    setState(() {});
  }

  /// Клавиша настоящей клавиатуры (USB-блок, сканер) — та же клавиша панели.
  void _hardwareKey(String ch) {
    final key = amountKeyOf(ch);
    if (key != null) _numKey(key);
  }

  void _numBackspace() {
    final c = _target == _Target.lastFour ? _lastFour : _receivedController;
    if (c.text.isNotEmpty) {
      c.text = c.text.characters.skipLast(1).toString();
    }
    if (_target == _Target.received) _fresh = false;
    setState(() {});
  }

  void _numClear() {
    (_target == _Target.lastFour ? _lastFour : _receivedController).clear();
    if (_target == _Target.received) _fresh = false;
    setState(() {});
  }

  Future<void> _take() async {
    // Два нажатия, пришедшие в один кадр, оба застают кнопку живой: кадр с
    // заблокированной кнопкой ещё не нарисован. Флаг — до первого await.
    if (!_canTake) return;
    _busy = true;
    final provider = context.read<OrderProvider>();
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await provider.payOrder(
        _order.id,
        // The bill takes what it is owed; the rest of a cash handover is
        // change, and the server records both.
        _applied,
        type: _method == _Method.cash ? 'CASH' : 'CARD',
        givenAmount: _method == _Method.cash ? _received : null,
        cardLastFour: _method == _Method.card ? _lastFour.text : null,
      );
    } catch (e) {
      if (!mounted) return;
      if (isStillPlaying(e.toString())) {
        final host = Navigator.of(context).context;
        Navigator.of(context).pop();
        await showStillPlaying(
          host,
          orderId: _order.id,
          message: apiErrorMessage(e),
        );
        return;
      }
      setState(() {
        _busy = false;
        _error = e.toString();
      });
      return;
    }

    if (!mounted) return;

    // Re-read the order rather than doing the arithmetic here: the server
    // decides what is left and whether the bill is now closed.
    final fresh = provider.orders.where((o) => o.id == _order.id);
    if (fresh.isEmpty || fresh.first.amountDue <= 0.001) {
      Navigator.of(context).pop();
      return;
    }

    // Поле остаётся пустым, а не с остатком: шторка не закрывается после
    // части оплаты, и второе случайное «Принять» с готовой суммой оплачивало
    // следующий заход (Lounge Bar, 6 дек). Остаток — кнопкой «Всё» или руками.
    setState(() {
      _order = fresh.first;
      _busy = false;
      _lastFour.clear();
      _receivedController.clear();
      _fresh = false;
      _target = _Target.received;
    });
    await _loadPayments();
  }

  Future<void> _writeOffRest() async {
    // Как в [_take]: флаг — до первого await, иначе два нажатия одного
    // кадра спишут дважды.
    if (!_canWriteOff) return;
    _busy = true;
    final provider = context.read<OrderProvider>();
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await provider.closeOrder(
        _order.id,
        writeOffReason: _writeOff.text.trim(),
      );
      // Экран уже закрыт — закрывать нечего: второй pop снял бы экран под
      // ним.
      if (!mounted) return;
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      if (isStillPlaying(e.toString())) {
        final host = Navigator.of(context).context;
        Navigator.of(context).pop();
        await showStillPlaying(
          host,
          orderId: _order.id,
          message: apiErrorMessage(e),
        );
        return;
      }
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  /// «В долг»: the rest of the bill is owed by a customer or one of the
  /// staff. A delivery can go on a tab too (Rasul, 8 Dec 2026), for the bill
  /// without the delivery fee — the fee is the courier's. Box 1.1.12+.
  bool get _mayPutOnTab {
    try {
      return context.read<AuthProvider>().user?.canPutOnTab ?? false;
    } on ProviderNotFoundException {
      // A drawer opened without a signed-in session around it (a test, a
      // preview) offers no tab.
      return false;
    }
  }

  /// What goes on the tab: for a delivery the bill less the courier's fee.
  double get _tabAmount {
    if (_order.orderType != 'DELIVERY') return _due;
    final left = _order.total - _order.deliveryFee - _order.amountPaid;
    return left > 0 ? left : 0;
  }

  Future<void> _putOnTab() async {
    final provider = context.read<OrderProvider>();
    final navigator = Navigator.of(context);
    final done = await showDebtCloseSheet(
      context,
      orderId: _order.id,
      orderLabel: '#${_order.publicNumber}',
      amount: _tabAmount,
    );
    if (!done) return;
    await provider.fetchOrders();
    if (!mounted) return;
    navigator.pop();
  }

  /// Круглые суммы, которыми гость обычно платит наличными: ближайшие сверху
  /// к остатку. Это только кнопки, подставляющие число в поле.
  List<double> _roundSums(int count) {
    final sums = <double>[];
    for (final step in const [10, 50, 100, 500, 1000]) {
      final up = (_due / step).ceil() * step.toDouble();
      if (up > _due + 0.001 && !sums.contains(up)) sums.add(up);
      if (sums.length == count) break;
    }
    sums.sort();
    return sums;
  }

  String get _subtitle {
    final table = _order.tableName;
    final number = '#${_order.publicNumber}';
    return table == null || table.trim().isEmpty ? number : '$number · $table';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);
    final gap = g.screenPad;
    // Правая колонка: три клавиши шириной с плитку действия.
    final padWidth = g.narrow
        ? g.actionTileWidth * 3 + AppSpace.g4 * 2
        : g.checkWidth;

    return PopScope(
      // И системное «назад» (Esc, жест) ждёт ответа бокса.
      canPop: !_busy,
      child: _screen(l10n, g, gap, padWidth),
    );
  }

  void _back() {
    if (_busy) return;
    Navigator.of(context).maybePop();
  }

  Widget _screen(
    AppLocalizations l10n,
    GlassLayout g,
    double gap,
    double padWidth,
  ) {
    return GlassBackground(
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(gap, 0, gap, gap),
            child: Column(
              children: [
                GlassTopBar(
                  title: l10n.paymentTitle,
                  subtitle: _subtitle,
                  backLabel: l10n.payGlassToOrder,
                  // Пока идёт запрос, уйти нельзя: ответ вернулся бы в
                  // закрытый экран, и оплата осталась бы без подтверждения.
                  onBack: _back,
                  // Справа — только часы: связь этот экран не опрашивает.
                  actions: const [GlassClock()],
                ),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: g.checkWidth,
                        child: _BillCard(order: _order),
                      ),
                      SizedBox(width: gap),
                      Expanded(child: _middle(l10n, g)),
                      SizedBox(width: gap),
                      SizedBox(width: padWidth, child: _right(l10n, g)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- середина

  Widget _middle(AppLocalizations l10n, GlassLayout g) {
    final blocks = <Widget>[
      _DueCard(order: _order, payments: _payments),
      if (_error != null) _ErrorNote(message: _error!),
      _methods(l10n, g),
      if (_closingShort) _writeOffCard(l10n) else _receivedCard(l10n, g),
      if (!_closingShort) _resultSlot(l10n),
    ];
    // Блоки разнесены по высоте, как на макете. Если их вдруг больше, чем
    // места (длинная ошибка на самом низком экране), середина листается, а
    // не ломается.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        clipBehavior: Clip.none,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            // Причину списания набирают клавиатурой, которая займёт низ
            // экрана, — её карточка держится наверху.
            mainAxisAlignment: _closingShort
                ? MainAxisAlignment.start
                : MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < blocks.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpace.g4),
                blocks[i],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _methods(AppLocalizations l10n, GlassLayout g) {
    void pick(_Method m) => setState(() {
      _method = m;
      // Плитка способа выводит и из списания — как «Назад»: с тем же
      // сбросом сообщения об ошибке.
      if (_closingShort) _error = null;
      _closingShort = false;
      _target = _Target.received;
    });

    final tiles = <Widget>[
      _MethodTile(
        glyph: GlassIcons.cash,
        label: l10n.paymentCash,
        selected: !_closingShort && _method == _Method.cash,
        onTap: () => pick(_Method.cash),
      ),
      _MethodTile(
        glyph: GlassIcons.card,
        label: l10n.paymentCard,
        selected: !_closingShort && _method == _Method.card,
        onTap: () => pick(_Method.card),
      ),
      if (_mayPutOnTab)
        _MethodTile(
          glyph: GlassIcons.file,
          label: l10n.putOnTab,
          onTap: _busy ? null : _putOnTab,
        ),
      // Выход для счёта, который не оплатят. Редкий случай, и стоит кафе
      // денег, поэтому последним.
      _MethodTile(
        glyph: GlassIcons.ban,
        label: l10n.writeOffOpen,
        selected: _closingShort,
        onTap: () => setState(() {
          _closingShort = true;
          _error = null;
        }),
      ),
    ];
    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpace.g4),
          Expanded(child: tiles[i]),
        ],
      ],
    );
  }

  Widget _receivedCard(AppLocalizations l10n, GlassLayout g) {
    final card = _method == _Method.card;
    final hint = _cardOverpaid
        ? l10n.paymentCardTooBig
        : (card ? l10n.paymentReceivedHintCard : l10n.paymentReceivedHintCash);
    final half = double.parse((_due / 2).toStringAsFixed(2));
    final sums = card ? const <double>[] : _roundSums(g.narrow ? 2 : 3);
    bool on(double v) => !_closingShort && (_received - v).abs() < 0.005;

    final quick = <Widget>[
      Expanded(
        flex: 13,
        child: _QuickPill(
          label: l10n.paymentAll,
          selected: on(_due),
          onTap: () => _setReceived(_due),
        ),
      ),
      for (final sum in sums)
        Expanded(
          flex: 10,
          child: _QuickPill(
            label: sum.toStringAsFixed(0),
            selected: on(sum),
            onTap: () => _setReceived(sum),
          ),
        ),
      Expanded(
        flex: 13,
        child: _QuickPill(
          label: l10n.paymentHalf,
          selected: on(half) && !on(_due),
          onTap: () => _setReceived(half),
        ),
      ),
    ];

    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.paymentReceived,
                style: AppStyle.body.copyWith(
                  color: AppColors.ink2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: AppSpace.g5),
              // Уступают слова подсказки, а не подпись поля.
              Expanded(
                child: Text(
                  hint,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.caption.copyWith(
                    color: _cardOverpaid ? AppColors.tintInk : AppColors.ink3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.g5),
          // Одно число, а не два: кассир знает только, сколько ему дали.
          Row(
            children: [
              Expanded(
                child: GlassTextField(
                  controller: _receivedController,
                  keyboard: GlassFieldKeyboard.inline,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  hintText: Money.amount(_due),
                  textAlign: TextAlign.right,
                  style: AppStyle.total.copyWith(
                    fontSize: 36,
                    height: 44 / 36,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  radius: AppRadius.tile,
                  fillColor: AppColors.soft,
                  highlighted: _target == _Target.received,
                  onTouch: () => setState(() => _target = _Target.received),
                  onChanged: (_) => setState(() => _fresh = false),
                  // Настоящая клавиатура пишет так же, как панель экрана.
                  onInlineKey: _hardwareKey,
                  onInlineBackspace: _numBackspace,
                ),
              ),
              if (card) ...[
                const SizedBox(width: AppSpace.g4),
                SizedBox(
                  width: 132,
                  child: GlassTextField(
                    controller: _lastFour,
                    keyboard: GlassFieldKeyboard.inline,
                    keyboardType: TextInputType.number,
                    hintText: '4242',
                    keyboardLabel: l10n.paymentCardLastFour,
                    maxLength: 4,
                    textAlign: TextAlign.center,
                    style: AppStyle.total.copyWith(
                      fontSize: 24,
                      height: 44 / 24,
                      color: AppColors.ink,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 14,
                    ),
                    radius: AppRadius.tile,
                    fillColor: AppColors.soft,
                    highlighted: _target == _Target.lastFour,
                    onTouch: () => setState(() => _target = _Target.lastFour),
                    onChanged: (_) => setState(() {}),
                    onInlineKey: _hardwareKey,
                    onInlineBackspace: _numBackspace,
                  ),
                ),
              ],
            ],
          ),
          if (card) ...[
            const SizedBox(height: AppSpace.g2),
            Text(
              l10n.paymentCardLastFour,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.caption.copyWith(color: AppColors.ink3),
            ),
          ],
          const SizedBox(height: AppSpace.g5),
          Row(
            children: [
              for (var i = 0; i < quick.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpace.g3),
                quick[i],
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// Что счёт возьмёт на самом деле, когда это не всё, что дали: сдача или
  /// остаток после части. Место под блок держится всегда, чтобы экран не
  /// прыгал от набора цифр.
  Widget _resultSlot(AppLocalizations l10n) {
    final Widget child;
    if (_change > 0) {
      child = _ChangeRow(amount: _change, label: l10n.paymentChange);
    } else if (_received > 0 && _received < _due) {
      child = _AppliedNote(
        applied: _applied,
        left: _due - _applied,
        appliedLabel: l10n.paymentApplied,
        leftLabel: l10n.paymentDue,
      );
    } else {
      child = const SizedBox.shrink();
    }
    return SizedBox(height: 74, child: child);
  }

  Widget _writeOffCard(AppLocalizations l10n) => GlassCard(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpace.g5),
          decoration: BoxDecoration(
            color: AppColors.waitSoft,
            borderRadius: BorderRadius.circular(AppRadius.inner),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GlassGlyph.of(
                Icons.error_outline,
                size: 20,
                color: AppColors.waitInk,
              ),
              const SizedBox(width: AppSpace.g3),
              Expanded(
                child: Text(
                  l10n.writeOffExplain(Money.format(_due)),
                  style: AppStyle.label.copyWith(color: AppColors.waitInk),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.g6),
        GlassTextField(
          label: l10n.writeOffReason,
          controller: _writeOff,
          hintText: l10n.writeOffReasonHint,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpace.g5),
        Align(
          alignment: Alignment.centerLeft,
          child: GlassPill(
            label: l10n.back,
            icon: Icons.arrow_back,
            tone: GlassPillTone.strong,
            onPressed: () => setState(() {
              _closingShort = false;
              _error = null;
            }),
          ),
        ),
      ],
    ),
  );

  // ----------------------------------------------------------- правая колонка

  Widget _right(AppLocalizations l10n, GlassLayout g) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Пока счёт списывают, суммы не набирают: панель видна, но молчит.
        IgnorePointer(
          ignoring: _closingShort,
          child: Opacity(
            opacity: _closingShort ? 0.35 : 1,
            child: GlassNumpad(
              leftKey: '.',
              keyHeight: g.actionTileHeight,
              backspaceLabel: l10n.kbBackspace,
              onKey: _numKey,
              onBackspace: _numBackspace,
              onClear: _numClear,
            ),
          ),
        ),
        const Spacer(),
        const SizedBox(height: AppSpace.g4),
        SizedBox(
          height: 96,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassActionTile(
                label: l10n.payGlassToOrder,
                icon: Icons.arrow_back,
                height: 96,
                onPressed: _busy ? null : _back,
              ),
              const SizedBox(width: AppSpace.g4),
              Expanded(
                child: _closingShort
                    ? _DangerButton(
                        label: l10n.writeOffConfirm(Money.format(_due)),
                        busy: _busy,
                        onPressed: _canWriteOff ? _writeOffRest : null,
                      )
                    : GlassPrimaryButton(
                        label: l10n.paymentTake(Money.format(_applied)),
                        icon: Icons.check,
                        height: 96,
                        busy: _busy,
                        onPressed: _canTake ? _take : null,
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Слева: что в счёте. Строки с фото, внизу — итог.
class _BillCard extends StatelessWidget {
  const _BillCard({required this.order});

  final PosOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final items = [
      for (final item in order.items)
        if (!item.isCancelled) item,
    ];

    return GlassCard(
      padding: const EdgeInsets.all(AppSpace.g6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
            child: Text(
              l10n.payGlassBillCaption(order.publicNumber, items.length),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.caption.copyWith(
                color: AppColors.ink2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: items.length,
              itemExtent: 54,
              itemBuilder: (context, i) =>
                  _BillLine(item: items[i], lang: lang, l10n: l10n),
            ),
          ),
          const GlassHair(),
          const SizedBox(height: AppSpace.g4),
          if (order.subtotal > 0 &&
              (order.subtotal - order.total).abs() > 0.001)
            _TotalRow(
              label: l10n.subtotal,
              value: Money.amount(order.subtotal),
            ),
          if (order.serviceCharge > 0)
            _TotalRow(
              label: order.serviceChargePercent != null
                  ? '${l10n.serviceCharge} ${order.serviceChargePercent!.toStringAsFixed(0)}%'
                  : l10n.serviceCharge,
              value: Money.amount(order.serviceCharge),
            ),
          if (order.discountTotal > 0)
            _TotalRow(
              label: l10n.discount,
              value: '− ${Money.amount(order.discountTotal)}',
              color: AppColors.ok,
            ),
          const SizedBox(height: AppSpace.g2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    l10n.paymentTotal,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.body.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.g3),
                Text(
                  Money.format(order.total),
                  maxLines: 1,
                  style: AppStyle.total.copyWith(color: AppColors.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BillLine extends StatelessWidget {
  const _BillLine({required this.item, required this.lang, required this.l10n});

  final PosOrderItem item;
  final String lang;
  final AppLocalizations l10n;

  static const _fallback = DishPhotoPlaceholder(markSize: 18);

  @override
  Widget build(BuildContext context) {
    final url = item.imageUrl;
    final variant = item.variantForLang(lang);
    final pieces = l10n.reportPieces(item.quantity);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.chip),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.photoTop, AppColors.photoBottom],
              ),
            ),
            child: url == null || url.isEmpty
                ? _fallback
                : CachedNetworkImage(
                    imageUrl: '${ApiConfig.baseUrl}$url',
                    memCacheWidth: photoDecodeWidth(context, 40),
                    fit: BoxFit.cover,
                    placeholder: (_, _) => _fallback,
                    errorWidget: (_, _, _) => _fallback,
                  ),
          ),
          const SizedBox(width: AppSpace.g4),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nameForLang(lang),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                    height: 19 / 15,
                  ),
                ),
                Text(
                  variant == null ? pieces : '$pieces · $variant',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.caption.copyWith(
                    color: AppColors.ink3,
                    height: 16 / 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g4),
          Text(
            Money.amount(item.discountedTotal),
            maxLines: 1,
            style: AppStyle.body.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.caption.copyWith(color: AppColors.ink2),
          ),
        ),
        const SizedBox(width: AppSpace.g3),
        Text(
          value,
          maxLines: 1,
          style: AppStyle.caption.copyWith(
            color: color ?? AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

/// Сколько ещё должны — число, ради которого весь экран, — и что уже
/// пришло.
class _DueCard extends StatelessWidget {
  const _DueCard({required this.order, required this.payments});

  final PosOrder order;
  final List<Map<String, dynamic>> payments;

  double _sumOf(String type) => payments
      .where((p) => p['type'] == type && p['status'] == 'CAPTURED')
      .fold<double>(
        0,
        (sum, p) => sum + (double.tryParse('${p['amount']}') ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final cash = _sumOf('CASH');
    final card = _sumOf('CARD');

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.paymentDue,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    color: AppColors.ink2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // Число не обрезают: если тесно, оно ужимается целиком.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Money.format(order.amountDue),
                    maxLines: 1,
                    style: AppStyle.amount.copyWith(
                      color: AppColors.ink,
                      height: 60 / 56,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g5),
          // «Уже оплачено» стоит всегда, как на макете: ноль — тоже ответ.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 230),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.payGlassAlreadyPaid,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.label.copyWith(
                    color: AppColors.ink3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  Money.format(order.amountPaid),
                  maxLines: 1,
                  style: AppStyle.sum.copyWith(
                    color: AppColors.ink2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // Какими частями, а не только сколько: 20 наличными и 20
                // картой — другой разговор с гостем, чем 40 картой.
                if (order.amountPaid > 0 && cash > 0 && card > 0)
                  Text(
                    '${l10n.paymentCash} ${Money.amount(cash)} · '
                    '${l10n.paymentCard} ${Money.amount(card)}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: AppStyle.caption.copyWith(
                      color: AppColors.ink3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Способ оплаты — плитка; выбранная чёрная.
class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.glyph,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final GlassIcons glyph;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? AppColors.onSelected
        : (onTap == null ? AppColors.textFaint : AppColors.ink);
    final narrow = GlassLayout.of(context).narrow;
    return Semantics(
      button: true,
      selected: selected ? true : null,
      enabled: onTap != null,
      child: GlassSurface(
        level: selected ? GlassLevel.selected : GlassLevel.glass,
        radius: AppRadius.tile,
        height: 84,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GlassGlyph(glyph, size: 26, color: fg),
            SizedBox(height: narrow ? 4 : 6),
            Text(
              label,
              maxLines: narrow ? 3 : 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: (narrow ? AppStyle.caption : AppStyle.body).copyWith(
                color: fg,
                height: narrow ? 15 / 13 : 17 / 15,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Быстрая сумма под полем: «Всё», «900», «Половина».
class _QuickPill extends StatelessWidget {
  const _QuickPill({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassSurface(
    level: selected ? GlassLevel.selected : GlassLevel.soft,
    radius: AppRadius.pill,
    height: 52,
    onTap: onTap,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: AppStyle.body.copyWith(
            color: selected ? AppColors.onSelected : AppColors.ink,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
      ),
    ),
  );
}

/// Опасное действие — красный текст на светлом, без заливки.
class _DangerButton extends StatelessWidget {
  const _DangerButton({
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final fg = enabled ? AppColors.tintInk : AppColors.textFaint;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GlassSurface(
        level: enabled ? GlassLevel.glass : GlassLevel.soft,
        color: enabled ? AppColors.tint : null,
        radius: AppRadius.tile,
        onTap: enabled ? onPressed : null,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (busy) ...[
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
              ),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppStyle.body.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpace.g5),
    decoration: BoxDecoration(
      color: AppColors.tint,
      borderRadius: BorderRadius.circular(AppRadius.inner),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GlassGlyph.of(
          Icons.error_outline,
          size: 20,
          color: AppColors.tintInk,
        ),
        const SizedBox(width: AppSpace.g3),
        Expanded(
          child: Text(
            message,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.label.copyWith(color: AppColors.tintInk),
          ),
        ),
      ],
    ),
  );
}

/// Часть оплаты: что счёт возьмёт сейчас и сколько останется после.
class _AppliedNote extends StatelessWidget {
  const _AppliedNote({
    required this.applied,
    required this.left,
    required this.appliedLabel,
    required this.leftLabel,
  });

  final double applied;
  final double left;
  final String appliedLabel;
  final String leftLabel;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 22),
    decoration: BoxDecoration(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // Уступают слова, а не цифры.
            Expanded(
              child: Text(
                appliedLabel,
                style: AppStyle.body.copyWith(color: AppColors.ink2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpace.g3),
            Text(
              Money.format(applied),
              maxLines: 1,
              style: AppStyle.sum.copyWith(color: AppColors.ink),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '$leftLabel ${Money.format(left)}',
          style: AppStyle.label.copyWith(color: AppColors.ink3),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
        ),
      ],
    ),
  );
}

class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.amount, required this.label});

  final double amount;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: BoxDecoration(
        color: AppColors.okSoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Text(
            label,
            maxLines: 1,
            style: AppStyle.sum.copyWith(color: AppColors.ok),
          ),
          const SizedBox(width: AppSpace.g5),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  Money.format(amount),
                  maxLines: 1,
                  style: AppStyle.amount.copyWith(
                    fontSize: 38,
                    height: 42 / 38,
                    color: AppColors.ok,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Открывает экран оплаты — один.
///
/// Нажатия, накопившиеся, пока тяжёлая карточка перерисовывалась, приходили
/// в старое дерево, и каждое открывало свой экран поверх предыдущего. Пока
/// поверх карточки уже что-то открыто, её маршрут не верхний — нажатие
/// ничего не делает. Без общего флага: экран, закрытый как угодно, не
/// оставит его поднятым.
Future<void> showPaymentDrawer(
  BuildContext context, {
  required PosOrder order,
}) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await showDsFullScreen<void>(
    context: context,
    builder: (_) => PaymentDrawer(order: order),
  );
}
