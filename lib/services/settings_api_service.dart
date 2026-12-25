import 'package:dio/dio.dart';

import '../models/pos_order.dart' show parseApiDecimal;
import '../models/printer_status.dart';
import '../utils/snapshot_name.dart';
import 'auth_service.dart';

/// Branch-level knobs the manager owns. The service charge was already wired
/// into every total on the backend and had no way to be set — this is it.
/// How loud a block of the bill is.
///
/// Three, because `GS ! n` on a thermal printer gives three: normal, double
/// height, double both ways. There is no "14pt" to offer.
enum ReceiptSize {
  normal('NORMAL'),
  tall('TALL'),
  big('BIG');

  const ReceiptSize(this.wire);

  final String wire;

  static ReceiptSize fromWire(Object? value) {
    for (final size in ReceiptSize.values) {
      if (size.wire == value) return size;
    }
    return ReceiptSize.normal;
  }
}

/// A block of the bill that can be styled on its own.
///
/// The same list the backend's receipt builder keeps, and the wire names are
/// its names — these are what the preview tags each line with, and what the
/// design screen sends back when a manager changes one.
enum ReceiptElement {
  cafeName('name'),
  slogan('slogan'),
  address('address'),
  phone('phone'),
  sloganBottom('sloganBottom'),
  addressBottom('addressBottom'),
  phoneBottom('phoneBottom'),
  order('order'),
  stamp('stamp'),
  tableHeader('tableHeader'),
  items('items'),
  summary('summary'),
  total('total'),
  qrCaption('qrCaption'),
  footer('footer');

  const ReceiptElement(this.wire);

  final String wire;

  /// Whether this block's size is the branch's to choose.
  ///
  /// The four inside the framed table are not: double width halves the
  /// columns and double height stretches `│` past the rules above and below,
  /// either way leaving a box that does not meet at its corners. The backend
  /// ignores a size sent for these; the screen does not offer one.
  bool get sizeIsFree => !const {
    ReceiptElement.tableHeader,
    ReceiptElement.items,
    ReceiptElement.summary,
    ReceiptElement.total,
  }.contains(this);

  /// The words this block prints, for the three that print words a manager
  /// types. Both halves of a pair read the same field: a cafe has one
  /// address, and a second copy of it is a way to end up with two.
  bool get isMovable => const {
    ReceiptElement.slogan,
    ReceiptElement.address,
    ReceiptElement.phone,
    ReceiptElement.sloganBottom,
    ReceiptElement.addressBottom,
    ReceiptElement.phoneBottom,
  }.contains(this);

  static ReceiptElement? fromWire(Object? value) {
    for (final element in ReceiptElement.values) {
      if (element.wire == value) return element;
    }
    return null;
  }
}

/// What one block of the bill wears, where the branch has said.
///
/// Both settings are nullable and both are sent separately, so a manager who
/// turns the weight off the total does not also freeze today's default size
/// into that branch. What is not set here is whatever the receipt decides,
/// now and after the receipt changes.
class ReceiptStyle {
  const ReceiptStyle({this.bold, this.size});

  final bool? bold;
  final ReceiptSize? size;

  bool get isEmpty => bold == null && size == null;

  ReceiptStyle copyWith({bool? bold, ReceiptSize? size}) =>
      ReceiptStyle(bold: bold ?? this.bold, size: size ?? this.size);

  Map<String, Object?> toJson() => {
    if (bold != null) 'bold': bold,
    if (size != null) 'size': size!.wire,
  };

  @override
  bool operator ==(Object other) =>
      other is ReceiptStyle && other.bold == bold && other.size == size;

  @override
  int get hashCode => Object.hash(bold, size);
}

/// Per-block styling, as it travels to and from the backend.
///
/// A block that is absent keeps the receipt's own default, which is why this
/// is a sparse map rather than a full one: the console does not need to know
/// what the stock bill looks like, and cannot freeze today's defaults into a
/// branch that never asked to change them.
typedef ReceiptStyles = Map<ReceiptElement, ReceiptStyle>;

/// Which movable blocks print. Sparse, like the styling: a block that is
/// absent prints where the receipt has always printed it — the slogan, the
/// address and the phone under the cafe name, and nothing above the
/// sign-off.
typedef ReceiptPlacement = Map<ReceiptElement, bool>;

const _placementDefaults = <ReceiptElement, bool>{
  ReceiptElement.slogan: true,
  ReceiptElement.address: true,
  ReceiptElement.phone: true,
  ReceiptElement.sloganBottom: false,
  ReceiptElement.addressBottom: false,
  ReceiptElement.phoneBottom: false,
};

/// Whether this block prints, once the branch's choice is laid over the
/// default. Anything that does not move always prints.
bool receiptPrints(ReceiptPlacement placement, ReceiptElement element) =>
    placement[element] ?? _placementDefaults[element] ?? true;

