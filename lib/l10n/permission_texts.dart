import 'package:flutter/widgets.dart';

import 'app_l10n.dart';

/// Human words for permissions and roles (Rasul, 8 Dec 2026). The staff
/// screens used to show raw keys like `orders.waive_service`, which nobody in
/// a cafe reads. Keys stay what they are — they live in the database and in
/// the cloud; only what is shown changes. A key not listed here (a newer box,
/// a new permission) is shown as it comes, never hidden.
///
/// The cabinet carries the same catalogue in
/// qr-menu/apps/web-restaurant/lib/permission-text.ts (without Turkish).
/// Change one, change the other. Kept as Dart rather than ARB so the four
/// texts of one permission stay side by side.
class _T {
  const _T(this.ru, this.tk, this.en, this.tr);
  final String ru;
  final String tk;
  final String en;
  final String tr;

  String of(String lang) => switch (lang) {
    'ru' => ru,
    'tk' || 'tm' => tk,
    'tr' => tr,
    _ => en,
  };
}

class _P {
  const _P(this.title, this.hint);
  final _T title;
  final _T hint;
}

class _R {
  const _R(this.name, [this.hint]);
  final _T name;
  final _T? hint;
}

/// Areas in the order a manager thinks of them.
const List<(String, _T)> _groups = [
  ('orders', _T('Заказы', 'Sargytlar', 'Orders', 'Siparişler')),
  (
    'payments',
    _T(
      'Оплата и возвраты',
      'Töleg we yzyna gaýtarmak',
      'Payments and refunds',
      'Ödemeler ve iadeler',
    ),
  ),
  ('shifts', _T('Смены', 'Smenalar', 'Shifts', 'Vardiyalar')),
  (
    'tables',
    _T('Зал и столы', 'Zal we stollar', 'Hall and tables', 'Salon ve masalar'),
  ),
  ('menu', _T('Меню', 'Menýu', 'Menu', 'Menü')),
  ('kitchen', _T('Кухня', 'Aşhana', 'Kitchen', 'Mutfak')),
  ('delivery', _T('Доставка', 'Eltip bermek', 'Delivery', 'Teslimat')),
  ('stock', _T('Склад', 'Ammar', 'Stock', 'Depo')),
  ('reports', _T('Отчёты', 'Hasabatlar', 'Reports', 'Raporlar')),
  ('accounting', _T('Бухгалтерия', 'Buhgalteriýa', 'Accounting', 'Muhasebe')),
  ('customers', _T('Клиенты', 'Müşderiler', 'Customers', 'Müşteriler')),
  ('promotions', _T('Акции', 'Aksiýalar', 'Promotions', 'Kampanyalar')),
  (
    'gift_cards',
    _T('Подарочные карты', 'Sowgat kartlary', 'Gift cards', 'Hediye kartları'),
  ),
  (
    'audit',
    _T(
      'Журнал действий',
      'Hereketler žurnaly',
      'Activity log',
      'İşlem günlüğü',
    ),
  ),
  ('iam', _T('Сотрудники', 'Işgärler', 'Staff', 'Personel')),
  ('settings', _T('Настройки', 'Sazlamalar', 'Settings', 'Ayarlar')),
  ('super_admin', _T('Платформа', 'Platforma', 'Platform', 'Platform')),
];

