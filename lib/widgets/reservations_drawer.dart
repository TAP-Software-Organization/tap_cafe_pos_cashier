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
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// The booking book: what is expected, and what nobody has answered yet.
Future<void> showReservationsDrawer(BuildContext context) {
  return showDsDrawer<void>(
    context: context,
    builder: (_) => const ReservationsDrawer(),
  );
}

/// Книга броней разделом экрана «Заказы», а не шторкой поверх зала: тот же
/// список, те же действия и те же условия, только во всю ширину. «Новая
/// бронь» здесь нет — её держит красная плитка внизу правой колонки
/// ([takeNewBooking]).
class ReservationsPanel extends StatelessWidget {
  const ReservationsPanel({super.key});

  @override
  Widget build(BuildContext context) =>
      const ReservationsDrawer(embedded: true);
}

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
  const ReservationsDrawer({super.key, this.embedded = false});

  /// Не шторка, а раздел: без шапки, крестика и подвала (см.
  /// [ReservationsPanel]).
  final bool embedded;

  @override
  State<ReservationsDrawer> createState() => _ReservationsDrawerState();
}

class _ReservationsDrawerState extends State<ReservationsDrawer> {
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

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (provider.isLoading && bookings.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.s6),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (bookings.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpace.s6,
              horizontal: AppSpace.g3,
            ),
            child: Text(
              l10n.bookingsEmpty,
              style: AppStyle.label.copyWith(
                color: AppColors.ink2,
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        else
          for (final group in _byTable(context, bookings))
            _TableBookings(
              title: group.title,
              bookings: group.bookings,
              // Свёрнутым стол прячет работу, которая ждёт человека:
              // бронь, на которую никто не ответил, и бронь, которой ещё
              // не назначили стол. Такие столы открыты сразу, остальные
              // кассир разворачивает сам.
              startsOpen:
                  group.tableId == null ||
                  group.bookings.any((b) => b.isUnanswered),
              row: (booking) => _BookingRow(
                booking: booking,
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
              ),
            ),
      ],
    );

    if (widget.embedded) {
      // Один лист на экран: книга целиком в стеклянной карточке.
      return GlassCard(
        padding: EdgeInsets.zero,
        clip: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.g5),
          child: body,
        ),
      );
    }

    return DsDrawerSheet(
      title: l10n.reservations,
      subtitle: l10n.reservationsSummary(provider.counts.today),
      onClose: () => Navigator.of(context).pop(),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          DsButton.primary(
            label: l10n.bookingNew,
            icon: Icons.add,
            onPressed: () => takeNewBooking(context),
          ),
        ],
      ),
      child: body,
    );
  }

  /// Брони, разложенные по столам (Расул, 19 дек 2026).
  ///
  /// Стол без броней не показывается вовсе: список столов, из которого
  /// заняты три, — это список, в котором кассир ищет глазами те самые три.
  /// Порядок — как в зале, чтобы столы шли привычной чередой, а не по
  /// алфавиту.
  List<({String? tableId, String title, List<Reservation> bookings})> _byTable(
    BuildContext context,
    List<Reservation> bookings,
  ) {
    final floor = context.read<TablesControlBloc>().state;
    final order = <String, int>{
      for (final (i, table) in floor.tables.indexed) table.id: i,
    };

    final byTable = <String?, List<Reservation>>{};
    for (final booking in bookings) {
      byTable.putIfAbsent(booking.tableId, () => []).add(booking);
    }

    final ids = byTable.keys.toList()
      ..sort((a, b) {
        // Брони без стола — первыми: с ними и работают.
        if (a == null) return -1;
        if (b == null) return 1;
        return (order[a] ?? 1 << 30).compareTo(order[b] ?? 1 << 30);
      });

    final l10n = l10nOf(context);
    return [
      for (final id in ids)
        (
          tableId: id,
          title: id == null
              ? l10n.bookingsNoTable
              : (byTable[id]!.first.tableName ??
                    floor.tables.where((t) => t.id == id).firstOrNull?.name ??
                    l10n.bookingsNoTable),
          // Внутри стола — по времени: вечер читается сверху вниз.
          bookings: byTable[id]!
            ..sort((a, b) => a.reservedFor.compareTo(b.reservedFor)),
        ),
    ];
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
      builder: (context) => SimpleDialog(
        backgroundColor: AppColors.white,
        title: Text(l10nOfRead(context).bookingAssignTable),
        children: [
          for (final table in tables)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, table.id),
              child: Text(
                '${table.name} · ${l10nOfRead(context).seatsCount(table.seats)}',
                style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
              ),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    await _act(() => provider.setTable(booking.id, chosen));
  }
}