ReceiptPlacement receiptPlacementFromJson(Object? value) {
  final result = <ReceiptElement, bool>{};
  if (value is! Map) return result;
  for (final entry in value.entries) {
    final element = ReceiptElement.fromWire(entry.key);
    if (element == null || entry.value is! bool) continue;
    result[element] = entry.value as bool;
  }
  return result;
}

Map<String, Object?> receiptPlacementToJson(ReceiptPlacement placement) => {
  for (final entry in placement.entries) entry.key.wire: entry.value,
};

ReceiptStyles receiptStylesFromJson(Object? value) {
  final result = <ReceiptElement, ReceiptStyle>{};
  if (value is! Map) return result;
  for (final entry in value.entries) {
    final element = ReceiptElement.fromWire(entry.key);
    final style = entry.value;
    if (element == null || style is! Map) continue;
    result[element] = ReceiptStyle(
      bold: style['bold'] as bool?,
      size: style['size'] == null ? null : ReceiptSize.fromWire(style['size']),
    );
  }
  return result;
}

Map<String, Object?> receiptStylesToJson(ReceiptStyles styles) => {
  for (final entry in styles.entries) entry.key.wire: entry.value.toJson(),
};

/// A date that breaks the weekly pattern: a holiday closure, or a short day.
class SpecialDay {
  const SpecialDay({
    required this.date,
    required this.closed,
    this.opensAt,
    this.closesAt,
    this.note,
  });

  /// "YYYY-MM-DD" in the branch's own calendar.
  final String date;
  final bool closed;
  final String? opensAt;
  final String? closesAt;
  final String? note;

  factory SpecialDay.fromJson(Map<String, dynamic> json) => SpecialDay(
    date: json['date'] as String? ?? '',
    closed: json['closed'] as bool? ?? true,
    opensAt: json['opensAt'] as String?,
    closesAt: json['closesAt'] as String?,
    note: json['note'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'date': date,
    'closed': closed,
    if (!closed) 'opensAt': opensAt,
    if (!closed) 'closesAt': closesAt,
    if (note != null && note!.isNotEmpty) 'note': note,
  };
}

/// One range of one weekday. A day may hold several — a lunch break — and a
/// range whose close is not after its open runs past midnight.
class BranchHoursRow {
  const BranchHoursRow({
    required this.weekday,
    required this.opensAt,
    required this.closesAt,
    this.isClosed = false,
  });

  final int weekday;
  final String opensAt;
  final String closesAt;
  final bool isClosed;

  factory BranchHoursRow.fromJson(Map<String, dynamic> json) => BranchHoursRow(
    weekday: (json['weekday'] as num?)?.toInt() ?? 0,
    opensAt: json['opensAt'] as String? ?? '00:00',
    closesAt: json['closesAt'] as String? ?? '00:00',
    isClosed: json['isClosed'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'weekday': weekday,
    'opensAt': opensAt,
    'closesAt': closesAt,
    'isClosed': isClosed,
  };

  BranchHoursRow copyWith({
    String? opensAt,
    String? closesAt,
    bool? isClosed,
  }) => BranchHoursRow(
    weekday: weekday,
    opensAt: opensAt ?? this.opensAt,
    closesAt: closesAt ?? this.closesAt,
    isClosed: isClosed ?? this.isClosed,
  );
}

/// The week, and whether the doors are open as the server sees it right now.
class OpeningHours {
  const OpeningHours({
    required this.hours,
    required this.isOpen,
    this.opensAt,
    this.closesAt,
  });

  final List<BranchHoursRow> hours;
  final bool isOpen;

  /// When it next opens, while shut; when it closes, while open.
  final String? opensAt;
  final String? closesAt;

  factory OpeningHours.fromJson(Map<String, dynamic> json) => OpeningHours(
    hours: ((json['hours'] as List<dynamic>?) ?? const [])
        .map(
          (e) => BranchHoursRow.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList(),
    isOpen: json['isOpen'] as bool? ?? true,
    opensAt: json['opensAt'] as String?,
    closesAt: json['closesAt'] as String?,
  );
}

class BranchSettings {
  const BranchSettings({
    required this.serviceTaxPercent,
    required this.maxOrderDiscountPercent,
    this.bookingFee = 0,
    this.menuPasswordSet = false,
    this.receiptPrinterIp,
    required this.receiptPrinterPort,
    this.receiptPrinterLanguage = 'en',
    this.receiptPaperWidth,
    this.receiptPrinterModel,
    this.receiptSlogan,
    this.receiptAddress,
    this.receiptPhone,
    this.receiptFooter,
    this.receiptStyles = const {},
    this.receiptPlacement = const {},
    this.receiptShowLogo = true,
    this.receiptShowQr = true,
    this.deliveryFee = 0,
    this.minOrder = 0,
    this.freeDeliveryFrom,
    this.deliveryEtaMin,
    this.deliveryEtaMax,
    this.deliveryRadiusKm,
    this.courierFee,
    this.deliveryFeeToCafe,
    this.dineInEnabled = true,
    this.deliveryEnabled = false,
    this.takeawayEnabled = true,
    this.ordersPausedUntil,
    this.acceptsReservations = true,
    this.allowsPreorder = true,
    this.bookingSlotMinutes = 30,
    this.bookingHorizonDays = 90,
    this.tableHoldMinutes = 15,
    this.lastSeatingMinutes = 30,
    this.specialDays = const [],
    this.stockEnabled = false,
    this.sellsTableTime = false,
    this.kitchenCancelMinutes,
    this.waiterCanCancelAccepted,
    this.delayPercent,
  });

