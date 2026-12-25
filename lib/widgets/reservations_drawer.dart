import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../providers/language_provider.dart';
import '../providers/reservation_provider.dart';
import '../screens/booking_preorder_screen.dart';
import '../utils/money.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'orders_glass_dialog.dart';

/// The booking book: what is expected, and what nobody has answered yet.
Future<void> showReservationsDrawer(BuildContext context) {
  return showDsDrawer<void>(
    context: context,
    builder: (_) => const ReservationsDrawer(),
  );
}

/// Книга броней разделом экрана «Заказы», а не шторкой поверх зала: те же
/// брони, те же действия и те же условия, только во всю ширину и как на
/// макете GlassBookings — вкладки дней, лупа и красная «Новая бронь» в
/// верхнем ряду, под ними брони строками по времени.
class ReservationsPanel extends StatelessWidget {
  const ReservationsPanel({super.key, this.onNewBooking});

  /// «Новая бронь» верхнего ряда. Null — кнопки нет.
  final VoidCallback? onNewBooking;

  @override
  Widget build(BuildContext context) =>
      ReservationsDrawer(embedded: true, onNewBooking: onNewBooking);
}

/// Формат даты на языке кассы: «25 дек.», а не «25 Dec» в русской кассе.
/// Туркменских названий месяцев в intl нет — там остаётся общий вид.
DateFormat _dateFormat(String pattern) {
  if (LanguageProvider.instance.lang == 'ru') {
    try {
      return DateFormat(pattern, 'ru');
    } catch (_) {
      // Данные языка ещё не загружены — общий вид лучше, чем падение.
    }
  }
  return DateFormat(pattern);
}

/// Слова, которыми кассир называет стол в поиске, на языках кассы.
const _tableWords = ['стол', 'table', 'stol'];

/// Подходит ли бронь под то, что набрали в поиске книги.
///
/// Ищут либо стол, либо гостя — и это разные запросы. «Стол 12» или просто
/// «12» (одна–три цифры — так номер телефона не набирают) ищет по номеру
/// стола и телефоны с «12» внутри не находит. Всё остальное — имя гостя,
/// название стола словами («VIP») или телефон, если набраны одни цифры.
@visibleForTesting
bool bookingMatchesQuery(Reservation booking, String typed) {
  final query = typed.trim().toLowerCase();
  if (query.isEmpty) return true;
  final table = (booking.tableName ?? '').toLowerCase();

  final word = _tableWords.where(query.startsWith).firstOrNull;
  final bareNumber = RegExp(r'^[0-9]{1,3}$').hasMatch(query);
  if (word != null || bareNumber) {
    if (!booking.hasTable && table.isEmpty) return false;
    final rest = bareNumber ? query : query.substring(word!.length).trim();
    // Одно слово «стол» — все брони, у которых стол есть.
    if (rest.isEmpty) return true;
    final number = RegExp(r'^[0-9]+$').hasMatch(rest) ? rest : null;
    // Номер сверяется целиком: «12» — это стол 12, а не 112 и не 120.
    if (number != null) {
      return RegExp(
        r'[0-9]+',
      ).allMatches(table).any((m) => m.group(0) == number);
    }
    return table.contains(rest);
  }

  if (booking.customerName.toLowerCase().contains(query) ||
      table.contains(query)) {
    return true;
  }
  // Телефон — только когда набран телефон: цифры, пробелы, «+», скобки,
  // дефисы. «Аман 12» телефоны с «12» не ищет.
  if (!RegExp(r'^[0-9+()\s-]+$').hasMatch(query)) return false;
  final digits = query.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.isNotEmpty &&
      booking.customerPhone.replaceAll(RegExp(r'[^0-9]'), '').contains(digits);
}

/// Вкладки книги броней. Это взгляды на один загруженный список: бокс
/// отдаёт книгу целиком, и вкладка только выбирает из неё дни.
enum _BookingsTab { today, tomorrow, week, past, all }

/// Кто-то позвонил в кафе: спросить бронь и записать её.
///
/// Одна дверь для шторки и для раздела. Отказ бокса показывается строкой
/// внизу экрана, как и остальные действия с бронью.
Future<void> takeNewBooking(BuildContext context) async {
  final provider = context.read<ReservationProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final draft = await showDialog<_BookingDraft>(
    context: context,
    builder: (_) => const _NewBookingDialog(),
  );
  if (draft == null) return;
  try {
    await provider.take(
      customerName: draft.name,
      customerPhone: draft.phone,
      reservedFor: draft.when,
      durationMinutes: draft.durationMinutes,
      guestsCount: draft.guests,
      notes: draft.notes,
    );
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.toString())));
  }
}