/// Стол и его брони под свёрнутой строкой.
///
/// В заголовке — то, за чем кассир сюда и смотрит: сколько броней на столе,
/// на какой час ближайшая, и есть ли среди них неотвеченная. Этого хватает,
/// чтобы не разворачивать половину списка.
class _TableBookings extends StatefulWidget {
  const _TableBookings({
    required this.title,
    required this.bookings,
    required this.row,
    required this.startsOpen,
  });

  final String title;
  final List<Reservation> bookings;
  final Widget Function(Reservation booking) row;
  final bool startsOpen;

  @override
  State<_TableBookings> createState() => _TableBookingsState();
}

class _TableBookingsState extends State<_TableBookings> {
  late bool _open = widget.startsOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final unanswered = widget.bookings.where((b) => b.isUnanswered).length;
    final soonest = widget.bookings
        .map((b) => b.reservedFor)
        .reduce((a, b) => a.isBefore(b) ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            // 44 px под палец: строка стола — это кнопка.
            padding: const EdgeInsets.symmetric(
              vertical: AppSpace.g5,
              horizontal: AppSpace.g3,
            ),
            child: Row(
              children: [
                Icon(
                  _open ? Icons.expand_less : Icons.expand_more,
                  size: 22,
                  color: AppColors.ink2,
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    widget.title,
                    style: AppStyle.body.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Неотвеченная бронь ждёт человека, поэтому она в заголовке
                // и видна со свёрнутого стола.
                if (unanswered > 0) ...[
                  GlassCountBadge(label: '$unanswered'),
                  const SizedBox(width: AppSpace.s2),
                ],
                Text(
                  l10n.bookingsOnTable(widget.bookings.length, _clock(soonest)),
                  style: AppStyle.caption.copyWith(color: AppColors.ink2),
                ),
              ],
            ),
          ),
        ),
        if (_open)
          for (final booking in widget.bookings) widget.row(booking),
        const GlassHair(),
      ],
    );
  }

  static String _clock(DateTime at) {
    final local = at.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}

class _BookingRow extends StatelessWidget {
  const _BookingRow({
    required this.booking,
    required this.onConfirm,
    required this.onDecline,
    required this.onSeat,
    required this.onNoShow,
    required this.onPickTable,
    required this.onPreorder,
  });

  final Reservation booking;
  final VoidCallback onPreorder;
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

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final (label, tone) = _status(context);
    // «18 дек, 14:00 – 20:00»: до какого часа стол держат, видно сразу —
    // иначе зал не знает, когда его можно отдать следующим гостям.
    final ends = booking.reservedFor.add(
      Duration(minutes: booking.durationMinutes),
    );
    final when =
        '${DateFormat('d MMM, HH:mm').format(booking.reservedFor)}'
        ' – ${DateFormat('HH:mm').format(ends)}';

    Widget action(
      String text,
      VoidCallback onPressed, {
      GlassPillTone tone = GlassPillTone.strong,
      IconData? icon,
    }) => GlassPill(
      label: text,
      icon: icon,
      tone: tone,
      height: AppLayout.control,
      horizontalPadding: AppSpace.g6,
      blur: false,
      onPressed: onPressed,
    );