  /// Added on top of the order, after any discount: 200 at 10% is charged 220.
  final double serviceTaxPercent;
  final int maxOrderDiscountPercent;

  /// What holding a table costs the guest, charged once per booking. 0 is off.
  final double bookingFee;

  /// Whether a password has been set for the menu tablets. Never the password
  /// itself, and never its hash: a hash on the wire is a hash on a tablet,
  /// and those are handed to guests.
  final bool menuPasswordSet;
  final String? receiptPrinterIp;
  final int receiptPrinterPort;

  /// What the guest's bill prints in — the counter's language, which need not
  /// be whatever the console is set to.
  final String receiptPrinterLanguage;

  /// The receipt printer's paper, in mm: 80 or 58. Null when the box
  /// predates the choice — then it is not offered, and never sent.
  final int? receiptPaperWidth;

  /// The receipt printer's make: 'xprinter' or 'zywell'. Null when the box
  /// predates the choice — then it is not offered, and never sent.
  final String? receiptPrinterModel;

  /// What the branch prints around the order: a line under its name, where
  /// to find it, and the last words before the cut. Null means that block
  /// does not print at all.
  final String? receiptSlogan;
  final String? receiptAddress;
  final String? receiptPhone;
  final String? receiptFooter;

  /// Per-block weight and size. Empty means the branch has never changed
  /// any of it and the bill prints its stock look.
  final ReceiptStyles receiptStyles;

  /// Where the branch put its slogan, address and phone. Empty means it has
  /// never moved any of them.
  final ReceiptPlacement receiptPlacement;
  final bool receiptShowLogo;
  final bool receiptShowQr;

  /// What delivery costs before the free-delivery line. The order used to
  /// carry its own figure, so the same trip cost whatever was typed.
  final double deliveryFee;
  final double minOrder;

  /// Null means the branch never gives delivery away — which is not the same
  /// as a line of zero, and that would make every delivery free.
  final double? freeDeliveryFrom;
  final int? deliveryEtaMin;
  final int? deliveryEtaMax;
  final double? deliveryRadiusKm;
  final double? courierFee;

  /// Кому идёт плата за доставку: true — ресторану (он сам платит курьерам
  /// зарплату), false — курьерам. Null — бокс старше 1.1.38 этого не знает.
  final bool? deliveryFeeToCafe;

  /// Which orders the branch takes. These guard the guest's side — the
  /// tablets and the website — not the till.
  final bool dineInEnabled;
  final bool deliveryEnabled;
  final bool takeawayEnabled;

  /// A moment, not a switch: it lifts itself, so nobody has to remember to
  /// turn ordering back on. Null once it has passed.
  final DateTime? ordersPausedUntil;

  final bool acceptsReservations;
  final bool allowsPreorder;
  final int bookingSlotMinutes;
  final int bookingHorizonDays;
  final int tableHoldMinutes;
  final int lastSeatingMinutes;

  /// Holidays and short days, already cleaned by the server.
  final List<SpecialDay> specialDays;

  /// Ведёт ли филиал склад. Включает и выключает его платформа; касса этим
  /// полем решает, требовать ли у нового блюда техкарту.
  ///
  /// Ложь по умолчанию и у бокса, который поля ещё не отдаёт: правило
  /// техкарт тогда остаётся за боксом целиком — он откажет сам и скажет,
  /// почему, а экран не станет запрещать то, что на деле разрешено.
  final bool stockEnabled;

  /// Продаёт ли филиал время столов: бильярд, PlayStation, переговорная.
  /// Ставит платформа — кафе себе это не включает. Ложь по умолчанию и у
  /// бокса, который поля ещё не отдаёт: касса тогда ведёт себя как кафе без
  /// бильярда, а бокс откажет сам, если кто-то попробует иначе.
  final bool sellsTableTime;

  /// Сколько минут после отправки на кухню касса ещё отменяет заказ сама;
  /// дальше — только администратор филиала. Null у бокса, который этого
  /// правила не знает: тогда настройку не показываем и не шлём.
  final int? kitchenCancelMinutes;

  /// Может ли официант сам снять блюдо, которое уже принял; ложь — только
  /// касса и администратор. Null у бокса, который этого правила не знает:
  /// тогда настройку не показываем и не шлём.
  final bool? waiterCanCancelAccepted;

