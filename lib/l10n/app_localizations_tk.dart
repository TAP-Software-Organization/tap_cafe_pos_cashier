// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkmen (`tk`).
class AppLocalizationsTk extends AppLocalizations {
  AppLocalizationsTk([String locale = 'tk']) : super(locale);

  @override
  String get appTitle => 'Bistro';

  @override
  String get menu => 'Menu';

  @override
  String get orders => 'Sargyt';

  @override
  String get settings => 'Sazlama';

  @override
  String get all => 'Hemmesi';

  @override
  String get categories => 'Kategoriýalar';

  @override
  String get modificators => 'Extra';

  @override
  String get addCategory => 'Kategoriýa goş';

  @override
  String get addExtra => 'Extra goş';

  @override
  String get noCategoriesYet =>
      'Häzir kategoriýa ýok. Ilkinji kategoriýany goşuň!';

  @override
  String get noModificatorsYet => 'Häzir extra ýok. Ilkinji extra goşuň!';

  @override
  String get categoryName => 'Kategoriýa ady';

  @override
  String get modificatorName => 'Extra ady';

  @override
  String get price => 'Baha';

  @override
  String get enterCategoryName => 'Kategoriýa adyny giriziň';

  @override
  String get save => 'Ýatda sakla';

  @override
  String get cancel => 'Ýatyrmak';

  @override
  String get addDish => 'Nahar goş';

  @override
  String get edit => 'Üýtget';

  @override
  String get delete => 'Poz';

  @override
  String get deleteCategory => 'Kategoriýany poz';

  @override
  String get deleteModificator => 'Extra poz';

  @override
  String deleteCategoryConfirm(Object name) {
    return '\"$name\" pozulsynmy? Bu kategoriýadaky önümler täsir edilip bilner.';
  }

  @override
  String deleteModificatorConfirm(Object name) {
    return '\"$name\" pozmak isleýärsiňizmi?';
  }

  @override
  String get name => 'Ady';

  @override
  String get pleaseEnterName => 'Adyny giriziň';

  @override
  String get deleteProduct => 'Nahary poz';

  @override
  String deleteProductConfirm(Object name) {
    return '\"$name\" pozmak isleýärsiňizmi?';
  }

  @override
  String items(Object count) {
    return '$count sany';
  }

  @override
  String get comment => 'Teswir';

  @override
  String get nothingInComments => 'Teswirde hiç zat ýok';

  @override
  String get reprint => 'Täzeden çap et';

  @override
  String get accept => 'Kabul et';

  @override
  String get cancelOrder => 'Ýatyrmak';

  @override
  String orderAccepted(Object orderId) {
    return '$orderId kabul edildi!';
  }

  @override
  String orderRejected(Object orderId) {
    return '$orderId ret edildi';
  }

  @override
  String get cancelOrderTitle => 'Sargyty ýatyrmak?';

  @override
  String cancelOrderConfirm(Object orderId) {
    return '$orderId ýatyrmak isleýärsiňizmi?';
  }

  @override
  String get no => 'Ýok';

  @override
  String get yesCancel => 'Hawa, ýatyr';

  @override
  String orderCancelled(Object orderId) {
    return '$orderId ýatyryldy';
  }

  @override
  String errorAcceptingOrder(Object error) {
    return 'Sargydy kabul etmekde ýalňyşlyk: $error';
  }

  @override
  String errorRejectingOrder(Object error) {
    return 'Sargydy ret etmekde ýalňyşlyk: $error';
  }

  @override
  String errorCancellingOrder(Object error) {
    return 'Sargydy ýatyrmakda ýalňyşlyk: $error';
  }

  @override
  String printingOrder(Object orderId) {
    return '$orderId çap edilýär...';
  }

  @override
  String orderPrintedSuccess(Object orderId) {
    return '✓ $orderId üstünlikli çap edildi';
  }

  @override
  String printerError(Object message) {
    return 'Printer ýalňyşlygy: $message';
  }

  @override
  String get details => 'Detallar';

  @override
  String get printerErrorTitle => 'Printer säwligi';

  @override
  String get troubleshooting => 'Kömek çäreleri:';

  @override
  String get checkPrinterConnected => '• Printeriň birikdirilendigini barlaň';

  @override
  String get verifyPrinterOn => '• Printeriň açykdygyny anyklaň';

  @override
  String get checkCable => '• USB/ulgam kablosyny barlaň';

  @override
  String get scanAgain => '• Printerlary täzeden skanirlemegi synanyşyň';

  @override
  String get close => 'Ýap';

  @override
  String get scanAndRetry => 'Skanirle we täzeden synan';

  @override
  String get scanningForPrinters => 'Printerlar gözlenýär...';