const Map<String, _P> _permissions = {
  'orders.create': _P(
    _T(
      'Принимать заказы',
      'Sargyt kabul etmek',
      'Take orders',
      'Sipariş almak',
    ),
    _T(
      'Открывать новые счета и добавлять в них блюда.',
      'Täze hasap açmak we oňa tagam goşmak.',
      'Open new bills and add dishes to them.',
      'Yeni hesap açmak ve yemek eklemek.',
    ),
  ),
  'orders.view': _P(
    _T(
      'Видеть заказы',
      'Sargytlary görmek',
      'See orders',
      'Siparişleri görmek',
    ),
    _T(
      'Список заказов и их состав, без изменений.',
      'Sargytlaryň sanawy we düzümi, üýtgetmezden.',
      'The order list and what is in each, without changing them.',
      'Sipariş listesi ve içerikleri, değiştirmeden.',
    ),
  ),
  'orders.cancel': _P(
    _T(
      'Отменять заказы',
      'Sargydy ýatyrmak',
      'Cancel orders',
      'Siparişi iptal etmek',
    ),
    _T(
      'Отменить заказ или убрать из него блюдо.',
      'Sargydy ýatyrmak ýa-da ondan tagam aýyrmak.',
      'Cancel an order or remove a dish from it.',
      'Siparişi iptal etmek veya içinden yemek çıkarmak.',
    ),
  ),
  'orders.waive_service': _P(
    _T(
      'Снимать обслуживание',
      'Hyzmat tölegini aýyrmak',
      'Waive the service charge',
      'Servis ücretini kaldırmak',
    ),
    _T(
      'Убрать процент за обслуживание с чека.',
      'Hasapdan hyzmat göterimini aýyrmak.',
      'Take the service percentage off a bill.',
      'Hesaptan servis yüzdesini kaldırmak.',
    ),
  ),
  'orders.cost_price': _P(
    _T(
      'Заказ «по закупочной»',
      '«Satyn alyş bahasy» bilen sargyt',
      'Order at cost',
      'Maliyetine sipariş',
    ),
    _T(
      'Продать заказ по себестоимости продуктов.',
      'Sargydy önümleriň öz bahasyna satmak.',
      'Sell an order at the cost of its ingredients.',
      'Siparişi malzeme maliyetine satmak.',
    ),
  ),
  'orders.debt': _P(
    _T(
      'Закрывать в долг',
      'Bergä ýapmak',
      'Close on credit',
      'Veresiye kapatmak',
    ),
    _T(
      'Закрыть счёт в долг на клиента или сотрудника.',
      'Hasaby müşderiniň ýa-da işgäriň adyna bergä ýapmak.',
      'Close a bill as a debt of a customer or a staff member.',
      'Hesabı müşteri veya personel borcu olarak kapatmak.',
    ),
  ),
  'orders.table_time': _P(
    _T(
      'Продавать время стола',
      'Stoluň wagtyny satmak',
      'Sell table time',
      'Masa süresini satmak',
    ),
    _T(
      'Запускать и останавливать игру на столе: время ложится в счёт стола по тарифу.',
      'Stoldaky oýny başlatmak we saklamak: wagt nyrh boýunça stoluň hasabyna düşýär.',
      "Start and stop play on a table: the time goes onto the table's bill at the tariff.",
      'Masadaki oyunu başlatmak ve durdurmak: süre tarifeye göre masanın hesabına eklenir.',
    ),
  ),
  'orders.table_time_fix': _P(
    _T(
      'Править время стола',
      'Stoluň wagtyny düzetmek',
      'Fix table time',
      'Masa süresini düzeltmek',
    ),
    _T(
      'Пауза, продолжение и перенос игры на другой стол — то, чем меняют уже начисленное время.',
      'Arakesme, dowam etdirmek we oýny başga stola geçirmek — eýýäm hasaplanan wagty üýtgedýän zatlar.',
      'Pause, resume and move play to another table — what changes time already counted.',
      'Mola, devam ve oyunu başka masaya taşımak — hesaplanmış süreyi değiştiren işlemler.',
    ),
  ),
  'payments.capture': _P(
    _T('Принимать оплату', 'Töleg kabul etmek', 'Take payments', 'Ödeme almak'),
    _T(
      'Брать наличные и карту, принимать погашение долгов.',
      'Nagt we kart tölegini, bergileriň üzülmegini kabul etmek.',
      'Take cash and card, and debt repayments.',
      'Nakit ve kart almak, borç ödemelerini almak.',
    ),
  ),
  'payments.refund': _P(
    _T('Возвращать деньги', 'Pul yzyna gaýtarmak', 'Refund', 'Para iadesi'),
    _T(
      'Вернуть гостю деньги за оплаченный заказ.',
      'Tölenen sargyt üçin myhmana puluny gaýtarmak.',
      'Give a guest money back for a paid order.',
      'Ödenmiş sipariş için misafire parayı iade etmek.',
    ),
  ),
  'payments.void': _P(
    _T(
      'Аннулировать оплату',
      'Tölegi ýatyrmak',
      'Void a payment',
      'Ödemeyi iptal etmek',
    ),
    _T(
      'Отменить ошибочно проведённую оплату.',
      'Ýalňyş geçirilen tölegi ýatyrmak.',
      'Undo a payment taken by mistake.',
      'Yanlışlıkla alınan ödemeyi geri almak.',
    ),
  ),
  'menu.view': _P(
    _T('Видеть меню', 'Menýuny görmek', 'See the menu', 'Menüyü görmek'),
    _T(
      'Блюда, цены и категории.',
      'Tagamlar, bahalar we kategoriýalar.',
      'Dishes, prices and categories.',
      'Yemekler, fiyatlar ve kategoriler.',
    ),
  ),
  'menu.manage': _P(
    _T(
      'Редактировать меню',
      'Menýuny üýtgetmek',
      'Edit the menu',
      'Menüyü düzenlemek',
    ),
    _T(
      'Добавлять и менять блюда, цены, категории и фото.',
      'Tagam, baha, kategoriýa we surat goşmak we üýtgetmek.',
      'Add and change dishes, prices, categories and photos.',
      'Yemek, fiyat, kategori ve fotoğraf eklemek ve değiştirmek.',
    ),
  ),
  'menu.set_active': _P(
    _T(
      'Снимать блюда с продажи',
      'Tagamy satuwdan aýyrmak',
      'Turn dishes on and off',
      'Yemeği satıştan kaldırmak',
    ),
    _T(
      'Выключить блюдо, когда оно закончилось, и включить обратно.',
      'Tagam gutaranda ony öçürmek we yzyna ýakmak.',
      'Take a dish off sale when it runs out, and back.',
      'Biten yemeği satıştan kaldırmak ve geri açmak.',
    ),
  ),
  'tables.view': _P(
    _T('Видеть зал', 'Zaly görmek', 'See the hall', 'Salonu görmek'),
    _T(
      'Столы и кто за ними сидит.',
      'Stollar we olaryň başynda kimiň oturandygy.',
      'Tables and who is seated at them.',
      'Masalar ve kimin oturduğu.',
    ),
  ),
  'tables.manage': _P(
    _T(
      'Настраивать зал',
      'Zaly sazlamak',
      'Set up the hall',
      'Salonu düzenlemek',
    ),
    _T(
      'Добавлять столы и залы, карта зала, QR-коды.',
      'Stol we zal goşmak, zalyň kartasy, QR-kodlar.',
      'Add tables and halls, the floor map, QR codes.',
      'Masa ve salon eklemek, salon haritası, QR kodları.',
    ),
  ),
  'tables.set_status': _P(
    _T(
      'Менять статус стола',
      'Stoluň ýagdaýyny üýtgetmek',
      'Change table status',
      'Masa durumunu değiştirmek',
    ),
    _T(
      'Отмечать стол свободным, занятым или в брони.',
      'Stoly boş, eýelenen ýa-da bronly diýip bellemek.',
      'Mark a table free, taken or reserved.',
      'Masayı boş, dolu veya rezerve olarak işaretlemek.',
    ),
  ),
  'shifts.open': _P(
    _T('Открывать смену', 'Smena açmak', 'Open a shift', 'Vardiya açmak'),
    _T(
      'Начать кассовую смену.',
      'Kassa smenasyny başlamak.',
      'Start a till shift.',
      'Kasa vardiyasını başlatmak.',
    ),
  ),
  'shifts.close': _P(
    _T(
      'Закрывать смену',
      'Smenany ýapmak',
      'Close a shift',
      'Vardiyayı kapatmak',
    ),
    _T(
      'Закончить смену и сдать кассу.',
      'Smenany tamamlamak we kassany tabşyrmak.',
      'End the shift and hand over the till.',
      'Vardiyayı bitirmek ve kasayı teslim etmek.',
    ),
  ),
  'kitchen.view': _P(
    _T('Видеть кухню', 'Aşhanany görmek', 'See the kitchen', 'Mutfağı görmek'),
    _T(
      'Экран кухни: что готовить и что уже готово.',
      'Aşhananyň ekrany: näme taýýarlamaly we näme taýýar.',
      'The kitchen screen: what to cook and what is ready.',
      'Mutfak ekranı: ne pişecek, ne hazır.',
    ),
  ),
  'kitchen.update_status': _P(
    _T(
      'Отмечать готовность',
      'Taýýarlygy bellemek',
      'Mark dishes ready',
      'Hazır olarak işaretlemek',
    ),
    _T(
      'Отмечать блюда «готовится» и «готово».',
      'Tagamlary «taýýarlanýar» we «taýýar» diýip bellemek.',
      'Mark dishes as cooking and ready.',
      'Yemekleri «hazırlanıyor» ve «hazır» olarak işaretlemek.',
    ),
  ),
  'delivery.assign': _P(
    _T(
      'Назначать курьеров',
      'Kurýer bellemek',
      'Assign couriers',
      'Kurye atamak',
    ),
    _T(
      'Отдавать доставку курьеру.',
      'Eltip bermegi kurýere bermek.',
      'Hand a delivery to a courier.',
      'Teslimatı kuryeye vermek.',
    ),
  ),
  'delivery.update_status': _P(
    _T(
      'Вести доставку',
      'Eltip bermegi alyp barmak',
      'Run deliveries',
      'Teslimatı yürütmek',
    ),
    _T(
      'Отмечать «в пути» и «доставлено» — для курьеров.',
      '«Ýolda» we «eltildi» diýip bellemek — kurýerler üçin.',
      'Mark on the way and delivered — for couriers.',
      '«Yolda» ve «teslim edildi» işaretlemek — kuryeler için.',
    ),
  ),
  'promotions.manage': _P(
    _T(
      'Акции и скидки',
      'Aksiýalar we arzanladyşlar',
      'Promotions and discounts',
      'Kampanya ve indirimler',
    ),
    _T(
      'Создавать и менять акции.',
      'Aksiýa döretmek we üýtgetmek.',
      'Create and change promotions.',
      'Kampanya oluşturmak ve değiştirmek.',
    ),
  ),
  'gift_cards.manage': _P(
    _T('Подарочные карты', 'Sowgat kartlary', 'Gift cards', 'Hediye kartları'),
    _T(
      'Выпускать и пополнять подарочные карты.',
      'Sowgat kartlaryny çykarmak we doldurmak.',
      'Issue and top up gift cards.',
      'Hediye kartı çıkarmak ve yüklemek.',
    ),
  ),
  'customers.manage': _P(
    _T('Клиенты', 'Müşderiler', 'Customers', 'Müşteriler'),
    _T(
      'Карточки гостей, адреса и бонусы.',
      'Myhmanlaryň kartoçkalary, salgylar we bonuslar.',
      'Guest cards, addresses and bonuses.',
      'Misafir kartları, adresler ve bonuslar.',
    ),
  ),
  'reports.view': _P(
    _T(
      'Видеть отчёты',
      'Hasabatlary görmek',
      'See reports',
      'Raporları görmek',
    ),
    _T(
      'Выручка, продажи, сотрудники, долги.',
      'Girdeji, satuw, işgärler, bergiler.',
      'Takings, sales, staff, debts.',
      'Hasılat, satışlar, personel, borçlar.',
    ),
  ),
  'accounting.view': _P(
    _T(
      'Видеть бухгалтерию',
      'Buhgalteriýany görmek',
      'See accounting',
      'Muhasebeyi görmek',
    ),
    _T(
      'Расходы, повторяющиеся расходы и прибыль.',
      'Çykdajylar, gaýtalanýan çykdajylar we girdeji.',
      'Expenses, recurring expenses and profit.',
      'Giderler, tekrarlanan giderler ve kâr.',
    ),
  ),
  'accounting.manage': _P(
    _T(
      'Вести бухгалтерию',
      'Buhgalteriýany alyp barmak',
      'Keep the books',
      'Muhasebeyi yürütmek',
    ),
    _T(
      'Добавлять, менять и удалять расходы.',
      'Çykdajylary goşmak, üýtgetmek we pozmak.',
      'Add, change and delete expenses.',
      'Gider eklemek, değiştirmek ve silmek.',
    ),
  ),
  'accounting.till_cash': _P(
    _T('Наличные в кассе', 'Kassadaky nagt pul', 'Till cash', 'Kasadaki nakit'),
    _T(
      'Расход из кассы, аванс сотруднику, внесение и изъятие.',
      'Kassadan çykdajy, işgäre awans, goýum we alyş.',
      'Expense from the till, staff advance, cash in and out.',
      'Kasadan gider, personele avans, para girişi ve çıkışı.',
    ),
  ),
  'audit.view': _P(
    _T(
      'Журнал действий',
      'Hereketler žurnaly',
      'Activity log',
      'İşlem günlüğü',
    ),
    _T(
      'Кто что сделал и когда.',
      'Kim näme etdi we haçan.',
      'Who did what, and when.',
      'Kim ne yaptı, ne zaman.',
    ),
  ),
  'iam.manage_users': _P(
    _T(
      'Управлять сотрудниками',
      'Işgärleri dolandyrmak',
      'Manage staff',
      'Personeli yönetmek',
    ),
    _T(
      'Добавлять людей, менять имя, телефон, PIN, пароль, роль и права.',
      'Adam goşmak, ady, telefony, PIN-i, paroly, wezipäni we hukuklary üýtgetmek.',
      'Add people; change name, phone, PIN, password, role and permissions.',
      'Kişi eklemek; ad, telefon, PIN, şifre, rol ve yetkileri değiştirmek.',
    ),
  ),
  'settings.manage': _P(
    _T(
      'Настройки кассы',
      'Kassanyň sazlamalary',
      'Till settings',
      'Kasa ayarları',
    ),
    _T(
      'Принтеры, чеки, сервер и другие настройки.',
      'Printerler, çekler, serwer we beýleki sazlamalar.',
      'Printers, receipts, server and other settings.',
      'Yazıcılar, fişler, sunucu ve diğer ayarlar.',
    ),
  ),
  'stock.view': _P(
    _T('Видеть склад', 'Ammary görmek', 'See stock', 'Depoyu görmek'),
    _T(
      'Остатки, движения, техкарты и складские отчёты.',
      'Galyndylar, hereketler, tehniki kartalar we ammar hasabatlary.',
      'Balances, movements, tech cards and stock reports.',
      'Stoklar, hareketler, reçeteler ve depo raporları.',
    ),
  ),
  'stock.move': _P(
    _T('Двигать товар', 'Haryt hereketi', 'Move stock', 'Stok hareketi'),
    _T(
      'Приход, списание, перемещение, производство, инвентаризация.',
      'Girdi, hasapdan çykarmak, geçirmek, önümçilik, inwentarizasiýa.',
      'Receiving, write-off, transfer, production, stocktake.',
      'Mal kabul, fire, transfer, üretim, sayım.',
    ),
  ),
  'stock.manage': _P(
    _T(
      'Справочник склада',
      'Ammaryň sanawy',
      'Stock catalogue',
      'Depo kataloğu',
    ),
    _T(
      'Продукты, полуфабрикаты, техкарты, поставщики, места хранения.',
      'Önümler, ýarymfabrikatlar, tehniki kartalar, üpjünçiler, saklanyş ýerleri.',
      'Ingredients, semi-finished goods, tech cards, suppliers, storage places.',
      'Malzemeler, yarı mamuller, reçeteler, tedarikçiler, depolama yerleri.',
    ),
  ),
  'super_admin.manage_tenants': _P(
    _T(
      'Управление платформой',
      'Platformany dolandyrmak',
      'Platform administration',
      'Platform yönetimi',
    ),
    _T(
      'Только для команды Zakazet.',
      'Diňe Zakazet topary üçin.',
      'For the Zakazet team only.',
      'Yalnızca Zakazet ekibi için.',
    ),
  ),
};