  /// «Не успеваем на N%» (карточка #170), 0–300: гость видит время блюд,
  /// готовки и доставки ×(1 + N/100), вверх до 5 минут. Касса и кухня
  /// видят время как есть. Null — бокс поля ещё не знает: тогда его не
  /// показывают и не шлют.
  final int? delayPercent;

  factory BranchSettings.fromJson(Map<String, dynamic> json) => BranchSettings(
    serviceTaxPercent: (json['serviceTaxPercent'] as num?)?.toDouble() ?? 0,
    maxOrderDiscountPercent:
        (json['maxOrderDiscountPercent'] as num?)?.toInt() ?? 100,
    bookingFee: parseApiDecimal(json['bookingFee']),
    menuPasswordSet: json['menuPasswordSet'] as bool? ?? false,
    receiptPrinterIp: json['receiptPrinterIp'] as String?,
    receiptPrinterPort: (json['receiptPrinterPort'] as num?)?.toInt() ?? 9100,
    receiptPrinterLanguage: (json['receiptPrinterLanguage'] as String?) ?? 'en',
    receiptPaperWidth: (json['receiptPaperWidth'] as num?)?.toInt(),
    receiptPrinterModel: json['receiptPrinterModel'] as String?,
    receiptSlogan: json['receiptSlogan'] as String?,
    receiptAddress: json['receiptAddress'] as String?,
    receiptPhone: json['receiptPhone'] as String?,
    receiptFooter: json['receiptFooter'] as String?,
    receiptStyles: receiptStylesFromJson(json['receiptStyles']),
    receiptPlacement: receiptPlacementFromJson(json['receiptPlacement']),
    receiptShowLogo: json['receiptShowLogo'] as bool? ?? true,
    receiptShowQr: json['receiptShowQr'] as bool? ?? true,
    deliveryFee: parseApiDecimal(json['deliveryFee']),
    minOrder: parseApiDecimal(json['minOrder']),
    freeDeliveryFrom: json['freeDeliveryFrom'] == null
        ? null
        : parseApiDecimal(json['freeDeliveryFrom']),
    deliveryEtaMin: (json['deliveryEtaMin'] as num?)?.toInt(),
    deliveryEtaMax: (json['deliveryEtaMax'] as num?)?.toInt(),
    deliveryRadiusKm: json['deliveryRadiusKm'] == null
        ? null
        : parseApiDecimal(json['deliveryRadiusKm']),
    courierFee: json['courierFee'] == null
        ? null
        : parseApiDecimal(json['courierFee']),
    deliveryFeeToCafe: json['deliveryFeeToCafe'] as bool?,
    dineInEnabled: json['dineInEnabled'] as bool? ?? true,
    deliveryEnabled: json['deliveryEnabled'] as bool? ?? false,
    takeawayEnabled: json['takeawayEnabled'] as bool? ?? true,
    ordersPausedUntil: json['ordersPausedUntil'] == null
        ? null
        : DateTime.tryParse(json['ordersPausedUntil'] as String),
    acceptsReservations: json['acceptsReservations'] as bool? ?? true,
    allowsPreorder: json['allowsPreorder'] as bool? ?? true,
    bookingSlotMinutes: (json['bookingSlotMinutes'] as num?)?.toInt() ?? 30,
    bookingHorizonDays: (json['bookingHorizonDays'] as num?)?.toInt() ?? 90,
    tableHoldMinutes: (json['tableHoldMinutes'] as num?)?.toInt() ?? 15,
    lastSeatingMinutes: (json['lastSeatingMinutes'] as num?)?.toInt() ?? 30,
    specialDays: ((json['specialDays'] as List<dynamic>?) ?? const [])
        .map((e) => SpecialDay.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    stockEnabled: json['stockEnabled'] as bool? ?? false,
    sellsTableTime: json['sellsTableTime'] as bool? ?? false,
    kitchenCancelMinutes: (json['kitchenCancelMinutes'] as num?)?.toInt(),
    waiterCanCancelAccepted: json['waiterCanCancelAccepted'] as bool?,
    delayPercent: (json['delayPercent'] as num?)?.toInt(),
  );
}

/// What a settings PATCH actually carries.
///
/// Every field is left out unless the caller passed it, so a screen editing
/// one knob cannot blank another. That matters most for the menu password:
/// it is the only field whose null means "take it off", so whether it was
/// sent at all has to be a separate decision. Send it unconditionally and
/// every save of the service charge would quietly clear the password that
/// locks the guest tablets.
///
/// Pulled out of the request so it can be read without a server.
Map<String, dynamic> settingsPatchBody({
  double? serviceTaxPercent,
  int? maxOrderDiscountPercent,
  double? bookingFee,
  bool setMenuPassword = false,
  String? menuPassword,
  bool setReceiptPrinter = false,
  String? receiptPrinterIp,
  int? receiptPrinterPort,
  String? receiptPrinterLanguage,
  int? receiptPaperWidth,
  String? receiptPrinterModel,
  String? receiptSlogan,
  String? receiptAddress,
  String? receiptPhone,
  String? receiptFooter,
  ReceiptStyles? receiptStyles,
  ReceiptPlacement? receiptPlacement,
  bool? receiptShowLogo,
  bool? receiptShowQr,
  double? deliveryFee,
  double? minOrder,

  /// "Leave it alone" and "take the line off" are different requests, and a
  /// single nullable cannot say both.
  bool setFreeDeliveryFrom = false,
  double? freeDeliveryFrom,
  int? deliveryEtaMin,
  int? deliveryEtaMax,
  double? deliveryRadiusKm,
  double? courierFee,
  bool? deliveryFeeToCafe,
  bool? dineInEnabled,
  bool? deliveryEnabled,
  bool? takeawayEnabled,
  bool setOrdersPausedUntil = false,
  DateTime? ordersPausedUntil,
  bool? acceptsReservations,
  bool? allowsPreorder,
  int? bookingSlotMinutes,
  int? bookingHorizonDays,
  int? tableHoldMinutes,
  int? lastSeatingMinutes,
  List<SpecialDay>? specialDays,
  int? kitchenCancelMinutes,
  bool? waiterCanCancelAccepted,
  int? delayPercent,
}) => {
  if (serviceTaxPercent != null) 'serviceTaxPercent': serviceTaxPercent,
  if (maxOrderDiscountPercent != null)
    'maxOrderDiscountPercent': maxOrderDiscountPercent,
  if (bookingFee != null) 'bookingFee': bookingFee,
  if (setMenuPassword) 'menuPassword': menuPassword,
  if (setReceiptPrinter) 'receiptPrinterIp': receiptPrinterIp ?? '',
  if (setReceiptPrinter && receiptPrinterPort != null)
    'receiptPrinterPort': receiptPrinterPort,
  if (receiptPrinterLanguage != null)
    'receiptPrinterLanguage': receiptPrinterLanguage,
  if (receiptPaperWidth != null) 'receiptPaperWidth': receiptPaperWidth,
  if (receiptPrinterModel != null) 'receiptPrinterModel': receiptPrinterModel,
  if (receiptSlogan != null) 'receiptSlogan': receiptSlogan,
  if (receiptAddress != null) 'receiptAddress': receiptAddress,
  if (receiptPhone != null) 'receiptPhone': receiptPhone,
  if (receiptFooter != null) 'receiptFooter': receiptFooter,
  if (receiptStyles != null)
    'receiptStyles': receiptStylesToJson(receiptStyles),
  if (receiptPlacement != null)
    'receiptPlacement': receiptPlacementToJson(receiptPlacement),
  if (receiptShowLogo != null) 'receiptShowLogo': receiptShowLogo,
  if (receiptShowQr != null) 'receiptShowQr': receiptShowQr,
  if (deliveryFee != null) 'deliveryFee': deliveryFee,
  if (minOrder != null) 'minOrder': minOrder,
  if (setFreeDeliveryFrom) 'freeDeliveryFrom': freeDeliveryFrom,
  if (deliveryEtaMin != null) 'deliveryEtaMin': deliveryEtaMin,
  if (deliveryEtaMax != null) 'deliveryEtaMax': deliveryEtaMax,
  if (deliveryRadiusKm != null) 'deliveryRadiusKm': deliveryRadiusKm,
  if (courierFee != null) 'courierFee': courierFee,
  if (deliveryFeeToCafe != null) 'deliveryFeeToCafe': deliveryFeeToCafe,
  if (dineInEnabled != null) 'dineInEnabled': dineInEnabled,
  if (deliveryEnabled != null) 'deliveryEnabled': deliveryEnabled,
  if (takeawayEnabled != null) 'takeawayEnabled': takeawayEnabled,
  if (setOrdersPausedUntil)
    'ordersPausedUntil': ordersPausedUntil?.toUtc().toIso8601String(),
  if (acceptsReservations != null) 'acceptsReservations': acceptsReservations,
  if (allowsPreorder != null) 'allowsPreorder': allowsPreorder,
  if (bookingSlotMinutes != null) 'bookingSlotMinutes': bookingSlotMinutes,
  if (bookingHorizonDays != null) 'bookingHorizonDays': bookingHorizonDays,
  if (tableHoldMinutes != null) 'tableHoldMinutes': tableHoldMinutes,
  if (lastSeatingMinutes != null) 'lastSeatingMinutes': lastSeatingMinutes,
  if (specialDays != null)
    'specialDays': specialDays.map((d) => d.toJson()).toList(),
  if (kitchenCancelMinutes != null)
    'kitchenCancelMinutes': kitchenCancelMinutes,
  if (waiterCanCancelAccepted != null)
    'waiterCanCancelAccepted': waiterCanCancelAccepted,
  if (delayPercent != null) 'delayPercent': delayPercent,
};

/// Что филиал берёт деньги за, кроме еды: VIP-комната, пробковый сбор,
/// сервировка.
///
/// [chargeType] говорит, как читать цену: `FIXED` — это [amount] манат,
/// `PERCENT` — это [amount] процентов от еды в счёте.
///
/// [hallId] делает услугу автоматической: услуга с залом попадает в каждый
/// заказ за столом этого зала, услуга без зала добавляется только руками.
class ServiceChargeRow {
  const ServiceChargeRow({
    required this.id,
    required this.name,
    this.nameRu,
    this.nameTm,
    this.direction = 'CHARGE',
    required this.chargeType,
    required this.amount,
    this.hallId,
    this.tableId,
    this.isAuto = false,
    this.atCost = false,
    this.staffSharePercent = 0,
    this.onBooking = false,
    this.isActive = true,
    this.sortOrder = 0,
  });