  @override
  String get noPrintersFound => 'Printer tapylmady';

  @override
  String foundPrintersRetry(Object count) {
    return '$count printer tapyldy. Täzeden synanyşýaryn...';
  }

  @override
  String errorPrinting(Object error) {
    return 'Çap säwligi: $error';
  }

  @override
  String scanFailed(Object error) {
    return 'Skanirleme üstünliksiz: $error';
  }

  @override
  String get basket => 'Sebet';

  @override
  String get noDishes => 'Nahar ýok';

  @override
  String get total => 'Jemi';

  @override
  String get searchById => 'ID boýunça gözle';

  @override
  String get sortByDate => 'Sene boýunça';

  @override
  String get retry => 'Täzeden synan';

  @override
  String errorLabel(Object error) {
    return 'Säwlik: $error';
  }

  @override
  String get noPendingOrders => 'Garaşylýan sargyt ýok';

  @override
  String get noAcceptedOrders => 'Kabul edilen sargyt ýok';

  @override
  String get noCancelledOrders => 'Ýatyrylan sargyt ýok';

  @override
  String get noOrders => 'Sargyt ýok';

  @override
  String get pending => 'Garaşylýar';

  @override
  String get accepted => 'Kabul edildi';

  @override
  String get cancelled => 'Ýatyryldy';

  @override
  String get orderTypeDineIn => 'Zalda';

  @override
  String get orderTypeTakeaway => 'Özi bilen';

  @override
  String get orderTypeDelivery => 'Dotawka';

  @override
  String get productCreatedSuccess => 'Nahar üstünlikli döredildi';

  @override
  String get productUpdatedSuccess => 'Nahar üstünlikli täzelendi';

  @override
  String get productDeletedSuccess => 'Nahar üstünlikli pozuldy';

  @override
  String get productMadeAvailable => 'Nahar elýeterli';

  @override
  String get productMadeUnavailable => 'Nahar elýeterli däl';

  @override
  String get notesPlaceholder => 'Teswir';

  @override
  String get deliveryPrice => 'Delivery price';

  @override
  String get man => 'man';

  @override
  String get dishView => 'Dish view';

  @override
  String get addToCart => 'Sebede goş';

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
  String get adminPasswordTitle => 'Admin girmek';

  @override
  String get adminPasswordPrompt => 'Admin režimine geçmek üçin paroly giriziň';

  @override
  String get enterPassword => 'Parol';

  @override
  String get wrongPassword => 'Nädogry parol';

  @override
  String get unlock => 'Aç';

  @override
  String get printers => 'Printerlar';

  @override
  String get allOrders => 'Hemme sargytlar';

  @override
  String get allSales => 'Hemme satuwlar';

  @override
  String get allCancelled => 'Hemme ýatyrylanlar';

  @override
  String get todaysOrders => 'Şu günki sargytlar';

  @override
  String get todaysSales => 'Şu günki satuwlar';

  @override
  String get todaysCancelled => 'Şu günki ýatyrylanlar';

  @override
  String get dateFrom => 'Başlanýan:';

  @override
  String get dateTo => 'Soňky:';

  @override
  String get select => 'Saýla';

  @override
  String get deletePrinter => 'Printery poz';

  @override
  String deletePrinterConfirm(Object name) {
    return '\"$name\" printerini pozmak isleýärsiňizmi?';
  }

  @override
  String deleteAllPrintersConfirm(Object count) {
    return '$count printeriň hemmesini pozmak isleýärsiňizmi? Bu yzyna alnyp bilinmez.';
  }

  @override
  String get activePrinter => 'Işjeň printer';

  @override
  String get none => 'Hiç biri';

  @override
  String get addPrinter => 'Printer goş';

  @override
  String get noPrintersYet => 'Häzir printer ýok. Ilkinji printeryňyzy goşuň!';

  @override
  String get pleaseEnterPrinterName => 'Printer adyny giriziň';

  @override
  String get pleaseEnterIpAddress => 'IP adresini giriziň';

  @override
  String get ipAddress => 'IP adresi';

  @override
  String get kitchen => 'Aşhana';

  @override
  String get receipt => 'Çek';

  @override
  String errorLoadingPrinters(Object error) {
    return 'Printerlary ýüklemekde säwlik: $error';
  }

  @override
  String errorDeletingPrinter(Object error) {
    return 'Printeri pozmakda säwlik: $error';
  }

  @override
  String errorSaving(Object error) {
    return 'Ýatda saklamakda säwlik: $error';
  }

  @override
  String get extras => 'Extra';

  @override
  String get turkmenName => 'Türkmençe ady';

  @override
  String get russianName => 'Rusça ady';

  @override
  String get englishName => 'Iňlisçe ady';