const Map<String, _R> _roles = {
  'SUPER_ADMIN': _R(
    _T('Суперадмин', 'Baş administrator', 'Super admin', 'Süper yönetici'),
  ),
  'COMPANY_OWNER': _R(
    _T(
      'Владелец компании',
      'Kompaniýanyň eýesi',
      'Company owner',
      'Şirket sahibi',
    ),
    _T(
      'Всё во всех филиалах.',
      'Ähli şahalarda hemme zat.',
      'Everything, in every branch.',
      'Tüm şubelerde her şey.',
    ),
  ),
  'COMPANY_ADMIN': _R(
    _T(
      'Администратор компании',
      'Kompaniýanyň administratory',
      'Company admin',
      'Şirket yöneticisi',
    ),
    _T(
      'Меню, склад, акции и отчёты всех филиалов.',
      'Ähli şahalaryň menýusy, ammary, aksiýalary we hasabatlary.',
      'Menu, stock, promotions and reports of every branch.',
      'Tüm şubelerin menüsü, deposu, kampanyaları ve raporları.',
    ),
  ),
  'BRANCH_ADMIN': _R(
    _T(
      'Администратор филиала',
      'Şahanyň administratory',
      'Branch admin',
      'Şube yöneticisi',
    ),
    _T(
      'Ведёт филиал: меню, зал, склад, отчёты, сотрудники.',
      'Şahany alyp barýar: menýu, zal, ammar, hasabatlar, işgärler.',
      'Runs the branch: menu, hall, stock, reports, staff.',
      'Şubeyi yönetir: menü, salon, depo, raporlar, personel.',
    ),
  ),
  'ASSISTANT': _R(
    _T('Ассистент', 'Kömekçi', 'Assistant', 'Asistan'),
    _T(
      'Как администратор, но без сотрудников и настройки зала.',
      'Administrator ýaly, ýöne işgärsiz we zaly sazlamazdan.',
      'Like the branch admin, without staff and hall setup.',
      'Şube yöneticisi gibi, personel ve salon ayarı olmadan.',
    ),
  ),
  'ACCOUNTANT': _R(
    _T('Бухгалтер', 'Buhgalter', 'Accountant', 'Muhasebeci'),
    _T(
      'Всё, что может администратор, плюс отчёты, склад и бухгалтерия.',
      'Administratoryň edip bilýän ähli zady, üstesine hasabatlar, ammar we buhgalteriýa.',
      'Everything the admin can do, plus reports, stock and the books.',
      'Yöneticinin yapabildiği her şey, ayrıca raporlar, depo ve muhasebe.',
    ),
  ),
  'CASHIER': _R(
    _T('Кассир', 'Kassir', 'Cashier', 'Kasiyer'),
    _T(
      'Заказы, оплата, смена.',
      'Sargytlar, töleg, smena.',
      'Orders, payments, the shift.',
      'Siparişler, ödemeler, vardiya.',
    ),
  ),
  'WAITER': _R(
    _T('Официант', 'Ofisiant', 'Waiter', 'Garson'),
    _T(
      'Принимает заказы за столами.',
      'Stollarda sargyt kabul edýär.',
      'Takes orders at the tables.',
      'Masalarda sipariş alır.',
    ),
  ),
  'KITCHEN': _R(
    _T('Кухня', 'Aşhana', 'Kitchen', 'Mutfak'),
    _T(
      'Экран кухни и готовность блюд.',
      'Aşhananyň ekrany we tagamlaryň taýýarlygy.',
      'The kitchen screen and dish status.',
      'Mutfak ekranı ve yemek durumu.',
    ),
  ),
  'COOK': _R(
    _T('Повар', 'Aşpez', 'Cook', 'Aşçı'),
    _T(
      'Экран кухни и готовность блюд.',
      'Aşhananyň ekrany we tagamlaryň taýýarlygy.',
      'The kitchen screen and dish status.',
      'Mutfak ekranı ve yemek durumu.',
    ),
  ),
  'MANAGER': _R(
    _T('Управляющий', 'Dolandyryjy', 'Manager', 'Müdür'),
    _T(
      'Все права на филиал: заказы, зал, меню, сотрудники, отчёты, склад, касса. Без бухгалтерии и чистой прибыли.',
      'Şahada ähli hukuklar: sargytlar, zal, menýu, işgärler, hasabatlar, ammar, kassa. Buhgalteriýasyz we arassa girdejisiz.',
      'Every branch right: orders, hall, menu, staff, reports, stock, till. No accounting, no net profit.',
      'Şubede tüm yetkiler: siparişler, salon, menü, personel, raporlar, depo, kasa. Muhasebe ve net kâr yok.',
    ),
  ),
  'CHEF': _R(
    _T('Шеф-повар', 'Baş aşpez', 'Chef', 'Şef'),
    _T(
      'Кухня, меню, техкарты и склад.',
      'Aşhana, menýu, tehniki kartalar we ammar.',
      'Kitchen, menu, tech cards and stock.',
      'Mutfak, menü, reçeteler ve depo.',
    ),
  ),
  'STOREKEEPER': _R(
    _T('Складовщик', 'Ammarçy', 'Storekeeper', 'Depocu'),
    _T(
      'Склад: приход, списание, остатки, справочник.',
      'Ammar: girdi, hasapdan çykarmak, galyndylar, sanaw.',
      'Stock: receiving, write-off, balances, catalogue.',
      'Depo: mal kabul, fire, stoklar, katalog.',
    ),
  ),
  'HEAD_STOREKEEPER': _R(
    _T('Главный кладовщик', 'Baş ammarçy', 'Head storekeeper', 'Baş depocu'),
    _T(
      'Все склады сети: остатки по каждому, приход, списание, перемещение.',
      'Ulgamyň ähli ammarlary: her biriniň galyndysy, girdi, hasapdan çykarmak, geçirmek.',
      'Every warehouse of the network: balances per warehouse, receiving, write-off, moves.',
      'Ağın tüm depoları: depo başına stok, mal kabul, fire, transfer.',
    ),
  ),
  'COURIER': _R(
    _T('Курьер', 'Kurýer', 'Courier', 'Kurye'),
    _T(
      'Возит доставки.',
      'Eltip berýär.',
      'Carries deliveries.',
      'Teslimat yapar.',
    ),
  ),
};