class ReservationsDrawer extends StatefulWidget {
  const ReservationsDrawer({
    super.key,
    this.embedded = false,
    this.onNewBooking,
  });

  /// Не шторка, а раздел: без шапки, крестика и подвала (см.
  /// [ReservationsPanel]).
  final bool embedded;

  /// «Новая бронь» в верхнем ряду раздела.
  final VoidCallback? onNewBooking;

  @override
  State<ReservationsDrawer> createState() => _ReservationsDrawerState();
}

class _ReservationsDrawerState extends State<ReservationsDrawer> {
  _BookingsTab _tab = _BookingsTab.today;
  final TextEditingController _search = TextEditingController();
  bool _searchOpen = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static DateTime _day(DateTime at) => DateTime(at.year, at.month, at.day);

  /// Попадает ли бронь на вкладку. Неделя — от сегодня до воскресенья
  /// включительно; прошедшие — всё, что было до сегодняшнего дня.
  static bool _onTab(Reservation booking, _BookingsTab tab, DateTime now) {
    final today = _day(now);
    final day = _day(booking.reservedFor.toLocal());
    return switch (tab) {
      _BookingsTab.today => day == today,
      _BookingsTab.tomorrow => day == today.add(const Duration(days: 1)),
      _BookingsTab.week =>
        !day.isBefore(today) &&
            day.isBefore(today.add(Duration(days: 8 - today.weekday))),
      _BookingsTab.past => day.isBefore(today),
      _BookingsTab.all => true,
    };
  }

  bool _matches(Reservation booking) =>
      bookingMatchesQuery(booking, _search.text);