  @override
  String get extraAdded => 'Extra goşuldy';

  @override
  String get addingExtra => 'Extra goşulýar';

  @override
  String get addNewExtra => 'Täze extra goş';

  @override
  String get product => 'Önüm';

  @override
  String get imageUploaded => 'Surat ýüklenildi';

  @override
  String uploadFailed(Object error) {
    return 'Ýüklemek üstünliksiz: $error';
  }

  @override
  String errorLoadingModificators(Object error) {
    return 'Extra ýüklemekde säwlik: $error';
  }

  @override
  String errorDeletingModificator(Object error) {
    return 'Extra pozmakda säwlik: $error';
  }

  @override
  String deleteAllExtrasConfirm(Object count) {
    return '$count extraň hemmesini pozmak isleýärsiňizmi? Bu yzyna alnyp bilinmez.';
  }

  @override
  String get deleteAll => 'Hemmesini poz';

  @override
  String get choosePrinter => 'Printer saýlaň';

  @override
  String get noPrinterFound => 'Printer tapylmady. Termal printeri birikdiriň.';

  @override
  String get yes => 'Hawa';

  @override
  String get mostSold => 'Iň köp satylanlar';

  @override
  String get productName => 'Haryt';

  @override
  String get quantity => 'Sany';

  @override
  String get logout => 'Çykmak';

  @override
  String get requestBill => 'Hasap soramak';

  @override
  String get payOrder => 'Tölemek';

  @override
  String get halls => 'Zallar';

  @override
  String get addHall => 'Zal goş';

  @override
  String get noHallsYet => 'Entek zal ýok. Ilkinji zaly goşuň!';

  @override
  String get hallName => 'Zalyň ady';

  @override
  String get enterHallName => 'Zalyň adyny giriziň';

  @override
  String get deleteHall => 'Zaly poz';

  @override
  String deleteHallConfirm(Object name) {
    return '\"$name\" pozulsynmy? Bu zaldaky stollar hem pozular.';
  }

  @override
  String get addTable => 'Stol goş';

  @override
  String get tableName => 'Stolyň ady';

  @override
  String get enterTableName => 'Stolyň adyny giriziň';

  @override
  String get deleteTable => 'Stoly poz';

  @override
  String deleteTableConfirm(Object name) {
    return '\"$name\" stoly pozulsynmy?';
  }

  @override
  String get maxPeople => 'Orun';

  @override
  String get staff => 'Işgärler';

  @override
  String get addStaff => 'Işgär goş';

  @override
  String get noStaffYet => 'Entek işgär ýok. Ilkinji işgäri goşuň!';

  @override
  String get username => 'Ulanyjy ady';

  @override
  String get enterUsername => 'Ulanyjy adyny giriziň';

  @override
  String get phone => 'Telefon';

  @override
  String get enterPhoneNumber =>
      'Telefon belgisini +993 ## ###### görnüşinde giriziň';

  @override
  String get role => 'Wezipesi';

  @override
  String get selectRole => 'Wezipäni saýlaň';

  @override
  String get initialPin => 'Başlangyç PIN';

  @override
  String get enterInitialPin => 'PIN giriziň (4–6 san)';

  @override
  String get permissions => 'Ygtyýarlar';

  @override
  String get permissionOverrides => 'Şahsy ygtyýarlar';

  @override
  String get permissionDefault => 'Deslapky';

  @override
  String get permissionGrant => 'Rugsat et';

  @override
  String get permissionDeny => 'Gadagan et';

  @override
  String get roleDefaultGranted => 'Wezipä görä: rugsat';

  @override
  String get roleDefaultDenied => 'Wezipä görä: gadagan';

  @override
  String get deactivateStaff => 'Işgäri öçür';

  @override
  String deactivateStaffConfirm(Object name) {
    return '\"$name\" öçürilsinmi? Ol girip bilmez.';
  }

  @override
  String get deactivate => 'Öçür';

  @override
  String get mustChangePin => 'PIN üýtgetmeli';

  @override
  String get roleBranchAdmin => 'Filial administratory';

  @override
  String get roleCashier => 'Kassir';

  @override
  String get roleWaiter => 'Ofisiant';

  @override
  String get roleKitchen => 'Aşhana';

  @override
  String get waiters => 'Ofisiantlar';

  @override
  String get assignWaiter => 'Ofisiant belle';

  @override
  String get noWaitersAssigned => 'Ofisiant bellenmedik';

  @override
  String get noWaitersAvailable =>
      'Ofisiant ýok. Ilki Işgärler bölüminde ofisiant dörediň.';

  @override
  String get assignTables => 'Stollary belle';

  @override
  String get noTablesInHall => 'Bu zalda stol ýok';