  final String id;
  final String name;

  /// Название на языке кассы, если его завели. Без него касса звала бы
  /// услугу «Service» там, где на карточке заказа стоит «Обслуживание».
  final String? nameRu;
  final String? nameTm;

  /// `CHARGE` прибавляет к счёту, `DISCOUNT` отнимает. Сумма в обоих
  /// случаях неотрицательная — знак живёт здесь.
  final String direction;

  final String chargeType;
  final double amount;
  final String? hallId;

  /// Один стол вместо целого зала: «вот эта кабинка стоит денег».
  final String? tableId;

  /// Встаёт на заказ сама, без кассира: так в справочник переехало
  /// обслуживание, бывшее отдельным процентом на филиале.
  final bool isAuto;

  /// «По закупочной»: the order costs what its tech cards cost. Only someone
  /// with orders.cost_price may tick it.
  final bool atCost;

  /// Сколько процентов услуги идёт персоналу (17 дек 2026). По этой доле
  /// официант видит свой заработок: из пятнадцати процентов за обслуживание
  /// залу отдают, скажем, половину. Ноль — услуга не про деньги зала: время
  /// столов, VIP-кабинка, плата за бронь.
  final double staffSharePercent;

  /// Берётся за придержанный стол: встаёт на заказ у брони, один раз на
  /// бронь. Так плата за бронь переехала из числа на филиале в справочник.
  final bool onBooking;