    // Действия брони — те же шесть и при тех же условиях. Справа в строке,
    // как на макете: чёрное — следующий шаг, остальные белые, отказ красным
    // текстом. Не помещаются — переносятся под строку.
    final actions = <Widget>[
      if (booking.isOpen) ...[
        if (booking.isUnanswered)
          action(l10n.bookingConfirm, onConfirm, tone: GlassPillTone.selected),
        // Seating needs somewhere to sit, which is the one thing a
        // booking from outside never arrives with — and an answer
        // first. Seating one nobody had agreed to took the table and
        // started the kitchen, leaving "confirm" still offered on a
        // party already eating.
        if (booking.hasTable && !booking.isUnanswered)
          action(l10n.bookingSeat, onSeat, tone: GlassPillTone.selected),
        // Giving a booking its table and moving it to another are
        // different things to be about to do.
        action(
          booking.hasTable ? l10n.bookingChangeTable : l10n.bookingAssignTable,
          onPickTable,
          icon: Icons.edit_outlined,
        ),
        // Предзаказ берут, пока еда не ушла на кухню: после посадки
        // блюда дописывают в заказ стола.
        if (booking.preorder?.isCooking != true)
          action(
            booking.hasPreorder
                ? l10n.bookingEditPreorder
                : l10n.bookingAddPreorder,
            onPreorder,
          ),
        action(l10n.bookingNoShow, onNoShow),
        action(l10n.bookingDecline, onDecline, tone: GlassPillTone.danger),
      ],
    ];

    final local = booking.reservedFor.toLocal();
    final note = (booking.notes ?? '').trim();

    final time = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            DateFormat('HH:mm').format(local),
            style: AppStyle.total.copyWith(color: AppColors.ink, fontSize: 26),
            maxLines: 1,
          ),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            _sameDay(local, DateTime.now())
                ? l10n.ordersGlassToday.toLowerCase()
                : DateFormat('d MMM').format(local),
            style: AppStyle.caption.copyWith(color: AppColors.ink3),
            maxLines: 1,
          ),
        ),
      ],
    );

    final who = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          booking.customerName,
          style: AppStyle.body.copyWith(color: AppColors.ink),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          booking.customerPhone,
          style: AppStyle.caption.copyWith(color: AppColors.ink2),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final what = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: GlassChip(
                label: booking.tableName ?? l10n.bookingNoTable,
                kind: GlassChipKind.book,
              ),
            ),
            const SizedBox(width: AppSpace.g4),
            Flexible(
              child: Text(
                l10n.bookingGuests(booking.guestsCount),
                style: AppStyle.label.copyWith(color: AppColors.ink),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        // «18 дек, 14:00 – 20:00»: до какого часа стол держат, и то, что
        // гость просил.
        Text(
          [when, if (note.isNotEmpty) note].join(' · '),
          style: AppStyle.caption.copyWith(color: AppColors.ink2),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final status = GlassChip(label: label, kind: tone);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.g5,
        vertical: AppSpace.g6,
      ),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.hair)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 620;
          final preorder = booking.hasPreorder
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpace.g4),
                  child: _PreorderPanel(
                    preorder: booking.preorder!,
                    booking: booking,
                  ),
                )
              : null;
          final buttons = Wrap(
            spacing: AppSpace.g3,
            runSpacing: AppSpace.g3,
            alignment: wide ? WrapAlignment.end : WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [status, ...actions],
          );
          if (!wide) {
            // Узкая шторка: то же самое столбиком.
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 92, child: time),
                    Expanded(child: who),
                  ],
                ),
                const SizedBox(height: AppSpace.g3),
                what,
                ?preorder,
                const SizedBox(height: AppSpace.g4),
                buttons,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  SizedBox(width: 110, child: time),
                  SizedBox(width: 170, child: who),
                  const SizedBox(width: AppSpace.g5),
                  Expanded(flex: 2, child: what),
                  const SizedBox(width: AppSpace.g5),
                  Expanded(flex: 3, child: buttons),
                ],
              ),
              ?preorder,
            ],
          );
        },
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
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

    return AlertDialog(
      backgroundColor: AppColors.white,
      title: Text(l10n.bookingNew, style: AppStyle.h4Semibold),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // No autofocus: on a touch till that would raise the
            // operating system's keyboard over the dialog before the host has
            // read a word of it. They tap the field when they mean to type.
            TextField(
              controller: _name,
              decoration: InputDecoration(labelText: l10n.bookingGuestName),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpace.s3),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: l10n.bookingPhone),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpace.s3),
            TextField(
              controller: _guests,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.bookingGuestsCount),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpace.s3),
            InkWell(
              onTap: _pickWhen,
              child: InputDecorator(
                decoration: InputDecoration(labelText: l10n.bookingWhen),
                child: Text(
                  DateFormat('d MMM, HH:mm').format(_when),
                  style: AppStyle.labelSm.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s3),
            // Два времени в строку: кассир читает бронь одним движением —
            // «с 14:00 до 20:00», — а не собирает её из поля и настройки.
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickUntil,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.bookingUntil,
                        // Крестик только когда есть что снимать: иначе он
                        // обещает действие, которого нет.
                        suffixIcon: _until == null
                            ? null
                            : IconButton(
                                icon: const GlassGlyph.of(
                                  Icons.close,
                                  size: 18,
                                ),
                                tooltip: l10n.bookingClearEnd,
                                onPressed: () => setState(() => _until = null),
                              ),
                      ),
                      child: Text(
                        _until == null
                            ? l10n.bookingUntilAny
                            : DateFormat('HH:mm').format(_until!),
                        style: AppStyle.labelSm.copyWith(
                          color: _until == null
                              ? AppColors.textTertiary
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: Text(
                    tooLong ? l10n.bookingTooLong : _spell(l10n),
                    style: AppStyle.paraXs.copyWith(
                      color: tooLong
                          ? AppColors.textError
                          : AppColors.textTertiary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s3),
            TextField(
              controller: _notes,
              decoration: InputDecoration(labelText: l10n.bookingNotes),
            ),
          ],
        ),
      ),
      actions: [
        DsButton(label: l10n.cancel, onPressed: () => Navigator.pop(context)),
        DsButton.primary(
          label: l10n.bookingNew,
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
    );
  }
}