  @override
  String get phoneAlreadyRegistered =>
      'Bu telefon belgisi eýýäm hasaba alyndy. Başga belgi ulanyň ýa-da bar bolan ulanyjyny backend-de belläň.';

  @override
  String get noStaffForRole => 'Bu wezipede işgär ýok.';

  @override
  String get shiftOpen => 'Smena açyk';

  @override
  String get shiftClosed => 'Smena ýapyk';

  @override
  String get openShift => 'Smenany aç';

  @override
  String get closeShift => 'Smenany ýap';

  @override
  String get openShiftDescription =>
      'Smenanyň başynda kassadaky nagt puly giriziň.';

  @override
  String get closeShiftDescription =>
      'Ýapylýan wagtdaky nagt puly giriziň. Tamamlanmadyk sargytlar ilki ýapylmaly.';

  @override
  String get openingCash => 'Açylyşdaky nagt';

  @override
  String get closingCash => 'Ýapylyşdaky nagt';

  @override
  String get shiftNotes => 'Bellikler (islege görä)';

  @override
  String get shiftClosedBanner =>
      'Smena ýapyk. Sargyt döretmek üçin smenany açyň.';

  @override
  String get promotions => 'Aksiýalar';

  @override
  String get newPromotion => 'Täze aksiýa';

  @override
  String get editPromotion => 'Aksiýany üýtgetmek';

  @override
  String get noPromotions => 'Aksiýa ýok. “Täze aksiýa” basyň.';

  @override
  String deletePromotionConfirm(Object name) {
    return '“$name” pozulsynmy? Öňki sargytlar arzanladyşy saklaýar.';
  }

  @override
  String get promoTypePercent => 'Göterim (−%)';

  @override
  String get promoTypeFixedOff => 'Kesgitli arzanladyş';

  @override
  String get promoTypeFixedPrice => 'Kesgitli baha';

  @override
  String get promoTypeBuyGet => 'X al — Y sowgat';

  @override
  String get promoNameEnField => 'Ady (EN) *';

  @override
  String get promoNameRuField => 'Ady (RU)';

  @override
  String get promoNameTmField => 'Ady (TM)';

  @override
  String get promoTypeField => 'Görnüşi';

  @override
  String get promoScopeField => 'Dereje';

  @override
  String get promoScopeItems => 'Harytlara';

  @override
  String get promoScopeOrder => 'Ähli sargyda';

  @override
  String get promoPercentField => 'Arzanladyş göterimi *';

  @override
  String get promoMaxDiscountField => 'Iň köp arzanladyş (islege görä)';

  @override
  String get promoAmountField => 'Arzanladyş mukdary *';

  @override
  String get promoNewPriceField => 'Täze baha *';

  @override
  String get promoMaxRewardSetsField =>
      'Bir sargytda iň köp toplum (islege görä)';

  @override
  String get promoBuyGetHint =>
      'Şert we sowgat aşakdaky BUY we GET nyşanlary bilen bellenýär';

  @override
  String get promoDaysField => 'Hepde günleri (boş = ähli günler)';

  @override
  String promoTimeFromBtn(Object time) {
    return '$time-dan';
  }

  @override
  String promoTimeToBtn(Object time) {
    return '$time-a çenli';
  }

  @override
  String get promoResetTime => 'Wagty arassala';

  @override
  String get promoMinOrderField => 'Iň az sargyt mukdary';

  @override
  String get promoMaxUsesField => 'Ulanyş çägi';

  @override
  String get promoPriorityField => 'Prioritet';

  @override
  String get promoExclusiveField => 'Aýratyn (utgaşmaýar)';

  @override
  String get promoActiveField => 'Işjeň';

  @override
  String get promoTargetsBuyGet => 'Nyşanlar (BUY — şert, GET — sowgat)';

  @override
  String get promoAppliesTo => 'Näme üçin';

  @override
  String get promoAddBtn => 'Goşmak';

  @override
  String get promoRoleField => 'Rol';

  @override
  String get promoTargetItemField => 'Haryt / kategoriýa';

  @override
  String get promoQtyField => 'Sany';

  @override
  String get promoGetPercentField => 'Arzanladyş %';

  @override
  String get promoFreeHint => '100 = mugt';

  @override
  String get promoEnterNumber => 'San giriziň';

  @override
  String get promoRequiredField => 'Hökman';

  @override
  String get promoNeedTarget => 'Iň bolmanda bir nyşan goşuň';

  @override
  String get promoOnOrder => 'sargyda';

  @override
  String get promoOnItems => 'harytlara';

  @override
  String get promoOffTag => 'öçük';

  @override
  String get promoExclusiveTag => 'aýratyn';

  @override
  String get promoMaxTag => 'iň köp';
}