  final bool isActive;
  final int sortOrder;

  bool get isPercent => chargeType == 'PERCENT';
  bool get isDiscount => direction == 'DISCOUNT';

  /// То же разрешение имени, что у строки услуги на карточке заказа: иначе
  /// одна и та же услуга зовётся в двух местах по-разному.
  String nameForLang(String lang) =>
      resolveSnapshotName(lang, name, nameRu, nameTm, () => null);

  factory ServiceChargeRow.fromJson(Map<String, dynamic> json) =>
      ServiceChargeRow(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? '',
        nameRu: json['nameRu'] as String?,
        nameTm: json['nameTm'] as String?,
        direction: (json['direction'] as String?) ?? 'CHARGE',
        chargeType: (json['chargeType'] as String?) ?? 'FIXED',
        amount: parseApiDecimal(json['amount']),
        hallId: json['hallId'] as String?,
        tableId: json['tableId'] as String?,
        isAuto: (json['isAuto'] as bool?) ?? false,
        atCost: (json['atCost'] as bool?) ?? false,
        staffSharePercent: parseApiDecimal(json['staffSharePercent']),
        onBooking: (json['onBooking'] as bool?) ?? false,
        isActive: (json['isActive'] as bool?) ?? true,
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      );
}

class SettingsApiService {
  SettingsApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// Asks the branch's receipt printer how it is, right now. With [print]
  /// the box also prints a test page laid out for the printer's paper width.
  Future<PrinterStatus> testReceiptPrinter({bool print = false}) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/settings/receipt-printer/test',
        data: print ? const {'print': true} : null,
      );
      return PrinterStatus.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Could not reach the printer: ${_message(error)}');
    }
  }

