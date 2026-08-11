// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Bistro';

  @override
  String get menu => 'Меню';

  @override
  String get orders => 'Заказы';

  @override
  String get settings => 'Настройки';

  @override
  String get all => 'Все';

  @override
  String get categories => 'Категории';

  @override
  String get modificators => 'Extra';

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
  String get addDish => 'Добавить продукт';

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
  String get deliveryPrice => 'Delivery price';

  @override
  String get man => 'man';

  @override
  String get dishView => 'Dish view';

  @override
  String get addToCart => 'Добавить в корзину';

  @override
  String get addedToCart => 'Added to Cart';

  @override
  String get orderSubmitted => 'Your order has been submitted!';

  @override
  String get orderCreated => 'Your order has been created!';

  @override
  String get proceedToCashier => 'Please proceed to cashier for payment.';

  @override
  String get checkOrderInOrdersPage =>
      'You can check the order in orders page.';

  @override
  String get trackOrder => 'Track Order';

  @override
  String get addToBasket => 'Add to basket';

  @override
  String get addOnsOptional => 'Add-ons (optional)';

  @override
  String get editOrder => 'Edit order';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get orderUpdatedSuccess => 'Order updated successfully';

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
  String get allOrders => 'Все заказы';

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
  String get initialPin => 'Начальный PIN';

  @override
  String get enterInitialPin => 'Введите PIN (4–6 цифр)';

  @override
  String get permissions => 'Права';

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
}