/// The food that came with the booking.
///
/// Sits on the card rather than a screen away: a table for two with nine
/// dishes behind it is a different answer from a table for two, and the till
/// gives that answer before the kitchen ever hears about it.
class _PreorderPanel extends StatelessWidget {
  const _PreorderPanel({required this.preorder, required this.booking});

  final Preorder preorder;
  final Reservation booking;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final clock = DateFormat('HH:mm');

    // The hour comes from the server, which owns the delay. When it does not
    // name one, the badge says the food is waiting rather than inventing a
    // time it cannot know.
    final (String timing, DsTone tone) = preorder.isCancelled
        ? (l10n.bookingPreorderCancelled, DsTone.error)
        : preorder.isCooking
        ? (
            l10n.bookingPreorderCooking(clock.format(preorder.sentAt!)),
            DsTone.success,
          )
        : booking.preorderDueAt != null
        ? (
            l10n.bookingPreorderWaiting(clock.format(booking.preorderDueAt!)),
            DsTone.warning,
          )
        : (l10n.bookingPreorderHeld, DsTone.warning);

    return Container(
      padding: const EdgeInsets.all(AppSpace.s2),
      decoration: BoxDecoration(
        color: AppColors.backgroundBrandSoft,
        borderRadius: BorderRadius.circular(AppRadius.r8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.bookingPreorder} · №${preorder.publicNumber}',
                  style: AppStyle.paraXs.copyWith(color: AppColors.textBrand),
                ),
              ),
              DsBadge(label: timing, tone: tone),
            ],
          ),
          const SizedBox(height: 4),
          for (final line in preorder.items)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${line.quantity}×',
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line.nameForLang(lang),
                          style: AppStyle.paraXs.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if ((line.note ?? '').trim().isNotEmpty)
                          Text(
                            line.note!.trim(),
                            style: AppStyle.paraXs.copyWith(
                              color: AppColors.textBrand,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    Money.format(line.total),
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              Money.format(preorder.total),
              style: AppStyle.labelSm.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