  /// The week's opening hours, and whether the doors are open right now.
  Future<OpeningHours> fetchHours() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/settings/hours',
      );
      return OpeningHours.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to load opening hours: ${_message(error)}');
    }
  }

  /// Replace the week. Sent whole rather than a day at a time: whether two
  /// ranges collide can only be answered about a day as a whole.
  Future<OpeningHours> saveHours(List<BranchHoursRow> hours) async {
    try {
      final response = await _authService.authenticatedDio.put(
        '/settings/hours',
        data: {'hours': hours.map((h) => h.toJson()).toList()},
      );
      return OpeningHours.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to save opening hours: ${_message(error)}');
    }
  }

  Future<BranchSettings> fetch() async {
    try {
      final response = await _authService.authenticatedDio.get('/settings');
      return BranchSettings.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to load settings: ${_message(error)}');
    }
  }

  /// [setReceiptPrinter] toggles whether the receipt printer is touched at
  /// all, so editing the service charge cannot blank the printer and setting
  /// the printer cannot blank the charge. An empty [receiptPrinterIp] clears
  /// the printer — the backend reads "" as "no receipt printer".
  Future<BranchSettings> update({
    double? serviceTaxPercent,
    int? maxOrderDiscountPercent,
    double? bookingFee,

    /// Sent only when [setMenuPassword]; null then clears it. Two flags
    /// because "leave it alone" and "take it off" are different requests and
    /// a single nullable cannot say both.
    bool setMenuPassword = false,
    String? menuPassword,
    bool setReceiptPrinter = false,
    String? receiptPrinterIp,
    int? receiptPrinterPort,
    String? receiptPrinterLanguage,
    int? receiptPaperWidth,
    String? receiptPrinterModel,
    // The receipt's dressing. Sent only when the caller passes it, so the
    // printer screen editing an IP cannot blank a slogan.
    String? receiptSlogan,
    String? receiptAddress,
    String? receiptPhone,
    String? receiptFooter,
    ReceiptStyles? receiptStyles,
    ReceiptPlacement? receiptPlacement,
    bool? receiptShowLogo,
    bool? receiptShowQr,
    double? deliveryFee,
    double? minOrder,

    /// "Leave it alone" and "take the line off" are different requests, and a
    /// single nullable cannot say both.
    bool setFreeDeliveryFrom = false,
    double? freeDeliveryFrom,
    int? deliveryEtaMin,
    int? deliveryEtaMax,
    double? deliveryRadiusKm,
    double? courierFee,
    bool? deliveryFeeToCafe,
    bool? dineInEnabled,
    bool? deliveryEnabled,
    bool? takeawayEnabled,
    bool setOrdersPausedUntil = false,
    DateTime? ordersPausedUntil,
    bool? acceptsReservations,
    bool? allowsPreorder,
    int? bookingSlotMinutes,
    int? bookingHorizonDays,
    int? tableHoldMinutes,
    int? lastSeatingMinutes,
    List<SpecialDay>? specialDays,
    int? kitchenCancelMinutes,
    bool? waiterCanCancelAccepted,
    int? delayPercent,
  }) async {
    try {
      final response = await _authService.authenticatedDio.patch(
        '/settings',
        data: settingsPatchBody(
          serviceTaxPercent: serviceTaxPercent,
          maxOrderDiscountPercent: maxOrderDiscountPercent,
          bookingFee: bookingFee,
          setMenuPassword: setMenuPassword,
          menuPassword: menuPassword,
          setReceiptPrinter: setReceiptPrinter,
          receiptPrinterIp: receiptPrinterIp,
          receiptPrinterPort: receiptPrinterPort,
          receiptPrinterLanguage: receiptPrinterLanguage,
          receiptPaperWidth: receiptPaperWidth,
          receiptPrinterModel: receiptPrinterModel,
          receiptSlogan: receiptSlogan,
          receiptAddress: receiptAddress,
          receiptPhone: receiptPhone,
          receiptFooter: receiptFooter,
          receiptStyles: receiptStyles,
          receiptPlacement: receiptPlacement,
          receiptShowLogo: receiptShowLogo,
          receiptShowQr: receiptShowQr,
          deliveryFee: deliveryFee,
          minOrder: minOrder,
          setFreeDeliveryFrom: setFreeDeliveryFrom,
          freeDeliveryFrom: freeDeliveryFrom,
          deliveryEtaMin: deliveryEtaMin,
          deliveryEtaMax: deliveryEtaMax,
          deliveryRadiusKm: deliveryRadiusKm,
          courierFee: courierFee,
          deliveryFeeToCafe: deliveryFeeToCafe,
          dineInEnabled: dineInEnabled,
          deliveryEnabled: deliveryEnabled,
          takeawayEnabled: takeawayEnabled,
          setOrdersPausedUntil: setOrdersPausedUntil,
          ordersPausedUntil: ordersPausedUntil,
          acceptsReservations: acceptsReservations,
          allowsPreorder: allowsPreorder,
          bookingSlotMinutes: bookingSlotMinutes,
          bookingHorizonDays: bookingHorizonDays,
          tableHoldMinutes: tableHoldMinutes,
          lastSeatingMinutes: lastSeatingMinutes,
          specialDays: specialDays,
          kitchenCancelMinutes: kitchenCancelMinutes,
          waiterCanCancelAccepted: waiterCanCancelAccepted,
          delayPercent: delayPercent,
        ),
      );
      return BranchSettings.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to save settings: ${_message(error)}');
    }
  }

  /// A sample bill, laid out by the backend's own receipt builder.
  ///
  /// The preview is asked for rather than drawn here on purpose: a console
  /// that renders the bill its own way starts lying the moment either side
  /// is touched, and the manager only finds out on paper.
  Future<ReceiptPreview> preview({
    String? receiptSlogan,
    String? receiptAddress,
    String? receiptPhone,
    String? receiptFooter,
    ReceiptStyles? receiptStyles,
    ReceiptPlacement? receiptPlacement,
    bool? receiptShowQr,
  }) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/settings/receipt-preview',
        data: {
          if (receiptSlogan != null) 'receiptSlogan': receiptSlogan,
          if (receiptAddress != null) 'receiptAddress': receiptAddress,
          if (receiptPhone != null) 'receiptPhone': receiptPhone,
          if (receiptFooter != null) 'receiptFooter': receiptFooter,
          if (receiptStyles != null)
            'receiptStyles': receiptStylesToJson(receiptStyles),
          if (receiptPlacement != null)
            'receiptPlacement': receiptPlacementToJson(receiptPlacement),
          if (receiptShowQr != null) 'receiptShowQr': receiptShowQr,
        },
      );
      return ReceiptPreview.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to build the preview: ${_message(error)}');
    }
  }

  String _message(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) {
      final m = data['message'];
      return m is List ? m.join(', ') : m.toString();
    }
    return error.message ?? 'Unknown error';
  }

  /// Платные услуги филиала.
  Future<List<ServiceChargeRow>> fetchServiceCharges() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/settings/service-charges',
      );
      return (response.data as List<dynamic>)
          .map(
            (e) =>
                ServiceChargeRow.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load service charges: ${_message(error)}');
    }
  }

  Future<void> createServiceCharge({
    required String name,
    required String direction,
    required String chargeType,
    required double amount,
    String? hallId,
    String? tableId,
    bool isAuto = false,
    double staffSharePercent = 0,
    bool onBooking = false,
  }) async {
    try {
      await _authService.authenticatedDio.post(
        '/settings/service-charges',
        data: {
          'name': name,
          'direction': direction,
          'chargeType': chargeType,
          'amount': amount,
          'isAuto': isAuto,
          'staffSharePercent': staffSharePercent,
          'onBooking': onBooking,
          if (hallId != null) 'hallId': hallId,
          if (tableId != null) 'tableId': tableId,
        },
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Only what changed is sent. [clearHall] unhooks the charge from its hall
  /// and makes it a manual one again — a null alone cannot say that, because
  /// a field left out is a field left alone.
  Future<void> updateServiceCharge(
    String id, {
    String? name,
    String? direction,
    String? chargeType,
    double? amount,
    String? hallId,
    bool clearHall = false,
    String? tableId,
    bool clearTable = false,
    bool? isAuto,
    double? staffSharePercent,
    bool? onBooking,
    bool? isActive,
  }) async {
    try {
      await _authService.authenticatedDio.patch(
        '/settings/service-charges/$id',
        data: {
          if (name != null) 'name': name,
          if (direction != null) 'direction': direction,
          if (chargeType != null) 'chargeType': chargeType,
          if (amount != null) 'amount': amount,
          if (clearHall)
            'hallId': null
          else if (hallId != null)
            'hallId': hallId,
          if (clearTable)
            'tableId': null
          else if (tableId != null)
            'tableId': tableId,
          if (isAuto != null) 'isAuto': isAuto,
          if (staffSharePercent != null) 'staffSharePercent': staffSharePercent,
          if (onBooking != null) 'onBooking': onBooking,
          if (isActive != null) 'isActive': isActive,
        },
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  Future<void> deleteServiceCharge(String id) async {
    try {
      await _authService.authenticatedDio.delete(
        '/settings/service-charges/$id',
      );
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }
}

/// One line of the bill as the paper will carry it.
class ReceiptPreviewLine {
  const ReceiptPreviewLine({
    required this.text,
    required this.size,
    required this.bold,
    required this.centered,
    required this.qr,
    this.element,
  });

  final String text;
  final ReceiptSize size;
  final bool bold;
  final bool centered;

  /// A QR block. It has no text — the console draws a placeholder square so
  /// the manager can see how much paper it eats.
  final bool qr;

  /// Which block of the bill this line came from, or null for structure —
  /// the frame, the rules, the blank above the QR. Structure is not
  /// styleable, so those lines are drawn but cannot be tapped.
  final ReceiptElement? element;

  factory ReceiptPreviewLine.fromJson(Map<String, dynamic> json) =>
      ReceiptPreviewLine(
        text: (json['text'] as String?) ?? '',
        size: ReceiptSize.fromWire(json['size']),
        bold: json['bold'] as bool? ?? false,
        centered: json['align'] == 'center',
        qr: json['qr'] as bool? ?? false,
        element: ReceiptElement.fromWire(json['element']),
      );
}

class ReceiptPreview {
  const ReceiptPreview({required this.width, required this.lines});

  /// Characters to the line. Everything on the bill is measured in these.
  final int width;
  final List<ReceiptPreviewLine> lines;

  factory ReceiptPreview.fromJson(Map<String, dynamic> json) => ReceiptPreview(
    width: (json['width'] as num?)?.toInt() ?? 48,
    lines: ((json['lines'] as List<dynamic>?) ?? const [])
        .whereType<Map>()
        .map((e) => ReceiptPreviewLine.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}