String _lang(BuildContext context) => l10nOf(context).localeName;

/// The area a permission belongs to: its stored group when it names one we
/// know, else the part of the key before the dot.
String permissionGroupOf(String name, String groupName) {
  final known = _groups.any((g) => g.$1 == groupName);
  if (known) return groupName;
  final head = name.split('.').first;
  return head.isEmpty ? groupName : head;
}

/// Sort position of an area; unknown areas go last.
int permissionGroupOrder(String group) {
  final i = _groups.indexWhere((g) => g.$1 == group);
  return i < 0 ? _groups.length : i;
}

/// Sort position of a permission inside its area; unknown ones go last.
int permissionOrder(String name) {
  final i = _permissions.keys.toList().indexOf(name);
  return i < 0 ? _permissions.length : i;
}

String permissionGroupTitle(BuildContext context, String group) {
  for (final g in _groups) {
    if (g.$1 == group) return g.$2.of(_lang(context));
  }
  return group;
}

String permissionTitle(BuildContext context, String name) =>
    _permissions[name]?.title.of(_lang(context)) ?? name;

/// One line on what the permission lets a person do; empty for an unknown key.
String permissionHint(BuildContext context, String name) =>
    _permissions[name]?.hint.of(_lang(context)) ?? '';

/// A role's name for people, or null when the role is not one we know.
String? knownRoleTitle(BuildContext context, String roleName) =>
    _roles[roleName.toUpperCase()]?.name.of(_lang(context));

/// One line on what the role is for; empty for an unknown role.
String roleHint(BuildContext context, String roleName) =>
    _roles[roleName.toUpperCase()]?.hint?.of(_lang(context)) ?? '';

/// For tests: every permission key with words.
@visibleForTesting
Iterable<String> get describedPermissions => _permissions.keys;

/// For tests: the texts of one key in one language.
@visibleForTesting
(String, String)? permissionTextsFor(String name, String lang) {
  final p = _permissions[name];
  return p == null ? null : (p.title.of(lang), p.hint.of(lang));
}