  @override
  void initState() {
    super.initState();
    // The card carries counts, not the book itself.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ReservationProvider>().load();
    });
  }

  Future<void> _act(Future<void> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final provider = context.watch<ReservationProvider>();
    final bookings = provider.reservations;

    final now = DateTime.now();
    // Раздел показывает выбранную вкладку; шторка — всю книгу, как раньше.
    final shown = [
      for (final booking in bookings)
        if ((!widget.embedded || _onTab(booking, _tab, now)) &&
            _matches(booking))
          booking,
    ]..sort((a, b) => a.reservedFor.compareTo(b.reservedFor));

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (provider.isLoading && bookings.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.s6),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpace.s6,
              horizontal: AppSpace.g3,
            ),
            child: Text(
              bookings.isEmpty
                  ? l10n.bookingsEmpty
                  : l10n.ordersGlassBookingsNone,
              style: AppStyle.label.copyWith(
                color: AppColors.ink2,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        else
          // Одним списком по времени, как на макете: вечер читается сверху
          // вниз, а стол назван в самой строке.
          for (final (i, booking) in shown.indexed)
            _BookingRow(
              booking: booking,
              hallName: _hallOf(context, booking),
              last: i == shown.length - 1,
              onConfirm: () => _act(() => provider.confirm(booking.id)),
              onDecline: () => _act(() => provider.cancel(booking.id)),
              onSeat: () => _act(() => provider.seat(booking.id)),
              onNoShow: () => _act(() => provider.noShow(booking.id)),
              onPickTable: () => _pickTable(context, booking),
              onPreorder: () => Navigator.of(context).push(
                MaterialPageRoute<bool>(
                  builder: (_) => BookingPreorderScreen(booking: booking),
                ),
              ),
              onViewPreorder: () => showDialog<void>(
                context: context,
                builder: (_) => _PreorderDialog(booking: booking),
              ),
            ),
      ],
    );

    if (widget.embedded) {
      final narrow = GlassLayout.of(context).narrow;
      final onNew = widget.onNewBooking;
      final folded = !_searchOpen && _search.text.isEmpty;
      String count(_BookingsTab tab) =>
          '${bookings.where((b) => _onTab(b, tab, now)).length}';
      String? alert(_BookingsTab tab) {
        // Кружок — про то, чего на открытой вкладке не видно.
        final n = bookings
            .where(
              (b) =>
                  b.isUnanswered &&
                  _onTab(b, tab, now) &&
                  !_onTab(b, _tab, now),
            )
            .length;
        return n > 0 ? '$n' : null;
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: AppLayout.control,
            child: Row(
              children: [
                Expanded(
                  child: GlassTabs<_BookingsTab>(
                    moreLabel: l10n.glassMore,
                    value: _tab,
                    onChanged: (tab) => setState(() => _tab = tab),
                    tabs: [
                      GlassTab(
                        value: _BookingsTab.today,
                        label: l10n.ordersGlassToday,
                        count: count(_BookingsTab.today),
                        alert: alert(_BookingsTab.today),
                      ),
                      GlassTab(
                        value: _BookingsTab.tomorrow,
                        label: l10n.ordersGlassTomorrow,
                        count: count(_BookingsTab.tomorrow),
                        alert: alert(_BookingsTab.tomorrow),
                      ),
                      GlassTab(
                        value: _BookingsTab.week,
                        label: l10n.ordersGlassThisWeek,
                        count: count(_BookingsTab.week),
                        alert: alert(_BookingsTab.week),
                      ),
                      GlassTab(
                        value: _BookingsTab.past,
                        label: l10n.ordersGlassPast,
                      ),
                      // Бронь на следующий месяц не попадает ни в один из
                      // дней выше — здесь книга целиком.
                      // И со счётчиком: подтверждённая бронь без стола на
                      // дату дальше недели иначе не видна нигде — а так
                      // «Все» больше «Этой недели», и за ней идут.
                      GlassTab(
                        value: _BookingsTab.all,
                        label: l10n.all,
                        count: count(_BookingsTab.all),
                        alert: alert(_BookingsTab.all),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.g3),
                if (folded)
                  GlassIconButton(
                    key: const ValueKey('bookings-search-open'),
                    icon: Icons.search,
                    tooltip: l10n.ordersGlassFindBooking,
                    onPressed: () => setState(() => _searchOpen = true),
                  )
                else
                  OrdersGlassSearchField(
                    fieldKey: const ValueKey('bookings-search'),
                    controller: _search,
                    hintText: l10n.ordersGlassFindBooking,
                    width: narrow ? 190 : 240,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    onClose: () => setState(() {
                      _search.clear();
                      _searchOpen = false;
                    }),
                  ),
                if (onNew != null) ...[
                  const SizedBox(width: AppSpace.g3),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: narrow ? 170 : 220),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: GlassPrimaryButton.compact(
                        key: const ValueKey('orders-new-order'),
                        label: l10n.bookingNew,
                        icon: Icons.add,
                        radius: AppRadius.pill,
                        onPressed: onNew,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpace.g4),
          // Один лист на экран: книга целиком в стеклянной карточке.
          Expanded(
            child: GlassCard(
              padding: EdgeInsets.zero,
              clip: true,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.g5),
                child: body,
              ),
            ),
          ),
        ],
      );
    }

    return DsDrawerSheet(
      title: l10n.reservations,
      subtitle: l10n.reservationsSummary(provider.counts.today),
      onClose: () => Navigator.of(context).pop(),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GlassPrimaryButton.compact(
            label: l10n.bookingNew,
            icon: Icons.add,
            radius: AppRadius.pill,
            onPressed: () => takeNewBooking(context),
          ),
        ],
      ),
      child: body,
    );
  }

  /// Зал стола брони — для подписи «Стол 12 · Основной». Null, когда стола
  /// нет или зал ещё не загружен.
  String? _hallOf(BuildContext context, Reservation booking) {
    final id = booking.tableId;
    if (id == null) return null;
    final floor = context.read<TablesControlBloc>().state;
    final table = floor.tables.where((t) => t.id == id).firstOrNull;
    if (table == null) return null;
    return floor.halls.where((h) => h.id == table.hallId).firstOrNull?.name;
  }

  Future<void> _pickTable(BuildContext context, Reservation booking) async {
    final provider = context.read<ReservationProvider>();
    final tables = context
        .read<TablesControlBloc>()
        .state
        .tables
        .where((t) => !t.isJoinedToAnother)
        .toList();

    final chosen = await showDialog<String>(
      context: context,
      builder: (context) {
        final l10n = l10nOfRead(context);
        return OrdersGlassDialog(
          title: l10n.bookingAssignTable,
          width: 420,
          actions: [
            GlassPill(
              label: l10n.cancel,
              expand: true,
              blur: false,
              onPressed: () => Navigator.pop(context),
            ),
          ],
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, table) in tables.indexed) ...[
                if (i > 0) const GlassHair(),
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  onTap: () => Navigator.pop(context, table.id),
                  child: SizedBox(
                    height: AppLayout.control,
                    child: Row(
                      children: [
                        const SizedBox(width: AppSpace.g3),
                        Expanded(
                          child: Text(
                            '${table.name} · ${l10n.seatsCount(table.seats)}',
                            style: AppStyle.body.copyWith(color: AppColors.ink),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const GlassGlyph(
                          GlassIcons.chevR,
                          size: 18,
                          color: AppColors.ink3,
                        ),
                        const SizedBox(width: AppSpace.g3),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
    if (chosen == null) return;
    await _act(() => provider.setTable(booking.id, chosen));
  }
}

/// Что можно сделать с бронью из «Изменить».
enum _BookingMove { table, preorder, viewPreorder, noShow, decline }

/// Что с едой брони по времени: отменена, уже на кухне, уйдёт к такому-то
/// часу или ждёт. Час называет сервер, который владеет задержкой; когда он
/// его не называет, строка говорит «ждёт», а не выдумывает время.
String _preorderTiming(AppLocalizations l10n, Reservation booking) {
  final preorder = booking.preorder!;
  final clock = DateFormat('HH:mm');
  return preorder.isCancelled
      ? l10n.bookingPreorderCancelled
      : preorder.isCooking
      ? l10n.bookingPreorderCooking(clock.format(preorder.sentAt!))
      : booking.preorderDueAt != null
      ? l10n.bookingPreorderWaiting(clock.format(booking.preorderDueAt!))
      : l10n.bookingPreorderHeld;
}

/// Строка брони, как на макете GlassBookings: час, гость, стол с гостями и
/// пояснением, справа — состояние, следующий шаг чёрной кнопкой и
/// «Изменить», за которой остальные действия.
class _BookingRow extends StatelessWidget {
  const _BookingRow({
    required this.booking,
    required this.onConfirm,
    required this.onDecline,
    required this.onSeat,
    required this.onNoShow,
    required this.onPickTable,
    required this.onPreorder,
    required this.onViewPreorder,
    this.hallName,
    this.last = false,
  });

  final Reservation booking;
  final String? hallName;
  final bool last;
  final VoidCallback onPreorder;

  /// Состав предзаказа только для чтения: когда еда уже на кухне или бронь
  /// закончилась, править нечего, а посмотреть, что заказано, нужно.
  final VoidCallback onViewPreorder;
  final VoidCallback onConfirm;
  final VoidCallback onDecline;
  final VoidCallback onSeat;
  final VoidCallback onNoShow;
  final VoidCallback onPickTable;

  (String, GlassChipKind) _status(BuildContext context) {
    final l10n = l10nOf(context);
    return switch (booking.status) {
      'PENDING' => (l10n.bookingStatusPending, GlassChipKind.wait),
      'CONFIRMED' => (l10n.bookingStatusConfirmed, GlassChipKind.book),
      'SEATED' => (l10n.bookingStatusSeated, GlassChipKind.ok),
      'COMPLETED' => (l10n.bookingStatusCompleted, GlassChipKind.soft),
      'NO_SHOW' => (l10n.bookingStatusNoShow, GlassChipKind.tint),
      _ => (l10n.bookingStatusCancelled, GlassChipKind.soft),
    };
  }

  /// Что с едой брони: одной строкой вместо прежней панели с блюдами. Сами
  /// блюда — на экране предзаказа («Изменить» → предзаказ).
  String _preorderLine(AppLocalizations l10n) {
    final preorder = booking.preorder;
    if (!booking.hasPreorder || preorder == null) {
      return l10n.ordersGlassNoPreorder;
    }
    final timing = _preorderTiming(l10n, booking);
    return '${l10n.ordersGlassPreorderFor(Money.format(preorder.total))}'
        ' · ${timing.toLowerCase()}';
  }

  /// «Изменить»: стол, предзаказ, «не пришли», отказ — те же действия и при
  /// тех же условиях, что стояли кнопками в строке.
  Future<void> _openMenu(BuildContext context) async {
    final l10n = l10nOfRead(context);
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlay);

    PopupMenuItem<_BookingMove> item(
      _BookingMove move,
      String label,
      GlassIcons icon, {
      bool danger = false,
    }) {
      final color = danger ? AppColors.tintInk : AppColors.ink;
      return PopupMenuItem<_BookingMove>(
        key: ValueKey('booking-move-${move.name}'),
        value: move,
        height: AppLayout.control,
        child: Row(
          children: [
            GlassGlyph(icon, size: 20, color: color),
            const SizedBox(width: AppSpace.g5),
            Flexible(
              child: Text(
                label,
                style: AppStyle.body.copyWith(color: color),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    final picked = await showMenu<_BookingMove>(
      context: context,
      // Шире обычного меню: «Изменить предзаказ» со значком в 280 px не
      // входит и вылезало за край.
      constraints: const BoxConstraints(minWidth: 240, maxWidth: 360),
      color: AppColors.solid,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      position: RelativeRect.fromRect(
        Rect.fromLTWH(
          origin.dx,
          origin.dy + box.size.height + 6,
          box.size.width,
          0,
        ),
        Offset.zero & overlay.size,
      ),
      items: [
        // Giving a booking its table and moving it to another are
        // different things to be about to do.
        item(
          _BookingMove.table,
          booking.hasTable ? l10n.bookingChangeTable : l10n.bookingAssignTable,
          GlassIcons.tables,
        ),
        // Предзаказ берут, пока еда не ушла на кухню: после посадки
        // блюда дописывают в заказ стола.
        if (booking.preorder?.isCooking != true)
          item(
            _BookingMove.preorder,
            booking.hasPreorder
                ? l10n.bookingEditPreorder
                : l10n.bookingAddPreorder,
            GlassIcons.receipt,
          )
        // Ушла на кухню — править поздно, но состав по-прежнему смотрят
        // отсюда: гость звонит и спрашивает, что он заказал.
        else if (booking.hasPreorder)
          item(
            _BookingMove.viewPreorder,
            l10n.ordersGlassPreorder,
            GlassIcons.receipt,
          ),
        item(_BookingMove.noShow, l10n.bookingNoShow, GlassIcons.clock),
        item(
          _BookingMove.decline,
          l10n.bookingDecline,
          GlassIcons.x,
          danger: true,
        ),
      ],
    );
    switch (picked) {
      case _BookingMove.table:
        onPickTable();
      case _BookingMove.preorder:
        onPreorder();
      case _BookingMove.viewPreorder:
        onViewPreorder();
      case _BookingMove.noShow:
        onNoShow();
      case _BookingMove.decline:
        onDecline();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final (label, tone) = _status(context);
    // «14:00 – 20:00»: до какого часа стол держат, видно сразу — иначе зал
    // не знает, когда его можно отдать следующим гостям.
    final local = booking.reservedFor.toLocal();
    final ends = local.add(Duration(minutes: booking.durationMinutes));
    final range =
        '${DateFormat('HH:mm').format(local)} – ${DateFormat('HH:mm').format(ends)}';
    final note = (booking.notes ?? '').trim();
    final table = booking.tableName;

    // Следующий шаг — чёрной кнопкой. Seating needs somewhere to sit, which
    // is the one thing a booking from outside never arrives with — and an
    // answer first. Seating one nobody had agreed to took the table and
    // started the kitchen, leaving "confirm" still offered on a party
    // already eating.
    final Widget? next = !booking.isOpen
        ? null
        : booking.isUnanswered
        ? GlassPill(
            key: const ValueKey('booking-confirm'),
            label: l10n.bookingConfirm,
            tone: GlassPillTone.selected,
            horizontalPadding: AppSpace.g6,
            blur: false,
            onPressed: onConfirm,
          )
        : booking.hasTable
        ? GlassPill(
            key: const ValueKey('booking-seat'),
            label: l10n.bookingSeat,
            tone: GlassPillTone.selected,
            horizontalPadding: AppSpace.g6,
            blur: false,
            onPressed: onSeat,
          )
        : null;

    final time = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            DateFormat('HH:mm').format(local),
            style: AppStyle.total.copyWith(
              color: AppColors.ink,
              fontSize: 26,
              height: 30 / 26,
            ),
            maxLines: 1,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _sameDay(local, DateTime.now())
                ? l10n.ordersGlassToday.toLowerCase()
                : _dateFormat('d MMM').format(local),
            style: AppStyle.caption.copyWith(color: AppColors.ink3),
            maxLines: 1,
          ),
        ),
      ],
    );

    final who = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          booking.customerName,
          style: AppStyle.body.copyWith(
            color: AppColors.ink,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          booking.customerPhone,
          style: AppStyle.caption.copyWith(color: AppColors.ink3),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final what = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: GlassChip(
                label: table == null
                    ? l10n.bookingNoTable
                    : [table, ?hallName].join(' · '),
                kind: GlassChipKind.book,
              ),
            ),
            const SizedBox(width: AppSpace.g4),
            Flexible(
              child: Text(
                l10n.bookingGuests(booking.guestsCount),
                style: AppStyle.label.copyWith(color: AppColors.ink2),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          [range, _preorderLine(l10n), if (note.isNotEmpty) note].join(' · '),
          style: AppStyle.caption.copyWith(color: AppColors.ink3),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final actions = <Widget>[
      GlassChip(label: label, kind: tone),
      ?next,
      if (booking.isOpen)
        Builder(
          builder: (context) => GlassPill(
            key: const ValueKey('booking-change'),
            label: l10n.ordersGlassBookingChange,
            icon: Icons.edit_outlined,
            horizontalPadding: AppSpace.g6,
            blur: false,
            onPressed: () => _openMenu(context),
          ),
        )
      // Бронь закончилась, «Изменить» у неё нет — а что было заказано
      // заранее, раньше читалось прямо в строке.
      else if (booking.hasPreorder)
        GlassPill(
          key: const ValueKey('booking-preorder-view'),
          label: l10n.ordersGlassPreorder,
          icon: Icons.receipt_long,
          horizontalPadding: AppSpace.g6,
          blur: false,
          onPressed: onViewPreorder,
        ),
    ];

    return Container(
      constraints: const BoxConstraints(minHeight: 102),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.g3),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.hair)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          // Шторка и узкий экран: действия встают своим рядом под строкой.
          final beside = box.maxWidth >= 820;
          final compact = box.maxWidth < 560;
          final buttons = Wrap(
            spacing: AppSpace.g4,
            runSpacing: AppSpace.g3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: actions,
          );
          final main = Row(
            children: [
              SizedBox(width: compact ? 76 : 92, child: time),
              if (compact)
                Expanded(child: who)
              else ...[
                SizedBox(width: 170, child: who),
                const SizedBox(width: 18),
                Expanded(flex: 2, child: what),
              ],
              // Действия занимают столько, сколько им нужно, — остальное
              // достаётся столу и предзаказу, иначе «Предзаказ на 191.00 m ·
              // на кухне с 20:45» обрезался рядом с пустым местом. На тесной
              // строке действия ужимаются целиком, а не выпадают за край.
              if (beside) ...[
                const SizedBox(width: 16),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (i, action) in actions.indexed) ...[
                          if (i > 0) const SizedBox(width: AppSpace.g4),
                          action,
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );
          if (beside) return SizedBox(height: 102, child: main);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.g6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                main,
                if (compact) ...[const SizedBox(height: AppSpace.g3), what],
                const SizedBox(height: AppSpace.g4),
                buttons,
              ],
            ),
          );
        },
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Состав предзаказа брони — только посмотреть: блюда, пометки гостя, суммы.
class _PreorderDialog extends StatelessWidget {
  const _PreorderDialog({required this.booking});

  final Reservation booking;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final preorder = booking.preorder!;
    return OrdersGlassDialog(
      key: const ValueKey('booking-preorder-dialog'),
      title: '${l10n.ordersGlassPreorder} · № ${preorder.publicNumber}',
      subtitle: '${booking.customerName} · ${_preorderTiming(l10n, booking)}',
      width: 460,
      actions: [
        GlassPill(
          key: const ValueKey('booking-preorder-close'),
          label: l10n.close,
          expand: true,
          blur: false,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, line) in preorder.items.indexed) ...[
            if (i > 0) const GlassHair(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.g3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      '${line.quantity} ×',
                      style: AppStyle.label.copyWith(
                        color: AppColors.ink2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          line.nameForLang(lang),
                          style: AppStyle.label.copyWith(color: AppColors.ink),
                        ),
                        if ((line.note ?? '').trim().isNotEmpty)
                          Text(
                            line.note!.trim(),
                            style: AppStyle.caption.copyWith(
                              color: AppColors.ink3,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.g4),
                  Text(
                    Money.format(line.total),
                    maxLines: 1,
                    softWrap: false,
                    style: AppStyle.label.copyWith(
                      color: AppColors.ink2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const GlassHair(),
          const SizedBox(height: AppSpace.g4),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.total,
                  style: AppStyle.body.copyWith(color: AppColors.ink),
                ),
              ),
              Text(
                Money.format(preorder.total),
                maxLines: 1,
                softWrap: false,
                style: AppStyle.sum.copyWith(color: AppColors.ink),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Сколько стол держат, когда конца брони не назвали: полтора часа, обычная
/// посадка. Столько же ставит бокс, и по стольку же считают стол свободным
/// кабинет кафе и гостевой сайт — иначе для зала стол свободен, а для гостя
/// занят (Расул, 19 дек 2026).
const int defaultBookingMinutes = 90;

/// Предел брони в боксе: дольше он её не примет.
const int maxBookingMinutes = 720;

class _BookingDraft {
  const _BookingDraft({
    required this.name,
    required this.phone,
    required this.when,
    required this.until,
    required this.guests,
    this.notes,
  });

  final String name;
  final String phone;
  final DateTime when;

  /// До какого часа стол держат, или null — «пусть сидят сколько хотят»
  /// (Расул, 19 дек 2026). Бокс хранит длительность в минутах, но кассир
  /// думает часами: «с двух до восьми», а не «на триста шестьдесят минут».
  final DateTime? until;

  final int guests;
  final String? notes;

  /// Null — конца не назвали: пусть бокс ставит своё, и стол освободится
  /// через полтора часа. Передавать это число самим незачем — так одно
  /// правило живёт в одном месте.
  int? get durationMinutes => until?.difference(when).inMinutes;
}

/// Someone rang the cafe.
class _NewBookingDialog extends StatefulWidget {
  const _NewBookingDialog();

  @override
  State<_NewBookingDialog> createState() => _NewBookingDialogState();
}

class _NewBookingDialogState extends State<_NewBookingDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController(text: '+993');
  final _guests = TextEditingController(text: '2');
  final _notes = TextEditingController();

  /// Tonight, on the hour, is what most bookings are.
  DateTime _when = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
    DateTime.now().hour + 1,
  );

  /// До какого часа, или null — кассир конца не назвал, и стол держат,
  /// сколько гость просидит. Так и заводят большинство броней: час ухода
  /// гость обычно не знает сам.
  DateTime? _until;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _guests.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickWhen() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
    );
    if (time == null) return;
    setState(() {
      final was = _until?.difference(_when);
      _when = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      // Начало переехало — конец едет за ним, сохраняя длительность: иначе
      // перенос брони с вечера на утро оставил бы конец во вчера. Конца нет —
      // и двигать нечего.
      _until = was == null ? null : _when.add(was);
    });
  }

  Future<void> _pickUntil() async {
    final time = await showTimePicker(
      context: context,
      // Пока конца нет, часы открываются на полутора часах от начала: это
      // обычная посадка, и кассиру остаётся подкрутить, а не набирать с нуля.
      initialTime: TimeOfDay.fromDateTime(
        _until ?? _when.add(const Duration(minutes: 90)),
      ),
    );
    if (time == null) return;
    setState(() {
      var end = DateTime(
        _when.year,
        _when.month,
        _when.day,
        time.hour,
        time.minute,
      );
      // «С 23:00 до 01:00» — это ночь, а не бронь задом наперёд: час раньше
      // начала значит следующий день.
      if (!end.isAfter(_when)) end = end.add(const Duration(days: 1));
      _until = end;
    });
  }

  /// «6 ч» или «1 ч 30 мин» — рядом с часами, чтобы кассир видел, на сколько
  /// держит стол, не считая в уме.
  String _spell(AppLocalizations l10n) {
    final end = _until;
    // Конца нет — говорим, когда стол снова свободен: кассир должен знать
    // правило, по которому зал отдаст этот стол следующим гостям.
    if (end == null) {
      final free = _when.add(const Duration(minutes: defaultBookingMinutes));
      return l10n.bookingFreeFrom(DateFormat('HH:mm').format(free));
    }
    final total = end.difference(_when).inMinutes;
    final hours = total ~/ 60;
    final minutes = total % 60;
    if (hours == 0) return l10n.bookingLastsMinutes(minutes);
    if (minutes == 0) return l10n.bookingLastsHours(hours);
    return '${l10n.bookingLastsHours(hours)} ${l10n.bookingLastsMinutes(minutes)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final guests = int.tryParse(_guests.text.trim()) ?? 0;
    final minutes =
        _until?.difference(_when).inMinutes ?? defaultBookingMinutes;
    // Двенадцать часов — предел бокса. Показываем это заранее: кассир,
    // собравший бронь «с полудня до двух ночи», иначе упёрся бы в отказ
    // сервера уже после того, как всё набрал.
    final tooLong = minutes > maxBookingMinutes;
    final ready =
        _name.text.trim().isNotEmpty &&
        _phone.text.trim().length > 4 &&
        guests > 0 &&
        minutes >= 15 &&
        !tooLong;

    final gap = const SizedBox(height: AppSpace.g3);
    return OrdersGlassDialog(
      title: l10n.bookingNew,
      width: 460,
      actions: [
        GlassPill(
          label: l10n.cancel,
          expand: true,
          blur: false,
          onPressed: () => Navigator.pop(context),
        ),
        GlassPrimaryButton(
          key: const ValueKey('booking-new-save'),
          label: l10n.bookingNew,
          height: AppLayout.control,
          onPressed: ready
              ? () => Navigator.pop(
                  context,
                  _BookingDraft(
                    until: _until,
                    name: _name.text.trim(),
                    phone: _phone.text.trim(),
                    when: _when,
                    guests: guests,
                    notes: _notes.text.trim().isEmpty
                        ? null
                        : _notes.text.trim(),
                  ),
                )
              : null,
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // No autofocus: on a touch till that would raise the
          // operating system's keyboard over the dialog before the host has
          // read a word of it. They tap the field when they mean to type.
          TextField(
            controller: _name,
            style: ordersGlassInputText,
            decoration: ordersGlassInput(label: l10n.bookingGuestName),
            onChanged: (_) => setState(() {}),
          ),
          gap,
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  style: ordersGlassInputText,
                  decoration: ordersGlassInput(label: l10n.bookingPhone),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: AppSpace.g3),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _guests,
                  keyboardType: TextInputType.number,
                  style: ordersGlassInputText,
                  decoration: ordersGlassInput(label: l10n.bookingGuestsCount),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          gap,
          // Начало и конец друг под другом: кассир читает бронь одним
          // движением — «с 14:00 до 20:00».
          GlassInfoRow(
            key: const ValueKey('booking-when'),
            icon: Icons.event_outlined,
            title: _dateFormat('d MMM, HH:mm').format(_when),
            subtitle: l10n.bookingWhen,
            onTap: _pickWhen,
          ),
          const SizedBox(height: AppSpace.g2),
          GlassInfoRow(
            key: const ValueKey('booking-until'),
            icon: Icons.schedule,
            title: _until == null
                ? l10n.bookingUntilAny
                : DateFormat('HH:mm').format(_until!),
            subtitle: l10n.bookingUntil,
            onTap: _pickUntil,
            // Крестик только когда есть что снимать: иначе он обещает
            // действие, которого нет.
            trailing: _until == null
                ? null
                : IconButton(
                    tooltip: l10n.bookingClearEnd,
                    constraints: const BoxConstraints.tightFor(
                      width: AppLayout.touchMin,
                      height: AppLayout.touchMin,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const GlassGlyph.of(
                      Icons.close,
                      size: 18,
                      color: AppColors.ink2,
                    ),
                    onPressed: () => setState(() => _until = null),
                  ),
          ),
          const SizedBox(height: AppSpace.g2),
          Text(
            tooLong ? l10n.bookingTooLong : _spell(l10n),
            style: AppStyle.caption.copyWith(
              color: tooLong ? AppColors.tintInk : AppColors.ink3,
            ),
          ),
          gap,
          TextField(
            controller: _notes,
            style: ordersGlassInputText,
            decoration: ordersGlassInput(label: l10n.bookingNotes),
          ),
        ],
      ),
    );
  }
}
