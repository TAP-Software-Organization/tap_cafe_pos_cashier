// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Zakazet Cashier';

  @override
  String get menu => 'Меню';

  @override
  String get orders => 'Заказы';

  @override
  String get settings => 'Настройки';

  @override
  String get systemSettings => 'Настройки системы';

  @override
  String get serverAddress => 'Адрес сервера';

  @override
  String get menuPassword => 'Пароль планшетов меню';

  @override
  String get menuPasswordSub =>
      'Один на всё кафе. Его спрашивают на планшете меню, чтобы добраться до настроек стола';

  @override
  String get menuPasswordSet => 'Пароль задан';

  @override
  String get menuPasswordUnset =>
      'Пароль не задан — планшеты никого не пропустят';

  @override
  String get menuPasswordChange => 'Задать';

  @override
  String get menuPasswordClear => 'Убрать пароль';

  @override
  String get menuPasswordField => 'Новый пароль';

  @override
  String get menuPasswordTooShort => 'Не меньше четырёх символов';

  @override
  String get menuPasswordSaved => 'Пароль сохранён';

  @override
  String get menuPasswordNote =>
      'Пароль не показывается после сохранения: его хранят только в виде отпечатка. Забыли — задайте новый.';

  @override
  String get serverAddressSub => 'Куда эта касса обращается за заказами и меню';

  @override
  String get serverAddressChange => 'Изменить';

  @override
  String get serverAddressHint => '192.168.2.110:3000';

  @override
  String get serverAddressCheck => 'Проверить';

  @override
  String get serverAddressReset => 'Вернуть адрес сборки';

  @override
  String get serverAddressReachable => 'Сервер отвечает';

  @override
  String get serverAddressUnreachable => 'Сервер не отвечает по этому адресу';

  @override
  String get serverAddressWarning =>
      'После смены адреса касса выйдет из учётной записи: вход принадлежит той машине, которая его выдала.';

  @override
  String get navSubSystem => 'Настройки кафе и техника';

  @override
  String get manageTab => 'Управление';

  @override
  String get all => 'Все';

  @override
  String get categories => 'Категории';

  @override
  String get modificators => 'Extra';

  @override
  String get addDishes => 'Добавить блюда';

  @override
  String get addDishesHint => 'Выберите в меню, что дописать в этот заказ';

  @override
  String get addToOrder => 'Добавить в заказ';

  @override
  String addDishesToOrderTitle(int number) {
    return 'Добавить в заказ №$number';
  }

  @override
  String dishesAddedToOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавлено $count строки',
      many: 'Добавлено $count строк',
      few: 'Добавлено $count строки',
      one: 'Добавлена $count строка',
    );
    return '$_temp0';
  }

  @override
  String get menuDishGoneHint =>
      'Каких-то блюд больше нет в меню — выберите заново';

  @override
  String get changeOrderType => 'Поменять тип заказа';

  @override
  String get changeOrderTypeToTakeawayHint =>
      'Гость заберёт сам. Везти его никто не поедет.';

  @override
  String get changeOrderTypeToDeliveryHint =>
      'Заказ поедет к гостю. Скажите, куда.';

  @override
  String deliveryFeeComesOff(String amount) {
    return 'Доставка $amount уходит из счёта';
  }

  @override
  String get deliveryFeeWillBeAdded =>
      'В счёт придёт стоимость доставки по цене филиала';

  @override
  String get billReprintHint =>
      'Сумма меняется, поэтому напечатанный счёт аннулируется — напечатайте заново';

  @override
  String get deliveryHasNoPhoneHint =>
      'У заказа нет телефона — курьеру некому будет позвонить';

  @override
  String orderTypeChangedTo(String kind) {
    return 'Заказ теперь «$kind»';
  }

  @override
  String get addCategory => 'Добавить категорию';

  @override
  String get addExtra => 'Добавить extra';

  @override
  String get noCategoriesYet => 'Пока нет категорий. Добавьте первую!';

  @override
  String get noModificatorsYet => 'Пока нет extra. Добавьте первый!';

  @override
  String get categoryName => 'Название категории';

  @override
  String get modificatorName => 'Название extra';

  @override
  String get price => 'Цена';

  @override
  String get enterCategoryName => 'Введите название категории';

  @override
  String get save => 'Сохранить';

  @override
  String get cancel => 'Отмена';

  @override
  String get addDish => 'Создать блюдо';

  @override
  String get addExistingDish => 'Добавить готовое';

  @override
  String get edit => 'Изменить';

  @override
  String get delete => 'Удалить';

  @override
  String get deleteCategory => 'Удалить категорию';

  @override
  String get deleteModificator => 'Удалить extra';

  @override
  String deleteCategoryConfirm(Object name) {
    return 'Удалить \"$name\"? Продукты в этой категории могут быть затронуты.';
  }

  @override
  String deleteModificatorConfirm(Object name) {
    return 'Вы уверены, что хотите удалить \"$name\"?';
  }

  @override
  String get name => 'Название';

  @override
  String get pleaseEnterName => 'Пожалуйста, введите название';

  @override
  String get deleteProduct => 'Удалить продукт';

  @override
  String deleteProductConfirm(Object name) {
    return 'Вы уверены, что хотите удалить \"$name\"?';
  }

  @override
  String items(Object count) {
    return '$count шт.';
  }

  @override
  String get orderGuestName => 'Имя гостя';

  @override
  String get orderAddGuestName => 'Добавить имя';

  @override
  String get orderEditGuestName => 'Изменить имя';

  @override
  String get comment => 'Комментарий';

  @override
  String get nothingInComments => 'Нет комментариев';

  @override
  String get reprint => 'Повторить печать';

  @override
  String get accept => 'Принять';

  @override
  String get cancelOrder => 'Отмена';

  @override
  String orderAccepted(Object orderId) {
    return '$orderId принят!';
  }

  @override
  String orderRejected(Object orderId) {
    return '$orderId отклонён';
  }

  @override
  String get cancelOrderTitle => 'Отменить заказ?';

  @override
  String cancelOrderConfirm(Object orderId) {
    return 'Вы уверены, что хотите отменить $orderId?';
  }

  @override
  String get no => 'Нет';

  @override
  String get yesCancel => 'Да, отменить';

  @override
  String orderCancelled(Object orderId) {
    return '$orderId отменён';
  }

  @override
  String errorAcceptingOrder(Object error) {
    return 'Ошибка при принятии заказа: $error';
  }

  @override
  String errorRejectingOrder(Object error) {
    return 'Ошибка при отклонении заказа: $error';
  }

  @override
  String errorCancellingOrder(Object error) {
    return 'Ошибка при отмене заказа: $error';
  }

  @override
  String printingOrder(Object orderId) {
    return 'Печать $orderId...';
  }

  @override
  String orderPrintedSuccess(Object orderId) {
    return '✓ $orderId успешно напечатан';
  }

  @override
  String printerError(Object message) {
    return 'Ошибка принтера: $message';
  }

  @override
  String get details => 'Подробнее';

  @override
  String get printerErrorTitle => 'Ошибка принтера';

  @override
  String get troubleshooting => 'Устранение неполадок:';

  @override
  String get checkPrinterConnected => '• Проверьте подключение принтера';

  @override
  String get verifyPrinterOn => '• Убедитесь, что принтер включён';

  @override
  String get checkCable => '• Проверьте USB/сетевой кабель';

  @override
  String get scanAgain => '• Попробуйте сканировать принтеры снова';

  @override
  String get close => 'Закрыть';

  @override
  String get scanAndRetry => 'Сканировать и повторить';

  @override
  String get scanningForPrinters => 'Поиск принтеров...';

  @override
  String get noPrintersFound => 'Принтеры не найдены';

  @override
  String foundPrintersRetry(Object count) {
    return 'Найдено $count принтер(ов). Повторяю...';
  }

  @override
  String errorPrinting(Object error) {
    return 'Ошибка печати: $error';
  }

  @override
  String scanFailed(Object error) {
    return 'Сканирование не удалось: $error';
  }

  @override
  String get basketCheckout => 'Оформить';

  @override
  String get basket => 'Корзина';

  @override
  String get noDishes => 'Нет блюд';

  @override
  String get total => 'Итого';

  @override
  String get searchById => 'Поиск по ID';

  @override
  String get sortByDate => 'Сортировка по дате';

  @override
  String get retry => 'Повторить';

  @override
  String errorLabel(Object error) {
    return 'Ошибка: $error';
  }

  @override
  String get noPendingOrders => 'Нет ожидающих заказов';

  @override
  String get noAcceptedOrders => 'Нет принятых заказов';

  @override
  String get noCancelledOrders => 'Нет отменённых заказов';

  @override
  String get noOrders => 'Нет заказов';

  @override
  String get pending => 'Ожидает';

  @override
  String get accepted => 'Принят';

  @override
  String get cancelled => 'Отменён';

  @override
  String get orderTypeDineIn => 'В зале';

  @override
  String get orderTypeTakeaway => 'С собой';

  @override
  String get orderTypeDelivery => 'Доставка';

  @override
  String get productCreatedSuccess => 'Продукт успешно создан';

  @override
  String get productUpdatedSuccess => 'Продукт успешно обновлён';

  @override
  String get productDeletedSuccess => 'Продукт успешно удалён';

  @override
  String get productMadeAvailable => 'Продукт доступен';

  @override
  String get productMadeUnavailable => 'Продукт недоступен';

  @override
  String get notesPlaceholder => 'Напишите комментарий';

  @override
  String get deliveryPrice => 'Цена доставки';

  @override
  String get deliveryPriceFromBranch => 'Цена филиала';

  @override
  String get addToCart => 'Добавить в корзину';

  @override
  String get addedToCart => 'Добавлено в корзину';

  @override
  String get orderSubmitted => 'Заказ отправлен';

  @override
  String get checkOrderInOrdersPage => 'Заказ виден в разделе «Заказы»';

  @override
  String get trackOrder => 'Следить за заказом';

  @override
  String get addToBasket => 'В корзину';

  @override
  String get addOnsOptional => 'Добавки (необязательно)';

  @override
  String get saveChanges => 'Сохранить изменения';

  @override
  String get adminPasswordTitle => 'Доступ администратора';

  @override
  String get adminPasswordPrompt =>
      'Введите пароль для перехода в режим администратора';

  @override
  String get enterPassword => 'Пароль';

  @override
  String get wrongPassword => 'Неверный пароль';

  @override
  String get unlock => 'Разблокировать';

  @override
  String get printers => 'Принтеры';

  @override
  String get tableGroupTimed => 'Время';

  @override
  String get tableGroupPlain => 'Столы';

  @override
  String get allOrders => 'Все заказы';

  @override
  String allOrdersSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count открытых',
      few: '$count открытых',
      one: '$count открытый',
      zero: 'нет открытых',
    );
    return '$_temp0';
  }

  @override
  String get ordersFilterLive => 'Открытые';

  @override
  String ordersFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заказов',
      few: '$count заказа',
      one: '$count заказ',
      zero: 'ничего не найдено',
    );
    return '$_temp0';
  }

  @override
  String get allSales => 'Все продажи';

  @override
  String get allCancelled => 'Все отменённые';

  @override
  String get todaysOrders => 'Заказы за сегодня';

  @override
  String get todaysSales => 'Продажи за сегодня';

  @override
  String get todaysCancelled => 'Отменённые за сегодня';

  @override
  String get dateFrom => 'С:';

  @override
  String get dateTo => 'По:';

  @override
  String get select => 'Выбрать';

  @override
  String get deletePrinter => 'Удалить принтер';

  @override
  String deletePrinterConfirm(Object name) {
    return 'Вы уверены, что хотите удалить \"$name\"?';
  }

  @override
  String deleteAllPrintersConfirm(Object count) {
    return 'Удалить все $count принтера? Это нельзя отменить.';
  }

  @override
  String get activePrinter => 'Активный принтер';

  @override
  String get none => 'Нет';

  @override
  String get addPrinter => 'Добавить принтер';

  @override
  String get noPrintersYet => 'Пока нет принтеров. Добавьте первый!';

  @override
  String get pleaseEnterPrinterName => 'Введите название принтера';

  @override
  String get pleaseEnterIpAddress => 'Введите IP-адрес';

  @override
  String get ipAddress => 'IP-адрес';

  @override
  String get kitchen => 'Кухня';

  @override
  String get receipt => 'Чек';

  @override
  String errorLoadingPrinters(Object error) {
    return 'Ошибка загрузки принтеров: $error';
  }

  @override
  String errorDeletingPrinter(Object error) {
    return 'Ошибка удаления принтера: $error';
  }

  @override
  String errorSaving(Object error) {
    return 'Ошибка сохранения: $error';
  }

  @override
  String get extras => 'Дополнения';

  @override
  String get turkmenName => 'Название (туркм.)';

  @override
  String get russianName => 'Название (рус.)';

  @override
  String get turkishName => 'Название (тур.)';

  @override
  String get englishName => 'Название (англ.)';

  @override
  String get extraAdded => 'Дополнение добавлено';

  @override
  String get addingExtra => 'Добавление дополнения';

  @override
  String get addNewExtra => 'Добавить дополнение';

  @override
  String get product => 'Продукт';

  @override
  String get imageUploaded => 'Изображение загружено';

  @override
  String uploadFailed(Object error) {
    return 'Ошибка загрузки: $error';
  }

  @override
  String errorLoadingModificators(Object error) {
    return 'Ошибка загрузки дополнений: $error';
  }

  @override
  String errorDeletingModificator(Object error) {
    return 'Ошибка удаления дополнения: $error';
  }

  @override
  String deleteAllExtrasConfirm(Object count) {
    return 'Удалить все $count дополнения? Это нельзя отменить.';
  }

  @override
  String get deleteAll => 'Удалить всё';

  @override
  String get choosePrinter => 'Выберите принтер';

  @override
  String get noPrinterFound => 'Принтер не найден. Подключите термопринтер.';

  @override
  String get yes => 'Да';

  @override
  String get mostSold => 'Самые продаваемые';

  @override
  String get productName => 'Продукт';

  @override
  String get quantity => 'Кол-во';

  @override
  String get logout => 'Выйти';

  @override
  String get requestBill => 'Запросить счет';

  @override
  String get billNotAllServedTitle => 'Не всё отдано гостю';

  @override
  String billNotAllServedBody(int count) {
    return 'На этом заказе ещё $count блюд(а) не вынесли гостю. Печатать счёт?';
  }

  @override
  String get billPrintAnyway => 'Печатать';

  @override
  String get payOrder => 'Оплатить';

  @override
  String get halls => 'Залы';

  @override
  String get addHall => 'Добавить зал';

  @override
  String get noHallsYet => 'Залов пока нет. Добавьте первый зал!';

  @override
  String get hallName => 'Название зала';

  @override
  String get enterHallName => 'Введите название зала';

  @override
  String get deleteHall => 'Удалить зал';

  @override
  String deleteHallConfirm(Object name) {
    return 'Удалить \"$name\"? Все столы в этом зале тоже будут удалены.';
  }

  @override
  String get addTable => 'Добавить стол';

  @override
  String get tableName => 'Название стола';

  @override
  String get enterTableName => 'Введите название стола';

  @override
  String get deleteTable => 'Удалить стол';

  @override
  String deleteTableConfirm(Object name) {
    return 'Удалить стол \"$name\"?';
  }

  @override
  String get maxPeople => 'Мест';

  @override
  String get tableTimeOnly => 'Только время';

  @override
  String get staff => 'Сотрудники';

  @override
  String get addStaff => 'Добавить сотрудника';

  @override
  String get noStaffYet => 'Сотрудников пока нет. Добавьте первого!';

  @override
  String get username => 'Имя пользователя';

  @override
  String get enterUsername => 'Введите имя пользователя';

  @override
  String get phone => 'Телефон';

  @override
  String get enterPhoneNumber => 'Введите номер в формате +993 ## ######';

  @override
  String get role => 'Роль';

  @override
  String get selectRole => 'Выберите роль';

  @override
  String get staffRoles => 'Роли';

  @override
  String get staffManyRolesLocked =>
      'У сотрудника несколько ролей. Из кассы роль не меняется — назначения правят в веб-админке.';

  @override
  String get initialPin => 'Начальный PIN';

  @override
  String get enterInitialPin => 'Введите PIN (4–6 цифр)';

  @override
  String get permissions => 'Права';

  @override
  String get staffCard => 'Карточка сотрудника';

  @override
  String get resetPin => 'Новый PIN';

  @override
  String get resetPinHint => 'Оставьте пустым, чтобы не менять';

  @override
  String get deleteStaff => 'Удалить';

  @override
  String get staffSaved => 'Сохранено';

  @override
  String deleteStaffConfirm(Object name) {
    return 'Удалить «$name»? Это нельзя отменить.';
  }

  @override
  String get permissionOverrides => 'Индивидуальные права';

  @override
  String get permissionDefault => 'По умолчанию';

  @override
  String get permissionGrant => 'Разрешить';

  @override
  String get permissionDeny => 'Запретить';

  @override
  String get roleDefaultGranted => 'По роли: разрешено';

  @override
  String get roleDefaultDenied => 'По роли: запрещено';

  @override
  String get deactivateStaff => 'Деактивировать';

  @override
  String deactivateStaffConfirm(Object name) {
    return 'Деактивировать \"$name\"? Сотрудник не сможет войти.';
  }

  @override
  String get deactivate => 'Деактивировать';

  @override
  String get mustChangePin => 'Нужна смена PIN';

  @override
  String get roleBranchAdmin => 'Администратор';

  @override
  String get roleCashier => 'Кассир';

  @override
  String get roleWaiter => 'Официант';

  @override
  String get roleKitchen => 'Кухня';

  @override
  String get waiters => 'Официанты';

  @override
  String get assignWaiter => 'Назначить';

  @override
  String get noWaitersAssigned => 'Официанты не назначены';

  @override
  String get noWaitersAvailable =>
      'Нет официантов. Сначала создайте официанта во вкладке Сотрудники.';

  @override
  String get assignTables => 'Назначить столы';

  @override
  String get noTablesInHall => 'В этом зале нет столов';

  @override
  String get phoneAlreadyRegistered =>
      'Этот номер уже зарегистрирован. Используйте другой номер или назначьте существующего пользователя на бэкенде.';

  @override
  String get noStaffForRole => 'Нет сотрудников с этой ролью.';

  @override
  String get shiftOpen => 'Смена открыта';

  @override
  String get shiftClosed => 'Смена закрыта';

  @override
  String get openShift => 'Открыть смену';

  @override
  String get closeShift => 'Закрыть смену';

  @override
  String get openShiftDescription =>
      'Укажите сумму наличных в кассе на начало смены.';

  @override
  String get closeShiftDescription =>
      'Укажите сумму наличных при закрытии. Незавершённые заказы нужно закрыть заранее.';

  @override
  String get openingCash => 'Наличные на открытие';

  @override
  String get closingCash => 'Наличные на закрытие';

  @override
  String get shiftNotes => 'Заметки (необязательно)';

  @override
  String get shiftClosedBanner =>
      'Смена закрыта. Откройте смену, чтобы создавать заказы.';

  @override
  String get promotions => 'Акции';

  @override
  String get newPromotion => 'Новая акция';

  @override
  String get editPromotion => 'Редактирование акции';

  @override
  String get noPromotions => 'Акций пока нет. Нажмите «Новая акция».';

  @override
  String deletePromotionConfirm(Object name) {
    return 'Удалить «$name»? Прошлые заказы сохранят скидку.';
  }

  @override
  String get promoTypePercent => 'Процент (−%)';

  @override
  String get promoTypeFixedOff => 'Фикс. скидка';

  @override
  String get promoTypeFixedPrice => 'Фикс. цена позиции';

  @override
  String get promoTypeBuyGet => 'Купи X — получи Y';

  @override
  String get promoNameEnField => 'Название (EN) *';

  @override
  String get promoNameRuField => 'Название (RU)';

  @override
  String get promoNameTmField => 'Название (TM)';

  @override
  String get promoTypeField => 'Тип';

  @override
  String get promoScopeField => 'Уровень';

  @override
  String get promoScopeItems => 'На позиции';

  @override
  String get promoScopeOrder => 'На весь заказ';

  @override
  String get promoPercentField => 'Процент скидки *';

  @override
  String get promoMaxDiscountField => 'Макс. сумма скидки (необяз.)';

  @override
  String get promoAmountField => 'Сумма скидки *';

  @override
  String get promoNewPriceField => 'Новая цена позиции *';

  @override
  String get promoMaxRewardSetsField => 'Макс. наборов на заказ (необяз.)';

  @override
  String get promoBuyGetHint =>
      'Условие и награда задаются целями BUY и GET ниже';

  @override
  String get promoDaysField => 'Дни недели (пусто = все дни)';

  @override
  String promoTimeFromBtn(Object time) {
    return 'С $time';
  }

  @override
  String promoTimeToBtn(Object time) {
    return 'До $time';
  }

  @override
  String get promoResetTime => 'Сбросить время';

  @override
  String get promoMinOrderField => 'Мин. сумма заказа';

  @override
  String get promoMaxUsesField => 'Лимит применений';

  @override
  String get promoPriorityField => 'Приоритет';

  @override
  String get promoExclusiveField => 'Эксклюзивная (не комбинируется)';

  @override
  String get promoActiveField => 'Активна';

  @override
  String get promoTargetsBuyGet => 'Цели (BUY — условие, GET — награда)';

  @override
  String get promoAppliesTo => 'На что действует';

  @override
  String get promoAddBtn => 'Добавить';

  @override
  String get promoRoleField => 'Роль';

  @override
  String get promoTargetItemField => 'Товар / категория';

  @override
  String get promoQtyField => 'Кол-во';

  @override
  String get promoGetPercentField => 'Скидка %';

  @override
  String get promoFreeHint => '100 = бесплатно';

  @override
  String get promoEnterNumber => 'Введите число';

  @override
  String get promoRequiredField => 'Обязательно';

  @override
  String get promoNeedTarget => 'Добавьте хотя бы одну цель';

  @override
  String get promoOnOrder => 'на заказ';

  @override
  String get promoOnItems => 'на позиции';

  @override
  String get promoOffTag => 'выкл';

  @override
  String get promoExclusiveTag => 'эксклюзив';

  @override
  String get promoMaxTag => 'макс';

  @override
  String get back => 'Назад';

  @override
  String get promoSectionBasics => 'Акция';

  @override
  String get promoSectionType => 'Тип скидки';

  @override
  String get promoSectionTargets => 'На что действует';

  @override
  String get promoSectionTargetsBuyGet => 'Условие и награда';

  @override
  String get promoSectionSchedule => 'Когда действует';

  @override
  String get promoSectionAdvanced => 'Дополнительно';

  @override
  String get promoTypePercentHint => 'Снимает процент от цены';

  @override
  String get promoTypeFixedOffHint => 'Снимает фиксированную сумму';

  @override
  String get promoTypeFixedPriceHint => 'Ставит новую цену позиции';

  @override
  String get promoTypeBuyGetHint => 'Покупает N штук — получает ещё со скидкой';

  @override
  String get promoActiveOnHint => 'Сразу применяется к новым заказам';

  @override
  String get promoActiveOffHint => 'Сохранена, но не применяется';

  @override
  String get promoScopeItemsHint => 'Скидка на выбранные позиции';

  @override
  String get promoScopeOrderHint => 'Скидка на сумму заказа';

  @override
  String get promoSelectItems => 'Выбрать';

  @override
  String promoSelectedCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get promoTargetsEmpty => 'Пока ничего не выбрано';

  @override
  String get promoBuyGroup => 'Гость покупает';

  @override
  String get promoGetGroup => 'Гость получает';

  @override
  String get promoTargetMissing => 'нет в меню';

  @override
  String get promoTargetMissingHint => 'Удалите или выберите замену';

  @override
  String get promoResolveMissingTargets =>
      'Некоторых позиций больше нет в меню — удалите их или замените';

  @override
  String get promoNeedBuyTarget => 'Укажите, что гость должен купить';

  @override
  String get promoNeedGetTarget => 'Укажите, что гость получает';

  @override
  String get promoPickerTitle => 'Выбор позиций';

  @override
  String get promoPickerSearch => 'Поиск по названию';

  @override
  String get promoTabCategories => 'Категории';

  @override
  String get promoTabDishes => 'Блюда';

  @override
  String get promoTabCombos => 'Комбо';

  @override
  String get promoPickerNothing => 'Ничего не найдено';

  @override
  String get promoPickerDone => 'Готово';

  @override
  String get promoPickerClear => 'Сбросить';

  @override
  String get promoTimeField => 'Время суток (обе границы или ни одной)';

  @override
  String get promoOvernightHint =>
      'Интервал переходит через полночь — это допустимо';

  @override
  String get promoTimeBothRequired =>
      'Укажите и начало, и конец времени, либо очистите оба';

  @override
  String get promoDateRangeField => 'Период кампании';

  @override
  String promoDateFromBtn(Object date) {
    return 'С $date';
  }

  @override
  String promoDateToBtn(Object date) {
    return 'По $date';
  }

  @override
  String get promoResetDates => 'Сбросить период';

  @override
  String get promoDateRangeInvalid => 'Дата окончания раньше даты начала';

  @override
  String get promoPriorityHint =>
      'При совпадении нескольких акций выигрывает большее число';

  @override
  String get promoExclusiveHint => 'Блокирует все остальные акции в заказе';

  @override
  String get promoSummaryNoValue => 'значение не задано';

  @override
  String get billPrinted => 'Счёт распечатан';

  @override
  String get hallsAndTables => 'Залы и столы';

  @override
  String get serviceCharge => 'Плата за сервис';

  @override
  String get addOrderService => 'Услуга на заказ';

  @override
  String get addOrderServiceHint =>
      'Наценки прибавятся к счёту, скидки снимутся с него. Процент считается от еды после акций.';

  @override
  String get orderServiceAdd => 'Услуга';

  @override
  String get serviceCharges => 'Услуги и скидки';

  @override
  String get serviceChargesHint =>
      'Что филиал добавляет к счёту сверх еды — обслуживание, VIP-комната, пробковый сбор — и что снимает с него: «Персонал — минус 20%». Цена суммой или процентом. Услуга «ставится сама» попадает в каждый заказ за столом; с залом — только в заказы этого зала. Остальные добавляет кассир вручную.';

  @override
  String get noServiceCharges => 'Услуг пока нет';

  @override
  String get addServiceCharge => 'Добавить услугу';

  @override
  String get serviceChargeNameField => 'Название';

  @override
  String get serviceChargeNameHint => 'VIP-комната';

  @override
  String get serviceDirectionCharge => 'Наценка';

  @override
  String get serviceDirectionDiscount => 'Скидка';

  @override
  String get serviceChargeFixed => 'Сумма';

  @override
  String get serviceChargePercentType => 'Процент';

  @override
  String get serviceChargeAmountField => 'Цена';

  @override
  String get serviceChargeHall => 'Зал';

  @override
  String get serviceChargeByHand => 'Без зала — вручную';

  @override
  String get serviceChargeNameRequired => 'Введите название услуги';

  @override
  String get serviceChargeAmountInvalid =>
      'Неверная цена: процент не больше 100';

  @override
  String get deleteServiceCharge => 'Удалить услугу';

  @override
  String deleteServiceChargeConfirm(Object name) {
    return 'Удалить «$name»? В уже выставленных счетах она останется.';
  }

  @override
  String get bookingFee => 'Плата за бронь';

  @override
  String get bookingFeeHint =>
      'Берётся один раз за бронь стола, сверх заказа и после скидки — как плата за доставку. Сервисный процент на неё не начисляется.';

  @override
  String get bookingFeeField => 'Сумма';

  @override
  String get bookingFeeOff => 'Ноль — за бронь ничего не берём.';

  @override
  String get bookingFeeSaved => 'Плата за бронь сохранена';

  @override
  String get bookingFeeInvalid => 'Введите сумму не меньше нуля';

  @override
  String bookingFeeCurrent(Object value) {
    return 'Сейчас: $value m';
  }

  @override
  String get serviceChargeHint =>
      'Добавляется к каждому счёту сверх заказанного, после скидки.';

  @override
  String get serviceChargePercentField => 'Процент';

  @override
  String get serviceChargeInvalid => 'Введите число от 0 до 100';

  @override
  String get serviceChargeSaved => 'Плата за сервис сохранена';

  @override
  String get serviceChargeOff => 'При 0% к счёту ничего не добавляется.';

  @override
  String serviceChargeCurrent(Object percent) {
    return 'Сейчас действует: $percent%';
  }

  @override
  String serviceChargeExample(Object order, Object charge, Object total) {
    return 'С заказа на $order возьмётся $charge за сервис — итого $total';
  }

  @override
  String get subtotal => 'Подытог';

  @override
  String get discount => 'Скидка';

  @override
  String get youSave => 'Вы экономите';

  @override
  String promoAddMoreFree(Object count) {
    return 'Добавьте ещё $count — и подарок';
  }

  @override
  String promoSpendMore(Object amount, Object name) {
    return 'Ещё $amount — и $name';
  }

  @override
  String get serviceChargeTab => 'Сервис';

  @override
  String get navSectionConsole => 'Консоль';

  @override
  String get navSubMenu => 'Приём заказа за стойкой';

  @override
  String get navSubOrders => 'Живые тикеты, оплата и возвраты';

  @override
  String get navSubSettings => 'Категории, экстра и комбо';

  @override
  String get navSubPrinters => 'Кухонные станции в сети кафе';

  @override
  String get navSubStaff => 'Люди, роли, залы и столы';

  @override
  String get navSubPromotions => 'Скидки, применяемые при каждом пересчёте';

  @override
  String get signInTitle => 'Вход в систему';

  @override
  String get signInSubtitle => 'Телефон и PIN · локальная сеть';

  @override
  String get signInAction => 'Войти';

  @override
  String get signingIn => 'Входим…';

  @override
  String get pinFourDigits => 'Введите PIN — от 4 до 6 цифр.';

  @override
  String get usePasswordInstead => 'Войти по паролю';

  @override
  String get usePinInstead => 'Войти по PIN';

  @override
  String get clearEntry => 'Стереть';

  @override
  String get deleteDigit => 'Удалить цифру';

  @override
  String get chooseOptions => 'Выбрать состав';

  @override
  String get combos => 'Комбо';

  @override
  String get addCombo => 'Новое комбо';

  @override
  String get noCombosYet =>
      'Комбо пока нет. Соберите первое — блюда по общей цене.';

  @override
  String get comboSelectDishes => 'Выберите блюда';

  @override
  String get comboNoDishes => 'Блюд нет';

  @override
  String get comboSlots => 'Позиции';

  @override
  String get comboAddSlot => 'Добавить позицию';

  @override
  String get comboAddDishes => 'Добавить блюда';

  @override
  String comboSlotN(int index) {
    return 'Позиция $index';
  }

  @override
  String get comboActive => 'Активно';

  @override
  String get comboCategories => 'Категории';

  @override
  String get comboNeedsSlot => 'Добавьте хотя бы одну позицию с блюдом';

  @override
  String get menuControlNotConnected => 'Этот раздел ещё не подключён к боксу';

  @override
  String get comboLabel => 'Комбо';

  @override
  String get offersSection => 'Акции';

  @override
  String dishesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count блюда',
      many: '$count блюд',
      few: '$count блюда',
      one: '$count блюдо',
    );
    return '$_temp0';
  }

  @override
  String inCartTimes(int count) {
    return '$count×';
  }

  @override
  String get promoBuy => 'Купите';

  @override
  String get promoGet => 'Получите';

  @override
  String get promoFree => 'бесплатно';

  @override
  String get searchOrders => 'Номер, стол, блюдо, гость';

  @override
  String get salesStats => 'Статистика продаж';

  @override
  String get dateRange => 'Период';

  @override
  String newItemsFromGuest(int count) {
    return '$count новых блюд от гостя';
  }

  @override
  String get acceptNewItems => 'Принять и отправить на кухню';

  @override
  String get awaitingAcceptance => 'Ожидает принятия';

  @override
  String get printerOnline => 'Настроен';

  @override
  String get printerNoIp => 'Без принтера';

  @override
  String get printerDisabled => 'Отключена';

  @override
  String get stationName => 'Название станции';

  @override
  String get printerPort => 'Порт';

  @override
  String get stationActive => 'Активна';

  @override
  String get deliveryAddressLabel => 'Адрес доставки';

  @override
  String get noTablesConfigured => 'Столы не настроены';

  @override
  String get chooseTable => 'Выберите стол';

  @override
  String get refusedDish => 'Отказ от блюда';

  @override
  String get refusedByWaiter => 'Официант просит снять';

  @override
  String get writeOff => 'Снять со счёта';

  @override
  String get keepCharge => 'Оставить в счёте';

  @override
  String get rejectRequest => 'Отклонить';

  @override
  String get cancelledLabel => 'Снято';

  @override
  String get stillCharged => 'В счёте';

  @override
  String get reasonLabel => 'Причина';

  @override
  String get cancelReasonGuestChangedMind => 'Передумал';

  @override
  String get cancelReasonTooSlow => 'Долго ждал';

  @override
  String get cancelReasonWrongItem => 'Принесли не то';

  @override
  String get cancelReasonQuality => 'Не понравилось';

  @override
  String get cancelReasonOutOfStock => 'Закончились продукты';

  @override
  String get cancelReasonOther => 'Другое';

  @override
  String get editLineSubtitle =>
      'Заказ уже на кухне — изменения уйдут туда сразу';

  @override
  String get morePortionsAsNewLine =>
      'Больше порций — отдельной строкой из меню';

  @override
  String get comboSlotsEditFromMenu =>
      'Состав комбо меняется через отказ и новую строку';

  @override
  String get editLine => 'Изменить';

  @override
  String get comboNotInCatalog =>
      'Это комбо не найдено в каталоге — состав менять нельзя';

  @override
  String get collapseMenu => 'Свернуть меню';

  @override
  String get tablesTitle => 'Столы';

  @override
  String get searchTable => 'Поиск стола';

  @override
  String get filterBusy => 'Занятые';

  @override
  String get filterFree => 'Свободные';

  @override
  String tablesBusySummary(int busy, int total) {
    return '$busy из $total столов заняты';
  }

  @override
  String hallBusySummary(int busy, int total) {
    return '$busy из $total заняты';
  }

  @override
  String seatsCount(int count) {
    return '$count мест';
  }

  @override
  String get noWaiterAssigned => 'Без официанта';

  @override
  String get tapToOpen => 'Открыть';

  @override
  String get tableFree => 'Свободен';

  @override
  String get tableOccupied => 'Занят';

  @override
  String get tableReserved => 'Забронирован';

  @override
  String tableReservedAt(String time) {
    return 'Бронь $time';
  }

  @override
  String tableReservedSeated(String name) {
    return 'Сидят $name';
  }

  @override
  String tableNewOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count новых',
      many: '$count новых',
      few: '$count новых',
      one: '$count новый',
    );
    return '$_temp0';
  }

  @override
  String get noTablesMatch => 'Столы не найдены';

  @override
  String get noTablesMatchHint => 'Очистите поиск или смените фильтр';

  @override
  String get backToTables => 'Столы';

  @override
  String get noOpenTicket => 'нет открытого счёта';

  @override
  String openOrdersDue(int count, String due) {
    return '$count открыт · $due к оплате';
  }

  @override
  String get noOrdersForTable => 'Нет заказов на этом столе с таким фильтром';

  @override
  String get searchPhoneOrOrder => 'Телефон или номер заказа';

  @override
  String get searchTableOrOrder => 'Стол или номер заказа';

  @override
  String assignedWaitersCount(int count) {
    return '$count официантов';
  }

  @override
  String get billRest => 'Счёт на остальное';

  @override
  String get billAgain => 'Напечатать счёт ещё раз';

  @override
  String get billPickerTitle => 'Напечатать счёт';

  @override
  String get billPickerByRounds => 'счёт печатается по заказам';

  @override
  String get billPickerAllInOne => 'Все заказы одним счётом';

  @override
  String billPickerRound(int round) {
    return 'Заказ $round';
  }

  @override
  String billPickerRoundsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заказов',
      few: '$count заказа',
      one: '$count заказ',
    );
    return '$_temp0';
  }

  @override
  String billPickerDishes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count блюд',
      few: '$count блюда',
      one: '$count блюдо',
    );
    return '$_temp0';
  }

  @override
  String billPickerCancelled(int count) {
    return '$count отменено';
  }

  @override
  String get billPickerAlreadyPrinted => 'счёт уже напечатан';

  @override
  String get billPickerReprint => 'Напечатать повторно';

  @override
  String get billPickerTimeOnly =>
      'Блюд на счёте нет — на бумагу пойдёт время игры';

  @override
  String get billPickerNothingPicked => 'Ничего не выбрано';

  @override
  String billPickerService(int percent) {
    return 'Сервис $percent%';
  }

  @override
  String get billPickerDiscountShare => 'Скидка (доля заказа)';

  @override
  String get billPickerOnTheBill => 'В счёт';

  @override
  String get billPickerPrintAll => 'Напечатать один счёт на всё';

  @override
  String billPickerPrintRound(int round) {
    return 'Напечатать счёт на заказ $round';
  }

  @override
  String billPickerPrintRounds(int count) {
    return 'Напечатать счёт · $count заказа';
  }

  @override
  String billPickerAlready(int count) {
    return '$count уже в счёте';
  }

  @override
  String get ingredientsHint => 'Ингредиенты (через запятую)';

  @override
  String get prepTimeHint => 'Время готовки';

  @override
  String get minutesShort => 'мин';

  @override
  String get cancelRequestBannerTitle => 'Ожидает решения по отказу';

  @override
  String cancelRequestBannerBody(String dish, String table) {
    return '$dish · $table';
  }

  @override
  String cancelRequestBannerBodyNoTable(String dish) {
    return '$dish';
  }

  @override
  String comboOfDishes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Комбо · $count блюда',
      many: 'Комбо · $count блюд',
      few: 'Комбо · $count блюда',
      one: 'Комбо · $count блюдо',
    );
    return '$_temp0';
  }

  @override
  String comboSlotIncluded(int index, int total) {
    return '$index из $total · включено';
  }

  @override
  String comboSlotChoice(int index, int total, String slot) {
    return '$index из $total · $slot на выбор';
  }

  @override
  String get comboSwap => 'Заменить';

  @override
  String comboPrice(String price) {
    return 'Комбо $price';
  }

  @override
  String comboPriceWithExtras(String price, String extras) {
    return 'Комбо $price + добавки $extras';
  }

  @override
  String comboSaving(String amount) {
    return 'выгода $amount';
  }

  @override
  String get addToCartShort => 'В корзину';

  @override
  String get addPortion => 'Добавить порцию';

  @override
  String get portionNameHint => 'Маленькая / 30 см';

  @override
  String get portionDeltaHint => 'Надбавка к цене';

  @override
  String get portionLabel => 'Порция';

  @override
  String get portionRequired => 'Выберите порцию';

  @override
  String get addOnsLabel => 'Добавки';

  @override
  String get basketEmpty => 'Корзина пуста';

  @override
  String get orderDetails => 'Детали заказа';

  @override
  String get orderDetailsUntouched => 'В зале · без комментария';

  @override
  String get listJoinAnd => 'и';

  @override
  String orderDetailsMissing(String what) {
    return 'Укажите $what';
  }

  @override
  String get change => 'Изменить';

  @override
  String get servingMethod => 'Способ подачи';

  @override
  String get fieldPhone => 'телефон';

  @override
  String get fieldAddress => 'адрес';

  @override
  String get done => 'Готово';

  @override
  String orderNumberSent(int number) {
    return 'Заказ № $number отправлен';
  }

  @override
  String get fieldTable => 'стол';

  @override
  String get writeOffOpen => 'Закрыть без оплаты';

  @override
  String writeOffExplain(String amount) {
    return '$amount не будут получены. Это записывается к заказу, с вашим именем.';
  }

  @override
  String get writeOffReason => 'Причина';

  @override
  String get writeOffReasonHint => 'например: админ ресторана поел в долг';

  @override
  String writeOffConfirm(String amount) {
    return 'Списать $amount и закрыть';
  }

  @override
  String get moneyDialogTitle => 'Деньги по заказу';

  @override
  String get moneyDialogHowMuch => 'Из чего сумма';

  @override
  String get moneyDialogHowPaid => 'Чем оплачено';

  @override
  String get moneyDialogNothingPaid => 'Оплат ещё не было';

  @override
  String get moneyDialogWrittenOff => 'Списано';

  @override
  String get moneyDialogOpen => 'Подробнее';

  @override
  String roundLabel(int number) {
    return 'РАУНД $number';
  }

  @override
  String get paymentReceived => 'Сколько получено';

  @override
  String get paymentReceivedHintCash => 'Больше суммы — посчитаем сдачу';

  @override
  String get paymentReceivedHintCard => 'Не больше остатка';

  @override
  String get paymentCardTooBig => 'Картой нельзя взять больше остатка';

  @override
  String get paymentApplied => 'Пойдёт в счёт';

  @override
  String get paymentTitle => 'Оплата';

  @override
  String get paymentCash => 'Наличные';

  @override
  String get paymentCard => 'Карта';

  @override
  String get paymentTotal => 'Итого';

  @override
  String get paymentPaid => 'Оплачено';

  @override
  String get paymentDue => 'К оплате';

  @override
  String get paymentChange => 'Сдача';

  @override
  String get paymentCardLastFour => 'Последние 4 цифры';

  @override
  String paymentTake(String amount) {
    return 'Принять $amount';
  }

  @override
  String get paymentHalf => 'Половина';

  @override
  String get paymentAll => 'Всё';

  @override
  String get statusServed => 'Подано';

  @override
  String get stoplisted => 'Закончилось';

  @override
  String get printerRoleLabel => 'Роль';

  @override
  String get printerRoleKitchen => 'Кухонная станция';

  @override
  String get printerRoleReceipt => 'Чек-принтер';

  @override
  String get receiptPrinter => 'Чек-принтер';

  @override
  String get oneReceiptPerBranch =>
      'Чек-принтер один на филиал — сохранение заменит текущий.';

  @override
  String get deleteReceiptPrinter => 'Убрать чек-принтер';

  @override
  String get deleteReceiptPrinterConfirm =>
      'Счета перестанут печататься, пока не задан другой. Убрать?';

  @override
  String get pleaseEnterPrinterIp => 'Введите IP-адрес принтера';

  @override
  String get invalidIpAddress => 'Введите корректный IPv4-адрес';

  @override
  String get invalidPort => 'Порт должен быть от 1 до 65535';

  @override
  String deleteStationDetach(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'К станции привязано $count блюда — они останутся без принтера.',
      many: 'К станции привязано $count блюд — они останутся без принтера.',
      few: 'К станции привязано $count блюда — они останутся без принтера.',
      one: 'К станции привязано $count блюдо — оно останется без принтера.',
    );
    return '$_temp0';
  }

  @override
  String get kitchenStation => 'Станция';

  @override
  String get kitchenStationHint => 'Куда печатается тикет на это блюдо';

  @override
  String get noKitchenStation => 'Без станции';

  @override
  String get noStationsConfigured =>
      'Станций пока нет — добавьте в разделе «Принтеры»';

  @override
  String stationDishesNotPrinting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count блюда привязаны сюда и не печатаются',
      many: '$count блюд привязаны сюда и не печатаются',
      few: '$count блюда привязаны сюда и не печатаются',
      one: '$count блюдо привязано сюда и не печатается',
    );
    return '$_temp0';
  }

  @override
  String get testPrinter => 'Проверить';

  @override
  String get printerReady => 'Готов';

  @override
  String get printerPaperLow => 'Бумага заканчивается';

  @override
  String get printerFaultPaperOut => 'Нет бумаги';

  @override
  String get printerFaultCoverOpen => 'Открыта крышка';

  @override
  String get printerFaultOffline => 'Не в сети';

  @override
  String get printerFaultUnreachable => 'Не отвечает';

  @override
  String get printerStatusUnknown => 'Отвечает, но статус не сообщает';

  @override
  String get pleaseSelectStation => 'Выберите, где готовится блюдо';

  @override
  String get kitchenStationRequired => 'Каждое блюдо где-то печатается';

  @override
  String get stationHasDishes =>
      'Сначала переведите её блюда на другую станцию';

  @override
  String get ticketDestination => 'Куда идут тикеты';

  @override
  String get ticketModePrinter => 'Принтер';

  @override
  String get ticketModeScreen => 'Экран';

  @override
  String get ticketModeBoth => 'Оба';

  @override
  String get stationOnScreen => 'На экране';

  @override
  String get joinTables => 'Соединить столы';

  @override
  String get joinedTables => 'Соединённые столы';

  @override
  String joinTablesHint(String name) {
    return 'Столы этого зала. Открытый счёт присоединённого стола переедет на «$name» отдельным счётом.';
  }

  @override
  String get noFreeTablesToJoin => 'В этом зале нет свободных столов';

  @override
  String get splitTables => 'Разъединить';

  @override
  String get joinAction => 'Соединить';

  @override
  String get moveOrder => 'Пересадить';

  @override
  String get moveOrderHint =>
      'Свободные столы. Заказ сохранит свой номер и всё, что в нём есть.';

  @override
  String get noFreeTablesToMove => 'Свободных столов сейчас нет';

  @override
  String get moveAction => 'Пересадить';

  @override
  String orderMoved(String name) {
    return 'Заказ переведён на «$name»';
  }

  @override
  String get orderTypeStaff => 'Персонал';

  @override
  String get staffForWhom => 'Для кого (необязательно)';

  @override
  String get moveOrderAnywhereHint =>
      'Любой стол: за занятым заказ встанет отдельным счётом. Или переведите его без стола.';

  @override
  String get moveTableBusy => 'занят — отдельным счётом';

  @override
  String get moveWithoutTable => 'Без стола';

  @override
  String orderMovedToKind(String kind) {
    return 'Заказ переведён: $kind';
  }

  @override
  String get moveNeedsAddress => 'Для доставки нужен адрес';

  @override
  String get moveIntoOrder => 'В другой заказ';

  @override
  String get moveIntoOrderHint =>
      'Блюда перейдут в выбранный заказ, этот отменится пустым. Адрес, курьер и доставка остаются у выбранного.';

  @override
  String get moveIntoOrderNone => 'Других открытых заказов этого вида нет';

  @override
  String orderMergedInto(String number) {
    return 'Заказ влит в №$number';
  }

  @override
  String get mergeNeedsNewerBox =>
      'Бокс пока не умеет объединять заказы — обновите бокс';

  @override
  String get noLiveOrders => 'Открытых заказов нет';

  @override
  String get reservations => 'Брони';

  @override
  String reservationsSummary(int count) {
    return '$count на сегодня';
  }

  @override
  String get bookingNew => 'Новая бронь';

  @override
  String get bookingConfirm => 'Подтвердить';

  @override
  String get bookingDecline => 'Отказать';

  @override
  String get bookingSeat => 'Посадить';

  @override
  String get bookingNoShow => 'Не пришли';

  @override
  String get bookingAssignTable => 'Назначить стол';

  @override
  String get bookingChangeTable => 'Поменять стол';

  @override
  String get receiptLogoTitle => 'Логотип на чеке';

  @override
  String get receiptLogoSubtitle => 'Печатается сверху чека гостю';

  @override
  String get receiptLogoNone => 'Логотипа на чеке нет';

  @override
  String get receiptLogoHint =>
      'PNG, плотный чёрный на белом. Серого у принтера нет: бледные цвета и тонкие линии пропадут.';

  @override
  String get receiptLogoChoose => 'Выбрать файл';

  @override
  String get receiptLogoReplace => 'Заменить';

  @override
  String get receiptLogoRemove => 'Убрать';

  @override
  String receiptLogoSize(int width, int height) {
    return '$width×$height точек на бумаге';
  }

  @override
  String get loginOtherTenant => 'Передать кассу другому филиалу';

  @override
  String get setupCancel => 'Оставить как есть';

  @override
  String get setupHandoverTitle => 'Передать кассу другому филиалу';

  @override
  String get setupHandoverSubtitle =>
      'Эта касса уже привязана к филиалу. Вход под другой учётной записью владельца сотрёт её и скачает его филиал.';

  @override
  String get setupTitle => 'Настройка кассы';

  @override
  String get setupSubtitle =>
      'Эта коробка ещё не привязана к филиалу. Войдите под учётной записью владельца, чтобы привязать её.';

  @override
  String get setupWipeWarning =>
      'Привязка сотрёт с коробки всё и заново скачает филиал с сервера. Заказы и оплаты, ещё не отправленные на сервер, будут потеряны безвозвратно. Не делайте этого на кассе, которая работает смену.';

  @override
  String get setupWipeConfirm =>
      'Понимаю, что коробка будет очищена, а неотправленные заказы потеряны';

  @override
  String get setupOwnerLogin => 'Телефон владельца';

  @override
  String get setupOwnerPassword => 'Пароль';

  @override
  String get setupBind => 'Привязать к филиалу';

  @override
  String get setupWorking =>
      'Очищаем коробку и скачиваем филиал. Это может занять несколько минут.';

  @override
  String get setupWrongCredentials =>
      'Сервер не принял этот телефон или пароль';

  @override
  String get setupFailed => 'Не удалось привязать коробку';

  @override
  String get setupNeedsManager =>
      'Войдите как владелец или управляющий и откройте «Настройки системы» → «Принтеры».';

  @override
  String get loginHandoverInSettings =>
      'Чтобы передать кассу другому филиалу, войдите как владелец или управляющий и откройте «Настройки системы» → «Принтеры».';

  @override
  String get setupNeedsLoginTitle => 'Сессия закончилась';

  @override
  String get setupNeedsManagerTitle =>
      'Передать кассу может только управляющий';

  @override
  String get setupNeedsLogin => 'Войдите снова и повторите передачу кассы.';

  @override
  String setupUnsentCount(int count) {
    return 'Не отправлено на сервер, записей: $count';
  }

  @override
  String get loginTillStopped => 'Касса не синхронизируется с сервером';

  @override
  String get setupPickBranch => 'Какой это филиал?';

  @override
  String get setupPickBranchHint =>
      'У этой учётной записи их несколько. Коробка будет держать тот, который выберете.';

  @override
  String get setupBackToOwner => 'Войти под другой учётной записью';

  @override
  String setupBound(String branch) {
    return 'Привязано к «$branch»';
  }

  @override
  String get setupBoundHint =>
      'Данные скачиваются. Сотрудники уже могут входить.';

  @override
  String get setupContinue => 'К входу';

  @override
  String get bookingOverrideTitle => 'Гостей посадили за забронированный стол';

  @override
  String bookingOverrideBody(String table, String name, String time) {
    return '$table держали для $name на $time';
  }

  @override
  String bookingOverrideBy(String who) {
    return 'Посадил: $who';
  }

  @override
  String get bookingPreorder => 'Заказано заранее';

  @override
  String bookingPreorderWaiting(String time) {
    return 'Кухня получит в $time';
  }

  @override
  String bookingPreorderCooking(String time) {
    return 'На кухне с $time';
  }

  @override
  String get bookingPreorderHeld => 'Ждёт своего часа';

  @override
  String get bookingPreorderCancelled => 'Снят';

  @override
  String get bookingNoTable => 'стол не назначен';

  @override
  String bookingGuests(int count) {
    return '$count гостя';
  }

  @override
  String get bookingsNoTable => 'Без стола';

  @override
  String bookingsOnTable(int count, Object at) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$at · броней: $count',
      one: '$at · одна бронь',
    );
    return '$_temp0';
  }

  @override
  String get bookingsEmpty => 'Броней пока нет';

  @override
  String bookingArrived(String name) {
    return 'Новая бронь: $name';
  }

  @override
  String get bookingStatusPending => 'Не подтверждена';

  @override
  String get bookingStatusConfirmed => 'Подтверждена';

  @override
  String get bookingStatusSeated => 'Гости за столом';

  @override
  String get bookingStatusCompleted => 'Завершена';

  @override
  String get bookingStatusCancelled => 'Отменена';

  @override
  String get bookingStatusNoShow => 'Не пришли';

  @override
  String get bookingGuestName => 'Гость';

  @override
  String get bookingPhone => 'Телефон';

  @override
  String get bookingWhen => 'Когда';

  @override
  String get bookingGuestsCount => 'Гостей';

  @override
  String get bookingUntil => 'До';

  @override
  String get bookingUntilAny => 'Сколько захотят';

  @override
  String bookingFreeFrom(String at) {
    return 'Стол свободен с $at';
  }

  @override
  String get bookingClearEnd => 'Убрать время';

  @override
  String bookingLastsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count часов',
      few: '$count часа',
      one: '1 час',
    );
    return '$_temp0';
  }

  @override
  String bookingLastsMinutes(int count) {
    return '$count мин';
  }

  @override
  String get bookingTooLong => 'Не дольше 12 часов';

  @override
  String get bookingNotes => 'Комментарий';

  @override
  String get orderStatusPending => 'Новый';

  @override
  String orderSettledAt(String when) {
    return 'закрыт $when';
  }

  @override
  String orderWaiting(String age) {
    return 'висит $age';
  }

  @override
  String ageMinutes(int m) {
    return '$m мин';
  }

  @override
  String ageHours(int h, int m) {
    return '$h ч $m мин';
  }

  @override
  String ageDays(int d, int h) {
    return '$d д $h ч';
  }

  @override
  String get orderStatusAwaitingAcceptance => 'Ждёт приёма';

  @override
  String get orderStatusAccepted => 'Принят';

  @override
  String get orderStatusCooking => 'Готовится';

  @override
  String get orderStatusReady => 'Готов';

  @override
  String get orderStatusServed => 'Подан';

  @override
  String get orderStatusOutForDelivery => 'В пути';

  @override
  String get orderStatusDelivered => 'Доставлен';

  @override
  String get handOverOrder => 'Выдать';

  @override
  String get orderHandedOver => 'Выдан';

  @override
  String get orderStatusClosed => 'Завершён';

  @override
  String get orderStatusCancelled => 'Отменён';

  @override
  String get dishNote => 'Комментарий на кухню';

  @override
  String get dishNoteHint => 'без лука, прожарка…';

  @override
  String get summary => 'Сводка';

  @override
  String get navSubSummary => 'Как идёт день';

  @override
  String get periodToday => 'Сегодня';

  @override
  String get periodWeek => 'Неделя';

  @override
  String get periodMonth => 'Месяц';

  @override
  String get periodAll => 'Всё время';

  @override
  String get reportTurnover => 'Выручка';

  @override
  String get reportRefresh => 'Обновить';

  @override
  String get reportPrint => 'Печать';

  @override
  String get reportPrintNothing => 'Отчёт ещё не загрузился — печатать нечего';

  @override
  String get reportOrders => 'Заказов';

  @override
  String get reportAverageCheck => 'Средний чек';

  @override
  String get reportServiceCharge => 'Обслуживание';

  @override
  String get reportDiscounts => 'Скидки';

  @override
  String get reportWriteOff => 'Списано';

  @override
  String get reportCancelled => 'Отменённых заказов';

  @override
  String get reportByHour => 'Когда заполняется зал';

  @override
  String get reportGroupHours => 'По часам';

  @override
  String get reportGroupWeekdays => 'По дням недели';

  @override
  String get weekdayMonShort => 'Пн';

  @override
  String get weekdayTueShort => 'Вт';

  @override
  String get weekdayWedShort => 'Ср';

  @override
  String get weekdayThuShort => 'Чт';

  @override
  String get weekdayFriShort => 'Пт';

  @override
  String get weekdaySatShort => 'Сб';

  @override
  String get weekdaySunShort => 'Вс';

  @override
  String get reportTopDishes => 'Что продаётся';

  @override
  String get reportKitchen => 'Кухня';

  @override
  String get reportCookTime => 'Время до готовности';

  @override
  String get reportForgottenTickets => 'Забыли на экране';

  @override
  String get reportForgottenHint =>
      'Блюда, отмеченные готовыми больше чем через 2 часа после отправки на кухню. В расчёт времени готовности не входят.';

  @override
  String get reportCooked => 'Отмечено готовыми';

  @override
  String get reportRefusals => 'Отказов кухни';

  @override
  String get reportNoScreenKitchen =>
      'За этот период кухня с экрана не отвечала';

  @override
  String get reportNothingYet => 'За этот период ещё ничего не закрыто';

  @override
  String reportMinutes(int count) {
    return '$count мин';
  }

  @override
  String reportPieces(int count) {
    return '$count шт';
  }

  @override
  String get printerLanguage => 'Печатает на';

  @override
  String deliveryOrdersSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заказа в работе',
      many: '$count заказов в работе',
      few: '$count заказа в работе',
      one: '$count заказ в работе',
      zero: 'нет заказов в работе',
    );
    return '$_temp0';
  }

  @override
  String get noDeliveryOrders => 'Заказов на доставку пока нет';

  @override
  String get menuEmptyHint =>
      'На этом сервере нет активных категорий с блюдами';

  @override
  String get needsSettingsRight =>
      'Чековый принтер может менять только менеджер';

  @override
  String get newOrder => 'Новый заказ';

  @override
  String get newOrderClearsBasketTitle => 'Начать новый заказ?';

  @override
  String newOrderClearsBasket(int count, String type) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count позиции',
      many: '$count позиций',
      few: '$count позиции',
      one: '$count позиция',
    );
    return 'В корзине $_temp0 другого заказа — $type. Новый заказ её очистит.';
  }

  @override
  String get newOrderStart => 'Начать новый';

  @override
  String newOrderBannerTitle(String number) {
    return 'Новый заказ #$number';
  }

  @override
  String newOrderBannerBody(String where) {
    return 'Поступил: $where';
  }

  @override
  String get couriers => 'Курьеры';

  @override
  String get courierPhone => 'Телефон';

  @override
  String get courierName => 'Имя';

  @override
  String get courierVehicle => 'Транспорт';

  @override
  String get vehicleBike => 'Мотоцикл';

  @override
  String get vehicleCar => 'Машина';

  @override
  String get vehicleOnFoot => 'Пешком';

  @override
  String get noCouriersYet => 'Курьеров пока нет. Добавьте первого!';

  @override
  String get courierFree => 'Свободен';

  @override
  String get waitingForCourier => 'Ждут курьера';

  @override
  String get assignCourier => 'Назначить';

  @override
  String get pickCourier => 'Кто повезёт';

  @override
  String get statusPickedUp => 'В пути';

  @override
  String get statusDelivered => 'Доставлено';

  @override
  String get statusFailed => 'Не доставлено';

  @override
  String get reassignCourier => 'Передать другому';

  @override
  String get couriersInStaff => 'Курьеры';

  @override
  String get pickCourierNote =>
      'Курьеру придёт уведомление, он примет или откажется';

  @override
  String get courierOffline => 'Не в сети';

  @override
  String get courierBusy => 'На заказе';

  @override
  String get statusPendingAcceptance => 'Ждём ответа курьера';

  @override
  String get statusAccepted => 'Принял';

  @override
  String get statusRejected => 'Отказался';

  @override
  String get statusOnTheRoad => 'В пути';

  @override
  String get unassignCourier => 'Снять с заказа';

  @override
  String get addCourier => 'Добавить курьера';

  @override
  String get addCourierNote =>
      'Пароль, не PIN — по нему курьер входит в своё приложение';

  @override
  String get courierPassword => 'Пароль';

  @override
  String get courierPasswordTooShort => 'Пароль минимум из четырёх символов';

  @override
  String get standCourierDown => 'Снять с линии';

  @override
  String standCourierDownConfirm(Object name) {
    return 'Убрать $name из списка? Завершённые доставки за ним останутся.';
  }

  @override
  String get courierStoodDown => 'Снят с линии';

  @override
  String get bringCourierBack => 'Вернуть';

  @override
  String get receiptDesign => 'Дизайн чека';

  @override
  String get receiptDesignSub =>
      'Что печатается вокруг заказа — так, как это наберёт принтер';

  @override
  String get receiptSlogan => 'Слоган';

  @override
  String get receiptSloganHint => 'Каждое утро — свежее';

  @override
  String get receiptAddressField => 'Адрес';

  @override
  String get receiptAddressHint => 'Гарашсызлык 12, Ашхабад';

  @override
  String get receiptPhoneField => 'Телефон';

  @override
  String get receiptFooterField => 'Последние слова';

  @override
  String get receiptFooterHint => 'Спасибо — ждём снова';

  @override
  String get receiptSizeNormal => 'Обычный';

  @override
  String get receiptSizeTall => 'Высокий';

  @override
  String get receiptSizeBig => 'Крупный';

  @override
  String get receiptShowLogo => 'Печатать логотип';

  @override
  String get receiptShowQr => 'Печатать QR';

  @override
  String get receiptPreview => 'На бумаге';

  @override
  String get receiptPreviewQr => 'QR-код';

  @override
  String receiptFontNote(int width) {
    return 'Термопринтер печатает своим шрифтом, $width символов в строке. Ему можно задать только размер, жирность и выравнивание.';
  }

  @override
  String get receiptSaved => 'Дизайн чека сохранён';

  @override
  String get receiptTapHint =>
      'Слева — что печатается, справа — как это ляжет на бумагу';

  @override
  String get receiptSectionTop => 'Верх';

  @override
  String get receiptSectionTopSub => 'Всё, что печатается над заказом';

  @override
  String get receiptSectionTable => 'Таблица';

  @override
  String get receiptSectionTableSub => 'Блюда и суммы в рамке';

  @override
  String get receiptSectionBottom => 'Низ';

  @override
  String get receiptSectionBottomSub => 'Всё, что печатается под суммами';

  @override
  String get receiptSameWords => 'Те же слова, что и сверху — меняются вместе';

  @override
  String get receiptPrintHere => 'Печатать здесь';

  @override
  String get receiptNotPrinted => 'не печатается';

  @override
  String get receiptStyleBoldShort => 'жирный';

  @override
  String get receiptStyleBold => 'Жирный';

  @override
  String get receiptStyleSize => 'Размер';

  @override
  String get receiptStyleFramedNote =>
      'Этот блок стоит в рамке таблицы. Крупный шрифт вдвое шире, и колонки перестают сходиться — поэтому здесь меняется только жирность.';

  @override
  String get receiptStyleReset => 'Вернуть как было';

  @override
  String get receiptBlockName => 'Название кафе';

  @override
  String get receiptBlockSlogan => 'Слоган';

  @override
  String get receiptBlockAddress => 'Адрес';

  @override
  String get receiptBlockPhone => 'Телефон';

  @override
  String get receiptBlockOrder => 'Номер заказа и стол';

  @override
  String get receiptBlockStamp => 'Дата и время';

  @override
  String get receiptBlockTableHeader => 'Шапка таблицы';

  @override
  String get receiptBlockItems => 'Строки заказа';

  @override
  String get receiptBlockSummary => 'Промежуточные суммы';

  @override
  String get receiptBlockTotal => 'Итого';

  @override
  String get receiptBlockQrCaption => 'Подпись под QR';

  @override
  String get receiptBlockFooter => 'Последние слова';

  @override
  String get deliveryTab => 'Доставка';

  @override
  String get orderingTab => 'Приём заказов';

  @override
  String get openingHoursTab => 'Часы работы';

  @override
  String get deliveryHint =>
      'Цена поездки берётся отсюда для каждого заказа на доставку. Раньше её вводили руками, и одна и та же поездка стоила по-разному.';

  @override
  String get deliveryFeeField => 'Цена доставки';

  @override
  String get minOrderField => 'Минимальный заказ';

  @override
  String get freeDeliveryFromField => 'Бесплатно от';

  @override
  String get freeDeliveryOff => 'Не делать бесплатной';

  @override
  String get freeDeliveryHint =>
      'Пусто — доставка платная всегда. Ноль сделал бы её бесплатной для всех.';

  @override
  String get deliveryEtaField => 'Время доставки, мин';

  @override
  String get deliveryEtaFrom => 'от';

  @override
  String get deliveryEtaTo => 'до';

  @override
  String get deliveryRadiusField => 'Радиус доставки, км';

  @override
  String get courierFeeField => 'Гонорар курьера';

  @override
  String get orderingChannels => 'Какие заказы принимаем';

  @override
  String get orderingChannelsHint =>
      'Эти переключатели касаются гостя — планшетов и сайта. Касса принимает заказ в любом случае.';

  @override
  String get channelDineIn => 'В зале';

  @override
  String get channelDelivery => 'Доставка';

  @override
  String get channelTakeaway => 'На вынос';

  @override
  String get pauseOrders => 'Пауза приёма заказов';

  @override
  String get pauseOrdersHint =>
      'Пауза снимается сама — никому не придётся вспоминать, что её включили.';

  @override
  String pauseForMinutes(int minutes) {
    return 'На $minutes мин';
  }

  @override
  String pausedUntil(String time) {
    return 'Заказы на паузе до $time';
  }

  @override
  String get resumeOrders => 'Снять паузу';

  @override
  String get bookingRules => 'Правила брони';

  @override
  String get acceptsReservationsLabel => 'Принимать брони';

  @override
  String get allowsPreorderLabel => 'Разрешить предзаказ';

  @override
  String get guestOnlySetting => 'Действует на гостевой стороне';

  @override
  String get bookingSlotLabel => 'Шаг слота';

  @override
  String get bookingHorizonLabel => 'Бронь вперёд, дней';

  @override
  String get tableHoldLabel => 'Держать стол, мин';

  @override
  String get lastSeatingLabel => 'Последняя посадка, мин до закрытия';

  @override
  String get hoursHint =>
      'День может держать несколько интервалов — например, перерыв на обед. Интервал, который закрывается раньше, чем открылся, идёт за полночь.';

  @override
  String hoursOpenNow(String time) {
    return 'Сейчас открыто, до $time';
  }

  @override
  String hoursClosedNow(String time) {
    return 'Сейчас закрыто, откроется в $time';
  }

  @override
  String get hoursNotSet => 'Часы не заданы — заведение считается открытым';

  @override
  String get hoursClosedDay => 'Выходной';

  @override
  String get hoursAddRange => 'Ещё интервал';

  @override
  String get hoursSaved => 'Часы работы сохранены';

  @override
  String get settingsSavedToast => 'Настройки сохранены';

  @override
  String get specialDays => 'Особые дни';

  @override
  String get specialDaysHint =>
      'Праздники и сокращённые дни. Они перебивают обычное расписание на свою дату.';

  @override
  String get specialDayAdd => 'Добавить дату';

  @override
  String get specialDayClosed => 'Закрыто весь день';

  @override
  String get specialDayNote => 'Пометка';

  @override
  String get weekdaySun => 'Воскресенье';

  @override
  String get weekdayMon => 'Понедельник';

  @override
  String get weekdayTue => 'Вторник';

  @override
  String get weekdayWed => 'Среда';

  @override
  String get weekdayThu => 'Четверг';

  @override
  String get weekdayFri => 'Пятница';

  @override
  String get weekdaySat => 'Суббота';

  @override
  String get syncOnline => 'Синхронизация';

  @override
  String get syncOffline => 'Нет связи с сервером';

  @override
  String syncPending(int count) {
    return 'Ждут отправки: $count';
  }

  @override
  String get syncUnknown => 'Связь не проверена';

  @override
  String get syncOffNote => 'Синхронизация выключена';

  @override
  String courierPaidAction(String amount) {
    return 'Курьер оплатил $amount';
  }

  @override
  String courierWillCollect(String amount) {
    return 'С гостя возьмёт $amount';
  }

  @override
  String courierWillPayOnPickup(String amount) {
    return 'Курьер заплатит $amount при получении';
  }

  @override
  String get courierPaysCafe => 'Курьер платит кафе';

  @override
  String courierPaidConfirmTitle(String amount) {
    return 'Принять $amount от курьера?';
  }

  @override
  String courierPaidConfirmBody(String courier, String guestAmount) {
    return 'Наличными, в текущую смену. $courier возьмёт с гостя $guestAmount.';
  }

  @override
  String get stageCourierToPay => 'Готов · ждёт оплаты курьера';

  @override
  String get stageTakenUnpaid => 'Забрал без оплаты';

  @override
  String stageTakenUnpaidOwes(String courier, String amount) {
    return '$courier должен $amount';
  }

  @override
  String get stagePaidOnTheWay => 'Оплачено курьером · в пути';

  @override
  String get stagePaidWaiting => 'Оплачено курьером';

  @override
  String stagePaidWaitingSub(String amount) {
    return '$amount · ждёт заказ';
  }

  @override
  String stageOnTheWayFor(String amount, int minutes) {
    return '$amount · в пути $minutes мин';
  }

  @override
  String get stagePaidOnline => 'Оплачено онлайн';

  @override
  String stageNotDelivered(String reason) {
    return 'Не доставлен · $reason';
  }

  @override
  String get failReasonNoAnswer => 'Не отвечает';

  @override
  String get failReasonWrongAddress => 'Неверный адрес';

  @override
  String get failReasonRefused => 'Гость отказался';

  @override
  String get failReasonOther => 'Другое';

  @override
  String deliveredSummary(String courier, String amount, String time) {
    return '$courier · оплатил $amount · доставлен $time';
  }

  @override
  String deliveredAtTime(String time) {
    return 'Доставлен $time';
  }

  @override
  String get foodReturned => 'Еда вернулась';

  @override
  String foodReturnedCaption(String amount) {
    return 'Вернуть курьеру $amount, заказ отменится';
  }

  @override
  String get foodReturnedCaptionNoMoney =>
      'Курьер не платил — просто отменить заказ';

  @override
  String get waitingForFoodBack => 'Ждём, пока курьер привезёт еду';

  @override
  String foodReturnedConfirmTitle(String amount) {
    return 'Вернуть курьеру $amount?';
  }

  @override
  String get foodReturnedConfirmBody =>
      'Только если еда уже на кассе. Деньги выйдут из текущей смены, заказ отменится.';

  @override
  String get foodReturnedConfirmBodyNoMoney =>
      'Только если еда уже на кассе. Заказ отменится.';

  @override
  String giveBack(String amount) {
    return 'Вернуть $amount';
  }

  @override
  String reassignRefundBody(String amount, String courier) {
    return 'Вернуть $amount курьеру $courier? Новый курьер заплатит при получении.';
  }

  @override
  String get paidByCourierRow => 'Оплачено курьером';

  @override
  String get courierKeepsFeeRow => 'Доставку курьер берёт с гостя';

  @override
  String get otherPayment => 'Другая оплата';

  @override
  String get moneyNotSaved => 'Не прошло, деньги не записаны. Повторите.';

  @override
  String get courierLoadFailed => 'Не удалось загрузить курьера';

  @override
  String get deliveryFilterFailed => 'Не доставлены';

  @override
  String get deliveryFilterDelivered => 'Доставлены';

  @override
  String get deliveryFilterCourierPaid => 'Оплачено курьером';

  @override
  String get noDeliveriesCourierPaid => 'Нет заказов, оплаченных курьером';

  @override
  String courierPaidListSummary(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заказа на $amount',
      many: '$count заказов на $amount',
      few: '$count заказа на $amount',
      one: '$count заказ на $amount',
    );
    return '$_temp0';
  }

  @override
  String get closeAllOrders => 'Закрыть все заказы';

  @override
  String closeAllConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Закрыть $count заказа?',
      many: 'Закрыть $count заказов?',
      few: 'Закрыть $count заказа?',
      one: 'Закрыть $count заказ?',
    );
    return '$_temp0';
  }

  @override
  String closeAllConfirmBody(String amount) {
    return 'Курьеры уже заплатили $amount. Все заказы станут доставленными и закроются, новая оплата не создаётся.';
  }

  @override
  String closeAllResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Закрыто $count заказа',
      many: 'Закрыто $count заказов',
      few: 'Закрыто $count заказа',
      one: 'Закрыт $count заказ',
      zero: 'Ничего не закрыто',
    );
    return '$_temp0';
  }

  @override
  String closeAllFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не удалось закрыть $count:',
      many: 'Не удалось закрыть $count:',
      few: 'Не удалось закрыть $count:',
      one: 'Не удалось закрыть $count:',
    );
    return '$_temp0';
  }

  @override
  String get noDeliveriesLive => 'Доставок в работе нет';

  @override
  String get noDeliveriesFailed => 'Все доставки в порядке';

  @override
  String get needsPaymentRight => 'Нужно право принимать оплату';

  @override
  String get cancelOrderAction => 'Отменить заказ';

  @override
  String get needsAssignRight => 'Нужно право назначать курьеров';

  @override
  String get stageDeliveredAwaitingCard => 'Доставлен · ждёт оплаты картой';

  @override
  String get cardPaymentReceivedAction => 'Оплата картой получена';

  @override
  String cardPaymentConfirmTitle(String amount) {
    return 'Принять $amount картой?';
  }

  @override
  String get cardPaymentConfirmBody =>
      'Гость оплатил картой у двери. Заказ закроется.';

  @override
  String cardPaymentAmountCaption(String amount) {
    return '$amount — вся сумма заказа';
  }

  @override
  String get stockTab => 'Склад';

  @override
  String get navSubStock => 'Заготовки и остатки';

  @override
  String get stockOnHand => 'На остатке';

  @override
  String get productionTitle => 'Отметить приготовление';

  @override
  String get productionBatches => 'Закладок';

  @override
  String get productionOutput => 'Получилось';

  @override
  String get productionOutputHint => 'Взвесили? Поправьте число';

  @override
  String get productionOutputRequired => 'Укажите, сколько получилось';

  @override
  String get productionWillTake => 'Спишется со склада';

  @override
  String get productionSave => 'Готово';

  @override
  String productionSaved(String name) {
    return '$name: записано';
  }

  @override
  String get productionNothingToMake => 'Готовить пока нечего';

  @override
  String get productionNothingToMakeHint =>
      'Бульон, маринад, тесто — заведите техкарту в админке, и они появятся здесь';

  @override
  String get productionLoadFailed => 'Не удалось загрузить список заготовок';

  @override
  String get unitG => 'г';

  @override
  String get unitMl => 'мл';

  @override
  String get unitPcs => 'шт';

  @override
  String get receivingTitle => 'Приход';

  @override
  String get receivingSubtitle => 'Что привёз поставщик';

  @override
  String get receivingNumber => 'Номер накладной';

  @override
  String get receivingNumberHint => 'Как в бумаге';

  @override
  String get receivingSupplier => 'Поставщик';

  @override
  String get receivingSearch => 'Найти продукт';

  @override
  String get receivingPrintNote => 'Печать накладной';

  @override
  String get receivingQty => 'Сколько';

  @override
  String get receivingPrice => 'Цена за единицу';

  @override
  String get receivingLineTotal => 'Сумма';

  @override
  String get receivingTotal => 'Итого по накладной';

  @override
  String get receivingPost => 'Принять';

  @override
  String get receivingNothingTyped =>
      'Проставьте количество против того, что привезли';

  @override
  String get receivingNoProducts => 'Такого продукта нет';

  @override
  String get receivingDone => 'Принято';

  @override
  String get receivingInStock => 'Остаток';

  @override
  String get receivingLastPrice => 'Последняя цена';

  @override
  String get receivingUseLastPrice => 'Подставить';

  @override
  String get countTitle => 'Инвентаризация';

  @override
  String get countSubtitle => 'Что на самом деле лежит на полке';

  @override
  String get countPlace => 'Где считаем';

  @override
  String get countPrintSheet => 'Печать ведомости';

  @override
  String get countPrintWithExpected => 'Печатать учётные остатки';

  @override
  String get countPrintCategories => 'Какие категории печатать';

  @override
  String get countWholeBranch => 'Везде';

  @override
  String get countExpected => 'По учёту';

  @override
  String get countFound => 'Насчитано';

  @override
  String get countDifferences => 'Строк с расхождением';

  @override
  String get countPost => 'Провести';

  @override
  String get countNothingTyped => 'Впишите, сколько насчитали';

  @override
  String countReasonNeeded(String product) {
    return 'Укажите причину расхождения: $product';
  }

  @override
  String get countReasonMisposted => 'Ошибка проводки';

  @override
  String get countReasonShrinkage => 'Усушка';

  @override
  String get countOpen => 'Инвентаризация';

  @override
  String get countDone => 'Инвентаризация проведена';

  @override
  String get stockBalances => 'Остатки';

  @override
  String get stockSemiFinished => 'Заготовки';

  @override
  String get stockValue => 'На сумму';

  @override
  String get stockLow => 'Заканчивается';

  @override
  String stockBelowZero(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count продуктов в минусе — не оформили приготовление?',
      many: '$count продуктов в минусе — не оформили приготовление?',
      few: '$count продукта в минусе — не оформили приготовление?',
      one: '$count продукт в минусе — не оформили приготовление?',
    );
    return '$_temp0';
  }

  @override
  String get stockShowThem => 'Показать';

  @override
  String get stockShowAll => 'Показать все';

  @override
  String get stockNothingHeld => 'Пока ничего нет';

  @override
  String get stockNothingHeldHint =>
      'Примите накладную, и продукты появятся здесь';

  @override
  String get stockWriteOffTitle => 'Списание';

  @override
  String get stockWriteOffSubtitle => 'Пропало, и никто не продал';

  @override
  String get stockWriteOffReason => 'Причина';

  @override
  String get stockWriteOffNote => 'Комментарий';

  @override
  String get stockWriteOffNoteHint => 'Что случилось, в двух словах';

  @override
  String get stockWriteOffPost => 'Списать';

  @override
  String get stockWrittenOff => 'Списано';

  @override
  String get stockTransferTitle => 'Перемещение';

  @override
  String get stockTransferSubtitle => 'Тот же филиал, другое место';

  @override
  String get stockTransferFrom => 'Откуда';

  @override
  String get stockTransferTo => 'Куда';

  @override
  String get stockTransferPost => 'Переместить';

  @override
  String get stockTransferred => 'Перемещено';

  @override
  String get stockMoveQty => 'Сколько';

  @override
  String get stockMoveQtyRequired => 'Укажите количество';

  @override
  String get stockMovePickProduct => 'Сначала выберите продукт';

  @override
  String get stockHistory => 'История';

  @override
  String get stockHistorySubtitle => 'Все движения, сначала свежие';

  @override
  String get stockHistoryEmpty => 'Пока ничего не двигалось';

  @override
  String get stockHistoryEmptyHint =>
      'Приход, продажа или списание — и здесь появится строка';

  @override
  String get stockHistoryWeek => '7 дней';

  @override
  String get stockHistoryMonth => '30 дней';

  @override
  String get stockHistoryAll => 'Всё время';

  @override
  String get stockHistoryIn => 'Пришло';

  @override
  String get stockHistoryOut => 'Ушло';

  @override
  String get stockHistoryWasted => 'Списано';

  @override
  String get stockHistoryAllReasons => 'Все причины';

  @override
  String get stockHistoryMore => 'Показать ещё';

  @override
  String stockHistoryShowing(int shown, int total) {
    return 'Показано $shown из $total';
  }

  @override
  String get stockHistoryNowHolding => 'Сейчас на складе';

  @override
  String get moveReasonPurchase => 'Приход';

  @override
  String get moveReasonSale => 'Продажа';

  @override
  String get moveReasonSaleReturn => 'Возврат с чека';

  @override
  String get moveReasonProductionIn => 'Заготовка сделана';

  @override
  String get moveReasonProductionOut => 'Ушло в заготовку';

  @override
  String get moveReasonWaste => 'Списание';

  @override
  String get moveReasonTransferIn => 'Перемещение, приход';

  @override
  String get moveReasonTransferOut => 'Перемещение, расход';

  @override
  String get moveReasonCountAdj => 'Инвентаризация';

  @override
  String get folderPickSubtitle => 'В какой папке лежит';

  @override
  String get folderTakeOut => 'Вынести на верхний уровень';

  @override
  String get folderPutInto => 'Положить в папку';

  @override
  String get folderNoCandidates => 'Положить некуда';

  @override
  String get folderNoCandidatesHint =>
      'Папка — это пустая категория: заведите её без блюд, и положите эту внутрь';

  @override
  String get folderIsAFolderHint =>
      'Папки идут одним уровнем: папка → категория → блюда';

  @override
  String folderIsAFolder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Это уже папка: внутри $count категорий',
      few: 'Это уже папка: внутри $count категории',
      one: 'Это уже папка: внутри $count категория',
    );
    return '$_temp0';
  }

  @override
  String folderHolds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Папка · $count категорий',
      few: 'Папка · $count категории',
      one: 'Папка · $count категория',
    );
    return '$_temp0';
  }

  @override
  String get wasteSpoiled => 'Испортилось';

  @override
  String get wasteExpired => 'Просрочено';

  @override
  String get wasteBroken => 'Бой';

  @override
  String get wasteOther => 'Другое';

  @override
  String get editDish => 'Редактирование блюда';

  @override
  String get newDish => 'Новое блюдо';

  @override
  String get dishPhotoAndName => 'Фото и название';

  @override
  String get dishPhotoHint => 'Нажмите, чтобы добавить фото';

  @override
  String get dishIngredientsSection => 'Из чего состоит';

  @override
  String get dishPriceSection => 'Цена и время приготовления';

  @override
  String get dishWhereShown => 'Где показывать';

  @override
  String get dishWhereShownHint => 'Блюдо всегда хотя бы в одной категории.';

  @override
  String get dishPortionsSection => 'Порции';

  @override
  String get dishExtrasSection => 'Добавки';

  @override
  String get searchCategoryHint => 'Поиск по категориям';

  @override
  String get removeFromCategory => 'Убрать из категории';

  @override
  String removeFromCategoryConfirm(String category) {
    return 'Убрать блюдо из «$category»? В остальных оно останется.';
  }

  @override
  String get removeFromCategoryConfirmPlain =>
      'Убрать блюдо из этой категории?';

  @override
  String get remove => 'Убрать';

  @override
  String get discardChangesTitle => 'Выйти без сохранения?';

  @override
  String get discardChangesMessage => 'Введённое пропадёт.';

  @override
  String get discardChanges => 'Выйти';

  @override
  String get keepEditing => 'Остаться';

  @override
  String get dishPortionsHint =>
      'Размер и сколько он добавляет к цене. Без порций блюдо продаётся одним видом.';

  @override
  String get addAction => 'Добавить';

  @override
  String get dishPhotoChangeHint => 'Нажмите, чтобы заменить фото';

  @override
  String get stockCatalog => 'Справочник';

  @override
  String get catalogNewProduct => 'Новый ингредиент';

  @override
  String get catalogNewProductHint => 'То, что кухня держит и считает';

  @override
  String get catalogEditProduct => 'Ингредиент';

  @override
  String get catalogAdd => 'Добавить';

  @override
  String get catalogCountedIn => 'СЧИТАЕТСЯ В';

  @override
  String get catalogUnitLocked =>
      'По нему уже есть остаток — смена единицы переосмыслит все записанные числа.';

  @override
  String get catalogMinQty => 'Предупреждать ниже';

  @override
  String get catalogMinQtyHint => 'Пусто — не предупреждать';

  @override
  String get catalogPlannedYield => 'Одна партия даёт';

  @override
  String get catalogPlannedYieldHint =>
      'Только для того, что кухня готовит сама';

  @override
  String get catalogNameRequired => 'Назовите хотя бы на одном языке';

  @override
  String get catalogRetire => 'В архив';

  @override
  String get catalogDeleteForever => 'Удалить совсем';

  @override
  String catalogDeleteForeverConfirm(String name) {
    return 'Удалить «$name» из справочника? Это можно, только если позиция нигде не используется — вернуть её будет нельзя.';
  }

  @override
  String get catalogDeleteForeverHint =>
      'Удаление доступно, пока позиция нигде не числится: ни в техкартах, ни в приходах, ни в инвентаризациях.';

  @override
  String catalogRetireConfirm(String name) {
    return 'Убрать «$name» в архив? История останется, в новых строках предлагаться не будет.';
  }

  @override
  String get catalogTechCard => 'Техкарта';

  @override
  String get catalogAddLine => 'Добавить ингредиент';

  @override
  String get catalogNoLines =>
      'Пока пусто — без техкарты это ингредиент, а не заготовка.';

  @override
  String get catalogPerPortion => 'На порцию';

  @override
  String get catalogPortionHint =>
      'Сколько уходит с полки на одну порцию — из этого считается себестоимость, столько же списывается при продаже.';

  @override
  String get catalogLineNeedsQty => 'В каждой строке нужен вес брутто';

  @override
  String get catalogEmpty => 'Пока ничего не заведено';

  @override
  String get catalogEmptyHint =>
      'Заведите то, что держит кухня — муку, рис, бульон собственной варки';

  @override
  String get catalogBatch => 'Заготовка';

  @override
  String get catalogRetired => 'В архиве';

  @override
  String get catalogShowRetired => 'Показать архив';

  @override
  String get catalogGroups => 'Группы';

  @override
  String get catalogNewGroup => 'Новая группа';

  @override
  String get catalogGroup => 'Группа';

  @override
  String get catalogGroupRest => 'Остальные';

  @override
  String get stockPlaceNone => 'Без места';

  @override
  String get catalogPlace => 'Место хранения';

  @override
  String get catalogGroupsEmpty => 'Групп пока нет — весь склад одним списком';

  @override
  String get catalogGroupInUse => 'В работе';

  @override
  String get catalogGroupInUseHint =>
      'Выключенная остаётся у своих ингредиентов — они ждут в «Остальных».';

  @override
  String get catalogGroupOff => 'Выключена';

  @override
  String get catalogSuppliers => 'Поставщики';

  @override
  String get catalogPlaces => 'Места хранения';

  @override
  String get catalogNewSupplier => 'Новый поставщик';

  @override
  String get catalogNewPlace => 'Новое место хранения';

  @override
  String get catalogSupplierName => 'Название';

  @override
  String get catalogSupplierPhone => 'Телефон';

  @override
  String get catalogSupplierNote => 'Заметка';

  @override
  String get catalogSupplierNoteHint => 'Привозит по вторникам';

  @override
  String get catalogStillDelivering => 'Ещё возит';

  @override
  String get catalogStillDeliveringHint =>
      'Выключенный остаётся в старых накладных, но в новых не предлагается.';

  @override
  String get catalogPlaceInUse => 'В работе';

  @override
  String get catalogPlaceInUseHint =>
      'Выключенное сохраняет историю, но нового не принимает.';

  @override
  String get catalogPlaceDefault => 'Приход попадает сюда по умолчанию';

  @override
  String get catalogDirectoryEmpty => 'Пока пусто';

  @override
  String licenceBannerWarning(int days) {
    return 'Лицензия скоро закончится. Осталось дней: $days. Свяжитесь с Zakazet.';
  }

  @override
  String licenceBannerGrace(int days) {
    return 'Срок лицензии истёк. Пока всё работает. Осталось дней: $days. Свяжитесь с Zakazet.';
  }

  @override
  String licenceBannerLimited(int days) {
    return 'Срок лицензии истёк, онлайн-сервисы отключены. Дней до закрытия новых заказов: $days. Свяжитесь с Zakazet.';
  }

  @override
  String get licenceBannerBlocked =>
      'Срок лицензии истёк. Новые заказы закрываются со следующей смены, открытые можно оплатить и закрыть. Проверьте дату на кассе. Свяжитесь с Zakazet.';

  @override
  String get licenceOrderRefused =>
      'Новые заказы закрыты: срок лицензии истёк. Открытые заказы можно оплатить и закрыть. Проверьте дату на кассе. Свяжитесь с Zakazet.';

  @override
  String get licenceImportTitle => 'Лицензия';

  @override
  String get licenceImportSubtitle =>
      'Для кафе, которое давно без интернета: вставьте лицензию, присланную Zakazet';

  @override
  String get licenceImportField => 'Текст лицензии';

  @override
  String get licenceImportPaste => 'Вставить';

  @override
  String get licenceImportAction => 'Загрузить лицензию';

  @override
  String get licenceImportDone => 'Лицензия загружена';

  @override
  String get licenceImportNotJson =>
      'Это не лицензия. Скопируйте весь текст, присланный Zakazet.';

  @override
  String get licenceImportInvalid => 'Эта лицензия не подходит для этого кафе.';

  @override
  String get licenceImportShorter =>
      'На этой кассе уже есть лицензия с большим сроком.';

  @override
  String get licenceImportOff => 'На этой кассе лицензии не включены.';

  @override
  String get licenceImportFailed =>
      'Лицензия не загрузилась. Попробуйте ещё раз.';

  @override
  String get dishNeedsTechCard =>
      'Новому блюду нужна техкарта: укажите, что оно списывает со склада';

  @override
  String get dishTechCard => 'Техкарта';

  @override
  String get dishTechCardEmpty => 'Пока не описана';

  @override
  String dishTechCardLines(int count) {
    return '$count ингредиентов';
  }

  @override
  String get dishTechCardNoShelf =>
      'На складе пока нет ингредиентов — заведите их в разделе «Склад»';

  @override
  String get dishNoTechCard => 'без техкарты';

  @override
  String get foodCost => 'Фудкост';

  @override
  String get paperWidth => 'Ширина бумаги';

  @override
  String paperWidthMm(int mm) {
    return '$mm мм';
  }

  @override
  String get paperWidthHint => '58 мм подходит и для принтеров на 50 и 57 мм.';

  @override
  String get testPagePrinted =>
      'Тестовая страница напечатана. Обе рамки на ней должны закрываться у правого края бумаги.';

  @override
  String testPageNotPrinted(String reason) {
    return 'Тестовая страница не напечаталась: $reason';
  }

  @override
  String get printerModel => 'Модель принтера';

  @override
  String get printerModelHint =>
      'Xprinter подходит большинству принтеров. Выберите Zywell, если не печатаются русские буквы или линии таблицы.';

  @override
  String get onShiftNow => 'Сейчас на смене:';

  @override
  String get nobodyOnShift => 'Сейчас на смене никого';

  @override
  String onShiftSince(String time) {
    return 'с $time';
  }

  @override
  String get markDeliveredAction => 'Доставлен — завершить';

  @override
  String get markDeliveredCaption =>
      'Если курьер не отметил доставку в приложении';

  @override
  String get markDeliveredConfirmTitle => 'Заказ доставлен?';

  @override
  String get markDeliveredConfirmBody =>
      'Курьер отдал заказ гостю. Заказ завершится и уйдёт в историю.';

  @override
  String get markDeliveredNeedsBoxUpdate =>
      'Бокс устарел — обновите его, чтобы отмечать доставку здесь';

  @override
  String get cancelReasonClientNoShow => 'Клиент не взял заказ';

  @override
  String get kitchenCancelWindow => 'Отмена после кухни';

  @override
  String get kitchenCancelWindowHint =>
      'Столько минут после отправки на кухню кассир ещё может отменить заказ; дальше — только администратор филиала. Кухня получает чек отмены. 0 — после кухни только администратор. На доставку не распространяется.';

  @override
  String get kitchenCancelMinutesLabel => 'Кассир отменяет, мин';

  @override
  String get notTakenConfirmTitle => 'Клиент не взял заказ?';

  @override
  String get notTakenConfirmBody => 'Заказ отменится с этой причиной.';

  @override
  String notTakenConfirmBodyPaid(String amount) {
    return 'Курьеру вернётся $amount, заказ отменится с этой причиной.';
  }

  @override
  String get alsoPrintsAt => 'Печатать ещё на';

  @override
  String get alsoPrintsAtHint =>
      'Позиция целиком печатается и там. Готовность отмечает основная станция.';

  @override
  String get orderServices => 'Услуги заказа';

  @override
  String get orderServicesHint =>
      'Птичка — услуга в счёте. Обслуживание тоже здесь: снимете птичку — уйдёт из счёта.';

  @override
  String get orderServiceWaiveNote => 'Почему услугу убрали';

  @override
  String get orderServiceWaiveNoteHint =>
      'Банкет по договору, извинились перед гостем…';

  @override
  String get serviceChargeStaffShare => 'Доля персонала';

  @override
  String get serviceChargeStaffShareHint =>
      'Сколько процентов этой услуги идёт официантам. Пусто — услуга к их заработку отношения не имеет.';

  @override
  String get serviceChargeStaffShareInvalid =>
      'Доля персонала — от 0 до 100 процентов';

  @override
  String get serviceChargeOnBooking => 'Берётся за бронь';

  @override
  String get serviceChargeOnBookingHint =>
      'Встанет на заказ гостя, который бронировал стол, — один раз на бронь, а не на каждый заказ.';

  @override
  String get serviceChargeAuto => 'Ставится сама';

  @override
  String get serviceChargeAutoHint =>
      'Попадёт в каждый заказ за столом без участия кассира. С залом — только в заказы этого зала.';

  @override
  String get serviceChargeAutoEverywhere => 'Ставится сама на все столы';

  @override
  String serviceChargeAutoInHall(String hall) {
    return 'Ставится сама · $hall';
  }

  @override
  String get serviceChargeTable => 'Стол';

  @override
  String get serviceChargeAnyTable => 'Любой стол';

  @override
  String get editOrder => 'Изменить';

  @override
  String editOrderTitle(int number) {
    return 'Изменить заказ №$number';
  }

  @override
  String get editOrderHint =>
      'Снимите блюдо, поправьте адрес или телефон — и сохраните';

  @override
  String get orderLinesTitle => 'В заказе';

  @override
  String get orderKind => 'Тип заказа';

  @override
  String get removeFromOrder => 'Снять';

  @override
  String removeDishQuestion(String name) {
    return 'Снять «$name» с заказа?';
  }

  @override
  String get kitchenAlreadyHasDish =>
      'Кухня уже получила это блюдо — ей уйдёт отмена.';

  @override
  String get whoPaysForDish => 'Кто за него платит?';

  @override
  String get dishComingOff => 'Снимут';

  @override
  String get orderSaved => 'Заказ сохранён';

  @override
  String get orderMustKeepADish =>
      'В заказе должно остаться хотя бы одно блюдо';

  @override
  String orderFullId(int number) {
    return 'ID $number';
  }

  @override
  String get dishComposition => 'Состав';

  @override
  String get passStationLabel => 'Стол раздачи — все блюда';

  @override
  String get passStationHint =>
      'Сюда печатаются все блюда заказа, на какой бы станции их ни готовили.';

  @override
  String get passStationBadge => 'Раздача';

  @override
  String get barStationLabel => 'Бар — не на раздачу';

  @override
  String get barStationHint =>
      'Блюда, которые готовит только эта станция, не печатаются на столе раздачи.';

  @override
  String get barStationBadge => 'Бар';

  @override
  String get tillPrintersTitle => 'Принтеры касс';

  @override
  String get tillPrintersSubtitle =>
      'У каждой кассы может быть свой принтер чеков';

  @override
  String get thisTillPrinter => 'Принтер этой кассы';

  @override
  String get thisTillPrinterHint =>
      'Хранится на этом устройстве: счета с этой кассы печатаются на выбранном принтере.';

  @override
  String get branchDefaultPrinter => 'Принтер филиала по умолчанию';

  @override
  String get receiptPrinterDefaultTag => 'по умолчанию';

  @override
  String get addTillPrinter => 'Добавить принтер кассы';

  @override
  String get tillPrinterNameHint => 'Например, Касса 2';

  @override
  String get courierReceiptSwitch => 'Чек для курьеров';

  @override
  String get courierReceiptHint =>
      'На этом принтере печатается чек курьеру для заказов доставки. Такой принтер один: отметка снимается с прежнего.';

  @override
  String get courierBadge => 'Курьер';

  @override
  String get thisTillBadge => 'Эта касса';

  @override
  String get noTillPrintersYet =>
      'Принтеров касс пока нет — счета печатаются на принтере филиала.';

  @override
  String get printerActive => 'Активен';

  @override
  String get printerOff => 'Выключен';

  @override
  String get scheduledForLabel => 'Приготовить к';

  @override
  String get scheduledForAsap => 'Как можно скорее';

  @override
  String scheduledForAt(String time) {
    return 'к $time';
  }

  @override
  String get splitOrder => 'Разделить заказ';

  @override
  String get splitOrderHint =>
      'выбранное уйдёт в отдельный счёт за этим же столом';

  @override
  String get splitOrderConfirm => 'Вынести в новый заказ';

  @override
  String get splitOrderNothingPicked => 'Выберите, что вынести';

  @override
  String get splitOrderKeepOne =>
      'В этом заказе должно остаться хотя бы одно блюдо — чтобы перенести всё, пересадите стол';

  @override
  String get splitOrderDone => 'Заказ разделён — новый счёт за этим же столом';

  @override
  String get printReceipt => 'Напечатать чек';

  @override
  String get receiptSentToPrinter => 'Чек отправлен на печать';

  @override
  String get updateBoxToReprintClosed =>
      'Обновите бокс, чтобы печатать чек закрытого заказа';

  @override
  String get voidPaymentTitle => 'Отменить оплату';

  @override
  String voidPaymentConfirm(String amount) {
    return 'Отменить оплату $amount? Заказ снова станет неоплаченным.';
  }

  @override
  String get voidPaymentAction => 'Отменить';

  @override
  String get voidPaymentNone => 'Оплат по заказу нет';

  @override
  String get voidPaymentVoided => 'отменена';

  @override
  String get voidPaymentRefunded => 'возврат';

  @override
  String get serviceChargeWhere => 'Где ставится';

  @override
  String get serviceChargeAllTables => 'Все столы';

  @override
  String get serviceChargeWholeHall => 'Весь зал';

  @override
  String get serviceChargeWhereHint =>
      'Отметьте залы целиком или отдельные столы — одна услуга встанет на все отмеченные. Ничего не отмечено — на все столы.';

  @override
  String serviceChargeTablesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count стола',
      many: '$count столов',
      few: '$count стола',
      one: '$count стол',
    );
    return '$_temp0';
  }

  @override
  String orderClosedBy(String name, String when) {
    return 'Закрыл: $name, $when';
  }

  @override
  String roundAtLabel(Object round, Object at) {
    return '$round · $at';
  }

  @override
  String roundAuthorLabel(String round, String name) {
    return '$round · $name';
  }

  @override
  String get chargeGuestAnyway => 'Взять с гостя';

  @override
  String get removedByWaiter => 'Убрал официант';

  @override
  String get dontCharge => 'Не брать';

  @override
  String get debtsTab => 'Долги';

  @override
  String get navSubDebts => 'Заказы в долг и их погашение';

  @override
  String get putOnTab => 'В долг';

  @override
  String get debtorCustomers => 'Клиенты';

  @override
  String get debtorStaff => 'Сотрудники';

  @override
  String get debtorSearch => 'Имя или телефон';

  @override
  String get debtorNone => 'Никого не нашли';

  @override
  String get debtNewCustomer => 'Новый клиент';

  @override
  String get debtCustomerName => 'Имя';

  @override
  String get debtCustomerPhone => 'Телефон';

  @override
  String get debtNote => 'Комментарий';

  @override
  String get debtsOpen => 'Не погашены';

  @override
  String get debtsClosed => 'Погашен';

  @override
  String get debtsAll => 'Все';

  @override
  String get debtsEmpty => 'Долгов нет';

  @override
  String get debtRepay => 'Погасить';

  @override
  String get debtRepayTitle => 'Погашение долга';

  @override
  String get costPriceLabel => 'По закупочной';

  @override
  String debtConfirm(String amount) {
    return 'Записать $amount в долг';
  }

  @override
  String debtsTotalOwed(String amount) {
    return 'Всего долгов: $amount';
  }

  @override
  String debtRemaining(String amount) {
    return 'Осталось: $amount';
  }

  @override
  String get rpTab => 'Отчёты';

  @override
  String get navSubReports => 'Все отчёты кабинета — и без интернета';

  @override
  String get rpSales => 'Продажи';

  @override
  String get rpDishes => 'Блюда';

  @override
  String get rpCancellationsTab => 'Отмены';

  @override
  String get rpJournal => 'Журнал';

  @override
  String get rpDelivery => 'Доставка';

  @override
  String get rpYesterday => 'Вчера';

  @override
  String get rp7Days => '7 дней';

  @override
  String get rp30Days => '30 дней';

  @override
  String get rpCustomPeriod => 'Свой период';

  @override
  String get rpNoRights => 'Для отчётов нужен доступ к отчётам или складу.';

  @override
  String get rpBoxTooOldTitle => 'Обновите бокс до 1.1.13';

  @override
  String get rpBoxTooOldBody =>
      'Этот отчёт строит сам бокс, поэтому он работает и без интернета. Бокс в этом кафе старше 1.1.13 и такого отчёта ещё не знает — обновите бокс, и отчёт появится здесь.';

  @override
  String get rpLoadFailed => 'Не удалось построить отчёт.';

  @override
  String get rpNoData => 'За этот период ничего нет';

  @override
  String get rpTotal => 'Итого';

  @override
  String get rpVsPrevious => 'к прошлому периоду';

  @override
  String get rpOrders => 'Заказы';

  @override
  String get rpGuests => 'Гости';

  @override
  String get rpPaidAtTill => 'Оплачено на кассе';

  @override
  String get rpRefunds => 'Возвраты';

  @override
  String get rpOnTab => 'В долг';

  @override
  String get rpDebtsRepaid => 'Погашено долгов';

  @override
  String get rpMoneyReceived => 'Получено денег';

  @override
  String get rpMoneyReceivedHint => 'Оплачено + погашенные долги − возвраты';

  @override
  String get rpInclDebtsRepaid => 'в т.ч. погашенные долги';

  @override
  String get rpCancelledOrders => 'Отменённые заказы';

  @override
  String get rpOnTheHouse => 'За счёт заведения';

  @override
  String get rpRevenueByDay => 'Выручка по дням';

  @override
  String get rpSources => 'Откуда выручка';

  @override
  String get rpSourceTableTime => 'Время столов';

  @override
  String get rpSourceCharges => 'Проценты';

  @override
  String get rpSourceNoStation => 'Без станции';

  @override
  String get rpChargesByService => 'С каких процентов';

  @override
  String get rpDiscountsByService => 'С каких скидок';

  @override
  String get rpSourcesHint =>
      'Та же выручка, разложенная по источникам: каждая станция, время столов и проценты сверху.';

  @override
  String get rpByChannel => 'По каналам';

  @override
  String get rpPaymentsTaken => 'Принятые оплаты';

  @override
  String get rpPaymentsPlanned => 'Способ оплаты (как выбрал гость)';

  @override
  String get rpDayByDay => 'По дням';

  @override
  String get rpDate => 'Дата';

  @override
  String get rpNoSales => 'За этот период продаж нет';

  @override
  String get rpChannelDineIn => 'В зале';

  @override
  String get rpChannelDelivery => 'Доставка';

  @override
  String get rpChannelTakeaway => 'С собой';

  @override
  String get rpMethodCash => 'Наличные';

  @override
  String get rpMethodCard => 'Карта';

  @override
  String get rpMethodGiftCard => 'Подарочная карта';

  @override
  String get rpMethodUnknown => 'Не указано';

  @override
  String get rpDishRevenue => 'Выручка блюд';

  @override
  String get rpAfterLineDiscounts => 'после скидок на позиции';

  @override
  String get rpPortionsSold => 'Продано порций';

  @override
  String get rpDishesSold => 'Продано блюд';

  @override
  String get rpLineDiscounts => 'Скидки на позиции';

  @override
  String get rpByCategory => 'По категориям';

  @override
  String get rpAbcTitle => 'ABC-анализ';

  @override
  String get rpAbcHint =>
      'A — блюда, которые приносят первые 80% денег, B — следующие 15%, C — последние 5%. Блюда группы C пересматривают первыми: доработать, изменить цену или убрать из меню.';

  @override
  String get rpCategory => 'Категория';

  @override
  String get rpAllCategories => 'Все категории';

  @override
  String get rpNoCategory => 'Без категории';

  @override
  String get rpDish => 'Блюдо';

  @override
  String get rpQty => 'Кол-во';

  @override
  String get rpAvgPrice => 'Ср. цена';

  @override
  String get rpShare => 'Доля';

  @override
  String get rpCombo => 'комбо';

  @override
  String get rpWaitersTitle => 'Официанты — обслуженные заказы';

  @override
  String get rpWaitersHint =>
      'Официанты деньги не принимают: здесь сумма заказов, которые они обслужили, а не деньги в кассе. Заказ засчитывается официанту, который его обслужил, иначе тому, кто его открыл.';

  @override
  String get rpCashiersTitle => 'Кассиры — полученные деньги';

  @override
  String get rpOrdersSum => 'Сумма заказов';

  @override
  String get rpCashiersHint =>
      'Деньги, которые каждый кассир принял на кассе: оплаты заказов и погашенные долги, минус возвраты.';

  @override
  String get rpEmployee => 'Сотрудник';

  @override
  String get rpCancellations => 'Отмены';

  @override
  String get rpPayments => 'Оплат';

  @override
  String get rpNobodyRecorded => 'Онлайн / не указан';

  @override
  String get rpNoOrders => 'За этот период заказов нет';

  @override
  String get rpNoTillPayments => 'Касса не передала оплат за этот период.';

  @override
  String get rpLinesOff => 'Снятые позиции';

  @override
  String get rpLostTotal => 'Всего потеряно';

  @override
  String get rpWhyLinesOff => 'Почему снимали позиции';

  @override
  String get rpOrder => 'Заказ';

  @override
  String get rpPlaced => 'Создан';

  @override
  String get rpReason => 'Причина';

  @override
  String get rpCancelledBy => 'Кто отменил';

  @override
  String get rpAmount => 'Сумма';

  @override
  String get rpWhen => 'Когда';

  @override
  String get rpBy => 'Кто';

  @override
  String get rpNotStated => 'Не указано';

  @override
  String get rpNoCancelledOrders => 'За этот период отмен нет';

  @override
  String get rpNoLinesOff => 'За этот период позиции не снимали';

  @override
  String get rpNoWriteOffs =>
      'За этот период за счёт заведения ничего не списывали';

  @override
  String get rpStaffMember => 'Сотрудник';

  @override
  String get rpAllStaff => 'Все сотрудники';

  @override
  String get rpAction => 'Действие';

  @override
  String get rpAllActions => 'Все действия';

  @override
  String get rpOrderNumber => '№ заказа';

  @override
  String get rpJournalTitle => 'Журнал действий';

  @override
  String get rpTime => 'Время';

  @override
  String get rpDetails => 'Подробности';

  @override
  String get rpGuest => 'Гость';

  @override
  String get rpNothingRecorded => 'За этот период ничего не записано';

  @override
  String get rpJournalTruncated =>
      'Показаны только последние записи — сузьте период или добавьте фильтр.';

  @override
  String get rpOwedToCafe => 'Должны кафе';

  @override
  String get rpAllOpenDebts => 'все непогашенные долги';

  @override
  String get rpOpenDebts => 'Непогашенных долгов';

  @override
  String get rpRepaidShown => 'Погашено (в списке)';

  @override
  String get rpDebtsNotRepaid => 'Не погашены';

  @override
  String get rpDebtsRepaidFilter => 'Погашены';

  @override
  String get rpDebtsAll => 'Все долги';

  @override
  String get rpNameOrPhone => 'Имя или телефон';

  @override
  String get rpDebtsPeriodNote =>
      'Период здесь не действует: долг виден, пока его не погасят.';

  @override
  String get rpNoDebts => 'Долгов нет';

  @override
  String get rpDebtor => 'Должник';

  @override
  String get rpTaken => 'Взят';

  @override
  String get rpRepaid => 'Погашено';

  @override
  String get rpLeftToPay => 'Осталось';

  @override
  String get rpRepaidOn => 'Погашен';

  @override
  String get rpNote => 'Комментарий';

  @override
  String get rpLeftInList => 'Осталось погасить по списку';

  @override
  String get rpDeliveryFees => 'Плата за доставку';

  @override
  String get rpDeliveries => 'Доставок';

  @override
  String get rpAvgDeliveryFee => 'Средняя плата';

  @override
  String get rpFreeDeliveries => 'Бесплатных доставок';

  @override
  String get rpCouriersEarned => 'Заработали курьеры';

  @override
  String get rpCourierEarned => 'Заработок курьера';

  @override
  String get rpLeftToCafe => 'Остаётся кафе';

  @override
  String get rpClosed => 'Закрыто';

  @override
  String get rpStillOpen => 'Ещё открыты';

  @override
  String get rpCancelledDeliveries => 'Отменённые доставки';

  @override
  String get rpDeliveryFeesByDay => 'Плата за доставку по дням';

  @override
  String get rpByCourier => 'По курьерам';

  @override
  String get rpByDay => 'По дням';

  @override
  String get rpByDeliveryPrice => 'По цене доставки';

  @override
  String get rpNoCourier => 'Курьер не назначен';

  @override
  String get rpCourier => 'Курьер';

  @override
  String get rpCourierMoneyHint =>
      'Заработок курьеров появится, когда доставки будут назначаться курьерам на кассе или в приложении курьера.';

  @override
  String get rpNoDeliveries => 'За этот период доставок нет';

  @override
  String get rpDelivered => 'Доставлено';

  @override
  String get rpCashCollected => 'Наличные собрал';

  @override
  String get rpCashNotHandedOver => 'Не сдал наличными';

  @override
  String get rpPrice => 'Цена';

  @override
  String get rpFree => 'Бесплатно';

  @override
  String get rpStockTurnover => 'Оборотная ведомость';

  @override
  String get periodPickHelp => 'Период · один день — нажмите на него дважды';

  @override
  String get stockHistoryCustom => 'Свой период';

  @override
  String get stockHistoryDay => 'День';

  @override
  String get rpStockReceipts => 'Приход';

  @override
  String get rpStockCounts => 'Инвентаризация';

  @override
  String get rpReceiptsCount => 'Накладных';

  @override
  String get rpReceiptLines => 'Позиций';

  @override
  String get rpBySupplier => 'По поставщикам';

  @override
  String get rpNoSupplier => 'Без поставщика';

  @override
  String get rpNoReceipts => 'Приходов за этот период не было';

  @override
  String get rpReceiptNumber => '№';

  @override
  String get rpReceivedBy => 'Принял';

  @override
  String get rpCountsMade => 'Пересчётов';

  @override
  String get rpCountedLines => 'Пересчитано строк';

  @override
  String get rpCountDiffs => 'Разошлось';

  @override
  String get rpCountedBy => 'Считал';

  @override
  String get rpNoCounts => 'За этот период не считали';

  @override
  String get rpCountOpen => 'идёт';

  @override
  String get rpCountAgreed => 'всё сошлось';

  @override
  String get rpCancelledReceipt => 'отменён';

  @override
  String get rpStockBalances => 'Остатки';

  @override
  String get rpStockMovements => 'Движения';

  @override
  String get rpStockWaste => 'Списания';

  @override
  String rpStockAsOf(String when) {
    return 'на $when';
  }

  @override
  String get rpStockNoBooksYet => 'склад тогда ещё не вели';

  @override
  String get rpStockAtStart => 'Остаток на начало';

  @override
  String get rpCameIn => 'Приход';

  @override
  String get rpWentOut => 'Расход';

  @override
  String get rpStockAtEnd => 'Остаток на конец';

  @override
  String get rpWrittenOff => 'Списано';

  @override
  String get rpTurnoverByProduct => 'Оборотная ведомость';

  @override
  String get rpTurnoverHint =>
      'Начало + приход − расход ± перемещения и инвентаризация = конец. Суммы по средней закупочной цене.';

  @override
  String get rpNoStockMovements =>
      'Движений по складу пока нет. Склад начинает считаться, когда кафе принимает товар и продаёт со склада.';

  @override
  String get rpProduct => 'Товар';

  @override
  String get rpAtStart => 'Начало';

  @override
  String get rpBought => 'Закуплено';

  @override
  String get rpProduced => 'Произведено';

  @override
  String get rpUsedInSales => 'Продано';

  @override
  String get rpIntoProduction => 'В производство';

  @override
  String get rpMovesReturns => 'Перемещения и возвраты';

  @override
  String get rpStocktake => 'Инвентаризация';

  @override
  String get rpAtEnd => 'Конец';

  @override
  String get rpValue => 'Сумма';

  @override
  String get rpWasteByReason => 'Списания по причинам';

  @override
  String get rpMostWrittenOff => 'Больше всего списано';

  @override
  String get rpStockValue => 'Стоимость остатков';

  @override
  String get rpBelowMinimum => 'Ниже минимума';

  @override
  String get rpBalancesHint =>
      'Что лежит сейчас, по местам хранения. Суммы по средней закупочной цене.';

  @override
  String get rpStoragePlace => 'Место хранения';

  @override
  String get rpOnHand => 'Остаток';

  @override
  String get rpMinimum => 'Минимум';

  @override
  String get rpUnitKg => 'кг';

  @override
  String get rpUnitL => 'л';

  @override
  String rpOrdersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заказа',
      many: '$count заказов',
      few: '$count заказа',
      one: '$count заказ',
    );
    return '$_temp0';
  }

  @override
  String rpPaymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count оплаты',
      many: '$count оплат',
      few: '$count оплаты',
      one: '$count оплата',
    );
    return '$_temp0';
  }

  @override
  String rpLinesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count позиции',
      many: '$count позиций',
      few: '$count позиции',
      one: '$count позиция',
    );
    return '$_temp0';
  }

  @override
  String rpBillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count счёта',
      many: '$count счетов',
      few: '$count счёта',
      one: '$count счёт',
    );
    return '$_temp0';
  }

  @override
  String rpDishesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count блюда',
      many: '$count блюд',
      few: '$count блюда',
      one: '$count блюдо',
    );
    return '$_temp0';
  }

  @override
  String rpShowAll(int count) {
    return 'Все $count';
  }

  @override
  String rpShowMore(int count) {
    return 'Показать ещё $count';
  }

  @override
  String rpShownOf(int shown, int total) {
    return 'Показано $shown из $total';
  }

  @override
  String get staffNewPassword => 'Новый пароль';

  @override
  String get staffNewPasswordHint =>
      'Для входа администратора на кассе и в кабинете. Пусто — пароль не меняется';

  @override
  String get staffNoPasswordYet =>
      'Пароля пока нет — задайте, чтобы он мог входить как администратор';

  @override
  String get staffPasswordLength => 'Пароль: от 8 до 72 символов';

  @override
  String get rpHours => 'Часы';

  @override
  String get rpHoursAllDay => 'Весь день';

  @override
  String get rpHoursEveryDay => 'каждый день';

  @override
  String get rpHoursModeDaily => 'Каждый день';

  @override
  String get rpHoursModeSpan => 'Подряд';

  @override
  String get rpHoursFrom => 'С';

  @override
  String get rpHoursTo => 'До';

  @override
  String get rpHoursHint =>
      '«Каждый день» — эти часы в каждый день периода; 22:00–03:00 идёт через полночь. «Подряд» — от времени первого дня до времени последнего.';

  @override
  String get rpHoursBackwards => 'Конец раньше начала в тот же день.';

  @override
  String get rpHoursApply => 'Применить';

  @override
  String get rpHoursNeedBox => 'Часы: обновите бокс до 1.1.16';

  @override
  String get rpHoursBoxTooOldTitle => 'Обновите бокс до 1.1.16';

  @override
  String get rpHoursBoxTooOldBody =>
      'Отбор по часам считает сам бокс. Бокс в этом кафе старше 1.1.16, поэтому отчёт показывает целые дни — обновите бокс, чтобы выбирать часы.';

  @override
  String get rvTab => 'На проверке';

  @override
  String get navSubReview => 'Скидки, отмены и закрытые без оплаты';

  @override
  String get rvOpen => 'К проверке';

  @override
  String get rvQuestions => 'Вопросы';

  @override
  String get rvCheckedList => 'Проверено';

  @override
  String get rvAll => 'Все';

  @override
  String get rvToday => 'Сегодня';

  @override
  String get rvWeek => '7 дней';

  @override
  String get rvMonth => '30 дней';

  @override
  String get rvMarkChecked => 'Проверено';

  @override
  String get rvMarkQuestion => 'Вопрос';

  @override
  String get rvQuestionTitle => 'Что непонятно?';

  @override
  String get rvNoteHint => 'Заметка для сотрудников';

  @override
  String get rvSave => 'Сохранить';

  @override
  String get rvEmptyOpen => 'Проверять нечего — всё чисто';

  @override
  String get rvEmpty => 'Здесь пусто';

  @override
  String get rvKindDiscount => 'Скидка';

  @override
  String get rvKindLineCancel => 'Блюдо отменено после кухни';

  @override
  String get rvKindOrderCancel => 'Заказ отменён';

  @override
  String get rvKindWriteOff => 'Списано';

  @override
  String get rvKindServiceWaived => 'Услуга снята';

  @override
  String get rvKindUnpaidClose => 'Закрыт без оплаты';

  @override
  String get rvKindRefund => 'Возврат денег';

  @override
  String get rvKindPaymentVoid => 'Оплата аннулирована';

  @override
  String get rvOnTab => 'в долг';

  @override
  String get rvNoPayment => 'без денег';

  @override
  String get rvNothingPaid => 'ничего не оплачено';

  @override
  String get rvGuestPays => 'за счёт гостя';

  @override
  String get rvUnknown => 'неизвестно';

  @override
  String get rvBoxTooOld =>
      'Обновите бокс до 1.1.15, чтобы увидеть этот список.';

  @override
  String rvSummary(int open, int total) {
    return '$open к проверке · $total за период';
  }

  @override
  String rvCheckedBy(String who) {
    return 'Проверено · $who';
  }

  @override
  String rvQuestionBy(String who) {
    return 'Вопрос · $who';
  }

  @override
  String get tillCashMenu => 'Касса';

  @override
  String get cashExpense => 'Расход из кассы';

  @override
  String get cashAdvance => 'Аванс сотруднику';

  @override
  String get cashAmount => 'Сумма';

  @override
  String get cashComment => 'Комментарий';

  @override
  String get cashCommentHint => 'На что ушли деньги — обязательно';

  @override
  String get cashCategory => 'Статья расхода';

  @override
  String get cashCategoryHint => 'Выберите статью (необязательно)';

  @override
  String get cashStaff => 'Сотрудник';

  @override
  String get cashStaffHint => 'Кому выдать аванс';

  @override
  String get cashStaffNone => 'Сотрудники не найдены';

  @override
  String cashTakeOut(String amount) {
    return 'Выдать $amount из кассы';
  }

  @override
  String cashSaved(String amount) {
    return 'Записано: $amount из кассы';
  }

  @override
  String get expectedCash => 'Ожидается в кассе';

  @override
  String get cashDifference => 'Разница';

  @override
  String get cashMatches => 'Сходится';

  @override
  String get cashShort => 'Недостача';

  @override
  String get cashOver => 'Излишек';

  @override
  String get drawerOpening => 'На начало смены';

  @override
  String get drawerCashPayments => 'Оплаты наличными';

  @override
  String get drawerCashRefunds => 'Возвраты наличными';

  @override
  String get drawerDebtRepaid => 'Погашения долгов наличными';

  @override
  String get drawerCashIn => 'Внесения';

  @override
  String get drawerExpenses => 'Расходы из кассы';

  @override
  String get drawerAdvances => 'Авансы';

  @override
  String get drawerCashOut => 'Изъятия';

  @override
  String get catalogUsage => 'Где используется';

  @override
  String catalogUsageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'в $count блюдах',
      few: 'в $count блюдах',
      one: 'в $count блюде',
      zero: 'нигде не стоит',
    );
    return '$_temp0';
  }

  @override
  String get catalogUsageDishes => 'Блюда';

  @override
  String get catalogUsageExtras => 'Добавки';

  @override
  String get catalogUsageCombos => 'Комбо';

  @override
  String get catalogUsageBatches => 'Заготовки';

  @override
  String get catalogUsageEmpty =>
      'Эта позиция пока не стоит ни в одной техкарте';

  @override
  String get expectedCard => 'Ожидается по терминалу';

  @override
  String get countedCard => 'Итог терминала по картам';

  @override
  String get countedCardHint => 'Сумма из отчёта терминала за смену';

  @override
  String get cardDifference => 'Разница по карте';

  @override
  String get rpShiftCash => 'Касса за день / смену';

  @override
  String get rpShiftCashRule =>
      'Необъяснённая разница сразу считается реальными деньгами: в прибыль идут пересчитанные деньги, а разница — отдельной строкой «Недостача / излишек по кассе». Админ может объяснить её позже в кабинете.';

  @override
  String get rpShiftCashNeedsBox => 'Этот отчёт есть на боксе 1.1.20 и новее.';

  @override
  String get rpShiftStillOpen => 'открыта';

  @override
  String rpShiftLabel(String start, String end) {
    return 'Смена $start – $end';
  }

  @override
  String rpShiftCashier(String name) {
    return 'кассир $name';
  }

  @override
  String rpShiftClosedBy(String name) {
    return 'Закрыл(а) $name';
  }

  @override
  String rpShiftsCount(int count) {
    return 'Смен: $count';
  }

  @override
  String get rpByDays => 'По дням';

  @override
  String get rpByShifts => 'По сменам';

  @override
  String get rpShiftCurrent => 'Текущая';

  @override
  String get rpShiftPrevious => 'Прошлая';

  @override
  String get rpShiftPick => 'Выбрать…';

  @override
  String get rpPickShifts => 'Какие смены показать';

  @override
  String get rpPickShiftsHint => 'Можно отметить несколько';

  @override
  String get rpShiftRunning => 'идёт';

  @override
  String get rpShiftEven => 'сошлось';

  @override
  String get rpNoShifts => 'В эти дни смен не было';

  @override
  String get rpNoShiftsHint =>
      'Отчёты по сменам появятся, как только смену откроют и закроют.';

  @override
  String get rpShiftsNeedBox =>
      'Отчёты по сменам есть на боксе 1.1.21 и новее.';

  @override
  String get rpShiftSoFar => 'смена ещё идёт — цифры на сейчас';

  @override
  String get rpOpenReports => 'Отчёты за смену';

  @override
  String get rpShiftSales => 'Продажи';

  @override
  String get rpShiftBills => 'Чеков';

  @override
  String get rpShiftAverage => 'Средний чек';

  @override
  String get rpShiftDishes => 'Блюда и напитки';

  @override
  String get rpShiftTableTime => 'Время столов';

  @override
  String get rpShiftService => 'Обслуживание';

  @override
  String get rpShiftBooking => 'Бронь';

  @override
  String get rpShiftTax => 'Налог';

  @override
  String get rpShiftDiscounts => 'Скидки';

  @override
  String get rpShiftRevenue => 'Выручка';

  @override
  String get rpShiftOnCredit => 'В долг';

  @override
  String get rpShiftCancels => 'Отмены';

  @override
  String get rpShiftCancelled => 'Отменено заказов';

  @override
  String get rpShiftVoidedItems => 'Снято со счетов';

  @override
  String rpShiftPortions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count порции',
      many: '$count порций',
      few: '$count порции',
      one: '$count порция',
    );
    return '$_temp0';
  }

  @override
  String get menuFolderTooDeep =>
      'Папку с категориями внутри нельзя положить в другую папку';

  @override
  String get extraNeedsTechCard =>
      'Новому дополнению нужна техкарта: укажите, что оно списывает со склада';

  @override
  String get rpRevenueByShift => 'Выручка по сменам';

  @override
  String get rpShiftByShift => 'Смена за сменой';

  @override
  String get rpByShiftColumn => 'Смена';

  @override
  String get rpShiftsColumn => 'Смен';

  @override
  String get rpSystemTotal => 'По системе';

  @override
  String get rpCountedCash => 'Пересчитано наличных';

  @override
  String get rpTillShortSurplus => 'Недостача / излишек по кассе';

  @override
  String get rpRealMoney => 'Реальные деньги';

  @override
  String get rpOtherMethods => 'Другое';

  @override
  String get rpTillMoney => 'Деньги кассы не за заказы';

  @override
  String get rpExpected => 'Ожидалось';

  @override
  String get rpDrawerCash => 'Наличные в кассе';

  @override
  String get rpCardTerminal => 'Терминал по картам';

  @override
  String get rpCounted => 'Пересчитано';

  @override
  String get rpNotCounted => 'не вводили';

  @override
  String get rpExplained => 'Объяснено';

  @override
  String get reconKindLatePayment => 'Оплата внесена позже';

  @override
  String get reconKindWrongMethod => 'Не тот способ оплаты';

  @override
  String get reconKindUnrecordedExpense => 'Расход не внесли';

  @override
  String get reconKindCountError => 'Ошибка пересчёта';

  @override
  String get reconKindOther => 'Другое';

  @override
  String get guestNameLabel => 'Имя гостя (необязательно)';

  @override
  String get guestNoName => 'Без имени';

  @override
  String get guestNewHere => 'здесь ещё не заказывал';

  @override
  String guestOrdersHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count заказа здесь',
      many: '$count заказов здесь',
      few: '$count заказа здесь',
      one: '$count заказ здесь',
    );
    return '$_temp0';
  }

  @override
  String get summaryTurnoverHint =>
      'Начислено по закрытым счетам, вместе с доставкой';

  @override
  String get salesRevenueHint => 'Начислено по счетам, без платы за доставку';

  @override
  String get guestsTab => 'Гости';

  @override
  String get navSubGuests => 'Справочник филиала: кто и как часто приходит';

  @override
  String get guestsSearchHint => 'Имя или номер';

  @override
  String get guestsAdd => 'Новый гость';

  @override
  String get guestEditTitle => 'Гость';

  @override
  String get guestSheetSubtitle =>
      'Имя и номер — то, по чему его узнают в следующий раз';

  @override
  String get guestNotesLabel => 'Заметка';

  @override
  String get guestNotesHint => 'Что помнить: «без лука», «столик у окна»';

  @override
  String get guestsEmpty =>
      'Гостей пока нет. Они появятся сами, закрытыми счетами';

  @override
  String get guestsNothingFound => 'Никого не нашли';

  @override
  String guestsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count гостей',
      few: '$count гостя',
      one: '$count гость',
    );
    return '$_temp0';
  }

  @override
  String guestVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count визитов',
      few: '$count визита',
      one: '$count визит',
    );
    return '$_temp0';
  }

  @override
  String get guestFullNameLabel => 'Имя';

  @override
  String get guestAddressLabel => 'Адрес доставки';

  @override
  String get guestAddressHint => 'Запишется сам после доставки';

  @override
  String get guestBirthdayLabel => 'День рождения';

  @override
  String get guestBirthdayBad => 'Такой даты не бывает';

  @override
  String guestBornOn(String date) {
    return 'ДР $date';
  }

  @override
  String get accTab => 'Бухгалтерия';

  @override
  String get navSubAccounting => 'Расходы, прибыль и зарплата';

  @override
  String get accExpenses => 'Расходы';

  @override
  String get accCategories => 'Статьи';

  @override
  String get accRecurring => 'Регулярные';

  @override
  String get accProfit => 'Прибыль';

  @override
  String get accCash => 'Касса';

  @override
  String get accPayroll => 'Зарплата';

  @override
  String get accMonth => 'Месяц';

  @override
  String get accAddExpense => 'Добавить расход';

  @override
  String get accEditExpense => 'Изменить расход';

  @override
  String get accCategory => 'Статья';

  @override
  String get accPickCategory => 'Выберите статью';

  @override
  String get accAmount => 'Сумма';

  @override
  String get accPaidOn => 'Дата оплаты (ДД.ММ.ГГГГ)';

  @override
  String get accPeriodMonth => 'Относится к месяцу (ММ.ГГГГ)';

  @override
  String get accPeriodMonthHint => 'Пусто — месяц оплаты';

  @override
  String get accComment => 'Комментарий';

  @override
  String get accTotal => 'Итого';

  @override
  String get accShowDeleted => 'Удалённые';

  @override
  String get accDelete => 'Удалить';

  @override
  String get accRestore => 'Вернуть';

  @override
  String get accConfirmDelete =>
      'Удалить этот расход? Его можно будет вернуть.';

  @override
  String get accSalaryRow => 'Выплата зарплаты — меняется в «Зарплате»';

  @override
  String get accFromRecurring => 'Регулярный';

  @override
  String get accNoExpenses => 'В этом месяце расходов нет.';

  @override
  String get accCategoriesNote =>
      'Статьи расходов компании ведёт владелец в кабинете; касса берёт их такими, какими они пришли синком.';

  @override
  String get accNoCategories =>
      'Статей пока нет: они придут из кабинета синком.';

  @override
  String get accAccrual => 'Делится на дни месяца';

  @override
  String get accArchived => 'В архиве';

  @override
  String get accAddRecurring => 'Добавить регулярный расход';

  @override
  String get accDayOfMonth => 'Число месяца (1–31)';

  @override
  String get accStartMonth => 'Первый месяц (ММ.ГГГГ)';

  @override
  String get accEndMonth => 'Последний месяц (ММ.ГГГГ, необязательно)';

  @override
  String get accStop => 'Остановить';

  @override
  String get accConfirmStop =>
      'Остановить регулярный расход? Уже созданные месяцы останутся.';

  @override
  String get accStopped => 'Остановлен';

  @override
  String accEveryMonth(int day) {
    return '$day-го числа каждого месяца';
  }

  @override
  String accFromTo(String from, String to) {
    return 'с $from по $to';
  }

  @override
  String accFromOn(String from) {
    return 'с $from, пока не остановят';
  }

  @override
  String get accNoTemplates => 'Регулярных расходов нет.';

  @override
  String get accRecurringNote =>
      'Регулярный расход сам создаёт строку каждого месяца — по текущий месяц включительно.';

  @override
  String get accByDay => 'По дням';

  @override
  String get accByMonth => 'По месяцам';

  @override
  String get accMoneyIn => 'Деньги пришли';

  @override
  String get accCogs => 'Себестоимость';

  @override
  String get accGross => 'Валовая прибыль';

  @override
  String get accWaste => 'Списания';

  @override
  String get accStocktake => 'Инвентаризация';

  @override
  String get accCashDiff => 'Недостача / излишек по кассе';

  @override
  String get accNetProfit => 'Прибыль';

  @override
  String accOfWhichTill(String amount) {
    return 'из них из кассы: $amount';
  }

  @override
  String accOfWhichAdvances(String amount) {
    return 'из них авансы: $amount';
  }

  @override
  String accUnpriced(int n) {
    return 'У $n проданных продуктов нет закупочной цены: их себестоимость не учтена.';
  }

  @override
  String get accExpensesByCategory => 'Расходы по статьям';

  @override
  String get accDay => 'День';

  @override
  String get accCashNote =>
      'Деньги из кассы и в кассу не за заказ. Пишутся на кассе в открытую смену.';

  @override
  String get accTypeExpense => 'Расход из кассы';

  @override
  String get accTypeAdvance => 'Аванс';

  @override
  String get accTypeCashIn => 'Внесение';

  @override
  String get accTypeCashOut => 'Изъятие';

  @override
  String get accReversal => 'сторно';

  @override
  String get accNoMovements => 'В этом месяце движений по кассе нет.';

  @override
  String get accTime => 'Время';

  @override
  String get accType => 'Вид';

  @override
  String get accEmployee => 'Сотрудник';

  @override
  String get accRate => 'Ставка';

  @override
  String get accAccrued => 'Начислено';

  @override
  String get accBonuses => 'Премии';

  @override
  String get accDeductions => 'Удержания';

  @override
  String get accAdvances => 'Авансы';

  @override
  String get accPaid => 'Выплачено';

  @override
  String get accLeft => 'Осталось';

  @override
  String get accPayout => 'Выплатить';

  @override
  String get accBonus => 'Премия';

  @override
  String get accDeduction => 'Удержание';

  @override
  String get accRatesNote =>
      'Ставки задаются в кабинете; часы — из «Рабочего времени». Выплата создаёт расход «Зарплата» за месяц.';

  @override
  String accRateMonthly(String amount) {
    return '$amount в месяц';
  }

  @override
  String accRateHourly(String amount) {
    return '$amount в час';
  }

  @override
  String get accRateNone => 'без оплаты';

  @override
  String get accNoRate => 'Нет ставки';

  @override
  String accHours(String h) {
    return '$h ч';
  }

  @override
  String get accSayWhy => 'Укажите причину';

  @override
  String get accDate => 'Дата (ДД.ММ.ГГГГ)';

  @override
  String accEntryFor(String kind, String name) {
    return '$kind: $name';
  }

  @override
  String get accEntries => 'Записи';

  @override
  String get accNoStaff => 'В этом месяце в зарплате никого нет.';

  @override
  String get accBadDate => 'Это не дата';

  @override
  String get accBadMonth => 'Это не месяц';

  @override
  String get accBadAmount => 'Введите сумму';

  @override
  String get accBoxTooOldTitle => 'Обновите бокс до 1.1.26';

  @override
  String get accBoxTooOldBody =>
      'Бухгалтерию на кассе ведёт сам бокс, поэтому она работает и без интернета. Бокс в этом кафе старше 1.1.26 и её ещё не знает — обновите бокс, и раздел появится здесь.';

  @override
  String get accNoRights => 'Для бухгалтерии нужно право accounting.view.';

  @override
  String get accDeletedBadge => 'Удалён';

  @override
  String get debtUnlinked => 'Без привязки';

  @override
  String get debtMove => 'Перенести';

  @override
  String get debtLink => 'Привязать';

  @override
  String get debtUnlink => 'Отвязать';

  @override
  String get debtMoveTitle => 'Перенести долг';

  @override
  String get debtLinkTitle => 'Привязать долг к человеку';

  @override
  String get debtUnlinkTitle => 'Отвязать долг';

  @override
  String debtMoveConfirm(String amount) {
    return 'Перенести $amount';
  }

  @override
  String get debtMoveHint =>
      'Выбранный человек будет должен остаток. Уже принятые оплаты остаются в истории долга.';

  @override
  String get debtReason => 'Причина (обязательно)';

  @override
  String get debtUnlinkHint =>
      'Долг останется долгом заказа, пока ни на ком. Его можно оплатить или потом привязать к человеку.';

  @override
  String debtMoveUpdateBox(String version) {
    return 'Обновите бокс до $version, чтобы переносить и отвязывать долги';
  }

  @override
  String get debtHistoryMoved => 'Перенесён';

  @override
  String get debtHistoryUnlinked => 'Отвязан';

  @override
  String get debtHistoryLinked => 'Привязан';

  @override
  String get bookingAddPreorder => 'Предзаказ';

  @override
  String get bookingEditPreorder => 'Изменить предзаказ';

  @override
  String bookingPreorderTitle(String name) {
    return 'Предзаказ · $name';
  }

  @override
  String get bookingPreorderHint => 'Кухня получит, когда гостей посадят';

  @override
  String get bookingPreorderEmpty => 'Выберите блюда в меню';

  @override
  String get dishNeedsStockPerson =>
      'В этом кафе ведётся склад: новое блюдо вместе с техкартой добавляет шеф, кладовщик или владелец';

  @override
  String get orderViewTitle => 'Заказ';

  @override
  String get orderViewFailed => 'Не удалось загрузить заказ';

  @override
  String get orderViewDelivery => 'Доставка';

  @override
  String get orderViewPayments => 'Оплаты';

  @override
  String get debtOrder => 'Заказ';

  @override
  String get accAdvance => 'Аванс';

  @override
  String get joinBillMoves => 'счёт переедет отдельным';

  @override
  String get stockSearchHint => 'Поиск по названию';

  @override
  String get stockFilterAll => 'Все';

  @override
  String get stockFilterLow => 'Заканчивается';

  @override
  String get stockFilterOut => 'Нет в наличии';

  @override
  String get stockSortName => 'По названию';

  @override
  String get stockSortQty => 'Меньше всего';

  @override
  String get stockSortValue => 'Дороже всего';

  @override
  String get stockQuickActions => 'Списать или перенести';

  @override
  String stockShownTotal(int count, String sum) {
    return '$count поз. · $sum';
  }

  @override
  String get cashDesksMenu => 'Кассы и переводы';

  @override
  String get cashFromDesk => 'Из какой кассы';

  @override
  String get cashDrawer => 'Ящик смены';

  @override
  String get cashDrawerCaption => 'Касса открытой смены';

  @override
  String get cashDeskNoHolder => 'Без ответственного';

  @override
  String cashDeskHolder(String name) {
    return 'Ответственный: $name';
  }

  @override
  String get cashDesksNone =>
      'Других касс пока нет — их заводят в кабинете, в «Бухгалтерия → Кассы».';

  @override
  String get cashTransferSend => 'Передать деньги';

  @override
  String cashTransferSendAmount(String amount) {
    return 'Передать $amount';
  }

  @override
  String get cashTransfersPending => 'Ждут решения';

  @override
  String get cashTransfersRecent => 'Последние переводы';

  @override
  String cashOnTheWay(String amount, int count) {
    return 'В пути: $amount · $count';
  }

  @override
  String get cashSendFrom => 'Отдать отсюда';

  @override
  String get cashSendTo => 'Отдать сюда';

  @override
  String get cashTransferAccepted => 'Принят';

  @override
  String get cashTransferRejected => 'Отказано';

  @override
  String get cashTransferCancelled => 'Отозван';

  @override
  String get cashTransferWaiting => 'Ждёт приёма';

  @override
  String get cashTransferAccept => 'Принять';

  @override
  String get cashTransferReject => 'Отказать';

  @override
  String get cashTransferCancel => 'Отозвать';

  @override
  String get cashTransferFrom => 'Откуда';

  @override
  String get cashTransferTo => 'Куда';

  @override
  String cashTransferTooMuch(String amount) {
    return 'В этой кассе только $amount';
  }

  @override
  String get cashTransferHint =>
      'Деньги уходят сразу, а приходят, когда ответственный другой кассы их примет. Отказ — деньги вернулись, где были.';

  @override
  String get drawerDeliveryToCouriers => 'Доставка — курьерам';

  @override
  String get deliveryFeeGoesTo => 'Кому идёт плата за доставку';

  @override
  String get deliveryFeeGoesToHint =>
      'От этого зависят «Получено денег», выручка и сколько курьер сдаёт в кассу.';

  @override
  String get deliveryFeeToCafe => 'Доставка — ресторану';

  @override
  String get deliveryFeeToCafeOn =>
      'Ресторан сам платит курьерам зарплату. Курьер сдаёт в кассу всё, плата за доставку входит в «Получено денег».';

  @override
  String get deliveryFeeToCafeOff =>
      'Курьеры оставляют плату за доставку себе. Курьер сдаёт в кассу заказ без доставки.';

  @override
  String get feeToCafeShort => 'Ресторану';

  @override
  String get feeToCourierShort => 'Курьеру';

  @override
  String get ttTab => 'Время столов';

  @override
  String get navSubTableTime => 'Бильярд и часы';

  @override
  String get ttTariffs => 'Тарифы';

  @override
  String get ttTariffsHint =>
      'Цена часа по залам, столам, дням недели и времени суток. Стол, который ни одно правило не накрывает, временем не торгует.';

  @override
  String get ttReport => 'Отчёт по столам';

  @override
  String get ttReportHint =>
      'Часы занятости и выручка на стол. Время и еда — отдельно.';

  @override
  String get ttStart => 'Старт';

  @override
  String get ttStop => 'Стоп';

  @override
  String ttStopTitle(String table) {
    return 'Закрыть время на столе «$table»?';
  }

  @override
  String get ttStopQuestion =>
      'Время остановится, и счёт за игру ляжет в счёт стола. Отменить это нельзя.';

  @override
  String get ttPause => 'Пауза';

  @override
  String get ttPauseHint =>
      'Пауза — для ЧП: погас свет, сломался кий. Каждая пауза попадает в журнал и видна в «На проверке».';

  @override
  String get ttResume => 'Продолжить';

  @override
  String get ttMove => 'Перенести на другой стол';

  @override
  String get ttMoveTo => 'На какой стол';

  @override
  String get ttMoveHint =>
      'Время не теряется: игра продолжается на новом столе одной записью в счёте.';

  @override
  String get ttNoFreeTable => 'Свободных столов с тарифом нет';

  @override
  String get ttAddTime => 'Добавить оплаченное время';

  @override
  String get ttPlaying => 'Играет';

  @override
  String get ttPaused => 'Пауза';

  @override
  String get ttFree => 'Свободен';

  @override
  String get ttNoTariff => 'Нет тарифа';

  @override
  String get ttNoTariffHere =>
      'У этого стола нет тарифа времени. Заведите цену часа — и у стола появится таймер.';

  @override
  String get ttNoRight =>
      'Открывать стол может тот, у кого есть право на время стола.';

  @override
  String get ttOnTheClock => 'На счётчике';

  @override
  String get ttDue => 'Насчитано';

  @override
  String get ttGuests => 'Гостей';

  @override
  String get ttPrepaid => 'Оплачено вперёд';

  @override
  String get ttElapsed => 'Игра уже идёт, мин';

  @override
  String get ttElapsedHint => '10';

  @override
  String get ttElapsedTooMuch =>
      'Не больше 12 часов — проверьте, сколько минут';

  @override
  String get ttNoPrepaid => 'Без предела';

  @override
  String get ttNote => 'Заметка';

  @override
  String get ttNoteHint => 'Кто играет, о чём договорились';

  @override
  String get ttSeatAnyway => 'Всё равно посадить';

  @override
  String get ttEmpty =>
      'Ни один стол не продаётся часами. Заведите тариф — и у стола появится таймер.';

  @override
  String get ttTariffAdd => 'Новое правило';

  @override
  String get ttTariffName => 'Название';

  @override
  String get ttTariffNameHint => 'Вечер, выходные, ночь';

  @override
  String get ttTariffHint =>
      'Вечер дороже дня — это два правила, а не два поля. Правило стола важнее правила зала, зала — важнее филиала.';

  @override
  String get ttTariffBad =>
      'Проверьте название, цену и время: время — как 18:00.';

  @override
  String get ttTariffDelete => 'Убрать правило?';

  @override
  String get ttTariffDeleteHint =>
      'Идущие сеансы досчитаются по своей цене, а закрытые счета не изменятся.';

  @override
  String get ttPrice => 'Цена часа';

  @override
  String get ttFrom => 'С';

  @override
  String get ttTo => 'До';

  @override
  String get ttDays => 'Дни недели';

  @override
  String get ttMin => 'Минимум, мин';

  @override
  String get ttRounding => 'Шаг округления, мин';

  @override
  String get ttSave => 'Сохранить';

  @override
  String get ttDelete => 'Убрать';

  @override
  String get ttAllDay => 'круглосуточно';

  @override
  String get ttEveryDay => 'каждый день';

  @override
  String get ttMon => 'Пн';

  @override
  String get ttTue => 'Вт';

  @override
  String get ttWed => 'Ср';

  @override
  String get ttThu => 'Чт';

  @override
  String get ttFri => 'Пт';

  @override
  String get ttSat => 'Сб';

  @override
  String get ttSun => 'Вс';

  @override
  String get ttToday => 'Сегодня';

  @override
  String get ttReportByTable => 'Выручка по столам';

  @override
  String get ttReportTables => 'Стол за столом';

  @override
  String get ttReportTable => 'Стол';

  @override
  String get ttReportSessions => 'Сеансы';

  @override
  String get ttReportOccupancy => 'Загрузка';

  @override
  String get ttReportEmpty => 'За этот период столы не играли';

  @override
  String ttReportShareOfTime(String percent) {
    return '$percent% выручки';
  }

  @override
  String get ttReportHours => 'Часы';

  @override
  String get ttReportTime => 'Время';

  @override
  String get ttReportFood => 'Еда';

  @override
  String get ttReportTotal => 'Всего';

  @override
  String ttPerHour(String price) {
    return '$price в час';
  }

  @override
  String ttBill(int number) {
    return 'Счёт №$number';
  }

  @override
  String ttOpenBill(int number) {
    return 'Открыть счёт №$number';
  }

  @override
  String ttPlayed(String minutes) {
    return 'играли $minutes';
  }

  @override
  String ttBilledFor(String minutes) {
    return 'к оплате $minutes';
  }

  @override
  String ttGameClosed(int number) {
    return 'Игра закрыта · счёт №$number ждёт оплаты';
  }

  @override
  String get ttScope => 'Кому';

  @override
  String get ttScopeBranch => 'Весь филиал';

  @override
  String get ttScopeHall => 'Зал';

  @override
  String ttSessionRange(String from, String to) {
    return '$from — $to';
  }

  @override
  String get ttSessionNow => 'идёт сейчас';

  @override
  String get ttSellsTime => 'Стол продаётся часами';

  @override
  String get ttTime => 'Время';

  @override
  String get ttOpenOrders => 'Заказы стола';

  @override
  String get ttTariffsSection => 'Время столов';

  @override
  String get ttTariffsSectionHint =>
      'Цена часа: бильярд, приставка, караоке — всё, что продаётся часами.';

  @override
  String ttPrepaidUntil(String time) {
    return 'оплачено до $time';
  }

  @override
  String get ttPrepaidOver => 'Оплаченное время кончилось';

  @override
  String ttPlayingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Играют $count столов',
      few: 'Играют $count стола',
      one: 'Играет $count стол',
      zero: 'Сейчас никто не играет',
    );
    return '$_temp0';
  }

  @override
  String ttMinutesShort(int count) {
    return '$count мин';
  }

  @override
  String ttHoursShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ч',
      one: '$count ч',
    );
    return '$_temp0';
  }

  @override
  String ttPrepaidLeft(int count) {
    return 'оплачено ещё $count мин';
  }

  @override
  String ttReportSessionsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сеансов',
      few: '$count сеанса',
      one: '$count сеанс',
    );
    return '$_temp0';
  }

  @override
  String ttReportOccupancyN(int count) {
    return 'загрузка $count%';
  }

  @override
  String ttPausedFor(int count) {
    return 'в паузе $count мин';
  }

  @override
  String ttLastDays(int count) {
    return '$count дней';
  }

  @override
  String ttMinLabel(int count) {
    return 'минимум $count мин';
  }

  @override
  String ttRoundingLabel(int count) {
    return 'шаг $count мин';
  }

  @override
  String get billChoiceTitle => 'За столом уже есть счёт. Куда записать блюда?';

  @override
  String billChoiceAdd(int number) {
    return 'Добавить в счёт №$number';
  }

  @override
  String get billChoiceNew => 'Новый счёт';

  @override
  String get billChoiceNewHint => 'Для других гостей за этим столом';

  @override
  String get billAsked => 'Попросили счёт';

  @override
  String get tableBills => 'Счета стола';

  @override
  String get ttToOtherBill => 'На другой счёт…';

  @override
  String get ttSeparateBill => 'Отдельный счёт';

  @override
  String get ttSeparateBillHint => 'Время — своим счётом на этом столе';

  @override
  String get ttNewCompany => 'Новая компания — новый счёт';

  @override
  String get ttNewCompanyHint =>
      'Прошлый счёт останется открытым — его оплатят отдельно.';

  @override
  String get ttBoxTooOld => 'Обновите бокс до 1.1.43 — этот его ещё не умеет';

  @override
  String get ttGameStopped => 'Игра остановлена, время — в счёте';

  @override
  String get ttSettleGuest => 'Рассчитать уходящих';

  @override
  String get ttSettleHint =>
      'Кто-то уходит раньше. Часы не останавливаются, остальные играют дальше.';

  @override
  String get ttSettleParts => 'Сколько человек играет, вместе с уходящим';

  @override
  String get ttSettleEqual => 'Поровну';

  @override
  String get ttSettleByRounds => 'По партиям';

  @override
  String get ttSettleWho => 'Кто уходит';

  @override
  String get ttSettleDishes => 'Его блюда';

  @override
  String ttSettleTime(String total, int parts, String share) {
    return 'Время: $total ÷ $parts = $share';
  }

  @override
  String ttSettlePayerTime(String name, String share) {
    return 'Партии · $name: $share';
  }

  @override
  String ttSettleAlready(String total, String settled) {
    return 'Всего натикало $total, уже рассчитано $settled';
  }

  @override
  String ttSettleFood(String sum) {
    return 'Блюда: $sum';
  }

  @override
  String get ttSettleLeaving => 'Сколько человек уходит';

  @override
  String get ttSettleBills => 'Сколько чеков напечатать';

  @override
  String get ttSettleOneBill => 'Один на всех';

  @override
  String ttSettleApart(int count) {
    return '$count врозь';
  }

  @override
  String ttSettleTimeMany(String total, int parts, int leaving, String share) {
    return 'Время: $total ÷ $parts × $leaving = $share';
  }

  @override
  String ttSettleEachBill(int count, String each) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count чека, в каждом $each',
      many: '$count чеков, в каждом $each',
      few: '$count чека, в каждом $each',
      one: 'Один чек на $each',
    );
    return '$_temp0';
  }

  @override
  String ttSettleMakeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Сделать $count счёта',
      many: 'Сделать $count счетов',
      few: 'Сделать $count счёта',
      one: 'Сделать счёт гостя',
    );
    return '$_temp0';
  }

  @override
  String get ttSettleMake => 'Сделать счёт гостя';

  @override
  String ttGuestSettled(String name, int number, String sum) {
    return '$name рассчитался · счёт №$number · −$sum';
  }

  @override
  String get ttGuestNotPaid => 'ждёт оплаты';

  @override
  String get ttTimeDue => 'Осталось за время';

  @override
  String get ttRoundOver => 'Партия закончена — кто проиграл?';

  @override
  String get ttRoundHint =>
      'Время с прошлой партии запишется на него. Часы идут дальше.';

  @override
  String get ttRoundNewName => 'Имя игрока';

  @override
  String get ttRoundAddName => 'Добавить';

  @override
  String get ttRoundSave => 'Записать партию';

  @override
  String ttRoundSaveFor(String names) {
    return 'Записать партию: $names';
  }

  @override
  String get ttRoundTotal => 'Всего за время';

  @override
  String get ttRounds => 'Партии';

  @override
  String ttRoundN(int number) {
    return 'Партия $number';
  }

  @override
  String get ttRoundUndo => 'Отменить последнюю';

  @override
  String get ttWhoOwes => 'Кто сколько должен';

  @override
  String get ttShared => 'Общее';

  @override
  String get ttStillPlaying => 'Игра ещё идёт';

  @override
  String get ttStopGame => 'Остановить игру';

  @override
  String get ttWhoPlays => 'Кто играет?';

  @override
  String get ttWhoPlaysHint => 'Время пойдёт в выбранный счёт.';

  @override
  String get ttNewGuests => 'Новые гости — новый счёт';

  @override
  String get ttMoveBill => 'На какой счёт записать время';

  @override
  String get ttMoveBillHint => 'Игра не прерывается — меняется только счёт.';

  @override
  String ttSameGuests(int number) {
    return 'Те же гости — счёт №$number';
  }

  @override
  String get ttBilliard => 'Бильярд';

  @override
  String get ttBilliardHint => 'Время пойдёт вместе с заказом';

  @override
  String get ttGameStarted => 'Бильярд: время пошло';

  @override
  String get ttGameNotStarted =>
      'Заказ отправлен, но время не пошло. Запустите его на столе кнопкой «Старт».';

  @override
  String get countsHistoryTitle => 'Прошлые пересчёты';

  @override
  String get countsHistorySubtitle => 'Когда считали полку и что разошлось';

  @override
  String get countsHistoryEmpty => 'Пока никто не считал';

  @override
  String get countsHistoryOpen => 'Прошлые пересчёты';

  @override
  String get countsHistoryLines => 'строк';

  @override
  String get countsHistoryDiff => 'разошлось';

  @override
  String get countsHistoryAgreed => 'всё сошлось';

  @override
  String get countsHistoryWho => 'считал';

  @override
  String get catalogCardCost => 'себестоимость';

  @override
  String get invoicesHistoryTitle => 'Прошлые приходы';

  @override
  String get invoicesHistorySubtitle => 'Что привезли, сколько и почём';

  @override
  String get invoicesHistoryEmpty => 'Приходов ещё не было';

  @override
  String get invoicesHistoryOpen => 'Прошлые приходы';

  @override
  String get invoicesHistoryNoSupplier => 'без поставщика';

  @override
  String get invoicesHistoryWho => 'принял';

  @override
  String get invoicesHistoryCancelled => 'отменён';

  @override
  String get invoicesHistoryCancelledBy => 'Отменил(а)';

  @override
  String get moveReasonPurchaseCancelled => 'Отмена прихода';

  @override
  String get moveReasonWasteCancelled => 'Отмена списания';

  @override
  String get stockHistoryQuarter => '90 дней';

  @override
  String get writeOffsTitle => 'Списания';

  @override
  String get writeOffsSubtitle => 'Что выбросили и почему';

  @override
  String get writeOffsEmpty => 'Ничего не списывали';

  @override
  String get writeOffsEmptyHint =>
      'За это время списаний не было — возьмите период подлиннее';

  @override
  String get writeOffsAllPlaces => 'Все склады';

  @override
  String get writeOffsTotal => 'Списано';

  @override
  String writeOffsCount(int count) {
    return '$count строк';
  }

  @override
  String get invoicesHistoryAllSuppliers => 'Все поставщики';

  @override
  String get invoicesHistoryAllPlaces => 'Все склады';

  @override
  String get invoicesHistoryTotal => 'Принято';

  @override
  String get countsHistoryAllPlaces => 'Все склады';

  @override
  String get stockWriteOffsOpen => 'Списания';

  @override
  String get stockFiltersBoxTooOld =>
      'Обновите бокс до 1.1.49 — этот фильтровать историю ещё не умеет, поэтому показан весь список';

  @override
  String get delayCardTitle => 'Не успеваете? Добавьте гостям время';

  @override
  String get delayCardHint =>
      'Гости видят время готовки и доставки длиннее на столько — на планшетах и на сайте. Таймеры кассы и кухни не меняются.';

  @override
  String get delayRunningBehindBy => 'Мы сейчас не успеваем на';

  @override
  String delayExample(int minutes, int shown) {
    return 'Пример: блюдо $minutes мин → гость видит $shown мин';
  }

  @override
  String delayRange(int max) {
    return 'От 0 до $max%';
  }

  @override
  String get deliveryRegion => 'Район';

  @override
  String get deliveryRegionHint => 'Везёт курьерская служба, цена — её тариф';

  @override
  String get deliveryRegionNone => 'Без района';

  @override
  String get deliveryRegionNoneHint => 'Везёт свой курьер, цена ресторана';

  @override
  String get deliveryRegionSearch => 'Найти район';

  @override
  String get deliveryRegionNotFound => 'Такого района нет';

  @override
  String get deliveryRegionNeedsPhone =>
      'Курьерской службе нужен полный номер телефона гостя';

  @override
  String get glassLookTitle => 'Вид на этом устройстве';

  @override
  String get glassBlurSwitch => 'Размытие фона под стеклом';

  @override
  String get glassBlurHint =>
      'Выглядит мягче, но тяжело для старого POS-компьютера. Если касса стала тормозить — выключите: больше ничего не изменится.';

  @override
  String get kbDone => 'Готово';

  @override
  String get kbSpace => 'Пробел';

  @override
  String get kbClearAll => 'Стереть всё';

  @override
  String get kbHide => 'Скрыть клавиатуру';

  @override
  String get kbShift => 'Заглавные';

  @override
  String get kbBackspace => 'Стереть';

  @override
  String get kbSwitchLanguage => 'Сменить язык';

  @override
  String get kbCursorLeft => 'Курсор влево';

  @override
  String get kbCursorRight => 'Курсор вправо';

  @override
  String get navShortSystem => 'Настройки';

  @override
  String get expandMenu => 'Раскрыть меню';

  @override
  String get glassMore => 'Ещё';

  @override
  String get ordersGlassAllHalls => 'Все залы';

  @override
  String get ordersGlassHall => 'Зал';

  @override
  String get ordersGlassTable => 'Стол';

  @override
  String get ordersGlassJoin => 'Соединить';

  @override
  String get ordersGlassJoinHint =>
      'Нажмите стол, к которому присоединяют остальные';

  @override
  String get ordersGlassOpen => 'Открыть';

  @override
  String get ordersGlassCollapse => 'Свернуть';

  @override
  String get ordersGlassOpenAndAccept => 'Открыть и принять';

  @override
  String get ordersGlassNewOrderTitle => 'Какой заказ начать?';

  @override
  String get ordersGlassNewOrderHint =>
      'Заказ за стол начинают со стола: нажмите его в зале.';

  @override
  String get ordersGlassLegendGame => 'Идёт время';

  @override
  String ordersGlassDue(String amount) {
    return 'к оплате $amount';
  }

  @override
  String ordersGlassWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ждут приёма',
      one: '$count ждёт приёма',
    );
    return '$_temp0';
  }

  @override
  String ordersGlassBookingsPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count без ответа',
      one: '$count без ответа',
    );
    return '$_temp0';
  }

  @override
  String ordersGlassBills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count счетов',
      few: '$count счёта',
      one: '$count счёт',
    );
    return '$_temp0';
  }

  @override
  String ordersGlassDishes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count блюд',
      few: '$count блюда',
      one: '$count блюдо',
    );
    return '$_temp0';
  }

  @override
  String get ordersGlassToday => 'Сегодня';

  @override
  String get orderGlassSend => 'На кухню';

  @override
  String get orderGlassDetails => 'Детали';

  @override
  String get orderGlassClear => 'Очистить';

  @override
  String get orderGlassNewLines => 'Новое · ещё не сохранено';

  @override
  String get orderGlassCartLines => 'Новое · ещё не отправлено';

  @override
  String get orderGlassStop => 'Стоп';

  @override
  String get orderGlassRegionOwnPrice => 'цена ресторана';

  @override
  String get orderGlassBasketEmpty => 'Корзина пуста';

  @override
  String get orderGlassNoDishesYet => 'блюда ещё не выбраны';

  @override
  String get orderGlassToOrders => 'К заказам';

  @override
  String get orderGlassPagePrev => 'Предыдущая страница';

  @override
  String get orderGlassPageNext => 'Следующая страница';

  @override
  String get orderGlassDetailsDeliveryHint =>
      'сначала гость и адрес, потом блюда';

  @override
  String get orderGlassEnterAddress => 'Укажите адрес';

  @override
  String get orderGlassEnterPhone => 'Укажите телефон';

  @override
  String get orderGlassNoComment => 'Без комментария';

  @override
  String get orderGlassGuestName => 'Имя гостя';

  @override
  String get orderGlassDishes => 'Блюда';

  @override
  String get orderGlassLineWaiting => 'Ещё не на кухне';

  @override
  String get orderGlassLineCancelAsked => 'Ждёт решения об отмене';

  @override
  String orderGlassCookBy(String time) {
    return 'Приготовить к $time';
  }

  @override
  String orderGlassPerUnit(String price) {
    return '$price за порцию';
  }

  @override
  String get orderGlassFeeFromBranch =>
      'В счёт придёт стоимость доставки по цене филиала';

  @override
  String orderGlassMoreRegions(int count) {
    return 'Ещё $count';
  }

  @override
  String get orderWinGlassToOrder => 'К заказу';

  @override
  String get orderWinGlassMoveToTable => 'За стол';

  @override
  String get orderWinGlassMoveWhere => 'Куда';

  @override
  String get orderWinGlassMovePick => 'Выберите стол или вид заказа';

  @override
  String get orderWinGlassBooked => 'бронь';

  @override
  String orderWinGlassSeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count мест',
      few: '$count места',
      one: '$count место',
    );
    return '$_temp0';
  }

  @override
  String orderWinGlassOf(int picked, int total) {
    return '$picked из $total';
  }

  @override
  String get orderWinGlassSplitInto => 'В новый счёт';

  @override
  String get orderWinGlassVoidHint =>
      'Отменённая оплата снимается с заказа — он снова станет неоплаченным';

  @override
  String get orderWinGlassCourierNow => 'Сейчас на заказе';

  @override
  String orderWinGlassAssignedAt(String time) {
    return 'назначен в $time';
  }

  @override
  String get orderWinGlassCourierPays => 'Курьер заплатит при получении';

  @override
  String get orderWinGlassFromGuest => 'С гостя возьмёт';

  @override
  String get orderWinGlassFeeToCourier => 'Доставку курьер берёт с гостя';

  @override
  String get payGlassToOrder => 'К заказу';

  @override
  String payGlassBillCaption(int number, int count) {
    return 'Заказ #$number · позиций: $count';
  }

  @override
  String get payGlassPin => 'PIN-код';

  @override
  String get payGlassAlreadyPaid => 'Уже оплачено';

  @override
  String get payGlassDebtsTapHint => 'Касание строки выбирает долг';

  @override
  String get payGlassDebtPartHint =>
      'Можно принять часть — остаток останется долгом';

  @override
  String get payGlassDebtPick => 'Выберите долг в списке';

  @override
  String get payGlassPromoEveryDay => 'Каждый день';

  @override
  String payGlassPromoMinOrder(String amount) {
    return 'Заказ от $amount';
  }

  @override
  String payGlassPromoPrice(String amount) {
    return 'Цена $amount';
  }

  @override
  String payGlassDebtTaken(String amount) {
    return 'Принято: $amount';
  }

  @override
  String get payGlassGuestUnsaved =>
      'Правки не сохранены. Сохраните их или закройте «×», чтобы отбросить.';

  @override
  String get payGlassShowPassword => 'Показать пароль';

  @override
  String get payGlassHidePassword => 'Скрыть пароль';

  @override
  String get ordersGlassAssignCourier => 'Назначить курьера';

  @override
  String get ordersGlassHandToCourier => 'Отдать курьеру';

  @override
  String get ordersGlassCourierMoney => 'Курьер сдал деньги';

  @override
  String get ordersGlassReceipt => 'Чек';

  @override
  String get ordersGlassBill => 'Счёт';

  @override
  String ordersGlassCourierIs(String name) {
    return 'Курьер: $name';
  }

  @override
  String get ordersGlassGuestPaysCourier => 'Гость платит курьеру';

  @override
  String get ordersGlassGuestPaysCard => 'Гость платит картой';

  @override
  String ordersGlassRange(int first, int last, int total) {
    return '$first–$last из $total';
  }

  @override
  String get ordersGlassTomorrow => 'Завтра';

  @override
  String get ordersGlassThisWeek => 'Эта неделя';

  @override
  String get ordersGlassPast => 'Прошедшие';

  @override
  String get ordersGlassFindBooking => 'Имя гостя или телефон';

  @override
  String get ordersGlassBookingChange => 'Изменить';

  @override
  String get ordersGlassNoPreorder => 'Без предзаказа';

  @override
  String ordersGlassPreorderFor(String amount) {
    return 'Предзаказ на $amount';
  }

  @override
  String get ordersGlassBookingsNone => 'Здесь броней нет';

  @override
  String ordersGlassJoinWhich(String table) {
    return 'Соединить со столом $table';
  }

  @override
  String ordersGlassJoinPicked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрано $count столов',
      few: 'Выбрано $count стола',
      one: 'Выбран $count стол',
      zero: 'Столы не выбраны',
    );
    return '$_temp0';
  }

  @override
  String ordersGlassOrderNo(String number) {
    return 'Заказ № $number';
  }

  @override
  String ordersGlassHandOverTitle(String number) {
    return 'Выдать заказ № $number?';
  }

  @override
  String get ordersGlassHandOverBody =>
      'Пакет уходит гостю. Отметку «Выдан» в кассе потом не снять.';

  @override
  String get ordersGlassPreorder => 'Предзаказ';

  @override
  String get ordersGlassCourierPaid => 'Курьер оплатил';

  @override
  String get secGlassRailManage => 'Управл.';

  @override
  String get secGlassRailReview => 'Проверка';

  @override
  String get secGlassRailAccounting => 'Бухгалт.';

  @override
  String get secGlassRailPromotions => 'Акции';

  @override
  String get secGlassNavSubMenu => 'Категории, блюда, добавки и комбо';

  @override
  String get secGlassMenuShowcase => 'Витрина';

  @override
  String get secGlassStockCountShort => 'Пересчёт';

  @override
  String get secGlassBackToStock => 'К складу';

  @override
  String get secGlassBackToReceiving => 'К приходу';

  @override
  String get secGlassBackToCount => 'К пересчёту';

  @override
  String get secGlassBackToMenu => 'К меню';

  @override
  String secGlassMenuOnSale(int count) {
    return 'в продаже $count';
  }

  @override
  String get secGlassMenuNewDish => 'Новое блюдо';

  @override
  String get secGlassMenuCategory => 'Категория';

  @override
  String get secGlassMenuOrder => 'Порядок';

  @override
  String get secGlassMenuOrderDone => 'Готово';

  @override
  String get secGlassMenuNoCategory => 'Выберите категорию слева';

  @override
  String get secGlassMenuAllExtras => 'Все дополнения';

  @override
  String get secGlassMenuAllCombos => 'Все комбо';

  @override
  String secGlassMenuInDishes(int count) {
    return 'Блюд: $count';
  }

  @override
  String get secGlassPickRow => 'Выберите строку слева';

  @override
  String secGlassCountCounted(int count) {
    return 'насчитано $count';
  }

  @override
  String get secGlassCountDiff => 'Разница';

  @override
  String get secGlassCountReason => 'Причина расхождения';

  @override
  String secGlassCountReasonOf(String reason) {
    return 'Причина: $reason';
  }

  @override
  String get secGlassCountReasonMissing => 'Укажите причину';

  @override
  String get secGlassHallRename => 'Переименовать';

  @override
  String get secGlassHallNoWaiter => 'Официант не назначен';

  @override
  String secGlassHallTables(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count столов',
      many: '$count столов',
      few: '$count стола',
      one: '$count стол',
    );
    return '$_temp0';
  }

  @override
  String get secGlassDishMain => 'Основное';

  @override
  String get secGlassDishPrice => 'Цена и порции';

  @override
  String get secGlassTillPrinterTile => 'Принтер кассы';

  @override
  String get secGlassHandOverTile => 'Передать кассу';

  @override
  String get secGlassMoveUp => 'Выше';

  @override
  String get secGlassMoveDown => 'Ниже';

  @override
  String get secGlassMenuFind => 'Найти';

  @override
  String get secGlassMenuSearchHint => 'Категория или блюдо';

  @override
  String secGlassMenuFound(int count) {
    return 'Найдено: $count';
  }

  @override
  String get secGlassNothingFound => 'Ничего не найдено';

  @override
  String secGlassTillPrinterAsk(String name) {
    return 'Печатать чеки этой кассы на «$name»?';
  }

  @override
  String secGlassTillPrinterSet(String name) {
    return 'Чеки этой кассы печатаются на «$name»';
  }

  @override
  String get orderTilesSplit => 'Разделить';

  @override
  String get orderTilesNote => 'Заметка';

  @override
  String get orderTilesCancel => 'Отменить';

  @override
  String get orderTilesRefuse => 'Отказать';

  @override
  String get orderTilesNotTaken => 'Не взял';

  @override
  String get orderTilesCourier => 'Курьер';

  @override
  String get orderTilesCardReceived => 'Карта получена';

  @override
  String get orderTilesDelivered => 'Доставлен';

  @override
  String get orderTilesNoCourier => 'Курьер не назначен';

  @override
  String get orderTilesPayNeedsBill => 'Сначала напечатайте счёт';

  @override
  String get orderTilesUnsavedTitle => 'Сначала сохраните изменения';

  @override
  String get orderTilesUnsavedBody =>
      'Это действие работает с заказом, как он сохранён. Правки на экране ещё не сохранены.';

  @override
  String get orderTilesSaveAndGo => 'Сохранить и продолжить';

  @override
  String get orderTilesSearch => 'Поиск блюда';

  @override
  String get orderTilesSearchNone => 'Ничего не найдено';

  @override
  String get orderTilesSearchClose => 'Закрыть поиск';

  @override
  String orderTilesTitle(String kind, String number) {
    return '$kind № $number';
  }

  @override
  String get orderTilesActionGone =>
      'Это действие для заказа сейчас недоступно';

  @override
  String get orderTilesOrderClosed => 'Заказ уже закрыт';

  @override
  String get repGlassComplex => 'Общий отчёт';

  @override
  String get repGlassPayments => 'Оплаты';

  @override
  String get repGlassOrderTypes => 'Типы заказа';

  @override
  String get repGlassOrdersGuests => 'Заказы и гости';

  @override
  String get repGlassCancelsDebts => 'Отмены и долги';

  @override
  String get repGlassTill => 'Касса';

  @override
  String get repGlassUnitOrders => 'заказов';

  @override
  String get repGlassUnitPieces => 'штук';

  @override
  String get repGlassDeliveryFee => 'Доставка, плата';

  @override
  String get repGlassOpeningCash => 'В кассе на открытие';

  @override
  String get repGlassExpectedCash => 'Должно быть в кассе';

  @override
  String get repGlassAllDishes => 'Все блюда';

  @override
  String get repGlassAllSections => 'Всего';

  @override
  String get repGlassBack => 'Назад';

  @override
  String get repGlassAdd => 'Добавить';

  @override
  String repGlassShown(int shown, int total) {
    return 'Показаны $shown из $total · остальные листаются';
  }

  @override
  String get repGlassScrollUp => 'Выше';

  @override
  String get repGlassScrollDown => 'Ниже';

  @override
  String get repGlassShiftCurrent => 'Текущая смена';

  @override
  String get repGlassPickShifts => 'Выбрать смены';

  @override
  String get repGlassMoney => 'Деньги';

  @override
  String get repGlassShiftRunning => 'идёт';

  @override
  String get repGlassCashSection => 'Касса и смены';

  @override
  String get repGlassTapOpensCategory => 'касание открывает категорию';

  @override
  String repGlassCategoryIs(String name) {
    return 'Категория: $name';
  }

  @override
  String get repGlassCategoryAll => 'Категория: все';

  @override
  String get repGlassShareInCategory => 'доля считается внутри категории';

  @override
  String get repGlassCashiers => 'Кассиры';

  @override
  String get repGlassAll => 'Все';

  @override
  String get repGlassWhat => 'Что';

  @override
  String get repGlassLineOff => 'Снятая позиция';

  @override
  String get repGlassCancelledOrder => 'Отменённый заказ';

  @override
  String repGlassOrderNo(String number) {
    return 'Заказ № $number';
  }

  @override
  String repGlassOrderLower(String number) {
    return 'заказ № $number';
  }

  @override
  String get repGlassCreated => 'создан';

  @override
  String get repGlassLinesAndSum => 'позиций · сумма';

  @override
  String get repGlassFind => 'Найти';

  @override
  String get repGlassTableTimeHint =>
      'Сверху столы, которые приносят больше; полоса — выручка стола';

  @override
  String get repGlassToAccounting => 'К бухгалтерии';

  @override
  String get repGlassCalendarToday => 'Сегодня, календарный день';

  @override
  String get repGlassCalendarYesterday => 'Вчера, календарный день';

  @override
  String repGlassShiftsOfDate(String date) {
    return 'смены за $date';
  }

  @override
  String repGlassCalendarDay(String label) {
    return '$label, календарный день';
  }

  @override
  String repGlassDebtClosedOn(String when) {
    return 'погашен $when';
  }

  @override
  String repGlassDebtPaymentOn(String when) {
    return 'платёж $when';
  }

  @override
  String get repGlassRevenueByHour => 'Выручка по часам';

  @override
  String get repGlassRevenueByWeekday => 'Выручка по дням недели';

  @override
  String repGlassCategoriesSub(int count, int accrual, int archived) {
    return 'Статей: $count · делятся на дни месяца: $accrual · в архиве: $archived';
  }

  @override
  String get repGlassReadOnly => 'Только просмотр';

  @override
  String get repGlassAccrualExplain =>
      'Расход относится к месяцу целиком: в прибыли по дням его сумма делится на все дни месяца.';

  @override
  String get repGlassArchivedExplain =>
      'В новом расходе такую статью выбрать нельзя. Прежние расходы по ней остаются.';

  @override
  String get repGlassAtOpening => 'На открытие';

  @override
  String get repGlassGuestsCount => 'Гостей';

  @override
  String get repGlassAddRecurring => 'Добавить\nрегулярный';

  @override
  String get repGlassProfitNote =>
      'после себестоимости, списаний, инвентаризации и расходов';

  @override
  String get repGlassAccrualSpread =>
      'Расход статьи «Делится на дни месяца» разложен по дням';

  @override
  String get repGlassPickEmployee => 'Выберите сотрудника в списке';
}
