// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkmen (`tk`).
class AppLocalizationsTk extends AppLocalizations {
  AppLocalizationsTk([String locale = 'tk']) : super(locale);

  @override
  String get appTitle => 'Zakazet Cashier';

  @override
  String get menu => 'Menu';

  @override
  String get orders => 'Sargyt';

  @override
  String get settings => 'Sazlama';

  @override
  String get systemSettings => 'Ulgam sazlamalary';

  @override
  String get serverAddress => 'Serweriň salgysy';

  @override
  String get menuPassword => 'Menýu planşetleriniň paroly';

  @override
  String get menuPasswordSub =>
      'Tutuş kafe üçin biri. Stol sazlamalaryna geçmek üçin planşet ony soraýar';

  @override
  String get menuPasswordSet => 'Parol bellenen';

  @override
  String get menuPasswordUnset =>
      'Parol bellenmedik — planşetler hiç kimi geçirmez';

  @override
  String get menuPasswordChange => 'Belle';

  @override
  String get menuPasswordClear => 'Paroly aýyr';

  @override
  String get menuPasswordField => 'Täze parol';

  @override
  String get menuPasswordTooShort => 'Iň azyndan dört belgi';

  @override
  String get menuPasswordSaved => 'Parol ýatda saklandy';

  @override
  String get menuPasswordNote =>
      'Saklanansoň görkezilmeýär: diňe yzy saklanýar. Ýatdan çykan bolsa — täzesini belläň.';

  @override
  String get serverAddressSub =>
      'Bu kassa sargytlar we menýu üçin nirä ýüz tutýar';

  @override
  String get serverAddressChange => 'Üýtget';

  @override
  String get serverAddressHint => '192.168.2.110:3000';

  @override
  String get serverAddressCheck => 'Barla';

  @override
  String get serverAddressReset => 'Gurnamanyň salgysyna dolan';

  @override
  String get serverAddressReachable => 'Serwer jogap berýär';

  @override
  String get serverAddressUnreachable => 'Bu salgyda hiç kim jogap bermeýär';

  @override
  String get serverAddressWarning =>
      'Salgy üýtgese, kassa hasapdan çykar: giriş ony beren maşyna degişli.';

  @override
  String get navSubSystem => 'Kafe sazlamalary we enjamlar';

  @override
  String get manageTab => 'Dolandyryş';

  @override
  String get all => 'Hemmesi';

  @override
  String get categories => 'Kategoriýalar';

  @override
  String get modificators => 'Extra';

  @override
  String get addDishes => 'Nahar goş';

  @override
  String get addDishesHint => 'Bu sargyda goşmaly nahary menýudan saýlaň';

  @override
  String get addToOrder => 'Sargyda goş';

  @override
  String addDishesToOrderTitle(int number) {
    return '№$number sargyda goş';
  }

  @override
  String dishesAddedToOrder(int count) {
    return '$count setir goşuldy';
  }

  @override
  String get menuDishGoneHint => 'Käbir naharlar menýuda ýok — täzeden saýlaň';

  @override
  String get changeOrderType => 'Sargydyň görnüşini üýtget';

  @override
  String get changeOrderTypeToTakeawayHint =>
      'Myhman özi geler. Eltip bermäge hiç kim gitmez.';

  @override
  String get changeOrderTypeToDeliveryHint =>
      'Sargyt myhmana gider. Nirä eltmelidigini ýazyň.';

  @override
  String deliveryFeeComesOff(String amount) {
    return '$amount eltip bermek hasapdan aýrylýar';
  }

  @override
  String get deliveryFeeWillBeAdded =>
      'Hasaba filialyň eltip bermek bahasy goşulýar';

  @override
  String get billReprintHint =>
      'Jemi üýtgeýär, şonuň üçin çap edilen hasap güýjüni ýitirýär — täzeden çap ediň';

  @override
  String get deliveryHasNoPhoneHint =>
      'Sargytda telefon ýok — kurýer jaň edip bilmez';

  @override
  String orderTypeChangedTo(String kind) {
    return 'Sargyt indi «$kind»';
  }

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
  String get addDish => 'Nahar döret';

  @override
  String get addExistingDish => 'Barysyny goşmak';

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
  String get orderGuestName => 'Myhmanyň ady';

  @override
  String get orderAddGuestName => 'At goşmak';

  @override
  String get orderEditGuestName => 'Ady üýtget';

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
  String get basketCheckout => 'Resmileşdir';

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
  String get deliveryPrice => 'Eltip bermek bahasy';

  @override
  String get deliveryPriceFromBranch => 'Filialyň bahasy';

  @override
  String get addToCart => 'Sebede goş';

  @override
  String get addedToCart => 'Sebede goşuldy';

  @override
  String get orderSubmitted => 'Sargyt iberildi';

  @override
  String get checkOrderInOrdersPage => 'Sargyt «Sargytlar» bölüminde görünýär';

  @override
  String get trackOrder => 'Sargydy yzarla';

  @override
  String get addToBasket => 'Sebede goş';

  @override
  String get addOnsOptional => 'Goşundylar (hökman däl)';

  @override
  String get saveChanges => 'Üýtgeşmeleri ýatda sakla';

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
  String get tableGroupTimed => 'Sagatlaýyn';

  @override
  String get tableGroupPlain => 'Stollar';

  @override
  String get allOrders => 'Hemme sargytlar';

  @override
  String allOrdersSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count açyk',
      zero: 'açyk ýok',
    );
    return '$_temp0';
  }

  @override
  String get ordersFilterLive => 'Açyk';

  @override
  String ordersFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sargyt',
      zero: 'hiç zat tapylmady',
    );
    return '$_temp0';
  }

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
  String get turkishName => 'Türkçe ady';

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
  String get billNotAllServedTitle => 'Hemmesi berilmedi';

  @override
  String billNotAllServedBody(int count) {
    return 'Bu sargytda $count tagam myhmana berilmedi. Hasaby çap etmeli?';
  }

  @override
  String get billPrintAnyway => 'Çap et';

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
  String get tableTimeOnly => 'Diňe wagt';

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
  String get staffRoles => 'Wezipeleri';

  @override
  String get staffManyRolesLocked =>
      'Işgäriň birnäçe wezipesi bar. Wezipe kassadan üýtgedilmeýär — web-admin panelinden üýtgediň.';

  @override
  String get initialPin => 'Başlangyç PIN';

  @override
  String get enterInitialPin => 'PIN giriziň (4–6 san)';

  @override
  String get permissions => 'Ygtyýarlar';

  @override
  String get staffCard => 'Işgäriň kartoçkasy';

  @override
  String get resetPin => 'Täze PIN';

  @override
  String get resetPinHint => 'Üýtgetmejek bolsaňyz, boş goýuň';

  @override
  String get deleteStaff => 'Poz';

  @override
  String get staffSaved => 'Ýatda saklandy';

  @override
  String deleteStaffConfirm(Object name) {
    return '\"$name\" pozulsynmy? Yzyna gaýtaryp bolmaýar.';
  }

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

  @override
  String get back => 'Yza';

  @override
  String get promoSectionBasics => 'Aksiýa';

  @override
  String get promoSectionType => 'Arzanladyş görnüşi';

  @override
  String get promoSectionTargets => 'Nämä degişli';

  @override
  String get promoSectionTargetsBuyGet => 'Şert we sylag';

  @override
  String get promoSectionSchedule => 'Haçan hereket edýär';

  @override
  String get promoSectionAdvanced => 'Goşmaça';

  @override
  String get promoTypePercentHint => 'Bahadan göterim aýyrýar';

  @override
  String get promoTypeFixedOffHint => 'Bahadan bellenen möçberi aýyrýar';

  @override
  String get promoTypeFixedPriceHint => 'Haryda täze baha goýýar';

  @override
  String get promoTypeBuyGetHint =>
      'N sany alsa — ýene birini arzanladyş bilen alýar';

  @override
  String get promoActiveOnHint => 'Täze sargytlara derrew ulanylýar';

  @override
  String get promoActiveOffHint => 'Saklandy, ýöne ulanylmaýar';

  @override
  String get promoScopeItemsHint => 'Arzanladyş saýlanan harytlara';

  @override
  String get promoScopeOrderHint => 'Arzanladyş sargydyň jemine';

  @override
  String get promoSelectItems => 'Saýlamak';

  @override
  String promoSelectedCount(int count) {
    return 'Saýlandy: $count';
  }

  @override
  String get promoTargetsEmpty => 'Heniz hiç zat saýlanmadyk';

  @override
  String get promoBuyGroup => 'Myhman alýar';

  @override
  String get promoGetGroup => 'Myhman gazanýar';

  @override
  String get promoTargetMissing => 'menýuda ýok';

  @override
  String get promoTargetMissingHint => 'Aýryň ýa-da çalyşyň';

  @override
  String get promoResolveMissingTargets =>
      'Käbir harytlar menýuda ýok — olary aýryň ýa-da çalşyň';

  @override
  String get promoNeedBuyTarget => 'Myhmanyň näme almalydygyny görkeziň';

  @override
  String get promoNeedGetTarget => 'Myhmanyň näme gazanýandygyny görkeziň';

  @override
  String get promoPickerTitle => 'Harytlary saýlamak';

  @override
  String get promoPickerSearch => 'Ady boýunça gözleg';

  @override
  String get promoTabCategories => 'Kategoriýalar';

  @override
  String get promoTabDishes => 'Tagamlar';

  @override
  String get promoTabCombos => 'Kombolar';

  @override
  String get promoPickerNothing => 'Hiç zat tapylmady';

  @override
  String get promoPickerDone => 'Taýýar';

  @override
  String get promoPickerClear => 'Arassalamak';

  @override
  String get promoTimeField => 'Gije-gündiziň wagty (ikisi ýa-da hiç haýsy)';

  @override
  String get promoOvernightHint =>
      'Aralyk ýarygijeden geçýär — bu rugsat edilýär';

  @override
  String get promoTimeBothRequired =>
      'Başlangyjy we soňuny görkeziň ýa-da ikisini-de arassalaň';

  @override
  String get promoDateRangeField => 'Kampaniýanyň möhleti';

  @override
  String promoDateFromBtn(Object date) {
    return '$date senesinden';
  }

  @override
  String promoDateToBtn(Object date) {
    return '$date senesine çenli';
  }

  @override
  String get promoResetDates => 'Möhleti arassalamak';

  @override
  String get promoDateRangeInvalid => 'Gutarýan sene başlanýan seneden öň';

  @override
  String get promoPriorityHint => 'Birnäçe aksiýa gabat gelse, uly san ýeňýär';

  @override
  String get promoExclusiveHint =>
      'Sargytdaky beýleki ähli aksiýalary böwetleýär';

  @override
  String get promoSummaryNoValue => 'bahasy bellenmedik';

  @override
  String get billPrinted => 'Hasap çap edildi';

  @override
  String get hallsAndTables => 'Zallar we stollar';

  @override
  String get serviceCharge => 'Hyzmat tölegi';

  @override
  String get addOrderService => 'Sargyda hyzmat';

  @override
  String get addOrderServiceHint =>
      'Goşmaçalar hasaba goşulýar, arzanladyşlar aýrylýar. Göterim aksiýalardan soňky nahardan hasaplanýar.';

  @override
  String get orderServiceAdd => 'Hyzmat';

  @override
  String get serviceCharges => 'Hyzmatlar we arzanladyşlar';

  @override
  String get serviceChargesHint =>
      'Filial nahardan daşary hasaba näme goşýar — hyzmat, VIP otag, probka ýygymy — we näme aýyrýar: «Işgärler — minus 20%». Bahasy jem ýa göterim. «Özi goşulýar» bellikli hyzmat stoldaky her sargyda düşýär; zal saýlansa — diňe şol zala. Galanyny kassir elden goşýar.';

  @override
  String get noServiceCharges => 'Hyzmat ýok';

  @override
  String get addServiceCharge => 'Hyzmat goşmak';

  @override
  String get serviceChargeNameField => 'Ady';

  @override
  String get serviceChargeNameHint => 'VIP otag';

  @override
  String get serviceDirectionCharge => 'Goşmaça';

  @override
  String get serviceDirectionDiscount => 'Arzanladyş';

  @override
  String get serviceChargeFixed => 'Möçber';

  @override
  String get serviceChargePercentType => 'Göterim';

  @override
  String get serviceChargeAmountField => 'Bahasy';

  @override
  String get serviceChargeHall => 'Zal';

  @override
  String get serviceChargeByHand => 'Zalsyz — elin';

  @override
  String get serviceChargeNameRequired => 'Hyzmatyň adyny ýazyň';

  @override
  String get serviceChargeAmountInvalid =>
      'Nädogry baha: göterim 100-den uly bolmaýar';

  @override
  String get deleteServiceCharge => 'Hyzmaty pozmak';

  @override
  String deleteServiceChargeConfirm(Object name) {
    return '«$name» pozulsynmy? Eýýäm ýazylan hasaplarda galar.';
  }

  @override
  String get bookingFee => 'Stol brony tölegi';

  @override
  String get bookingFeeHint =>
      'Her bron üçin bir gezek alynýar, sargydyň üstünden we arzanladyşdan soň — eltip bermek tölegi ýaly. Hyzmat göterimi oňa goşulmaýar.';

  @override
  String get bookingFeeField => 'Möçber';

  @override
  String get bookingFeeOff => 'Nol — bron üçin hiç zat alynmaýar.';

  @override
  String get bookingFeeSaved => 'Bron tölegi ýatda saklandy';

  @override
  String get bookingFeeInvalid => 'Noldan az bolmadyk möçberi giriziň';

  @override
  String bookingFeeCurrent(Object value) {
    return 'Häzir: $value m';
  }

  @override
  String get serviceChargeHint =>
      'Arzanladyşdan soň, sargydyň üstüne her hasaba goşulýar.';

  @override
  String get serviceChargePercentField => 'Göterim';

  @override
  String get serviceChargeInvalid => '0-dan 100-e çenli san giriziň';

  @override
  String get serviceChargeSaved => 'Hyzmat tölegi saklandy';

  @override
  String get serviceChargeOff => '0% bolanda hasaba hiç zat goşulmaýar.';

  @override
  String serviceChargeCurrent(Object percent) {
    return 'Häzir hereket edýär: $percent%';
  }

  @override
  String serviceChargeExample(Object order, Object charge, Object total) {
    return '$order sargytdan $charge hyzmat tölegi alynýar — jemi $total';
  }

  @override
  String get subtotal => 'Aralyk jemi';

  @override
  String get discount => 'Arzanladyş';

  @override
  String get youSave => 'Siz tygşytlaýarsyňyz';

  @override
  String promoAddMoreFree(Object count) {
    return 'Sowgat üçin ýene $count goşuň';
  }

  @override
  String promoSpendMore(Object amount, Object name) {
    return 'Ýene $amount — we $name';
  }

  @override
  String get serviceChargeTab => 'Hyzmat';

  @override
  String get navSectionConsole => 'Konsol';

  @override
  String get navSubMenu => 'Kassadan sargyt kabul etmek';

  @override
  String get navSubOrders => 'Janly tiketler, töleg we yzyna gaýtarmak';

  @override
  String get navSubSettings => 'Kategoriýalar, goşmaçalar we kombolar';

  @override
  String get navSubPrinters => 'Kafeniň ýerli ulgamyndaky aşhana printerleri';

  @override
  String get navSubStaff => 'Adamlar, rollar, zallar we stollar';

  @override
  String get navSubPromotions => 'Her hasaplamada ulanylýan arzanladyşlar';

  @override
  String get signInTitle => 'Ulgama girmek';

  @override
  String get signInSubtitle => 'Telefon we PIN · ýerli ulgam';

  @override
  String get signInAction => 'Gir';

  @override
  String get signingIn => 'Girilýär…';

  @override
  String get pinFourDigits => 'PIN giriziň — 4-den 6 sana çenli.';

  @override
  String get usePasswordInstead => 'Parol bilen girmek';

  @override
  String get usePinInstead => 'PIN bilen girmek';

  @override
  String get clearEntry => 'Arassala';

  @override
  String get deleteDigit => 'Sany poz';

  @override
  String get chooseOptions => 'Düzümi saýla';

  @override
  String get combos => 'Kombolar';

  @override
  String get addCombo => 'Täze kombo';

  @override
  String get noCombosYet =>
      'Heniz kombo ýok. Birinjisini ýygnaň — bir baha bilen tagamlar.';

  @override
  String get comboSelectDishes => 'Tagamlary saýlaň';

  @override
  String get comboNoDishes => 'Tagam ýok';

  @override
  String get comboSlots => 'Ornlar';

  @override
  String get comboAddSlot => 'Orun goş';

  @override
  String get comboAddDishes => 'Tagam goş';

  @override
  String comboSlotN(int index) {
    return '$index-nji orun';
  }

  @override
  String get comboActive => 'Işjeň';

  @override
  String get comboCategories => 'Kategoriýalar';

  @override
  String get comboNeedsSlot => 'Iň bolmanda bir oruna tagam goşuň';

  @override
  String get menuControlNotConnected => 'Bu bölüm heniz boksa birikdirilmedi';

  @override
  String get comboLabel => 'Kombo';

  @override
  String get offersSection => 'Aksiýalar';

  @override
  String dishesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nahar',
    );
    return '$_temp0';
  }

  @override
  String inCartTimes(int count) {
    return '$count×';
  }

  @override
  String get promoBuy => 'Alyň';

  @override
  String get promoGet => 'Sowgat';

  @override
  String get promoFree => 'mugt';

  @override
  String get searchOrders => 'Belgi, stol, tagam, myhman';

  @override
  String get salesStats => 'Satuw statistikasy';

  @override
  String get dateRange => 'Döwür';

  @override
  String newItemsFromGuest(int count) {
    return 'Myhmandan $count täze tagam';
  }

  @override
  String get acceptNewItems => 'Kabul et we aşhana iber';

  @override
  String get awaitingAcceptance => 'Kabul edilmegine garaşýar';

  @override
  String get printerOnline => 'Sazlanan';

  @override
  String get printerNoIp => 'Printersiz';

  @override
  String get printerDisabled => 'Öçürilen';

  @override
  String get stationName => 'Stansiýanyň ady';

  @override
  String get printerPort => 'Port';

  @override
  String get stationActive => 'Işjeň';

  @override
  String get deliveryAddressLabel => 'Eltip bermek salgysy';

  @override
  String get noTablesConfigured => 'Stollar sazlanmadyk';

  @override
  String get chooseTable => 'Stol saýlaň';

  @override
  String get refusedDish => 'Ýüz öwrülen tagam';

  @override
  String get refusedByWaiter => 'Ofisiant aýyrmagy soraýar';

  @override
  String get writeOff => 'Hasapdan aýyr';

  @override
  String get keepCharge => 'Hasapda galdyr';

  @override
  String get rejectRequest => 'Ret et';

  @override
  String get cancelledLabel => 'Aýryldy';

  @override
  String get stillCharged => 'Hasapda';

  @override
  String get reasonLabel => 'Sebäbi';

  @override
  String get cancelReasonGuestChangedMind => 'Pikirini üýtgetdi';

  @override
  String get cancelReasonTooSlow => 'Uzak garaşdy';

  @override
  String get cancelReasonWrongItem => 'Başga zat getirildi';

  @override
  String get cancelReasonQuality => 'Halamady';

  @override
  String get cancelReasonOutOfStock => 'Önümler gutardy';

  @override
  String get cancelReasonOther => 'Beýleki';

  @override
  String get editLineSubtitle =>
      'Aşhanada eýýäm bar — üýtgeşmeler şol bada gider';

  @override
  String get morePortionsAsNewLine => 'Köpräk porsiýa — menýudan aýratyn setir';

  @override
  String get comboSlotsEditFromMenu =>
      'Kombonyň düzümi ýüz öwürmek we täze setir arkaly üýtgeýär';

  @override
  String get editLine => 'Üýtget';

  @override
  String get comboNotInCatalog =>
      'Bu kombo katalogda ýok — düzümini üýtgedip bolmaýar';

  @override
  String get collapseMenu => 'Menýuny ýygnamak';

  @override
  String get tablesTitle => 'Stollar';

  @override
  String get searchTable => 'Stol gözle';

  @override
  String get filterBusy => 'Band';

  @override
  String get filterFree => 'Boş';

  @override
  String tablesBusySummary(int busy, int total) {
    return '$total stoldan $busy band';
  }

  @override
  String hallBusySummary(int busy, int total) {
    return '$total stoldan $busy band';
  }

  @override
  String seatsCount(int count) {
    return '$count orun';
  }

  @override
  String get noWaiterAssigned => 'Ofisiantsyz';

  @override
  String get tapToOpen => 'Aç';

  @override
  String get tableFree => 'Boş';

  @override
  String get tableOccupied => 'Band';

  @override
  String get tableReserved => 'Bron edilen';

  @override
  String tableReservedAt(String time) {
    return 'Bron $time';
  }

  @override
  String tableReservedSeated(String name) {
    return 'Otyr $name';
  }

  @override
  String tableNewOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count täze',
      one: '$count täze',
    );
    return '$_temp0';
  }

  @override
  String get noTablesMatch => 'Stol tapylmady';

  @override
  String get noTablesMatchHint => 'Gözlegi arassalaň ýa-da filtri çalşyň';

  @override
  String get backToTables => 'Stollar';

  @override
  String get noOpenTicket => 'açyk hasap ýok';

  @override
  String openOrdersDue(int count, String due) {
    return '$count açyk · $due tölenmeli';
  }

  @override
  String get noOrdersForTable => 'Bu stolda şeýle filtr bilen sargyt ýok';

  @override
  String get searchPhoneOrOrder => 'Telefon ýa sargyt belgisi';

  @override
  String get searchTableOrOrder => 'Stol ýa-da sargyt belgisi';

  @override
  String assignedWaitersCount(int count) {
    return '$count ofisiant';
  }

  @override
  String get billRest => 'Galanyna hasap';

  @override
  String get billAgain => 'Hasaby ýene çap etmek';

  @override
  String get billPickerTitle => 'Çek çap etmek';

  @override
  String get billPickerByRounds => 'çek sargytlar boýunça çap edilýär';

  @override
  String get billPickerAllInOne => 'Ähli sargytlar bir çekde';

  @override
  String billPickerRound(int round) {
    return 'Sargyt $round';
  }

  @override
  String billPickerRoundsCount(int count) {
    return '$count sargyt';
  }

  @override
  String billPickerDishes(int count) {
    return '$count tagam';
  }

  @override
  String billPickerCancelled(int count) {
    return '$count ýatyryldy';
  }

  @override
  String get billPickerAlreadyPrinted => 'çek eýýäm çap edildi';

  @override
  String get billPickerReprint => 'Gaýtadan çap etmek';

  @override
  String get billPickerTimeOnly => 'Nahar ýok — kagyzda oýun wagty bolar';

  @override
  String get billPickerNothingPicked => 'Hiç zat saýlanmady';

  @override
  String billPickerService(int percent) {
    return 'Hyzmat $percent%';
  }

  @override
  String get billPickerDiscountShare => 'Arzanladyş (sargydyň paýy)';

  @override
  String get billPickerOnTheBill => 'Çege';

  @override
  String get billPickerPrintAll => 'Hemmesine bir çek çap etmek';

  @override
  String billPickerPrintRound(int round) {
    return '$round sargyda çek çap etmek';
  }

  @override
  String billPickerPrintRounds(int count) {
    return 'Çek çap etmek · $count sargyt';
  }

  @override
  String billPickerAlready(int count) {
    return '$count eýýäm hasapda';
  }

  @override
  String get ingredientsHint => 'Düzümi (otur bilen)';

  @override
  String get prepTimeHint => 'Taýýarlanyş wagty';

  @override
  String get minutesShort => 'min';

  @override
  String get cancelRequestBannerTitle =>
      'Tagamdan ýüz öwürmek çözgüde garaşýar';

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
      other: 'Kombo · $count nahar',
    );
    return '$_temp0';
  }

  @override
  String comboSlotIncluded(int index, int total) {
    return '$total sanydan $index · goşulan';
  }

  @override
  String comboSlotChoice(int index, int total, String slot) {
    return '$total sanydan $index · $slot saýlanýar';
  }

  @override
  String get comboSwap => 'Çalyşmak';

  @override
  String comboPrice(String price) {
    return 'Kombo $price';
  }

  @override
  String comboPriceWithExtras(String price, String extras) {
    return 'Kombo $price + goşundylar $extras';
  }

  @override
  String comboSaving(String amount) {
    return 'peýda $amount';
  }

  @override
  String get addToCartShort => 'Sebede';

  @override
  String get addPortion => 'Porsiýa goş';

  @override
  String get portionNameHint => 'Kiçi / 30 sm';

  @override
  String get portionDeltaHint => 'Baha goşulýar';

  @override
  String get portionLabel => 'Porsiýa';

  @override
  String get portionRequired => 'Porsiýa saýlaň';

  @override
  String get addOnsLabel => 'Goşundylar';

  @override
  String get basketEmpty => 'Sebet boş';

  @override
  String get orderDetails => 'Sargydyň jikme-jigi';

  @override
  String get orderDetailsUntouched => 'Zalda · bellik ýok';

  @override
  String get listJoinAnd => 'we';

  @override
  String orderDetailsMissing(String what) {
    return '$what görkeziň';
  }

  @override
  String get change => 'Üýtgetmek';

  @override
  String get servingMethod => 'Hödürleýiş';

  @override
  String get fieldPhone => 'telefon';

  @override
  String get fieldAddress => 'salgy';

  @override
  String get done => 'Taýýar';

  @override
  String orderNumberSent(int number) {
    return '№ $number sargyt iberildi';
  }

  @override
  String get fieldTable => 'stol';

  @override
  String get writeOffOpen => 'Tölegsiz ýapmak';

  @override
  String writeOffExplain(String amount) {
    return '$amount alynmaz. Bu sargyda siziň adyňyz bilen ýazylýar.';
  }

  @override
  String get writeOffReason => 'Sebäbi';

  @override
  String get writeOffReasonHint => 'meselem: dolandyryjy karzyna naharlandy';

  @override
  String writeOffConfirm(String amount) {
    return '$amount hasapdan aýyrmak we ýapmak';
  }

  @override
  String get moneyDialogTitle => 'Sargydyň puly';

  @override
  String get moneyDialogHowMuch => 'Jemi nämeden';

  @override
  String get moneyDialogHowPaid => 'Näme bilen tölendi';

  @override
  String get moneyDialogNothingPaid => 'Heniz töleg ýok';

  @override
  String get moneyDialogWrittenOff => 'Hasapdan aýrylan';

  @override
  String get moneyDialogOpen => 'Giňişleýin';

  @override
  String roundLabel(int number) {
    return '$number-nji TAPGYR';
  }

  @override
  String get paymentReceived => 'Näçe alyndy';

  @override
  String get paymentReceivedHintCash => 'Galyndysyny hasaplarys';

  @override
  String get paymentReceivedHintCard => 'Galanyndan köp däl';

  @override
  String get paymentCardTooBig => 'Kartdan galanyndan köp alyp bolmaýar';

  @override
  String get paymentApplied => 'Hasaba geçýär';

  @override
  String get paymentTitle => 'Töleg';

  @override
  String get paymentCash => 'Nagt';

  @override
  String get paymentCard => 'Kart';

  @override
  String get paymentTotal => 'Jemi';

  @override
  String get paymentPaid => 'Tölenen';

  @override
  String get paymentDue => 'Tölenmeli';

  @override
  String get paymentChange => 'Gaýtargy';

  @override
  String get paymentCardLastFour => 'Soňky 4 san';

  @override
  String paymentTake(String amount) {
    return '$amount kabul et';
  }

  @override
  String get paymentHalf => 'Ýarysy';

  @override
  String get paymentAll => 'Hemmesi';

  @override
  String get statusServed => 'Getirildi';

  @override
  String get stoplisted => 'Gutardy';

  @override
  String get printerRoleLabel => 'Wezipe';

  @override
  String get printerRoleKitchen => 'Aşhana printeri';

  @override
  String get printerRoleReceipt => 'Çek printeri';

  @override
  String get receiptPrinter => 'Çek printeri';

  @override
  String get oneReceiptPerBranch =>
      'Şahamça bir çek printeri — ýatda saklamak häzirkini çalşar.';

  @override
  String get deleteReceiptPrinter => 'Çek printerini aýyr';

  @override
  String get deleteReceiptPrinterConfirm =>
      'Başgasy bellenýänçä çekler çap edilmez. Aýyrmalymy?';

  @override
  String get pleaseEnterPrinterIp => 'Printeriň IP salgysyny giriziň';

  @override
  String get invalidIpAddress => 'Dogry IPv4 salgysyny giriziň';

  @override
  String get invalidPort => 'Port 1 bilen 65535 aralygynda bolmaly';

  @override
  String deleteStationDetach(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu stansiýa $count nahar birikdirilen — olar printersiz galar.',
    );
    return '$_temp0';
  }

  @override
  String get kitchenStation => 'Stansiýa';

  @override
  String get kitchenStationHint => 'Bu naharyň biledi nirede çap edilýär';

  @override
  String get noKitchenStation => 'Stansiýasyz';

  @override
  String get noStationsConfigured =>
      'Stansiýa ýok — «Printerler» bölüminde goşuň';

  @override
  String stationDishesNotPrinting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu ýere $count nahar birikdirilen we çap edilmeýär',
    );
    return '$_temp0';
  }

  @override
  String get testPrinter => 'Barla';

  @override
  String get printerReady => 'Taýýar';

  @override
  String get printerPaperLow => 'Kagyz gutarýar';

  @override
  String get printerFaultPaperOut => 'Kagyz ýok';

  @override
  String get printerFaultCoverOpen => 'Gapak açyk';

  @override
  String get printerFaultOffline => 'Ulgamda ýok';

  @override
  String get printerFaultUnreachable => 'Jogap bermeýär';

  @override
  String get printerStatusUnknown => 'Jogap berýär, ýöne ýagdaýyny aýtmaýar';

  @override
  String get pleaseSelectStation =>
      'Bu naharyň nirede taýýarlanýandygyny saýlaň';

  @override
  String get kitchenStationRequired => 'Her nahar bir ýerde çap edilýär';

  @override
  String get stationHasDishes => 'Ilki onuň naharlaryny başga stansiýa geçiriň';

  @override
  String get ticketDestination => 'Biletler nirä gidýär';

  @override
  String get ticketModePrinter => 'Printer';

  @override
  String get ticketModeScreen => 'Ekran';

  @override
  String get ticketModeBoth => 'Ikisi-de';

  @override
  String get stationOnScreen => 'Ekranda';

  @override
  String get joinTables => 'Stollary birleşdir';

  @override
  String get joinedTables => 'Birleşdirilen stollar';

  @override
  String joinTablesHint(String name) {
    return 'Şu zalyň stollary. Goşulan stoluň açyk hasaby «$name» stoluna aýratyn hasap bolup geçer.';
  }

  @override
  String get noFreeTablesToJoin => 'Bu zalda boş stol ýok';

  @override
  String get splitTables => 'Aýyr';

  @override
  String get joinAction => 'Birleşdir';

  @override
  String get moveOrder => 'Başga stola geçir';

  @override
  String get moveOrderHint =>
      'Boş stollar. Sargyt öz belgisini we ähli tagamyny saklaýar.';

  @override
  String get noFreeTablesToMove => 'Häzir boş stol ýok';

  @override
  String get moveAction => 'Geçir';

  @override
  String orderMoved(String name) {
    return 'Sargyt «$name» stoluna geçirildi';
  }

  @override
  String get orderTypeStaff => 'Işgärler';

  @override
  String get staffForWhom => 'Kim üçin (hökman däl)';

  @override
  String get moveOrderAnywhereHint =>
      'Islendik stol: eýeli stolda sargyt aýry hasap bolar. Ýa-da ony stolsuz geçiriň.';

  @override
  String get moveTableBusy => 'eýeli — aýry hasap';

  @override
  String get moveWithoutTable => 'Stolsuz';

  @override
  String orderMovedToKind(String kind) {
    return 'Sargyt geçirildi: $kind';
  }

  @override
  String get moveNeedsAddress => 'Eltip bermek üçin salgy gerek';

  @override
  String get moveIntoOrder => 'Başga sargyda';

  @override
  String get moveIntoOrderHint =>
      'Tagamlar saýlanan sargyda geçer, bu sargyt boş ýatyrylar. Salgy, kurýer we eltip bermek saýlanan sargytda galýar.';

  @override
  String get moveIntoOrderNone => 'Bu görnüşde başga açyk sargyt ýok';

  @override
  String orderMergedInto(String number) {
    return 'Sargyt №$number sargydyna goşuldy';
  }

  @override
  String get mergeNeedsNewerBox =>
      'Boks entek sargytlary birleşdirip bilenok — boksy täzeläň';

  @override
  String get noLiveOrders => 'Açyk sargyt ýok';

  @override
  String get reservations => 'Bronlar';

  @override
  String reservationsSummary(int count) {
    return 'şu gün $count';
  }

  @override
  String get bookingNew => 'Täze bron';

  @override
  String get bookingConfirm => 'Tassykla';

  @override
  String get bookingDecline => 'Ret et';

  @override
  String get bookingSeat => 'Oturtdy';

  @override
  String get bookingNoShow => 'Gelmedi';

  @override
  String get bookingAssignTable => 'Stol belle';

  @override
  String get bookingChangeTable => 'Stoly çalyş';

  @override
  String get receiptLogoTitle => 'Çekdäki logotip';

  @override
  String get receiptLogoSubtitle => 'Myhmanyň çekiniň ýokarsynda çap edilýär';

  @override
  String get receiptLogoNone => 'Çekde logotip ýok';

  @override
  String get receiptLogoHint =>
      'PNG, ak fonda goýy gara. Printerde çal reňk ýok: solgun reňkler we inçe çyzyklar ýitýär.';

  @override
  String get receiptLogoChoose => 'Faýl saýlamak';

  @override
  String get receiptLogoReplace => 'Çalyşmak';

  @override
  String get receiptLogoRemove => 'Aýyrmak';

  @override
  String receiptLogoSize(int width, int height) {
    return 'Kagyzda $width×$height nokat';
  }

  @override
  String get loginOtherTenant => 'Kassany başga şahamça bermek';

  @override
  String get setupCancel => 'Şeýle galdyrmak';

  @override
  String get setupHandoverTitle => 'Kassany başga şahamça bermek';

  @override
  String get setupHandoverSubtitle =>
      'Bu kassa eýýäm bir şahamça degişli. Başga eýeçilik hasaby bilen girseňiz, kassa arassalanýar we şol şahamça täzeden ýüklenýär.';

  @override
  String get setupTitle => 'Kassany sazlamak';

  @override
  String get setupSubtitle =>
      'Bu gutu heniz şahamça baglanmadyk. Baglamak üçin eýesiniň hasaby bilen giriň.';

  @override
  String get setupWipeWarning =>
      'Baglanyşyk gutudaky ähli zady pozar we şahamçany serwerden täzeden ýükler. Serwere entek iberilmedik sargytlar we tölegler yzyna gaýtarylmazdan ýiter. Işleýän kassada muny etmäň.';

  @override
  String get setupWipeConfirm =>
      'Gutynyň pozuljakdygyna we iberilmedik sargytlaryň ýitjekdigine düşünýärin';

  @override
  String get setupOwnerLogin => 'Eýesiniň telefony';

  @override
  String get setupOwnerPassword => 'Parol';

  @override
  String get setupBind => 'Şahamça baglamak';

  @override
  String get setupWorking =>
      'Guty pozulýar we şahamça ýüklenýär. Bu birnäçe minut alyp biler.';

  @override
  String get setupWrongCredentials =>
      'Serwer bu telefony ýa-da paroly kabul etmedi';

  @override
  String get setupFailed => 'Gutyny baglap bolmady';

  @override
  String get setupNeedsManager =>
      'Eýesi ýa-da dolandyryjy bolup giriň, soňra «Ulgam sazlamalary» → «Printerlar» açyň.';

  @override
  String get loginHandoverInSettings =>
      'Kassany başga şahamça bermek üçin eýesi ýa-da dolandyryjy bolup giriň we «Ulgam sazlamalary» → «Printerlar» açyň.';

  @override
  String get setupNeedsLoginTitle => 'Sessiýaňyz gutardy';

  @override
  String get setupNeedsManagerTitle => 'Kassany diňe dolandyryjy berip biler';

  @override
  String get setupNeedsLogin => 'Täzeden giriň we kassany bermegi gaýtalaň.';

  @override
  String setupUnsentCount(int count) {
    return 'Serwere iberilmedik ýazgylar: $count';
  }

  @override
  String get loginTillStopped => 'Kassa serwer bilen sinhronlaşmaýar';

  @override
  String get setupPickBranch => 'Bu haýsy şahamça?';

  @override
  String get setupPickBranchHint =>
      'Bu hasapda birnäçesi bar. Guty saýlanyňyzy saklar.';

  @override
  String get setupBackToOwner => 'Başga hasap bilen girmek';

  @override
  String setupBound(String branch) {
    return '«$branch» baglandy';
  }

  @override
  String get setupBoundHint =>
      'Maglumatlar ýüklenýär. Işgärler indi girip bilerler.';

  @override
  String get setupContinue => 'Girişe geçmek';

  @override
  String get bookingOverrideTitle => 'Bron edilen stola oturdyldy';

  @override
  String bookingOverrideBody(String table, String name, String time) {
    return '$table $name üçin $time sagada saklanýardy';
  }

  @override
  String bookingOverrideBy(String who) {
    return 'Oturdan: $who';
  }

  @override
  String get bookingPreorder => 'Öňünden sargyt';

  @override
  String bookingPreorderWaiting(String time) {
    return 'Aşhana $time habar berler';
  }

  @override
  String bookingPreorderCooking(String time) {
    return '$time-dan bäri aşhanada';
  }

  @override
  String get bookingPreorderHeld => 'Wagtyna garaşýar';

  @override
  String get bookingPreorderCancelled => 'Ýatyryldy';

  @override
  String get bookingNoTable => 'stol bellenmedi';

  @override
  String bookingGuests(int count) {
    return '$count myhman';
  }

  @override
  String get bookingsNoTable => 'Stolsuz';

  @override
  String bookingsOnTable(int count, Object at) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$at · $count bron',
      one: '$at · bir bron',
    );
    return '$_temp0';
  }

  @override
  String get bookingsEmpty => 'Häzirlikçe bron ýok';

  @override
  String bookingArrived(String name) {
    return 'Täze bron: $name';
  }

  @override
  String get bookingStatusPending => 'Tassyklanmadyk';

  @override
  String get bookingStatusConfirmed => 'Tassyklandy';

  @override
  String get bookingStatusSeated => 'Myhmanlar stolda';

  @override
  String get bookingStatusCompleted => 'Tamamlandy';

  @override
  String get bookingStatusCancelled => 'Ýatyryldy';

  @override
  String get bookingStatusNoShow => 'Gelmedi';

  @override
  String get bookingGuestName => 'Myhman';

  @override
  String get bookingPhone => 'Telefon';

  @override
  String get bookingWhen => 'Haçan';

  @override
  String get bookingGuestsCount => 'Myhman sany';

  @override
  String get bookingUntil => 'Çenli';

  @override
  String get bookingUntilAny => 'Islendik wagta çenli';

  @override
  String bookingFreeFrom(String at) {
    return '$at-dan stol boş';
  }

  @override
  String get bookingClearEnd => 'Wagty aýyr';

  @override
  String bookingLastsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sagat',
      one: '1 sagat',
    );
    return '$_temp0';
  }

  @override
  String bookingLastsMinutes(int count) {
    return '$count min';
  }

  @override
  String get bookingTooLong => '12 sagatdan köp bolmaly däl';

  @override
  String get bookingNotes => 'Bellik';

  @override
  String get orderStatusPending => 'Täze';

  @override
  String orderSettledAt(String when) {
    return 'ýapyldy $when';
  }

  @override
  String orderWaiting(String age) {
    return '$age garaşýar';
  }

  @override
  String ageMinutes(int m) {
    return '$m min';
  }

  @override
  String ageHours(int h, int m) {
    return '$h sag $m min';
  }

  @override
  String ageDays(int d, int h) {
    return '$d gün $h sag';
  }

  @override
  String get orderStatusAwaitingAcceptance => 'Kabul edilmegine garaşýar';

  @override
  String get orderStatusAccepted => 'Kabul edildi';

  @override
  String get orderStatusCooking => 'Taýýarlanýar';

  @override
  String get orderStatusReady => 'Taýýar';

  @override
  String get orderStatusServed => 'Hyzmat edildi';

  @override
  String get orderStatusOutForDelivery => 'Ýolda';

  @override
  String get orderStatusDelivered => 'Eltildi';

  @override
  String get handOverOrder => 'Ber';

  @override
  String get orderHandedOver => 'Berildi';

  @override
  String get orderStatusClosed => 'Tamamlandy';

  @override
  String get orderStatusCancelled => 'Ýatyryldy';

  @override
  String get dishNote => 'Aşhana bellik';

  @override
  String get dishNoteHint => 'soganssyz, gowy bişirilen…';

  @override
  String get summary => 'Jemi';

  @override
  String get navSubSummary => 'Gün nähili geçýär';

  @override
  String get periodToday => 'Şu gün';

  @override
  String get periodWeek => 'Hepde';

  @override
  String get periodMonth => 'Aý';

  @override
  String get periodAll => 'Ähli wagt';

  @override
  String get reportTurnover => 'Düşewünt';

  @override
  String get reportRefresh => 'Täzele';

  @override
  String get reportPrint => 'Çap et';

  @override
  String get reportPrintNothing =>
      'Hasabat heniz ýüklenmedi — çap etmäge zat ýok';

  @override
  String get reportOrders => 'Sargyt';

  @override
  String get reportAverageCheck => 'Ortaça çek';

  @override
  String get reportServiceCharge => 'Hyzmat';

  @override
  String get reportDiscounts => 'Arzanladyş';

  @override
  String get reportWriteOff => 'Hasapdan aýryldy';

  @override
  String get reportCancelled => 'Ýatyrylan sargytlar';

  @override
  String get reportByHour => 'Zal haçan dolýar';

  @override
  String get reportGroupHours => 'Sagat boýunça';

  @override
  String get reportGroupWeekdays => 'Hepdäniň güni boýunça';

  @override
  String get weekdayMonShort => 'Duş';

  @override
  String get weekdayTueShort => 'Siş';

  @override
  String get weekdayWedShort => 'Çar';

  @override
  String get weekdayThuShort => 'Pen';

  @override
  String get weekdayFriShort => 'Ann';

  @override
  String get weekdaySatShort => 'Şen';

  @override
  String get weekdaySunShort => 'Ýek';

  @override
  String get reportTopDishes => 'Näme satylýar';

  @override
  String get reportKitchen => 'Aşhana';

  @override
  String get reportCookTime => 'Taýýar bolýan wagty';

  @override
  String get reportForgottenTickets => 'Ekranda unudylan';

  @override
  String get reportForgottenHint =>
      'Aşhana iberilenden 2 sagatdan soň taýýar diýlip bellenen tagamlar. Taýýarlyk wagtynyň hasabyna girmeýär.';

  @override
  String get reportCooked => 'Taýýar diýlip bellenen';

  @override
  String get reportRefusals => 'Aşhananyň ret edenleri';

  @override
  String get reportNoScreenKitchen => 'Bu döwürde ekranly aşhana jogap bermedi';

  @override
  String get reportNothingYet => 'Bu döwürde entek hiç zat ýapylmady';

  @override
  String reportMinutes(int count) {
    return '$count min';
  }

  @override
  String reportPieces(int count) {
    return '$count sany';
  }

  @override
  String get printerLanguage => 'Çap edýär';

  @override
  String deliveryOrdersSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'işde $count sargyt',
      zero: 'işde sargyt ýok',
    );
    return '$_temp0';
  }

  @override
  String get noDeliveryOrders => 'Eltip bermek sargytlary entek ýok';

  @override
  String get menuEmptyHint => 'Bu serwerde naharly işjeň kategoriýa ýok';

  @override
  String get needsSettingsRight => 'Çek printerini diňe menejer üýtgedip biler';

  @override
  String get newOrder => 'Täze sargyt';

  @override
  String get newOrderClearsBasketTitle => 'Täze sargyt başlansynmy?';

  @override
  String newOrderClearsBasket(int count, String type) {
    return 'Sebetde başga sargydyň $count setiri bar — $type. Täze sargyt sebedi boşadar.';
  }

  @override
  String get newOrderStart => 'Täzesini başla';

  @override
  String newOrderBannerTitle(String number) {
    return 'Täze sargyt #$number';
  }

  @override
  String newOrderBannerBody(String where) {
    return 'Geldi: $where';
  }

  @override
  String get couriers => 'Kurýerler';

  @override
  String get courierPhone => 'Telefon';

  @override
  String get courierName => 'Ady';

  @override
  String get courierVehicle => 'Ulag';

  @override
  String get vehicleBike => 'Motosikl';

  @override
  String get vehicleCar => 'Awtoulag';

  @override
  String get vehicleOnFoot => 'Pyýada';

  @override
  String get noCouriersYet => 'Entek kurýer ýok. Birinjini goşuň!';

  @override
  String get courierFree => 'Boş';

  @override
  String get waitingForCourier => 'Kurýere garaşýar';

  @override
  String get assignCourier => 'Bellemek';

  @override
  String get pickCourier => 'Kim äkider';

  @override
  String get statusPickedUp => 'Ýolda';

  @override
  String get statusDelivered => 'Eltildi';

  @override
  String get statusFailed => 'Eltilmedi';

  @override
  String get reassignCourier => 'Başga birine bermek';

  @override
  String get couriersInStaff => 'Kurýerler';

  @override
  String get pickCourierNote =>
      'Kurýere habar barar, ol kabul eder ýa-da ýüz öwrer';

  @override
  String get courierOffline => 'Onlaýn däl';

  @override
  String get courierBusy => 'Sargytda';

  @override
  String get statusPendingAcceptance => 'Kurýeriň jogabyna garaşylýar';

  @override
  String get statusAccepted => 'Kabul etdi';

  @override
  String get statusRejected => 'Ýüz öwürdi';

  @override
  String get statusOnTheRoad => 'Ýolda';

  @override
  String get unassignCourier => 'Sargytdan aýyrmak';

  @override
  String get addCourier => 'Kurýer goş';

  @override
  String get addCourierNote =>
      'PIN däl, parol — kurýer öz goşundysyna şonuň bilen girýär';

  @override
  String get courierPassword => 'Parol';

  @override
  String get courierPasswordTooShort => 'Parol azyndan dört belgiden bolmaly';

  @override
  String get standCourierDown => 'Hatardan aýyrmak';

  @override
  String standCourierDownConfirm(Object name) {
    return '$name sanawdan aýrylsynmy? Tamamlanan eltip bermeler galýar.';
  }

  @override
  String get courierStoodDown => 'Hatardan aýrylan';

  @override
  String get bringCourierBack => 'Yzyna goş';

  @override
  String get receiptDesign => 'Çek dizaýny';

  @override
  String get receiptDesignSub =>
      'Sargydyň daşynda çap edilýän zatlar — printeriň ýygnaýşy ýaly';

  @override
  String get receiptSlogan => 'Şygar';

  @override
  String get receiptSloganHint => 'Her ertir — täze';

  @override
  String get receiptAddressField => 'Salgy';

  @override
  String get receiptAddressHint => 'Garaşsyzlyk 12, Aşgabat';

  @override
  String get receiptPhoneField => 'Telefon';

  @override
  String get receiptFooterField => 'Soňky sözler';

  @override
  String get receiptFooterHint => 'Sag boluň — ýene garaşýarys';

  @override
  String get receiptSizeNormal => 'Adaty';

  @override
  String get receiptSizeTall => 'Beýik';

  @override
  String get receiptSizeBig => 'Uly';

  @override
  String get receiptShowLogo => 'Logotipi çap et';

  @override
  String get receiptShowQr => 'QR çap et';

  @override
  String get receiptPreview => 'Kagyzda';

  @override
  String get receiptPreviewQr => 'QR kody';

  @override
  String receiptFontNote(int width) {
    return 'Termoprinter öz şrifti bilen çap edýär, setirde $width belgi. Oňa diňe ölçegi, galyňlygy we deňleşdirmäni aýdyp bolýar.';
  }

  @override
  String get receiptSaved => 'Çek dizaýny ýatda saklandy';

  @override
  String get receiptTapHint =>
      'Çepde — näme çap edilýär, sagda — kagyza nähili düşýär';

  @override
  String get receiptSectionTop => 'Ýokarsy';

  @override
  String get receiptSectionTopSub => 'Sargydyň ýokarsynda çap edilýän zatlar';

  @override
  String get receiptSectionTable => 'Tablisa';

  @override
  String get receiptSectionTableSub => 'Çarçuwadaky naharlar we jemler';

  @override
  String get receiptSectionBottom => 'Aşagy';

  @override
  String get receiptSectionBottomSub => 'Jemleriň aşagynda çap edilýän zatlar';

  @override
  String get receiptSameWords =>
      'Ýokarkysy bilen şol bir sözler — bilelikde üýtgeýär';

  @override
  String get receiptPrintHere => 'Şu ýerde çap et';

  @override
  String get receiptNotPrinted => 'çap edilmeýär';

  @override
  String get receiptStyleBoldShort => 'galyň';

  @override
  String get receiptStyleBold => 'Galyň';

  @override
  String get receiptStyleSize => 'Ölçeg';

  @override
  String get receiptStyleFramedNote =>
      'Bu blok tablisanyň çarçuwasynda dur. Uly şrift iki esse giň bolýar we sütünler gabat gelmeýär — şonuň üçin bu ýerde diňe galyňlyk üýtgeýär.';

  @override
  String get receiptStyleReset => 'Öňküsi ýaly';

  @override
  String get receiptBlockName => 'Kafeniň ady';

  @override
  String get receiptBlockSlogan => 'Şygar';

  @override
  String get receiptBlockAddress => 'Salgy';

  @override
  String get receiptBlockPhone => 'Telefon';

  @override
  String get receiptBlockOrder => 'Sargyt belgisi we stol';

  @override
  String get receiptBlockStamp => 'Sene we wagt';

  @override
  String get receiptBlockTableHeader => 'Tablisanyň başy';

  @override
  String get receiptBlockItems => 'Sargyt setirleri';

  @override
  String get receiptBlockSummary => 'Aralyk jemler';

  @override
  String get receiptBlockTotal => 'Jemi';

  @override
  String get receiptBlockQrCaption => 'QR ýazgysy';

  @override
  String get receiptBlockFooter => 'Soňky sözler';

  @override
  String get deliveryTab => 'Eltip bermek';

  @override
  String get orderingTab => 'Sargyt kabul etmek';

  @override
  String get openingHoursTab => 'Iş wagty';

  @override
  String get deliveryHint =>
      'Her eltip bermek sargydy şuňa görä hasaplanýar. Öň el bilen ýazylýardy.';

  @override
  String get deliveryFeeField => 'Eltip bermek bahasy';

  @override
  String get minOrderField => 'Iň az sargyt';

  @override
  String get freeDeliveryFromField => 'Mugt — şundan';

  @override
  String get freeDeliveryOff => 'Hiç haçan mugt däl';

  @override
  String get freeDeliveryHint =>
      'Boş bolsa hemişe tölegli. Nol hemmä mugt ederdi.';

  @override
  String get deliveryEtaField => 'Eltip bermek wagty, min';

  @override
  String get deliveryEtaFrom => 'başy';

  @override
  String get deliveryEtaTo => 'soňy';

  @override
  String get deliveryRadiusField => 'Eltip bermek radiusy, km';

  @override
  String get courierFeeField => 'Kuryýeriň haky';

  @override
  String get orderingChannels => 'Haýsy sargytlary alýarys';

  @override
  String get orderingChannelsHint =>
      'Bu açarlar myhman üçin. Kassa islendik ýagdaýda sargyt alýar.';

  @override
  String get channelDineIn => 'Zalda';

  @override
  String get channelDelivery => 'Eltip bermek';

  @override
  String get channelTakeaway => 'Äkitmek';

  @override
  String get pauseOrders => 'Sargyt kabul etmegi saklamak';

  @override
  String get pauseOrdersHint => 'Arakesme öz-özünden gutarýar.';

  @override
  String pauseForMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String pausedUntil(String time) {
    return 'Sargytlar $time çenli saklandy';
  }

  @override
  String get resumeOrders => 'Dowam etmek';

  @override
  String get bookingRules => 'Bronyň düzgünleri';

  @override
  String get acceptsReservationsLabel => 'Bron kabul etmek';

  @override
  String get allowsPreorderLabel => 'Öňünden sargyda rugsat';

  @override
  String get guestOnlySetting => 'Myhman tarapynda işleýär';

  @override
  String get bookingSlotLabel => 'Slot ädimi';

  @override
  String get bookingHorizonLabel => 'Öňe bron, gün';

  @override
  String get tableHoldLabel => 'Stoly saklamak, min';

  @override
  String get lastSeatingLabel => 'Soňky oturma, ýapylmazdan öň min';

  @override
  String get hoursHint => 'Bir günde birnäçe aralyk bolup biler.';

  @override
  String hoursOpenNow(String time) {
    return 'Häzir açyk, $time çenli';
  }

  @override
  String hoursClosedNow(String time) {
    return 'Häzir ýapyk, $time açylýar';
  }

  @override
  String get hoursNotSet => 'Iş wagty bellenmedik';

  @override
  String get hoursClosedDay => 'Dynç güni';

  @override
  String get hoursAddRange => 'Ýene aralyk';

  @override
  String get hoursSaved => 'Iş wagty ýatda saklandy';

  @override
  String get settingsSavedToast => 'Sazlamalar ýatda saklandy';

  @override
  String get specialDays => 'Aýratyn günler';

  @override
  String get specialDaysHint => 'Baýramçylyklar we gysga günler.';

  @override
  String get specialDayAdd => 'Sene goşmak';

  @override
  String get specialDayClosed => 'Tutuş gün ýapyk';

  @override
  String get specialDayNote => 'Bellik';

  @override
  String get weekdaySun => 'Ýekşenbe';

  @override
  String get weekdayMon => 'Duşenbe';

  @override
  String get weekdayTue => 'Sişenbe';

  @override
  String get weekdayWed => 'Çarşenbe';

  @override
  String get weekdayThu => 'Penşenbe';

  @override
  String get weekdayFri => 'Anna';

  @override
  String get weekdaySat => 'Şenbe';

  @override
  String get syncOnline => 'Sinhronizasiýa';

  @override
  String get syncOffline => 'Server bilen baglanyşyk ýok';

  @override
  String syncPending(int count) {
    return 'Ugratmaga garaşýar: $count';
  }

  @override
  String get syncUnknown => 'Baglanyşyk barlanmady';

  @override
  String get syncOffNote => 'Sinhronizasiýa öçürilen';

  @override
  String courierPaidAction(String amount) {
    return 'Kurýer töledi $amount';
  }

  @override
  String courierWillCollect(String amount) {
    return 'Myhmandan $amount alar';
  }

  @override
  String courierWillPayOnPickup(String amount) {
    return 'Kurýer alanda $amount töleýär';
  }

  @override
  String get courierPaysCafe => 'Kurýer kafä töleýär';

  @override
  String courierPaidConfirmTitle(String amount) {
    return 'Kurýerden $amount kabul etmelimi?';
  }

  @override
  String courierPaidConfirmBody(String courier, String guestAmount) {
    return 'Nagt, şu smena. $courier myhmandan $guestAmount alar.';
  }

  @override
  String get stageCourierToPay => 'Taýýar · kurýeriň tölegine garaşýar';

  @override
  String get stageTakenUnpaid => 'Tölegsiz alyp gitdi';

  @override
  String stageTakenUnpaidOwes(String courier, String amount) {
    return '$courier $amount bergili';
  }

  @override
  String get stagePaidOnTheWay => 'Kurýer töledi · ýolda';

  @override
  String get stagePaidWaiting => 'Kurýer töledi';

  @override
  String stagePaidWaitingSub(String amount) {
    return '$amount · sargyda garaşýar';
  }

  @override
  String stageOnTheWayFor(String amount, int minutes) {
    return '$amount · ýolda $minutes min';
  }

  @override
  String get stagePaidOnline => 'Onlaýn tölendi';

  @override
  String stageNotDelivered(String reason) {
    return 'Eltilmedi · $reason';
  }

  @override
  String get failReasonNoAnswer => 'Jogap bermeýär';

  @override
  String get failReasonWrongAddress => 'Salgy nädogry';

  @override
  String get failReasonRefused => 'Myhman ýüz öwürdi';

  @override
  String get failReasonOther => 'Başga';

  @override
  String deliveredSummary(String courier, String amount, String time) {
    return '$courier · $amount töledi · $time eltildi';
  }

  @override
  String deliveredAtTime(String time) {
    return '$time eltildi';
  }

  @override
  String get foodReturned => 'Nahar yzyna geldi';

  @override
  String foodReturnedCaption(String amount) {
    return 'Kurýere $amount gaýtaryp ber, sargyt ýatyrylar';
  }

  @override
  String get foodReturnedCaptionNoMoney =>
      'Kurýer tölemedi — sargydy ýöne ýatyr';

  @override
  String get waitingForFoodBack => 'Kurýer nahary yzyna getirýänçä garaşyň';

  @override
  String foodReturnedConfirmTitle(String amount) {
    return 'Kurýere $amount gaýtarmalymy?';
  }

  @override
  String get foodReturnedConfirmBody =>
      'Diňe nahar kassa gaýdyp gelen bolsa. Pul şu smenadan çykar, sargyt ýatyrylar.';

  @override
  String get foodReturnedConfirmBodyNoMoney =>
      'Diňe nahar kassa gaýdyp gelen bolsa. Sargyt ýatyrylar.';

  @override
  String giveBack(String amount) {
    return '$amount gaýtar';
  }

  @override
  String reassignRefundBody(String amount, String courier) {
    return '$courier kurýere $amount gaýtarmalymy? Täze kurýer alanda töleýär.';
  }

  @override
  String get paidByCourierRow => 'Kurýer töledi';

  @override
  String get courierKeepsFeeRow => 'Eltip bermegi kurýer myhmandan alýar';

  @override
  String get otherPayment => 'Başga töleg';

  @override
  String get moneyNotSaved => 'Geçmedi, pul ýazylmady. Gaýtadan synanyşyň.';

  @override
  String get courierLoadFailed => 'Kurýer ýüklenmedi';

  @override
  String get deliveryFilterFailed => 'Eltilmedikler';

  @override
  String get deliveryFilterDelivered => 'Eltilenler';

  @override
  String get deliveryFilterCourierPaid => 'Kurýer töledi';

  @override
  String get noDeliveriesCourierPaid => 'Kurýeriň tölän sargytlary ýok';

  @override
  String courierPaidListSummary(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sargyt, jemi $amount',
    );
    return '$_temp0';
  }

  @override
  String get closeAllOrders => 'Ähli sargytlary ýap';

  @override
  String closeAllConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sargydy ýapmalymy?',
    );
    return '$_temp0';
  }

  @override
  String closeAllConfirmBody(String amount) {
    return 'Kurýerler eýýäm $amount töledi. Ähli sargytlar eltildi diýlip ýapylar, täze töleg döredilmeýär.';
  }

  @override
  String closeAllResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sargyt ýapyldy',
      zero: 'Hiç zat ýapylmady',
    );
    return '$_temp0';
  }

  @override
  String closeAllFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sargyt ýapylmady:',
    );
    return '$_temp0';
  }

  @override
  String get noDeliveriesLive => 'Işde eltip bermek ýok';

  @override
  String get noDeliveriesFailed => 'Ähli eltip bermeler tertipde';

  @override
  String get needsPaymentRight => 'Töleg kabul etmek hukugy gerek';

  @override
  String get cancelOrderAction => 'Sargydy ýatyr';

  @override
  String get needsAssignRight => 'Kurýer bellemek hukugy gerek';

  @override
  String get stageDeliveredAwaitingCard => 'Eltildi · kart tölegine garaşýar';

  @override
  String get cardPaymentReceivedAction => 'Kart tölegi alyndy';

  @override
  String cardPaymentConfirmTitle(String amount) {
    return '$amount kart bilen kabul etmelimi?';
  }

  @override
  String get cardPaymentConfirmBody =>
      'Myhman gapyda kart bilen töledi. Sargyt ýapylar.';

  @override
  String cardPaymentAmountCaption(String amount) {
    return '$amount — sargydyň doly bahasy';
  }

  @override
  String get stockTab => 'Ammar';

  @override
  String get navSubStock => 'Taýýarlyklar we galyndylar';

  @override
  String get stockOnHand => 'Galyndy';

  @override
  String get productionTitle => 'Taýýarlanyşy bellemek';

  @override
  String get productionBatches => 'Gezek';

  @override
  String get productionOutput => 'Çykdy';

  @override
  String get productionOutputHint => 'Çekdiňizmi? Sany düzediň';

  @override
  String get productionOutputRequired => 'Näçe çykanyny ýazyň';

  @override
  String get productionWillTake => 'Ammardan aýrylar';

  @override
  String get productionSave => 'Taýýar';

  @override
  String productionSaved(String name) {
    return '$name: ýazyldy';
  }

  @override
  String get productionNothingToMake => 'Entek taýýarlajak zat ýok';

  @override
  String get productionNothingToMakeHint =>
      'Çorba suwy, marinad, hamyr — admin bölüminde tehkarta beriň, şonda bu ýerde peýda bolar';

  @override
  String get productionLoadFailed => 'Taýýarlyklaryň sanawyny ýükläp bolmady';

  @override
  String get unitG => 'g';

  @override
  String get unitMl => 'ml';

  @override
  String get unitPcs => 'sany';

  @override
  String get receivingTitle => 'Girdeji';

  @override
  String get receivingSubtitle => 'Üpjünçiden gelen zat';

  @override
  String get receivingNumber => 'Nakladnoý belgisi';

  @override
  String get receivingNumberHint => 'Kagyzdaky ýaly';

  @override
  String get receivingSupplier => 'Üpjünçi';

  @override
  String get receivingSearch => 'Haryt tap';

  @override
  String get receivingPrintNote => 'Nakladnoý çap et';

  @override
  String get receivingQty => 'Näçe';

  @override
  String get receivingPrice => 'Birligiň bahasy';

  @override
  String get receivingLineTotal => 'Jemi';

  @override
  String get receivingTotal => 'Nakladnoý jemi';

  @override
  String get receivingPost => 'Kabul et';

  @override
  String get receivingNothingTyped => 'Gelen zadyň sanyny ýazyň';

  @override
  String get receivingNoProducts => 'Beýle haryt ýok';

  @override
  String get receivingDone => 'Kabul edildi';

  @override
  String get receivingInStock => 'Galyndy';

  @override
  String get receivingLastPrice => 'Soňky baha';

  @override
  String get receivingUseLastPrice => 'Goý';

  @override
  String get countTitle => 'Inwentarizasiýa';

  @override
  String get countSubtitle => 'Tekjede hakykatda näme bar';

  @override
  String get countPlace => 'Nirede';

  @override
  String get countPrintSheet => 'Sanawy çap et';

  @override
  String get countPrintWithExpected => 'Hasapdaky galyndylary çap et';

  @override
  String get countPrintCategories => 'Haýsy toparlary çap etmeli';

  @override
  String get countWholeBranch => 'Ählisinde';

  @override
  String get countExpected => 'Hasapda';

  @override
  String get countFound => 'Tapyldy';

  @override
  String get countDifferences => 'Tapawutly setir';

  @override
  String get countPost => 'Geçir';

  @override
  String get countNothingTyped => 'Näçe sanandygyňyzy ýazyň';

  @override
  String countReasonNeeded(String product) {
    return 'Tapawudyň sebäbini görkeziň: $product';
  }

  @override
  String get countReasonMisposted => 'Ýazgy ýalňyşlygy';

  @override
  String get countReasonShrinkage => 'Guramak';

  @override
  String get countOpen => 'Inwentarizasiýa';

  @override
  String get countDone => 'Inwentarizasiýa geçirildi';

  @override
  String get stockBalances => 'Galyndylar';

  @override
  String get stockSemiFinished => 'Taýýarlyklar';

  @override
  String get stockValue => 'Jemi baha';

  @override
  String get stockLow => 'Gutarýar';

  @override
  String stockBelowZero(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count önüm minusda — taýýarlamak resmileşdirilmedimi?',
      one: '$count önüm minusda — taýýarlamak resmileşdirilmedimi?',
    );
    return '$_temp0';
  }

  @override
  String get stockShowThem => 'Görkez';

  @override
  String get stockShowAll => 'Ählisini görkez';

  @override
  String get stockNothingHeld => 'Entek hiç zat ýok';

  @override
  String get stockNothingHeldHint =>
      'Nakladnoýy kabul ediň, şonda harytlar bu ýerde peýda bolar';

  @override
  String get stockWriteOffTitle => 'Hasapdan aýyrmak';

  @override
  String get stockWriteOffSubtitle => 'Ýitdi, hiç kim satmady';

  @override
  String get stockWriteOffReason => 'Sebäbi';

  @override
  String get stockWriteOffNote => 'Bellik';

  @override
  String get stockWriteOffNoteHint => 'Näme bolanyny gysgaça ýazyň';

  @override
  String get stockWriteOffPost => 'Aýyr';

  @override
  String get stockWrittenOff => 'Aýryldy';

  @override
  String get stockTransferTitle => 'Geçirmek';

  @override
  String get stockTransferSubtitle => 'Şol bir şahamça, başga ýer';

  @override
  String get stockTransferFrom => 'Nireden';

  @override
  String get stockTransferTo => 'Nirä';

  @override
  String get stockTransferPost => 'Geçir';

  @override
  String get stockTransferred => 'Geçirildi';

  @override
  String get stockMoveQty => 'Näçe';

  @override
  String get stockMoveQtyRequired => 'Sanyny ýazyň';

  @override
  String get stockMovePickProduct => 'Ilki haryt saýlaň';

  @override
  String get stockHistory => 'Taryhy';

  @override
  String get stockHistorySubtitle => 'Ähli hereketler, täzeden başlap';

  @override
  String get stockHistoryEmpty => 'Entek hiç zat hereket etmedi';

  @override
  String get stockHistoryEmptyHint =>
      'Haryt geldi, satyldy ýa-da hasapdan öçürildi — şu ýerde görner';

  @override
  String get stockHistoryWeek => '7 gün';

  @override
  String get stockHistoryMonth => '30 gün';

  @override
  String get stockHistoryAll => 'Ählisi';

  @override
  String get stockHistoryIn => 'Geldi';

  @override
  String get stockHistoryOut => 'Gitdi';

  @override
  String get stockHistoryWasted => 'Hasapdan öçürildi';

  @override
  String get stockHistoryAllReasons => 'Ähli sebäpler';

  @override
  String get stockHistoryMore => 'Ýene görkez';

  @override
  String stockHistoryShowing(int shown, int total) {
    return '$total sanyň $shown sanysy görkezilýär';
  }

  @override
  String get stockHistoryNowHolding => 'Häzir ammarda';

  @override
  String get moveReasonPurchase => 'Geldi';

  @override
  String get moveReasonSale => 'Satyldy';

  @override
  String get moveReasonSaleReturn => 'Hasapdan yzyna';

  @override
  String get moveReasonProductionIn => 'Taýýarlanyldy';

  @override
  String get moveReasonProductionOut => 'Taýýarlyga gitdi';

  @override
  String get moveReasonWaste => 'Hasapdan öçürildi';

  @override
  String get moveReasonTransferIn => 'Geçirildi, geldi';

  @override
  String get moveReasonTransferOut => 'Geçirildi, gitdi';

  @override
  String get moveReasonCountAdj => 'Inwentarizasiýa';

  @override
  String get folderPickSubtitle => 'Haýsy bukjada ýerleşýär';

  @override
  String get folderTakeOut => 'Ýokarky dereje çykarmak';

  @override
  String get folderPutInto => 'Bukja salmak';

  @override
  String get folderNoCandidates => 'Saljak bukja ýok';

  @override
  String get folderNoCandidatesHint =>
      'Bukja — boş kategoriýa: nahar goşman dörediň, soň şuny içine salyň';

  @override
  String get folderIsAFolderHint =>
      'Bukjalar bir dereje: bukja → kategoriýa → naharlar';

  @override
  String folderIsAFolder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu eýýäm bukja: içinde $count kategoriýa',
    );
    return '$_temp0';
  }

  @override
  String folderHolds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bukja · $count kategoriýa',
    );
    return '$_temp0';
  }

  @override
  String get wasteSpoiled => 'Zaýalandy';

  @override
  String get wasteExpired => 'Möhleti geçdi';

  @override
  String get wasteBroken => 'Döwüldi';

  @override
  String get wasteOther => 'Başga';

  @override
  String get editDish => 'Nahary üýtgetmek';

  @override
  String get newDish => 'Täze nahar';

  @override
  String get dishPhotoAndName => 'Suraty we ady';

  @override
  String get dishPhotoHint => 'Surat goşmak üçin basyň';

  @override
  String get dishIngredientsSection => 'Düzümi';

  @override
  String get dishPriceSection => 'Bahasy we taýýarlanyş wagty';

  @override
  String get dishWhereShown => 'Nirede görkezilýär';

  @override
  String get dishWhereShownHint => 'Nahar hemişe azyndan bir bölümde durýar.';

  @override
  String get dishPortionsSection => 'Paýlar';

  @override
  String get dishExtrasSection => 'Goşmaçalar';

  @override
  String get searchCategoryHint => 'Bölümleri gözle';

  @override
  String get removeFromCategory => 'Bölümden aýyr';

  @override
  String removeFromCategoryConfirm(String category) {
    return 'Nahary «$category» bölüminden aýyrmaly? Beýlekilerde galar.';
  }

  @override
  String get removeFromCategoryConfirmPlain => 'Nahary bu bölümden aýyrmaly?';

  @override
  String get remove => 'Aýyr';

  @override
  String get discardChangesTitle => 'Ýatda saklamazdan çykmaly?';

  @override
  String get discardChangesMessage => 'Ýazylanlar ýitýär.';

  @override
  String get discardChanges => 'Çyk';

  @override
  String get keepEditing => 'Galmak';

  @override
  String get dishPortionsHint =>
      'Ölçeg we onuň baha goşýany. Paý ýok bolsa, nahar bir görnüşde satylýar.';

  @override
  String get addAction => 'Goş';

  @override
  String get dishPhotoChangeHint => 'Suraty çalyşmak üçin basyň';

  @override
  String get stockCatalog => 'Sanaw';

  @override
  String get catalogNewProduct => 'Täze ingredient';

  @override
  String get catalogNewProductHint => 'Aşhananyň saklaýan we sanaýan zady';

  @override
  String get catalogEditProduct => 'Ingredient';

  @override
  String get catalogAdd => 'Goş';

  @override
  String get catalogCountedIn => 'NÄMEDE SANALÝAR';

  @override
  String get catalogUnitLocked =>
      'Onuň galyndysy bar — ölçegi üýtgetmek ýazylan ähli sany başgaça okar.';

  @override
  String get catalogMinQty => 'Şundan az bolsa duýdur';

  @override
  String get catalogMinQtyHint => 'Boş — duýdurma ýok';

  @override
  String get catalogPlannedYield => 'Bir taýýarlyk berýär';

  @override
  String get catalogPlannedYieldHint =>
      'Diňe aşhananyň özi taýýarlaýan zady üçin';

  @override
  String get catalogNameRequired => 'Azyndan bir dilde at beriň';

  @override
  String get catalogRetire => 'Arhiwe';

  @override
  String get catalogDeleteForever => 'Düýbünden pozmak';

  @override
  String catalogDeleteForeverConfirm(String name) {
    return '«$name» sanawdan pozulsynmy? Diňe hiç ýerde ulanylmaýan bolsa bolýar — yzyna getirip bolmaz.';
  }

  @override
  String get catalogDeleteForeverHint =>
      'Pozmak diňe hiç ýerde durmaýan bolsa: tehkartada-da, gelimde-de, inwentarizasiýada-da.';

  @override
  String catalogRetireConfirm(String name) {
    return '«$name» arhiwe geçirmeli? Taryhy galar, täze setirlerde teklip edilmez.';
  }

  @override
  String get catalogTechCard => 'Tehkarta';

  @override
  String get catalogAddLine => 'Ingredient goş';

  @override
  String get catalogNoLines =>
      'Heniz boş — tehkartasyz bu ingredient, taýýarlyk däl.';

  @override
  String get catalogPerPortion => 'Bir porsiýa';

  @override
  String get catalogPortionHint =>
      'Bir porsiýa tekjeden näçe alýar — özüne düşýän baha şondan hasaplanýar, satuwda hem şonça hasapdan aýrylýar.';

  @override
  String get catalogLineNeedsQty => 'Her setirde brutto agram gerek';

  @override
  String get catalogEmpty => 'Heniz hiç zat girizilmedi';

  @override
  String get catalogEmptyHint =>
      'Aşhananyň saklaýanyny giriziň — un, tüwi, özi gaýnadýan çorba suwy';

  @override
  String get catalogBatch => 'Taýýarlyk';

  @override
  String get catalogRetired => 'Arhiwde';

  @override
  String get catalogShowRetired => 'Arhiwi görkez';

  @override
  String get catalogGroups => 'Toparlar';

  @override
  String get catalogNewGroup => 'Täze topar';

  @override
  String get catalogGroup => 'Topar';

  @override
  String get catalogGroupRest => 'Galanlar';

  @override
  String get stockPlaceNone => 'Ýersiz';

  @override
  String get catalogPlace => 'Saklanýan ýeri';

  @override
  String get catalogGroupsEmpty => 'Heniz topar ýok — ähli ammar bir sanaw';

  @override
  String get catalogGroupInUse => 'Işleýär';

  @override
  String get catalogGroupInUseHint =>
      'Öçürilen topar ingredientlerinde galýar — olar «Galanlarda» garaşýar.';

  @override
  String get catalogGroupOff => 'Öçürilen';

  @override
  String get catalogSuppliers => 'Üpjün edijiler';

  @override
  String get catalogPlaces => 'Saklanýan ýerler';

  @override
  String get catalogNewSupplier => 'Täze üpjün ediji';

  @override
  String get catalogNewPlace => 'Täze saklanýan ýer';

  @override
  String get catalogSupplierName => 'Ady';

  @override
  String get catalogSupplierPhone => 'Telefon';

  @override
  String get catalogSupplierNote => 'Bellik';

  @override
  String get catalogSupplierNoteHint => 'Sişenbe günleri getirýär';

  @override
  String get catalogStillDelivering => 'Entek getirýär';

  @override
  String get catalogStillDeliveringHint =>
      'Öçürilen köne hasaplarda galýar, täzelerinde teklip edilmeýär.';

  @override
  String get catalogPlaceInUse => 'Işleýär';

  @override
  String get catalogPlaceInUseHint =>
      'Öçürilen taryhyny saklaýar, täze zat kabul etmeýär.';

  @override
  String get catalogPlaceDefault => 'Haryt öňünden şu ýere gelýär';

  @override
  String get catalogDirectoryEmpty => 'Heniz boş';

  @override
  String licenceBannerWarning(int days) {
    return 'Ygtyýarnamanyň möhleti gutarýar. Galan günler: $days. Zakazet bilen habarlaşyň.';
  }

  @override
  String licenceBannerGrace(int days) {
    return 'Ygtyýarnamanyň möhleti gutardy. Häzirlikçe hemme zat işleýär. Galan günler: $days. Zakazet bilen habarlaşyň.';
  }

  @override
  String licenceBannerLimited(int days) {
    return 'Ygtyýarnamanyň möhleti gutardy, onlaýn hyzmatlar öçürildi. Täze sargytlar ýapylýança galan günler: $days. Zakazet bilen habarlaşyň.';
  }

  @override
  String get licenceBannerBlocked =>
      'Ygtyýarnamanyň möhleti gutardy. Täze sargytlar indiki smenadan ýapylýar, açyk sargytlary töläp ýapmak bolýar. Kassadaky senäni barlaň. Zakazet bilen habarlaşyň.';

  @override
  String get licenceOrderRefused =>
      'Täze sargytlar ýapyk: ygtyýarnamanyň möhleti gutardy. Açyk sargytlary töläp ýapmak bolýar. Kassadaky senäni barlaň. Zakazet bilen habarlaşyň.';

  @override
  String get licenceImportTitle => 'Ygtyýarnama';

  @override
  String get licenceImportSubtitle =>
      'Köpden bäri internetsiz kafe üçin: Zakazet iberen ygtyýarnamany goýuň';

  @override
  String get licenceImportField => 'Ygtyýarnamanyň teksti';

  @override
  String get licenceImportPaste => 'Goý';

  @override
  String get licenceImportAction => 'Ygtyýarnamany ýükle';

  @override
  String get licenceImportDone => 'Ygtyýarnama ýüklendi';

  @override
  String get licenceImportNotJson =>
      'Bu ygtyýarnama däl. Zakazet iberen tekstiň hemmesini göçüriň.';

  @override
  String get licenceImportInvalid => 'Bu ygtyýarnama şu kafe üçin dogry däl.';

  @override
  String get licenceImportShorter =>
      'Bu kassada has uzak möhletli ygtyýarnama eýýäm bar.';

  @override
  String get licenceImportOff => 'Bu kassada ygtyýarnamalar açylmadyk.';

  @override
  String get licenceImportFailed =>
      'Ygtyýarnama ýüklenmedi. Täzeden synanyşyň.';

  @override
  String get dishNeedsTechCard =>
      'Täze tagama tehkarta gerek: ammardan nämäni aýyrýandygyny görkeziň';

  @override
  String get dishTechCard => 'Tehkarta';

  @override
  String get dishTechCardEmpty => 'Entek beýan edilmedik';

  @override
  String dishTechCardLines(int count) {
    return '$count ingredient';
  }

  @override
  String get dishTechCardNoShelf =>
      'Ammarda entek ingredient ýok — ilki «Ammar» bölüminde dörediň';

  @override
  String get dishNoTechCard => 'tehkarta ýok';

  @override
  String get foodCost => 'Çig mal paýy';

  @override
  String get paperWidth => 'Kagyzyň ini';

  @override
  String paperWidthMm(int mm) {
    return '$mm mm';
  }

  @override
  String get paperWidthHint => '58 mm 50 we 57 mm printerler üçin hem dogry.';

  @override
  String get testPagePrinted =>
      'Synag sahypasy çap edildi. Ondaky iki çarçuwa hem kagyzyň sag gyrasynda ýapylmaly.';

  @override
  String testPageNotPrinted(String reason) {
    return 'Synag sahypasy çap edilmedi: $reason';
  }

  @override
  String get printerModel => 'Printeriň modeli';

  @override
  String get printerModelHint =>
      'Xprinter printerleriň köpüsine gabat gelýär. Rus harplary ýa-da tablisanyň çyzyklary çap edilmese, Zywell saýlaň.';

  @override
  String get onShiftNow => 'Häzir smenada:';

  @override
  String get nobodyOnShift => 'Häzir smenada hiç kim ýok';

  @override
  String onShiftSince(String time) {
    return '$time-dan bäri';
  }

  @override
  String get markDeliveredAction => 'Eltildi — tamamla';

  @override
  String get markDeliveredCaption => 'Kurýer programmada bellemedik bolsa';

  @override
  String get markDeliveredConfirmTitle => 'Sargyt eltildimi?';

  @override
  String get markDeliveredConfirmBody =>
      'Kurýer sargydy myhmana gowşurdy. Sargyt tamamlanar we taryha geçer.';

  @override
  String get markDeliveredNeedsBoxUpdate =>
      'Box köne — eltilmegi şu ýerde bellemek üçin ony täzeläň';

  @override
  String get cancelReasonClientNoShow => 'Müşderi sargydy almady';

  @override
  String get kitchenCancelWindow => 'Aşhanadan soň ýatyrmak';

  @override
  String get kitchenCancelWindowHint =>
      'Sargyt aşhana iberilenden soň şu minudyň dowamynda kassir ony ýatyryp bilýär; soňra diňe şahamçanyň administratory. Aşhana ýatyrma çegi gelýär. 0 — aşhanadan soň diňe administrator. Eltip bermäge degişli däl.';

  @override
  String get kitchenCancelMinutesLabel => 'Kassir ýatyrýar, min';

  @override
  String get notTakenConfirmTitle => 'Müşderi sargydy almadymy?';

  @override
  String get notTakenConfirmBody => 'Sargyt şu sebäp bilen ýatyrylar.';

  @override
  String notTakenConfirmBodyPaid(String amount) {
    return 'Kurýere $amount gaýtarylar, sargyt şu sebäp bilen ýatyrylar.';
  }

  @override
  String get alsoPrintsAt => 'Şeýle hem çap edilýär';

  @override
  String get alsoPrintsAtHint =>
      'Tutuş pozisiýa ol ýerde hem çap ediler. Taýýardygyny esasy nokat belleýär.';

  @override
  String get orderServices => 'Sargydyň hyzmatlary';

  @override
  String get orderServicesHint =>
      'Bellik — hyzmat hasapda. Hyzmat hem şu ýerde: belligi aýyrsaňyz, hasapdan çykar.';

  @override
  String get orderServiceWaiveNote => 'Hyzmat näme üçin aýryldy';

  @override
  String get orderServiceWaiveNoteHint =>
      'Şertnama boýunça banket, myhmandan ötünç soradyk…';

  @override
  String get serviceChargeStaffShare => 'Işgärleriň paýy';

  @override
  String get serviceChargeStaffShareHint =>
      'Bu hyzmatyň näçe göterimi ofisiantlara gidýär. Boş bolsa, hyzmat olaryň gazanjyna degişli däl.';

  @override
  String get serviceChargeStaffShareInvalid =>
      'Işgärleriň paýy 0-dan 100 göterime çenli';

  @override
  String get serviceChargeOnBooking => 'Bronlanan stol üçin alynýar';

  @override
  String get serviceChargeOnBookingHint =>
      'Stol bronlan myhmanyň sargydyna goşulýar — her sargyda däl, bir bron üçin bir gezek.';

  @override
  String get serviceChargeAuto => 'Özi goşulýar';

  @override
  String get serviceChargeAutoHint =>
      'Stoldaky her sargyda kassirsiz goşulýar. Zal saýlansa — diňe şol zalyň sargytlaryna.';

  @override
  String get serviceChargeAutoEverywhere => 'Ähli stollara özi goşulýar';

  @override
  String serviceChargeAutoInHall(String hall) {
    return 'Özi goşulýar · $hall';
  }

  @override
  String get serviceChargeTable => 'Stol';

  @override
  String get serviceChargeAnyTable => 'Islendik stol';

  @override
  String get editOrder => 'Üýtget';

  @override
  String editOrderTitle(int number) {
    return '№$number sargydy üýtget';
  }

  @override
  String get editOrderHint =>
      'Nahary aýryň, salgyny ýa-da telefony düzediň — soňra ýatda saklaň';

  @override
  String get orderLinesTitle => 'Sargytda';

  @override
  String get orderKind => 'Sargydyň görnüşi';

  @override
  String get removeFromOrder => 'Aýyr';

  @override
  String removeDishQuestion(String name) {
    return '«$name» sargytdan aýrylsynmy?';
  }

  @override
  String get kitchenAlreadyHasDish =>
      'Aşhana bu nahary eýýäm aldy — oňa ýatyrylan kagyz gider.';

  @override
  String get whoPaysForDish => 'Onuň pulyny kim töleýär?';

  @override
  String get dishComingOff => 'Aýrylar';

  @override
  String get orderSaved => 'Sargyt ýatda saklandy';

  @override
  String get orderMustKeepADish => 'Sargytda iň azyndan bir nahar galmaly';

  @override
  String orderFullId(int number) {
    return 'ID $number';
  }

  @override
  String get dishComposition => 'Düzümi';

  @override
  String get passStationLabel => 'Paýlaýyş stoly — ähli tagamlar';

  @override
  String get passStationHint =>
      'Sargydyň ähli tagamlary bu ýerde hem çap edilýär, haýsy stansiýa bişirse-de.';

  @override
  String get passStationBadge => 'Paýlaýyş';

  @override
  String get barStationLabel => 'Bar — paýlaýyşa däl';

  @override
  String get barStationHint =>
      'Diňe şu stansiýanyň taýýarlaýan tagamlary paýlaýyş stolunda çap edilmeýär.';

  @override
  String get barStationBadge => 'Bar';

  @override
  String get tillPrintersTitle => 'Kassalaryň printerleri';

  @override
  String get tillPrintersSubtitle => 'Her kassanyň öz çek printeri bolup biler';

  @override
  String get thisTillPrinter => 'Bu kassanyň printeri';

  @override
  String get thisTillPrinterHint =>
      'Bu enjamda saklanýar: bu kassadan hasaplar saýlanan printerde çap edilýär.';

  @override
  String get branchDefaultPrinter => 'Şahamçanyň esasy printeri';

  @override
  String get receiptPrinterDefaultTag => 'esasy';

  @override
  String get addTillPrinter => 'Kassa printerini goşmak';

  @override
  String get tillPrinterNameHint => 'Meselem, Kassa 2';

  @override
  String get courierReceiptSwitch => 'Kurýer üçin çek';

  @override
  String get courierReceiptHint =>
      'Eltip bermek sargytlary üçin kurýeriň çeki şu printerde çap edilýär. Beýle printer ýeke-täk: belligi öňküsinden aýrylýar.';

  @override
  String get courierBadge => 'Kurýer';

  @override
  String get thisTillBadge => 'Bu kassa';

  @override
  String get noTillPrintersYet =>
      'Kassa printerleri entek ýok — hasaplar şahamçanyň printerinde çap edilýär.';

  @override
  String get printerActive => 'Işjeň';

  @override
  String get printerOff => 'Öçürilen';

  @override
  String get scheduledForLabel => 'Taýýar bolmaly';

  @override
  String get scheduledForAsap => 'Mümkin boldugyça çalt';

  @override
  String scheduledForAt(String time) {
    return '$time üçin';
  }

  @override
  String get splitOrder => 'Sargydy bölmek';

  @override
  String get splitOrderHint => 'saýlananlar şol stoluň aýratyn hasabyna geçer';

  @override
  String get splitOrderConfirm => 'Täze sargyda çykarmak';

  @override
  String get splitOrderNothingPicked => 'Näme çykarjagyňyzy saýlaň';

  @override
  String get splitOrderKeepOne =>
      'Bu sargytda iň bolmanda bir nahar galmaly — hemmesini geçirmek üçin stoly üýtgediň';

  @override
  String get splitOrderDone => 'Sargyt bölündi — täze hasap şol stolda';

  @override
  String get printReceipt => 'Çek çap etmek';

  @override
  String get receiptSentToPrinter => 'Çek çap etmäge iberildi';

  @override
  String get updateBoxToReprintClosed =>
      'Ýapylan sargydyň çegini çap etmek üçin boksy täzeläň';

  @override
  String get voidPaymentTitle => 'Tölegi ýatyrmak';

  @override
  String voidPaymentConfirm(String amount) {
    return '$amount tölegi ýatyrmalymy? Sargyt ýene tölenmedik bolar.';
  }

  @override
  String get voidPaymentAction => 'Ýatyrmak';

  @override
  String get voidPaymentNone => 'Bu sargyt boýunça töleg ýok';

  @override
  String get voidPaymentVoided => 'ýatyryldy';

  @override
  String get voidPaymentRefunded => 'yzyna gaýtarma';

  @override
  String get serviceChargeWhere => 'Nirede goýulýar';

  @override
  String get serviceChargeAllTables => 'Ähli stollar';

  @override
  String get serviceChargeWholeHall => 'Tutuş zal';

  @override
  String get serviceChargeWhereHint =>
      'Tutuş zallary ýa-da aýry stollary belläň — bir hyzmat belleneniň hemmesine goýlar. Hiç zat bellenmedik — ähli stollara.';

  @override
  String serviceChargeTablesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stol',
    );
    return '$_temp0';
  }

  @override
  String orderClosedBy(String name, String when) {
    return 'Ýapan: $name, $when';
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
  String get chargeGuestAnyway => 'Myhmandan al';

  @override
  String get removedByWaiter => 'Ofisiant aýyrdy';

  @override
  String get dontCharge => 'Alma';

  @override
  String get debtsTab => 'Bergiler';

  @override
  String get navSubDebts => 'Bergä berlen sargytlar we tölegi';

  @override
  String get putOnTab => 'Bergä';

  @override
  String get debtorCustomers => 'Müşderiler';

  @override
  String get debtorStaff => 'Işgärler';

  @override
  String get debtorSearch => 'Ady ýa-da telefony';

  @override
  String get debtorNone => 'Hiç kim tapylmady';

  @override
  String get debtNewCustomer => 'Täze müşderi';

  @override
  String get debtCustomerName => 'Ady';

  @override
  String get debtCustomerPhone => 'Telefon';

  @override
  String get debtNote => 'Bellik';

  @override
  String get debtsOpen => 'Tölenmedik';

  @override
  String get debtsClosed => 'Tölendi';

  @override
  String get debtsAll => 'Hemmesi';

  @override
  String get debtsEmpty => 'Bergi ýok';

  @override
  String get debtRepay => 'Tölemek';

  @override
  String get debtRepayTitle => 'Bergini tölemek';

  @override
  String get costPriceLabel => 'Satyn alyş bahasy';

  @override
  String debtConfirm(String amount) {
    return '$amount bergä ýaz';
  }

  @override
  String debtsTotalOwed(String amount) {
    return 'Jemi bergi: $amount';
  }

  @override
  String debtRemaining(String amount) {
    return 'Galdy: $amount';
  }

  @override
  String get rpTab => 'Hasabatlar';

  @override
  String get navSubReports => 'Kabinetiň ähli hasabatlary — internetsiz hem';

  @override
  String get rpSales => 'Satuw';

  @override
  String get rpDishes => 'Tagamlar';

  @override
  String get rpCancellationsTab => 'Ýatyrylanlar';

  @override
  String get rpJournal => 'Žurnal';

  @override
  String get rpDelivery => 'Eltip bermek';

  @override
  String get rpYesterday => 'Düýn';

  @override
  String get rp7Days => '7 gün';

  @override
  String get rp30Days => '30 gün';

  @override
  String get rpCustomPeriod => 'Öz döwrüň';

  @override
  String get rpNoRights => 'Hasabatlar üçin hasabat ýa-da ammar rugsady gerek.';

  @override
  String get rpBoxTooOldTitle => 'Boksy 1.1.13-e çenli täzeläň';

  @override
  String get rpBoxTooOldBody =>
      'Bu hasabaty boksuň özi düzýär, şonuň üçin internetsiz hem işleýär. Bu kafedäki boks 1.1.13-den köne we bu hasabaty entek bilmeýär — boksy täzeläň, hasabat şu ýerde peýda bolar.';

  @override
  String get rpLoadFailed => 'Hasabat düzüp bolmady.';

  @override
  String get rpNoData => 'Bu döwürde hiç zat ýok';

  @override
  String get rpTotal => 'Jemi';

  @override
  String get rpVsPrevious => 'öňki döwre görä';

  @override
  String get rpOrders => 'Sargytlar';

  @override
  String get rpGuests => 'Myhmanlar';

  @override
  String get rpPaidAtTill => 'Kassada tölenen';

  @override
  String get rpRefunds => 'Yzyna gaýtarylan';

  @override
  String get rpOnTab => 'Bergä';

  @override
  String get rpDebtsRepaid => 'Üzülen bergiler';

  @override
  String get rpMoneyReceived => 'Alnan pul';

  @override
  String get rpMoneyReceivedHint =>
      'Tölenen + üzülen bergiler − yzyna gaýtarylan';

  @override
  String get rpInclDebtsRepaid => 'şol sanda üzülen bergiler';

  @override
  String get rpCancelledOrders => 'Ýatyrylan sargytlar';

  @override
  String get rpOnTheHouse => 'Kafäniň hasabyna';

  @override
  String get rpRevenueByDay => 'Günler boýunça girdeji';

  @override
  String get rpSources => 'Girdeji nireden';

  @override
  String get rpSourceTableTime => 'Stol wagty';

  @override
  String get rpSourceCharges => 'Göterimler';

  @override
  String get rpSourceNoStation => 'Stansiýasyz';

  @override
  String get rpChargesByService => 'Haýsy göterimlerden';

  @override
  String get rpDiscountsByService => 'Haýsy arzanladyşlardan';

  @override
  String get rpSourcesHint =>
      'Şol bir girdeji, gelen ýerleri boýunça: her stansiýa, stol wagty we üstündäki göterimler.';

  @override
  String get rpByChannel => 'Kanallar boýunça';

  @override
  String get rpPaymentsTaken => 'Kabul edilen tölegler';

  @override
  String get rpPaymentsPlanned => 'Töleg usuly (myhman saýlan)';

  @override
  String get rpDayByDay => 'Günler boýunça';

  @override
  String get rpDate => 'Sene';

  @override
  String get rpNoSales => 'Bu döwürde satuw ýok';

  @override
  String get rpChannelDineIn => 'Kafede';

  @override
  String get rpChannelDelivery => 'Eltip bermek';

  @override
  String get rpChannelTakeaway => 'Alyp gitmek';

  @override
  String get rpMethodCash => 'Nagt';

  @override
  String get rpMethodCard => 'Kart';

  @override
  String get rpMethodGiftCard => 'Sowgat kart';

  @override
  String get rpMethodUnknown => 'Görkezilmedik';

  @override
  String get rpDishRevenue => 'Tagamlaryň girdejisi';

  @override
  String get rpAfterLineDiscounts => 'pozisiýa arzanladyşyndan soň';

  @override
  String get rpPortionsSold => 'Satylan porsiýa';

  @override
  String get rpDishesSold => 'Satylan tagam';

  @override
  String get rpLineDiscounts => 'Pozisiýa arzanladyşlary';

  @override
  String get rpByCategory => 'Kategoriýalar boýunça';

  @override
  String get rpAbcTitle => 'ABC-derňew';

  @override
  String get rpAbcHint =>
      'A — puluň ilkinji 80%-ini getirýän tagamlar, B — indiki 15%, C — soňky 5%. C toparyndaky tagamlara ilki seredilýär: gaýtadan işlemek, bahany üýtgetmek ýa-da menýudan aýyrmak.';

  @override
  String get rpCategory => 'Kategoriýa';

  @override
  String get rpAllCategories => 'Ähli kategoriýalar';

  @override
  String get rpNoCategory => 'Kategoriýasyz';

  @override
  String get rpDish => 'Tagam';

  @override
  String get rpQty => 'Mukdary';

  @override
  String get rpAvgPrice => 'Ort. baha';

  @override
  String get rpShare => 'Paýy';

  @override
  String get rpCombo => 'toplum';

  @override
  String get rpWaitersTitle => 'Ofisiantlar — hyzmat edilen sargytlar';

  @override
  String get rpWaitersHint =>
      'Ofisiantlar pul almaýar: bu olaryň hyzmat eden sargytlarynyň jemi, nagt pul däl. Sargyt hyzmat eden ofisianta, bolmasa ony açana ýazylýar.';

  @override
  String get rpCashiersTitle => 'Kassirler — alnan pul';

  @override
  String get rpOrdersSum => 'Sargytlaryň jemi';

  @override
  String get rpCashiersHint =>
      'Her kassiriň kassada alan puly: sargytlaryň tölegleri we üzülen bergiler, yzyna gaýtarylanlar aýrylan.';

  @override
  String get rpEmployee => 'Işgär';

  @override
  String get rpCancellations => 'Ýatyrylanlar';

  @override
  String get rpPayments => 'Töleg';

  @override
  String get rpNobodyRecorded => 'Onlaýn / görkezilmedik';

  @override
  String get rpNoOrders => 'Bu döwürde sargyt ýok';

  @override
  String get rpNoTillPayments => 'Kassa bu döwür üçin töleg ibermedi.';

  @override
  String get rpLinesOff => 'Aýrylan pozisiýalar';

  @override
  String get rpLostTotal => 'Jemi ýitgi';

  @override
  String get rpWhyLinesOff => 'Pozisiýalar näme üçin aýryldy';

  @override
  String get rpOrder => 'Sargyt';

  @override
  String get rpPlaced => 'Döredildi';

  @override
  String get rpReason => 'Sebäbi';

  @override
  String get rpCancelledBy => 'Kim ýatyrdy';

  @override
  String get rpAmount => 'Möçberi';

  @override
  String get rpWhen => 'Haçan';

  @override
  String get rpBy => 'Kim';

  @override
  String get rpNotStated => 'Görkezilmedik';

  @override
  String get rpNoCancelledOrders => 'Bu döwürde ýatyrylan sargyt ýok';

  @override
  String get rpNoLinesOff => 'Bu döwürde pozisiýa aýrylmady';

  @override
  String get rpNoWriteOffs => 'Bu döwürde kafäniň hasabyna hiç zat ýazylmady';

  @override
  String get rpStaffMember => 'Işgär';

  @override
  String get rpAllStaff => 'Ähli işgärler';

  @override
  String get rpAction => 'Hereket';

  @override
  String get rpAllActions => 'Ähli hereketler';

  @override
  String get rpOrderNumber => 'Sargyt №';

  @override
  String get rpJournalTitle => 'Hereketler žurnaly';

  @override
  String get rpTime => 'Wagt';

  @override
  String get rpDetails => 'Jikme-jiklikler';

  @override
  String get rpGuest => 'Myhman';

  @override
  String get rpNothingRecorded => 'Bu döwürde hiç zat ýazylmady';

  @override
  String get rpJournalTruncated =>
      'Diňe soňky ýazgylar görkezilýär — döwri gysgaldyň ýa-da süzgüç goşuň.';

  @override
  String get rpOwedToCafe => 'Kafe bermeli';

  @override
  String get rpAllOpenDebts => 'ähli tölenmedik bergiler';

  @override
  String get rpOpenDebts => 'Tölenmedik bergiler';

  @override
  String get rpRepaidShown => 'Tölendi (sanawda)';

  @override
  String get rpDebtsNotRepaid => 'Tölenmedik';

  @override
  String get rpDebtsRepaidFilter => 'Tölenen';

  @override
  String get rpDebtsAll => 'Ähli bergiler';

  @override
  String get rpNameOrPhone => 'Ady ýa-da telefony';

  @override
  String get rpDebtsPeriodNote =>
      'Döwür bu ýerde täsir etmeýär: berg tölenýänçä görünýär.';

  @override
  String get rpNoDebts => 'Berg ýok';

  @override
  String get rpDebtor => 'Bergidar';

  @override
  String get rpTaken => 'Alnan';

  @override
  String get rpRepaid => 'Tölendi';

  @override
  String get rpLeftToPay => 'Galan';

  @override
  String get rpRepaidOn => 'Tölenen wagty';

  @override
  String get rpNote => 'Bellik';

  @override
  String get rpLeftInList => 'Sanaw boýunça galan';

  @override
  String get rpDeliveryFees => 'Eltip bermek tölegi';

  @override
  String get rpDeliveries => 'Eltip bermeler';

  @override
  String get rpAvgDeliveryFee => 'Ortaça töleg';

  @override
  String get rpFreeDeliveries => 'Mugt eltip bermeler';

  @override
  String get rpCouriersEarned => 'Kurýerleriň gazanjy';

  @override
  String get rpCourierEarned => 'Kurýeriň gazanjy';

  @override
  String get rpLeftToCafe => 'Kafede galýany';

  @override
  String get rpClosed => 'Ýapyldy';

  @override
  String get rpStillOpen => 'Entek açyk';

  @override
  String get rpCancelledDeliveries => 'Ýatyrylan eltip bermeler';

  @override
  String get rpDeliveryFeesByDay => 'Eltip bermek tölegi günler boýunça';

  @override
  String get rpByCourier => 'Kurýerler boýunça';

  @override
  String get rpByDay => 'Günler boýunça';

  @override
  String get rpByDeliveryPrice => 'Eltip bermegiň bahasy boýunça';

  @override
  String get rpNoCourier => 'Kurýer bellenmedik';

  @override
  String get rpCourier => 'Kurýer';

  @override
  String get rpCourierMoneyHint =>
      'Kurýerleriň gazanjy eltip bermeler kassada ýa-da kurýer programmasynda kurýerlere berlende görüner.';

  @override
  String get rpNoDeliveries => 'Bu döwürde eltip berme ýok';

  @override
  String get rpDelivered => 'Eltildi';

  @override
  String get rpCashCollected => 'Ýygnan nagt puly';

  @override
  String get rpCashNotHandedOver => 'Tabşyrylmadyk nagt';

  @override
  String get rpPrice => 'Bahasy';

  @override
  String get rpFree => 'Mugt';

  @override
  String get rpStockTurnover => 'Dolanyşyk sanawy';

  @override
  String get periodPickHelp => 'Döwür · bir gün üçin iki gezek basyň';

  @override
  String get stockHistoryCustom => 'Öz döwrüň';

  @override
  String get stockHistoryDay => 'Gün';

  @override
  String get rpStockReceipts => 'Giriş';

  @override
  String get rpStockCounts => 'Inwentarizasiýa';

  @override
  String get rpReceiptsCount => 'Nakladnoý';

  @override
  String get rpReceiptLines => 'Pozisiýa';

  @override
  String get rpBySupplier => 'Üpjün edijiler boýunça';

  @override
  String get rpNoSupplier => 'Üpjün edijisiz';

  @override
  String get rpNoReceipts => 'Bu döwürde giriş bolmady';

  @override
  String get rpReceiptNumber => '№';

  @override
  String get rpReceivedBy => 'Kabul etdi';

  @override
  String get rpCountsMade => 'Sanaw';

  @override
  String get rpCountedLines => 'Sanalan setir';

  @override
  String get rpCountDiffs => 'Tapawut';

  @override
  String get rpCountedBy => 'Sanady';

  @override
  String get rpNoCounts => 'Bu döwürde sanalmady';

  @override
  String get rpCountOpen => 'dowam edýär';

  @override
  String get rpCountAgreed => 'hemmesi deň geldi';

  @override
  String get rpCancelledReceipt => 'ýatyryldy';

  @override
  String get rpStockBalances => 'Galyndylar';

  @override
  String get rpStockMovements => 'Hereketler';

  @override
  String get rpStockWaste => 'Hasapdan çykarmalar';

  @override
  String rpStockAsOf(String when) {
    return '$when ýagdaýyna';
  }

  @override
  String get rpStockNoBooksYet => 'onda ammar heniz ýöredilmeýärdi';

  @override
  String get rpStockAtStart => 'Başdaky galyndy';

  @override
  String get rpCameIn => 'Giriş';

  @override
  String get rpWentOut => 'Çykyş';

  @override
  String get rpStockAtEnd => 'Ahyrky galyndy';

  @override
  String get rpWrittenOff => 'Hasapdan çykaryldy';

  @override
  String get rpTurnoverByProduct => 'Dolanyşyk sanawy';

  @override
  String get rpTurnoverHint =>
      'Başy + giriş − çykyş ± geçirmeler we inwentarizasiýa = ahyry. Pul ortaça satyn alyş bahasy boýunça.';

  @override
  String get rpNoStockMovements =>
      'Ammarda hereket entek ýok. Kafe haryt kabul edip, ammardan satyp başlanda ammar hasaplanýar.';

  @override
  String get rpProduct => 'Haryt';

  @override
  String get rpAtStart => 'Başy';

  @override
  String get rpBought => 'Satyn alnan';

  @override
  String get rpProduced => 'Öndürilen';

  @override
  String get rpUsedInSales => 'Satylan';

  @override
  String get rpIntoProduction => 'Önümçilige';

  @override
  String get rpMovesReturns => 'Geçirmeler we gaýtarmalar';

  @override
  String get rpStocktake => 'Inwentarizasiýa';

  @override
  String get rpAtEnd => 'Ahyry';

  @override
  String get rpValue => 'Bahasy';

  @override
  String get rpWasteByReason => 'Sebäpler boýunça hasapdan çykarmak';

  @override
  String get rpMostWrittenOff => 'Iň köp hasapdan çykarylan';

  @override
  String get rpStockValue => 'Galyndylaryň bahasy';

  @override
  String get rpBelowMinimum => 'Minimumdan az';

  @override
  String get rpBalancesHint =>
      'Häzir näme bar, saklanýan ýerler boýunça. Pul ortaça satyn alyş bahasy boýunça.';

  @override
  String get rpStoragePlace => 'Saklanýan ýer';

  @override
  String get rpOnHand => 'Bar';

  @override
  String get rpMinimum => 'Minimum';

  @override
  String get rpUnitKg => 'kg';

  @override
  String get rpUnitL => 'l';

  @override
  String rpOrdersCount(int count) {
    return '$count sargyt';
  }

  @override
  String rpPaymentsCount(int count) {
    return '$count töleg';
  }

  @override
  String rpLinesCount(int count) {
    return '$count pozisiýa';
  }

  @override
  String rpBillsCount(int count) {
    return '$count hasap';
  }

  @override
  String rpDishesCount(int count) {
    return '$count tagam';
  }

  @override
  String rpShowAll(int count) {
    return 'Ählisi $count';
  }

  @override
  String rpShowMore(int count) {
    return 'Ýene $count görkez';
  }

  @override
  String rpShownOf(int shown, int total) {
    return '$total-dan $shown görkezilýär';
  }

  @override
  String get staffNewPassword => 'Täze parol';

  @override
  String get staffNewPasswordHint =>
      'Kassada we kabinetde administratoryň girişi üçin. Boş galdyrsaňyz parol üýtgemeýär';

  @override
  String get staffNoPasswordYet =>
      'Parol entek ýok — administrator hökmünde girer ýaly goýuň';

  @override
  String get staffPasswordLength => 'Parol: 8-den 72 simwola çenli';

  @override
  String get rpHours => 'Sagatlar';

  @override
  String get rpHoursAllDay => 'Bütin gün';

  @override
  String get rpHoursEveryDay => 'her gün';

  @override
  String get rpHoursModeDaily => 'Her gün';

  @override
  String get rpHoursModeSpan => 'Üznüksiz';

  @override
  String get rpHoursFrom => 'Başlap';

  @override
  String get rpHoursTo => 'Çenli';

  @override
  String get rpHoursHint =>
      '«Her gün» — döwrüň her güni şu sagatlar; 22:00–03:00 ýary gijeden geçýär. «Üznüksiz» — ilkinji günüň wagtyndan soňky günüň wagtyna çenli.';

  @override
  String get rpHoursBackwards => 'Şol gün gutaryş başlangyçdan ir.';

  @override
  String get rpHoursApply => 'Ulanmak';

  @override
  String get rpHoursNeedBox => 'Sagatlar: boksy 1.1.16-a çenli täzeläň';

  @override
  String get rpHoursBoxTooOldTitle => 'Boksy 1.1.16-a çenli täzeläň';

  @override
  String get rpHoursBoxTooOldBody =>
      'Sagat boýunça saýlawy boksuň özi hasaplaýar. Bu kafedäki boks 1.1.16-dan köne, şonuň üçin hasabat bütin günleri görkezýär — sagatlary saýlamak üçin boksy täzeläň.';

  @override
  String get rvTab => 'Barlagda';

  @override
  String get navSubReview => 'Arzanladyşlar, ýatyrmalar we tölegsiz ýapylanlar';

  @override
  String get rvOpen => 'Barlamaly';

  @override
  String get rvQuestions => 'Soraglar';

  @override
  String get rvCheckedList => 'Barlandy';

  @override
  String get rvAll => 'Ählisi';

  @override
  String get rvToday => 'Şu gün';

  @override
  String get rvWeek => '7 gün';

  @override
  String get rvMonth => '30 gün';

  @override
  String get rvMarkChecked => 'Barlandy';

  @override
  String get rvMarkQuestion => 'Sorag';

  @override
  String get rvQuestionTitle => 'Näme düşnüksiz?';

  @override
  String get rvNoteHint => 'Işgärler üçin bellik';

  @override
  String get rvSave => 'Ýatda sakla';

  @override
  String get rvEmptyOpen => 'Barlamaly zat ýok — hemme zat arassa';

  @override
  String get rvEmpty => 'Bu ýerde boş';

  @override
  String get rvKindDiscount => 'Arzanladyş';

  @override
  String get rvKindLineCancel => 'Tagam aşhanadan soň ýatyryldy';

  @override
  String get rvKindOrderCancel => 'Sargyt ýatyryldy';

  @override
  String get rvKindWriteOff => 'Hasapdan çykaryldy';

  @override
  String get rvKindServiceWaived => 'Hyzmat aýryldy';

  @override
  String get rvKindUnpaidClose => 'Tölegsiz ýapyldy';

  @override
  String get rvKindRefund => 'Pul gaýtaryldy';

  @override
  String get rvKindPaymentVoid => 'Töleg ýatyryldy';

  @override
  String get rvOnTab => 'bergä';

  @override
  String get rvNoPayment => 'pulsuz';

  @override
  String get rvNothingPaid => 'hiç zat tölenmedi';

  @override
  String get rvGuestPays => 'myhmanyň hasabyna';

  @override
  String get rvUnknown => 'näbelli';

  @override
  String get rvBoxTooOld =>
      'Bu sanawy görmek üçin boksy 1.1.15-e çenli täzeläň.';

  @override
  String rvSummary(int open, int total) {
    return '$open barlamaly · döwürde $total';
  }

  @override
  String rvCheckedBy(String who) {
    return 'Barlandy · $who';
  }

  @override
  String rvQuestionBy(String who) {
    return 'Sorag · $who';
  }

  @override
  String get tillCashMenu => 'Kassa';

  @override
  String get cashExpense => 'Kassadan çykdajy';

  @override
  String get cashAdvance => 'Işgäre awans';

  @override
  String get cashAmount => 'Mukdar';

  @override
  String get cashComment => 'Teswir';

  @override
  String get cashCommentHint => 'Pul näme üçin gitdi — hökman';

  @override
  String get cashCategory => 'Çykdajy maddasy';

  @override
  String get cashCategoryHint => 'Madda saýlaň (islege görä)';

  @override
  String get cashStaff => 'Işgär';

  @override
  String get cashStaffHint => 'Awans kime berilýär';

  @override
  String get cashStaffNone => 'Işgär tapylmady';

  @override
  String cashTakeOut(String amount) {
    return 'Kassadan $amount ber';
  }

  @override
  String cashSaved(String amount) {
    return 'Ýazyldy: kassadan $amount';
  }

  @override
  String get expectedCash => 'Kassada bolmaly';

  @override
  String get cashDifference => 'Tapawut';

  @override
  String get cashMatches => 'Gabat gelýär';

  @override
  String get cashShort => 'Ýetmezçilik';

  @override
  String get cashOver => 'Artykmaç';

  @override
  String get drawerOpening => 'Smenanyň başynda';

  @override
  String get drawerCashPayments => 'Nagt tölegler';

  @override
  String get drawerCashRefunds => 'Nagt yzyna gaýtarmalar';

  @override
  String get drawerDebtRepaid => 'Nagt üzülen bergiler';

  @override
  String get drawerCashIn => 'Goýulan nagt';

  @override
  String get drawerExpenses => 'Kassadan çykdajylar';

  @override
  String get drawerAdvances => 'Awanslar';

  @override
  String get drawerCashOut => 'Alnan nagt';

  @override
  String get catalogUsage => 'Nirede ulanylýar';

  @override
  String catalogUsageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tagamda',
      zero: 'hiç ýerde',
    );
    return '$_temp0';
  }

  @override
  String get catalogUsageDishes => 'Tagamlar';

  @override
  String get catalogUsageExtras => 'Goşmaçalar';

  @override
  String get catalogUsageCombos => 'Kombo';

  @override
  String get catalogUsageBatches => 'Taýýarlyklar';

  @override
  String get catalogUsageEmpty => 'Bu önüm entek hiç bir tehniki kartada ýok';

  @override
  String get expectedCard => 'Terminalda garaşylýar';

  @override
  String get countedCard => 'Terminalyň kart jemi';

  @override
  String get countedCardHint => 'Terminalyň smena hasabatyndaky jem';

  @override
  String get cardDifference => 'Kart boýunça tapawut';

  @override
  String get rpShiftCash => 'Gün / smena boýunça kassa';

  @override
  String get rpShiftCashRule =>
      'Düşündirilmedik tapawut derrew hakyky pul hasaplanýar: girdejä sanalan pul girýär, tapawut bolsa aýratyn «Kassa ýetmezçiligi / artykmaçlygy» setiri bolýar. Admin ony soňra kabinetde düşündirip biler.';

  @override
  String get rpShiftCashNeedsBox => 'Bu hasabat 1.1.20 we täze boksda bar.';

  @override
  String get rpShiftStillOpen => 'açyk';

  @override
  String rpShiftLabel(String start, String end) {
    return 'Smena $start – $end';
  }

  @override
  String rpShiftCashier(String name) {
    return 'kassir $name';
  }

  @override
  String rpShiftClosedBy(String name) {
    return 'Ýapan: $name';
  }

  @override
  String rpShiftsCount(int count) {
    return 'Smena: $count';
  }

  @override
  String get rpByDays => 'Günler boýunça';

  @override
  String get rpByShifts => 'Çalşyklar boýunça';

  @override
  String get rpShiftCurrent => 'Häzirki';

  @override
  String get rpShiftPrevious => 'Öňki';

  @override
  String get rpShiftPick => 'Saýlamak…';

  @override
  String get rpPickShifts => 'Haýsy çalşyklar görkezilsin';

  @override
  String get rpPickShiftsHint => 'Birnäçesini belläp bolýar';

  @override
  String get rpShiftRunning => 'dowam edýär';

  @override
  String get rpShiftEven => 'deň geldi';

  @override
  String get rpNoShifts => 'Bu günlerde smena bolmady';

  @override
  String get rpNoShiftsHint =>
      'Çalşyk açylyp ýapylandan soň, çalşyk hasabatlary peýda bolar.';

  @override
  String get rpShiftsNeedBox => 'Çalşyk hasabatlary 1.1.21 we täze boksda bar.';

  @override
  String get rpShiftSoFar => 'çalşyk dowam edýär — sanlar şu wagta çenli';

  @override
  String get rpOpenReports => 'Çalşygyň hasabatlary';

  @override
  String get rpShiftSales => 'Satuwlar';

  @override
  String get rpShiftBills => 'Çekler';

  @override
  String get rpShiftAverage => 'Ortaça çek';

  @override
  String get rpShiftDishes => 'Tagamlar we içgiler';

  @override
  String get rpShiftTableTime => 'Stol wagty';

  @override
  String get rpShiftService => 'Hyzmat';

  @override
  String get rpShiftBooking => 'Bronlama';

  @override
  String get rpShiftTax => 'Salgyt';

  @override
  String get rpShiftDiscounts => 'Arzanladyşlar';

  @override
  String get rpShiftRevenue => 'Girdeji';

  @override
  String get rpShiftOnCredit => 'Bergä';

  @override
  String get rpShiftCancels => 'Ýatyrmalar';

  @override
  String get rpShiftCancelled => 'Ýatyrylan sargytlar';

  @override
  String get rpShiftVoidedItems => 'Hasapdan aýrylan';

  @override
  String rpShiftPortions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count porsiýa',
    );
    return '$_temp0';
  }

  @override
  String get menuFolderTooDeep =>
      'Içinde kategoriýalary bolan bukjany başga bukja salyp bolmaýar';

  @override
  String get extraNeedsTechCard =>
      'Täze goşmaça üçin tehkarta gerek: tekjeden nämäni alýandygyny görkeziň';

  @override
  String get rpRevenueByShift => 'Çalşyklar boýunça düşewünt';

  @override
  String get rpShiftByShift => 'Çalşykma-çalşyk';

  @override
  String get rpByShiftColumn => 'Çalşyk';

  @override
  String get rpShiftsColumn => 'Smena';

  @override
  String get rpSystemTotal => 'Ulgam boýunça';

  @override
  String get rpCountedCash => 'Sanalan nagt pul';

  @override
  String get rpTillShortSurplus => 'Kassa ýetmezçiligi / artykmaçlygy';

  @override
  String get rpRealMoney => 'Hakyky pul';

  @override
  String get rpOtherMethods => 'Beýlekiler';

  @override
  String get rpTillMoney => 'Sargyt üçin däl kassa pullary';

  @override
  String get rpExpected => 'Garaşylýardy';

  @override
  String get rpDrawerCash => 'Kassadaky nagt pul';

  @override
  String get rpCardTerminal => 'Kart terminaly';

  @override
  String get rpCounted => 'Sanaldy';

  @override
  String get rpNotCounted => 'girizilmedi';

  @override
  String get rpExplained => 'Düşündirildi';

  @override
  String get reconKindLatePayment => 'Töleg soňra girizildi';

  @override
  String get reconKindWrongMethod => 'Nädogry töleg usuly';

  @override
  String get reconKindUnrecordedExpense => 'Çykdajy girizilmedi';

  @override
  String get reconKindCountError => 'Sanamakda ýalňyşlyk';

  @override
  String get reconKindOther => 'Beýlekiler';

  @override
  String get guestNameLabel => 'Myhmanyň ady (hökman däl)';

  @override
  String get guestNoName => 'Atsyz';

  @override
  String get guestNewHere => 'bu ýerde heniz sargyt etmedi';

  @override
  String guestOrdersHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'bu ýerde $count sargyt',
      one: 'bu ýerde $count sargyt',
    );
    return '$_temp0';
  }

  @override
  String get summaryTurnoverHint =>
      'Ýapylan hasaplar boýunça, eltip bermek bilen';

  @override
  String get salesRevenueHint => 'Hasaplar boýunça, eltip bermek tölegsiz';

  @override
  String get guestsTab => 'Myhmanlar';

  @override
  String get navSubGuests => 'Şahamçanyň sanawy: kim näçe gezek gelýär';

  @override
  String get guestsSearchHint => 'At ýa-da belgi';

  @override
  String get guestsAdd => 'Täze myhman';

  @override
  String get guestEditTitle => 'Myhman';

  @override
  String get guestSheetSubtitle =>
      'Ady we belgisi — indiki gezek şolar boýunça tanalýar';

  @override
  String get guestNotesLabel => 'Bellik';

  @override
  String get guestNotesHint =>
      'Nämäni ýatda saklamaly: «sogansyz», «penjiräniň ýanyndaky stol»';

  @override
  String get guestsEmpty =>
      'Heniz myhman ýok. Olar ýapylan hasaplar bilen özleri peýda bolar';

  @override
  String get guestsNothingFound => 'Hiç kim tapylmady';

  @override
  String guestsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count myhman',
      one: '$count myhman',
    );
    return '$_temp0';
  }

  @override
  String guestVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gezek',
      one: '$count gezek',
    );
    return '$_temp0';
  }

  @override
  String get guestFullNameLabel => 'Ady';

  @override
  String get guestAddressLabel => 'Eltip bermek salgysy';

  @override
  String get guestAddressHint => 'Eltip berlenden soň özi ýazylar';

  @override
  String get guestBirthdayLabel => 'Doglan güni';

  @override
  String get guestBirthdayBad => 'Beýle sene ýok';

  @override
  String guestBornOn(String date) {
    return 'DG $date';
  }

  @override
  String get accTab => 'Buhgalteriýa';

  @override
  String get navSubAccounting => 'Çykdajylar, peýda we aýlyk';

  @override
  String get accExpenses => 'Çykdajylar';

  @override
  String get accCategories => 'Maddalar';

  @override
  String get accRecurring => 'Yzygiderli';

  @override
  String get accProfit => 'Peýda';

  @override
  String get accCash => 'Kassa';

  @override
  String get accPayroll => 'Aýlyk';

  @override
  String get accMonth => 'Aý';

  @override
  String get accAddExpense => 'Çykdajy goş';

  @override
  String get accEditExpense => 'Çykdajyny üýtget';

  @override
  String get accCategory => 'Madda';

  @override
  String get accPickCategory => 'Madda saýlaň';

  @override
  String get accAmount => 'Mukdar';

  @override
  String get accPaidOn => 'Tölenen senesi (GG.AA.ÝÝÝÝ)';

  @override
  String get accPeriodMonth => 'Degişli aýy (AA.ÝÝÝÝ)';

  @override
  String get accPeriodMonthHint => 'Boş — tölenen aýy';

  @override
  String get accComment => 'Teswir';

  @override
  String get accTotal => 'Jemi';

  @override
  String get accShowDeleted => 'Pozulanlar';

  @override
  String get accDelete => 'Poz';

  @override
  String get accRestore => 'Dikelt';

  @override
  String get accConfirmDelete => 'Bu çykdajy pozulsynmy? Soňra dikeldip bolar.';

  @override
  String get accSalaryRow => 'Aýlyk tölegi — «Aýlyk» bölüminde üýtgedilýär';

  @override
  String get accFromRecurring => 'Yzygiderli';

  @override
  String get accNoExpenses => 'Bu aýda çykdajy ýok.';

  @override
  String get accCategoriesNote =>
      'Kompaniýanyň çykdajy maddalaryny eýesi kabinetde alyp barýar; kassa olary sinhronizasiýa bilen gelşi ýaly ulanýar.';

  @override
  String get accNoCategories =>
      'Heniz madda ýok: olar kabinetden sinhronizasiýa bilen geler.';

  @override
  String get accAccrual => 'Aýyň günlerine bölünýär';

  @override
  String get accArchived => 'Arhiwde';

  @override
  String get accAddRecurring => 'Yzygiderli çykdajy goş';

  @override
  String get accDayOfMonth => 'Aýyň güni (1–31)';

  @override
  String get accStartMonth => 'Ilkinji aý (AA.ÝÝÝÝ)';

  @override
  String get accEndMonth => 'Soňky aý (AA.ÝÝÝÝ, hökmany däl)';

  @override
  String get accStop => 'Togtat';

  @override
  String get accConfirmStop =>
      'Yzygiderli çykdajy togtadylsynmy? Döredilen aýlar galar.';

  @override
  String get accStopped => 'Togtadyldy';

  @override
  String accEveryMonth(int day) {
    return 'her aýyň $day-y';
  }

  @override
  String accFromTo(String from, String to) {
    return '$from-dan $to çenli';
  }

  @override
  String accFromOn(String from) {
    return '$from-dan, togtadylýança';
  }

  @override
  String get accNoTemplates => 'Yzygiderli çykdajy ýok.';

  @override
  String get accRecurringNote =>
      'Yzygiderli çykdajy her aýyň setirini özi döredýär — häzirki aýa çenli.';

  @override
  String get accByDay => 'Günler boýunça';

  @override
  String get accByMonth => 'Aýlar boýunça';

  @override
  String get accMoneyIn => 'Gelen pul';

  @override
  String get accCogs => 'Özüne düşýän gymmaty';

  @override
  String get accGross => 'Umumy peýda';

  @override
  String get accWaste => 'Hasapdan çykarmalar';

  @override
  String get accStocktake => 'Inwentarizasiýa';

  @override
  String get accCashDiff => 'Kassa ýetmezçiligi / artykmaçlygy';

  @override
  String get accNetProfit => 'Peýda';

  @override
  String accOfWhichTill(String amount) {
    return 'şol sanda kassadan: $amount';
  }

  @override
  String accOfWhichAdvances(String amount) {
    return 'şol sanda awanslar: $amount';
  }

  @override
  String accUnpriced(int n) {
    return 'Satylan $n önümiň satyn alyş bahasy ýok: olaryň gymmaty hasaplanmady.';
  }

  @override
  String get accExpensesByCategory => 'Maddalar boýunça çykdajylar';

  @override
  String get accDay => 'Gün';

  @override
  String get accCashNote =>
      'Sargyt üçin däl kassadan alnan ýa-da goýlan pul. Açyk smenada kassada ýazylýar.';

  @override
  String get accTypeExpense => 'Kassadan çykdajy';

  @override
  String get accTypeAdvance => 'Awans';

  @override
  String get accTypeCashIn => 'Goýlan pul';

  @override
  String get accTypeCashOut => 'Alnan pul';

  @override
  String get accReversal => 'ýatyrma';

  @override
  String get accNoMovements => 'Bu aýda kassa hereketi ýok.';

  @override
  String get accTime => 'Wagt';

  @override
  String get accType => 'Görnüşi';

  @override
  String get accEmployee => 'Işgär';

  @override
  String get accRate => 'Möçber';

  @override
  String get accAccrued => 'Hasaplanan';

  @override
  String get accBonuses => 'Baýraklar';

  @override
  String get accDeductions => 'Tutumlar';

  @override
  String get accAdvances => 'Awanslar';

  @override
  String get accPaid => 'Tölenen';

  @override
  String get accLeft => 'Galan';

  @override
  String get accPayout => 'Töle';

  @override
  String get accBonus => 'Baýrak';

  @override
  String get accDeduction => 'Tutum';

  @override
  String get accRatesNote =>
      'Möçberler kabinetde bellenýär; sagatlar «Iş wagtyndan» alynýar. Töleg aýyň «Aýlyk» çykdajysyny döredýär.';

  @override
  String accRateMonthly(String amount) {
    return 'aýda $amount';
  }

  @override
  String accRateHourly(String amount) {
    return 'sagadyna $amount';
  }

  @override
  String get accRateNone => 'tölegsiz';

  @override
  String get accNoRate => 'Möçber ýok';

  @override
  String accHours(String h) {
    return '$h sag';
  }

  @override
  String get accSayWhy => 'Sebäbini ýazyň';

  @override
  String get accDate => 'Sene (GG.AA.ÝÝÝÝ)';

  @override
  String accEntryFor(String kind, String name) {
    return '$kind: $name';
  }

  @override
  String get accEntries => 'Ýazgylar';

  @override
  String get accNoStaff => 'Bu aýda aýlykda hiç kim ýok.';

  @override
  String get accBadDate => 'Bu sene däl';

  @override
  String get accBadMonth => 'Bu aý däl';

  @override
  String get accBadAmount => 'Mukdary ýazyň';

  @override
  String get accBoxTooOldTitle => 'Boksy 1.1.26 çenli täzeläň';

  @override
  String get accBoxTooOldBody =>
      'Kassadaky buhgalteriýany boksuň özi alyp barýar, şonuň üçin ol internetsiz hem işleýär. Bu kafedäki boks 1.1.26-dan köne we ony entek bilmeýär — boksy täzeläň, bölüm şu ýerde peýda bolar.';

  @override
  String get accNoRights => 'Buhgalteriýa üçin accounting.view hukugy gerek.';

  @override
  String get accDeletedBadge => 'Pozuldy';

  @override
  String get debtUnlinked => 'Hiç kime bagly däl';

  @override
  String get debtMove => 'Geçir';

  @override
  String get debtLink => 'Bagla';

  @override
  String get debtUnlink => 'Aýyr';

  @override
  String get debtMoveTitle => 'Bergini geçir';

  @override
  String get debtLinkTitle => 'Bergini adama bagla';

  @override
  String get debtUnlinkTitle => 'Bergini adamdan aýyr';

  @override
  String debtMoveConfirm(String amount) {
    return '$amount geçir';
  }

  @override
  String get debtMoveHint =>
      'Saýlanan adam galan bergini tölär. Eýýäm kabul edilen tölegler bergiň taryhynda galýar.';

  @override
  String get debtReason => 'Sebäbi (hökmany)';

  @override
  String get debtUnlinkHint =>
      'Bergi sargydyň bergisi bolup galýar, entek hiç kime bagly däl. Ony tölemek ýa-da soň bir adama baglamak bolýar.';

  @override
  String debtMoveUpdateBox(String version) {
    return 'Bergileri geçirmek we aýyrmak üçin boksy $version wersiýa täzeläň';
  }

  @override
  String get debtHistoryMoved => 'Geçirildi';

  @override
  String get debtHistoryUnlinked => 'Aýryldy';

  @override
  String get debtHistoryLinked => 'Baglandy';

  @override
  String get bookingAddPreorder => 'Öňünden sargyt';

  @override
  String get bookingEditPreorder => 'Öňünden sargydy üýtget';

  @override
  String bookingPreorderTitle(String name) {
    return 'Öňünden sargyt · $name';
  }

  @override
  String get bookingPreorderHint => 'Myhmanlar oturanda aşhana alar';

  @override
  String get bookingPreorderEmpty => 'Menýudan nahar saýlaň';

  @override
  String get dishNeedsStockPerson =>
      'Bu kafede ammar alnyp barylýar: täze tagamy tehkartasy bilen aşpez, ammarçy ýa-da eýesi goşýar';

  @override
  String get orderViewTitle => 'Sargyt';

  @override
  String get orderViewFailed => 'Sargyt ýüklenmedi';

  @override
  String get orderViewDelivery => 'Eltip bermek';

  @override
  String get orderViewPayments => 'Tölegler';

  @override
  String get debtOrder => 'Sargyt';

  @override
  String get accAdvance => 'Awans';

  @override
  String get joinBillMoves => 'hasaby aýratyn geçer';

  @override
  String get stockSearchHint => 'Ady boýunça gözleg';

  @override
  String get stockFilterAll => 'Hemmesi';

  @override
  String get stockFilterLow => 'Gutarýar';

  @override
  String get stockFilterOut => 'Ýok';

  @override
  String get stockSortName => 'Ady boýunça';

  @override
  String get stockSortQty => 'Iň azy';

  @override
  String get stockSortValue => 'Iň gymmaty';

  @override
  String get stockQuickActions => 'Hasapdan aýyr ýa-da geçir';

  @override
  String stockShownTotal(int count, String sum) {
    return '$count haryt · $sum';
  }

  @override
  String get cashDesksMenu => 'Kassalar we geçirmeler';

  @override
  String get cashFromDesk => 'Haýsy kassadan';

  @override
  String get cashDrawer => 'Smenanyň kassasy';

  @override
  String get cashDrawerCaption => 'Açyk smenanyň kassasy';

  @override
  String get cashDeskNoHolder => 'Jogapkärsiz';

  @override
  String cashDeskHolder(String name) {
    return 'Jogapkär: $name';
  }

  @override
  String get cashDesksNone =>
      'Başga kassa entek ýok — olar kabinetde «Buhgalteriýa → Kassalar» bölüminde goşulýar.';

  @override
  String get cashTransferSend => 'Pul geçirmek';

  @override
  String cashTransferSendAmount(String amount) {
    return '$amount geçirmek';
  }

  @override
  String get cashTransfersPending => 'Çözgüde garaşýar';

  @override
  String get cashTransfersRecent => 'Soňky geçirmeler';

  @override
  String cashOnTheWay(String amount, int count) {
    return 'Ýolda: $amount · $count';
  }

  @override
  String get cashSendFrom => 'Şu ýerden ibermek';

  @override
  String get cashSendTo => 'Şu ýere ibermek';

  @override
  String get cashTransferAccepted => 'Kabul edildi';

  @override
  String get cashTransferRejected => 'Ret edildi';

  @override
  String get cashTransferCancelled => 'Yzyna alyndy';

  @override
  String get cashTransferWaiting => 'Kabul edilmegine garaşýar';

  @override
  String get cashTransferAccept => 'Kabul etmek';

  @override
  String get cashTransferReject => 'Ret etmek';

  @override
  String get cashTransferCancel => 'Yzyna almak';

  @override
  String get cashTransferFrom => 'Nireden';

  @override
  String get cashTransferTo => 'Nirä';

  @override
  String cashTransferTooMuch(String amount) {
    return 'Bu kassada diňe $amount';
  }

  @override
  String get cashTransferHint =>
      'Pul derrew çykýar, beýleki kassanyň jogapkäri kabul edende gelýär. Ret edilse — öňki ýerine gaýdýar.';

  @override
  String get drawerDeliveryToCouriers => 'Eltip bermek — kuryýerlere';

  @override
  String get deliveryFeeGoesTo => 'Eltip bermegiň tölegi kime degişli';

  @override
  String get deliveryFeeGoesToHint =>
      '«Alnan pul», girdeji we kuryýeriň kassa tabşyrýan puly şuňa bagly.';

  @override
  String get deliveryFeeToCafe => 'Eltip bermek — restorana';

  @override
  String get deliveryFeeToCafeOn =>
      'Restoran kuryýerlere aýlyk töleýär. Kuryýer hemmesini kassa tabşyrýar, eltip bermegiň tölegi «Alnan pula» girýär.';

  @override
  String get deliveryFeeToCafeOff =>
      'Kuryýerler eltip bermegiň tölegini özlerine alýarlar. Kuryýer sargydy eltip bermeksiz tabşyrýar.';

  @override
  String get feeToCafeShort => 'Restorana';

  @override
  String get feeToCourierShort => 'Kuryýere';

  @override
  String get ttTab => 'Stol wagty';

  @override
  String get navSubTableTime => 'Bilýard we sagat';

  @override
  String get ttTariffs => 'Nyrhlar';

  @override
  String get ttTariffsHint =>
      'Sagadyň bahasy: zal, stol, hepdäniň güni we günüň wagty boýunça. Hiç bir düzgün degmeýän stol wagt satmaýar.';

  @override
  String get ttReport => 'Stollar boýunça hasabat';

  @override
  String get ttReportHint =>
      'Her stolda oýnalan sagatlar we düşewünt. Wagt we nahar aýratyn.';

  @override
  String get ttStart => 'Başla';

  @override
  String get ttStop => 'Dur';

  @override
  String ttStopTitle(String table) {
    return '«$table» stolunyň wagtyny ýapmaly?';
  }

  @override
  String get ttStopQuestion =>
      'Sagat durar we oýnuň bahasy stolyň hasabyna geçer. Yzyna gaýtarmak bolmaýar.';

  @override
  String get ttPause => 'Dyn';

  @override
  String get ttPauseHint =>
      'Dyn — tötänlik üçin: yşyk gitdi, kiý döwüldi. Her dyn žurnala düşýär we «Barlagda» görünýär.';

  @override
  String get ttResume => 'Dowam et';

  @override
  String get ttMove => 'Başga stola geçir';

  @override
  String get ttMoveTo => 'Haýsy stola';

  @override
  String get ttMoveHint =>
      'Wagt ýitmeýär: oýun täze stolda dowam edýär, hasapda bir setir bolýar.';

  @override
  String get ttNoFreeTable => 'Nyrhy bar boş stol ýok';

  @override
  String get ttAddTime => 'Tölenen wagt goş';

  @override
  String get ttPlaying => 'Oýnaýar';

  @override
  String get ttPaused => 'Dyn';

  @override
  String get ttFree => 'Boş';

  @override
  String get ttNoTariff => 'Nyrh ýok';

  @override
  String get ttNoTariffHere =>
      'Bu stolyň wagt nyrhy ýok. Sagadyň bahasyny ýazsaň, sagat peýda bolar.';

  @override
  String get ttNoRight => 'Stoly diňe stol wagty hukugy bar adam açyp bilýär.';

  @override
  String get ttOnTheClock => 'Sagatda';

  @override
  String get ttDue => 'Hasaplandy';

  @override
  String get ttGuests => 'Myhman';

  @override
  String get ttPrepaid => 'Öňünden tölenen';

  @override
  String get ttElapsed => 'Oýun eýýäm dowam edýär, min';

  @override
  String get ttElapsedHint => '10';

  @override
  String get ttElapsedTooMuch =>
      '12 sagatdan köp bolmaly däl — minutlary barlaň';

  @override
  String get ttNoPrepaid => 'Çäksiz';

  @override
  String get ttNote => 'Bellik';

  @override
  String get ttNoteHint => 'Kim oýnaýar, näme hakda ylalaşyldy';

  @override
  String get ttSeatAnyway => 'Şonda-da oturt';

  @override
  String get ttEmpty =>
      'Hiç bir stol wagt satmaýar. Nyrh ýazsaň, stolda sagat peýda bolar.';

  @override
  String get ttTariffAdd => 'Täze düzgün';

  @override
  String get ttTariffName => 'Ady';

  @override
  String get ttTariffNameHint => 'Agşam, dynç günleri, gije';

  @override
  String get ttTariffHint =>
      'Agşam gündizden gymmat — bu iki düzgün, iki meýdan däl. Stolyň düzgüni zalyňkydan, zalyňky filialyňkydan güýçli.';

  @override
  String get ttTariffBad =>
      'Ady, bahasy we wagty barla: wagt 18:00 ýaly ýazylýar.';

  @override
  String get ttTariffDelete => 'Düzgüni aýyrmaly?';

  @override
  String get ttTariffDeleteHint =>
      'Barýan seanslar öz bahasy bilen hasaplanar, ýapylan hasaplar üýtgemez.';

  @override
  String get ttPrice => 'Sagadyň bahasy';

  @override
  String get ttFrom => 'Başy';

  @override
  String get ttTo => 'Soňy';

  @override
  String get ttDays => 'Günler';

  @override
  String get ttMin => 'Iň az, min';

  @override
  String get ttRounding => 'Tegeleme ädimi, min';

  @override
  String get ttSave => 'Ýazdyr';

  @override
  String get ttDelete => 'Aýyr';

  @override
  String get ttAllDay => 'gije-gündiz';

  @override
  String get ttEveryDay => 'her gün';

  @override
  String get ttMon => 'Duş';

  @override
  String get ttTue => 'Siş';

  @override
  String get ttWed => 'Çar';

  @override
  String get ttThu => 'Pen';

  @override
  String get ttFri => 'Ann';

  @override
  String get ttSat => 'Şen';

  @override
  String get ttSun => 'Ýek';

  @override
  String get ttToday => 'Şu gün';

  @override
  String get ttReportByTable => 'Stollar boýunça girdeji';

  @override
  String get ttReportTables => 'Stol-stol';

  @override
  String get ttReportTable => 'Stol';

  @override
  String get ttReportSessions => 'Seanslar';

  @override
  String get ttReportOccupancy => 'Ýüklenme';

  @override
  String get ttReportEmpty => 'Bu döwürde stollarda oýnalmady';

  @override
  String ttReportShareOfTime(String percent) {
    return 'girdejiniň $percent%-i';
  }

  @override
  String get ttReportHours => 'Sagat';

  @override
  String get ttReportTime => 'Wagt';

  @override
  String get ttReportFood => 'Nahar';

  @override
  String get ttReportTotal => 'Jemi';

  @override
  String ttPerHour(String price) {
    return 'sagady $price';
  }

  @override
  String ttBill(int number) {
    return 'Hasap №$number';
  }

  @override
  String ttOpenBill(int number) {
    return '№$number hasaby aç';
  }

  @override
  String ttPlayed(String minutes) {
    return '$minutes oýnaldy';
  }

  @override
  String ttBilledFor(String minutes) {
    return 'tölege $minutes';
  }

  @override
  String ttGameClosed(int number) {
    return 'Oýun ýapyldy · №$number hasap tölege garaşýar';
  }

  @override
  String get ttScope => 'Kime';

  @override
  String get ttScopeBranch => 'Ähli şahamça';

  @override
  String get ttScopeHall => 'Zal';

  @override
  String ttSessionRange(String from, String to) {
    return '$from — $to';
  }

  @override
  String get ttSessionNow => 'häzir oýnalýar';

  @override
  String get ttSellsTime => 'Stol sagatlaýyn satylýar';

  @override
  String get ttTime => 'Wagt';

  @override
  String get ttOpenOrders => 'Stoluň sargytlary';

  @override
  String get ttTariffsSection => 'Stol wagty';

  @override
  String get ttTariffsSectionHint =>
      'Sagadyň bahasy: bilýard, konsol, karaoke — sagatlap satylýan ähli zat.';

  @override
  String ttPrepaidUntil(String time) {
    return '$time çenli tölenen';
  }

  @override
  String get ttPrepaidOver => 'Tölenen wagt gutardy';

  @override
  String ttPlayingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stol oýnaýar',
      one: '$count stol oýnaýar',
      zero: 'Häzir hiç kim oýnamaýar',
    );
    return '$_temp0';
  }

  @override
  String ttMinutesShort(int count) {
    return '$count min';
  }

  @override
  String ttHoursShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sag',
      one: '$count sag',
    );
    return '$_temp0';
  }

  @override
  String ttPrepaidLeft(int count) {
    return 'ýene $count min tölenen';
  }

  @override
  String ttReportSessionsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seans',
      one: '$count seans',
    );
    return '$_temp0';
  }

  @override
  String ttReportOccupancyN(int count) {
    return '$count% dolulyk';
  }

  @override
  String ttPausedFor(int count) {
    return '$count min dyndy';
  }

  @override
  String ttLastDays(int count) {
    return '$count gün';
  }

  @override
  String ttMinLabel(int count) {
    return 'iň az $count min';
  }

  @override
  String ttRoundingLabel(int count) {
    return 'ädim $count min';
  }

  @override
  String get billChoiceTitle =>
      'Bu stolda eýýäm hasap bar. Naharlar haýsysyna ýazylsyn?';

  @override
  String billChoiceAdd(int number) {
    return '№$number hasaba goş';
  }

  @override
  String get billChoiceNew => 'Täze hasap';

  @override
  String get billChoiceNewHint => 'Şu stoldaky başga myhmanlar üçin';

  @override
  String get billAsked => 'Hasap soraldy';

  @override
  String get tableBills => 'Stoluň hasaplary';

  @override
  String get ttToOtherBill => 'Başga hasaba…';

  @override
  String get ttSeparateBill => 'Aýratyn hasap';

  @override
  String get ttSeparateBillHint => 'Wagt şu stolda öz hasabynda bolar';

  @override
  String get ttNewCompany => 'Täze topar — täze hasap';

  @override
  String get ttNewCompanyHint => 'Öňki hasap açyk galar — ol aýratyn tölener.';

  @override
  String get ttBoxTooOld => 'Boksy 1.1.43-e täzeläň — häzirki muny başaranok';

  @override
  String get ttGameStopped => 'Oýun durdy, wagt hasapda';

  @override
  String get ttSettleGuest => 'Gidýänleri hasaplamak';

  @override
  String get ttSettleHint =>
      'Biri ir gidýär. Sagat durmaýar, galanlar oýnaýar.';

  @override
  String get ttSettleParts => 'Näçe adam oýnaýar, gidýän bilen bile';

  @override
  String get ttSettleEqual => 'Deň paýlaşyp';

  @override
  String get ttSettleByRounds => 'Partiýa boýunça';

  @override
  String get ttSettleWho => 'Kim gidýär';

  @override
  String get ttSettleDishes => 'Onuň naharlary';

  @override
  String ttSettleTime(String total, int parts, String share) {
    return 'Wagt: $total ÷ $parts = $share';
  }

  @override
  String ttSettlePayerTime(String name, String share) {
    return 'Partiýalar · $name: $share';
  }

  @override
  String ttSettleAlready(String total, String settled) {
    return 'Jemi $total, eýýäm hasaplanan $settled';
  }

  @override
  String ttSettleFood(String sum) {
    return 'Naharlar: $sum';
  }

  @override
  String get ttSettleLeaving => 'Näçe adam gidýär';

  @override
  String get ttSettleBills => 'Näçe çek çap etmeli';

  @override
  String get ttSettleOneBill => 'Hemmesine bir';

  @override
  String ttSettleApart(int count) {
    return '$count aýry';
  }

  @override
  String ttSettleTimeMany(String total, int parts, int leaving, String share) {
    return 'Wagt: $total ÷ $parts × $leaving = $share';
  }

  @override
  String ttSettleEachBill(int count, String each) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count çek, hersi $each',
      one: 'Bir çek $each',
    );
    return '$_temp0';
  }

  @override
  String ttSettleMakeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hasap düzmek',
      one: 'Myhmanyň hasabyny düzmek',
    );
    return '$_temp0';
  }

  @override
  String get ttSettleMake => 'Myhmanyň hasabyny et';

  @override
  String ttGuestSettled(String name, int number, String sum) {
    return '$name hasaplaşdy · hasap №$number · −$sum';
  }

  @override
  String get ttGuestNotPaid => 'tölege garaşýar';

  @override
  String get ttTimeDue => 'Wagt üçin galan';

  @override
  String get ttRoundOver => 'Oýun gutardy — kim utuldy?';

  @override
  String get ttRoundHint =>
      'Öňki oýundan bäri geçen wagt şoňa ýazylar. Sagat işläp dur.';

  @override
  String get ttRoundNewName => 'Oýunçynyň ady';

  @override
  String get ttRoundAddName => 'Goş';

  @override
  String get ttRoundSave => 'Partiýany ýaz';

  @override
  String ttRoundSaveFor(String names) {
    return 'Partiýany ýaz: $names';
  }

  @override
  String get ttRoundTotal => 'Wagt üçin jemi';

  @override
  String get ttRounds => 'Partiýalar';

  @override
  String ttRoundN(int number) {
    return 'Partiýa $number';
  }

  @override
  String get ttRoundUndo => 'Soňkyny yzyna al';

  @override
  String get ttWhoOwes => 'Kim näçe bergili';

  @override
  String get ttShared => 'Umumy';

  @override
  String get ttStillPlaying => 'Oýun dowam edýär';

  @override
  String get ttStopGame => 'Oýny duruz';

  @override
  String get ttWhoPlays => 'Kim oýnaýar?';

  @override
  String get ttWhoPlaysHint => 'Wagt saýlanan hasaba ýazylar.';

  @override
  String get ttNewGuests => 'Täze myhmanlar — täze hasap';

  @override
  String get ttMoveBill => 'Wagt haýsy hasaba ýazylsyn';

  @override
  String get ttMoveBillHint => 'Oýun dowam edýär — diňe hasap üýtgeýär.';

  @override
  String ttSameGuests(int number) {
    return 'Şol myhmanlar — hasap №$number';
  }

  @override
  String get ttBilliard => 'Bilýard';

  @override
  String get ttBilliardHint => 'Wagt sargyt bilen bile başlar';

  @override
  String get ttGameStarted => 'Bilýard: wagt başlady';

  @override
  String get ttGameNotStarted =>
      'Sargyt iberildi, ýöne wagt başlamady. Stolda «Başla» düwmesine basyň.';

  @override
  String get countsHistoryTitle => 'Öňki sanaglar';

  @override
  String get countsHistorySubtitle => 'Haçan sanaldy we näme gabat gelmedi';

  @override
  String get countsHistoryEmpty => 'Entek hiç kim sanamady';

  @override
  String get countsHistoryOpen => 'Öňki sanaglar';

  @override
  String get countsHistoryLines => 'setir';

  @override
  String get countsHistoryDiff => 'tapawut';

  @override
  String get countsHistoryAgreed => 'hemmesi gabat geldi';

  @override
  String get countsHistoryWho => 'sanan';

  @override
  String get catalogCardCost => 'özüne düşýän bahasy';

  @override
  String get invoicesHistoryTitle => 'Öňki gelimler';

  @override
  String get invoicesHistorySubtitle => 'Näme geldi, näçe we näçeden';

  @override
  String get invoicesHistoryEmpty => 'Entek hiç zat kabul edilmedi';

  @override
  String get invoicesHistoryOpen => 'Öňki gelimler';

  @override
  String get invoicesHistoryNoSupplier => 'üpjün edijisiz';

  @override
  String get invoicesHistoryWho => 'kabul eden';

  @override
  String get invoicesHistoryCancelled => 'ýatyryldy';

  @override
  String get invoicesHistoryCancelledBy => 'Ýatyran';

  @override
  String get moveReasonPurchaseCancelled => 'Gelim ýatyryldy';

  @override
  String get moveReasonWasteCancelled => 'Hasapdan öçürme ýatyryldy';

  @override
  String get stockHistoryQuarter => '90 gün';

  @override
  String get writeOffsTitle => 'Hasaba alnanlar';

  @override
  String get writeOffsSubtitle => 'Näme zyňyldy we näme üçin';

  @override
  String get writeOffsEmpty => 'Hiç zat hasapdan aýrylmady';

  @override
  String get writeOffsEmptyHint =>
      'Bu döwürde hasapdan aýrylan zat ýok — has uzak döwür saýlaň';

  @override
  String get writeOffsAllPlaces => 'Ähli ammarlar';

  @override
  String get writeOffsTotal => 'Hasapdan aýrylan';

  @override
  String writeOffsCount(int count) {
    return '$count setir';
  }

  @override
  String get invoicesHistoryAllSuppliers => 'Ähli üpjün edijiler';

  @override
  String get invoicesHistoryAllPlaces => 'Ähli ammarlar';

  @override
  String get invoicesHistoryTotal => 'Kabul edilen';

  @override
  String get countsHistoryAllPlaces => 'Ähli ammarlar';

  @override
  String get stockWriteOffsOpen => 'Hasaba alnanlar';

  @override
  String get stockFiltersBoxTooOld =>
      'Boksy 1.1.49-a täzeläň — häzirkisi taryhy süzüp bilenok, şonuň üçin ähli sanaw görkezilýär';

  @override
  String get delayCardTitle => 'Ýetişmeýärsiňizmi? Myhmanlara wagt goşuň';

  @override
  String get delayCardHint =>
      'Myhmanlar taýýarlamak we eltip bermek wagtyny şunça uzyn görýär — planşetlerde we saýtda. Kassanyň we aşhananyň taýmerleri üýtgemeýär.';

  @override
  String get delayRunningBehindBy => 'Biz şu wagt ýetişmeýäris:';

  @override
  String delayExample(int minutes, int shown) {
    return 'Mysal: $minutes min taýýarlanýan tagam → myhman $shown min görýär';
  }

  @override
  String delayRange(int max) {
    return '0-dan $max%-e çenli';
  }

  @override
  String get deliveryRegion => 'Etrap';

  @override
  String get deliveryRegionHint =>
      'Kurýer gullugy eltýär, bahasy — onuň tarifi';

  @override
  String get deliveryRegionNone => 'Etrapsyz';

  @override
  String get deliveryRegionNoneHint =>
      'Öz kurýeriňiz eltýär, restoranyň bahasy';

  @override
  String get deliveryRegionSearch => 'Etrap gözle';

  @override
  String get deliveryRegionNotFound => 'Beýle etrap ýok';

  @override
  String get deliveryRegionNeedsPhone =>
      'Kurýer gullugyna myhmanyň doly telefon belgisi gerek';

  @override
  String get glassLookTitle => 'Bu enjamdaky görnüş';

  @override
  String get glassBlurSwitch => 'Aýnanyň aňyrsyny bulaşdyrmak';

  @override
  String get glassBlurHint =>
      'Has ýumşak görünýär, ýöne köne POS-kompýuter üçin agyr. Kassa haýallasa — öçüriň: başga hiç zat üýtgemez.';

  @override
  String get kbDone => 'Taýýar';

  @override
  String get kbSpace => 'Boşluk';

  @override
  String get kbClearAll => 'Hemmesini pozmak';

  @override
  String get kbHide => 'Klawiaturany gizlemek';

  @override
  String get kbShift => 'Baş harplar';

  @override
  String get kbBackspace => 'Pozmak';

  @override
  String get kbSwitchLanguage => 'Dili üýtgetmek';

  @override
  String get kbCursorLeft => 'Kursor çepe';

  @override
  String get kbCursorRight => 'Kursor saga';

  @override
  String get navShortSystem => 'Sazlamalar';

  @override
  String get expandMenu => 'Menýuny açmak';

  @override
  String get glassMore => 'Ýene';

  @override
  String get ordersGlassAllHalls => 'Ähli zallar';

  @override
  String get ordersGlassHall => 'Zal';

  @override
  String get ordersGlassTable => 'Stol';

  @override
  String get ordersGlassJoin => 'Birleşdir';

  @override
  String get ordersGlassJoinHint => 'Beýlekiler birleşdirilýän stoly basyň';

  @override
  String get ordersGlassOpen => 'Aç';

  @override
  String get ordersGlassCollapse => 'Ýygna';

  @override
  String get ordersGlassOpenAndAccept => 'Aç we kabul et';

  @override
  String get ordersGlassNewOrderTitle => 'Haýsy sargydy başlamaly?';

  @override
  String get ordersGlassNewOrderHint =>
      'Stol üçin sargyt stoldan başlanýar: zalda stoly basyň.';

  @override
  String get ordersGlassLegendGame => 'Wagt gidýär';

  @override
  String ordersGlassDue(String amount) {
    return 'tölemeli $amount';
  }

  @override
  String ordersGlassWaiting(int count) {
    return '$count kabul edilmegine garaşýar';
  }

  @override
  String ordersGlassBookingsPending(int count) {
    return '$count jogapsyz';
  }

  @override
  String ordersGlassBills(int count) {
    return '$count hasap';
  }

  @override
  String ordersGlassDishes(int count) {
    return '$count nahar';
  }

  @override
  String get ordersGlassToday => 'Şu gün';

  @override
  String get orderGlassSend => 'Aşhana';

  @override
  String get orderGlassDetails => 'Jikme-jik';

  @override
  String get orderGlassClear => 'Arassala';

  @override
  String get orderGlassNewLines => 'Täze · entek saklanmadyk';

  @override
  String get orderGlassCartLines => 'Täze · entek ugradylmadyk';

  @override
  String get orderGlassStop => 'Stop';

  @override
  String get orderGlassRegionOwnPrice => 'restoranyň bahasy';

  @override
  String get orderGlassBasketEmpty => 'Sebet boş';

  @override
  String get orderGlassNoDishesYet => 'nahar entek saýlanmadyk';

  @override
  String get orderGlassToOrders => 'Sargytlara';

  @override
  String get orderGlassPagePrev => 'Öňki sahypa';

  @override
  String get orderGlassPageNext => 'Indiki sahypa';

  @override
  String get orderGlassDetailsDeliveryHint =>
      'ilki myhman we salgy, soň naharlar';

  @override
  String get orderGlassEnterAddress => 'Salgyny görkeziň';

  @override
  String get orderGlassEnterPhone => 'Telefony görkeziň';

  @override
  String get orderGlassNoComment => 'Bellik ýok';

  @override
  String get orderGlassGuestName => 'Myhmanyň ady';

  @override
  String get orderGlassDishes => 'Naharlar';

  @override
  String get orderGlassLineWaiting => 'Entek aşhanada däl';

  @override
  String get orderGlassLineCancelAsked => 'Ýatyrmak kararyna garaşýar';

  @override
  String orderGlassCookBy(String time) {
    return '$time taýýarlamaly';
  }

  @override
  String orderGlassPerUnit(String price) {
    return '$price bir paý';
  }

  @override
  String get orderGlassFeeFromBranch =>
      'Hasaba şahamçanyň eltip bermek bahasy goşular';

  @override
  String orderGlassMoreRegions(int count) {
    return 'Ýene $count';
  }

  @override
  String get orderWinGlassToOrder => 'Sargyda';

  @override
  String get orderWinGlassMoveToTable => 'Stola';

  @override
  String get orderWinGlassMoveWhere => 'Nirä';

  @override
  String get orderWinGlassMovePick => 'Stoly ýa-da sargyt görnüşini saýlaň';

  @override
  String get orderWinGlassBooked => 'bron';

  @override
  String orderWinGlassSeats(int count) {
    return '$count orun';
  }

  @override
  String orderWinGlassOf(int picked, int total) {
    return '$total-den $picked';
  }

  @override
  String get orderWinGlassSplitInto => 'Täze hasaba';

  @override
  String get orderWinGlassVoidHint =>
      'Ýatyrylan töleg sargytdan aýrylýar — sargyt ýene tölenmedik bolýar';

  @override
  String get orderWinGlassCourierNow => 'Häzir sargytda';

  @override
  String orderWinGlassAssignedAt(String time) {
    return '$time bellenildi';
  }

  @override
  String get orderWinGlassCourierPays => 'Kurýer alanda töleýär';

  @override
  String get orderWinGlassFromGuest => 'Myhmandan alar';

  @override
  String get orderWinGlassFeeToCourier =>
      'Eltip bermegi kurýer myhmandan alýar';

  @override
  String get payGlassToOrder => 'Sargyda';

  @override
  String payGlassBillCaption(int number, int count) {
    return 'Sargyt #$number · pozisiýa: $count';
  }

  @override
  String get payGlassPin => 'PIN-kod';

  @override
  String get payGlassAlreadyPaid => 'Eýýäm tölenen';

  @override
  String get payGlassDebtsTapHint => 'Bergini saýlamak üçin setire basyň';

  @override
  String get payGlassDebtPartHint =>
      'Bölegini alyp bolýar — galany bergi bolup galýar';

  @override
  String get payGlassDebtPick => 'Sanawdan bergini saýlaň';

  @override
  String get payGlassPromoEveryDay => 'Her gün';

  @override
  String payGlassPromoMinOrder(String amount) {
    return 'Sargyt $amount-dan';
  }

  @override
  String payGlassPromoPrice(String amount) {
    return 'Bahasy $amount';
  }

  @override
  String payGlassDebtTaken(String amount) {
    return 'Kabul edildi: $amount';
  }

  @override
  String get payGlassGuestUnsaved =>
      'Üýtgetmeler ýatda saklanmady. Ýatda saklaň ýa-da taşlamak üçin «×» bilen ýapyň.';

  @override
  String get payGlassShowPassword => 'Paroly görkez';

  @override
  String get payGlassHidePassword => 'Paroly gizle';

  @override
  String get ordersGlassAssignCourier => 'Kurýer bellemek';

  @override
  String get ordersGlassHandToCourier => 'Kurýere bermek';

  @override
  String get ordersGlassCourierMoney => 'Kurýer puly tabşyrdy';

  @override
  String get ordersGlassReceipt => 'Çek';

  @override
  String get ordersGlassBill => 'Hasap';

  @override
  String ordersGlassCourierIs(String name) {
    return 'Kurýer: $name';
  }

  @override
  String get ordersGlassGuestPaysCourier => 'Myhman kurýere töleýär';

  @override
  String get ordersGlassGuestPaysCard => 'Myhman kart bilen töleýär';

  @override
  String ordersGlassRange(int first, int last, int total) {
    return '$total-den $first–$last';
  }

  @override
  String get ordersGlassTomorrow => 'Ertir';

  @override
  String get ordersGlassThisWeek => 'Şu hepde';

  @override
  String get ordersGlassPast => 'Geçenler';

  @override
  String get ordersGlassFindBooking => 'Myhmanyň ady ýa-da telefony';

  @override
  String get ordersGlassBookingChange => 'Üýtgetmek';

  @override
  String get ordersGlassNoPreorder => 'Öňünden sargytsyz';

  @override
  String ordersGlassPreorderFor(String amount) {
    return 'Öňünden sargyt: $amount';
  }

  @override
  String get ordersGlassBookingsNone => 'Bu ýerde bron ýok';

  @override
  String ordersGlassJoinWhich(String table) {
    return '$table bilen birleşdirmek';
  }

  @override
  String ordersGlassJoinPicked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stol saýlandy',
      zero: 'Stol saýlanmady',
    );
    return '$_temp0';
  }

  @override
  String ordersGlassOrderNo(String number) {
    return 'Sargyt № $number';
  }

  @override
  String ordersGlassHandOverTitle(String number) {
    return 'Sargyt № $number berilsinmi?';
  }

  @override
  String get ordersGlassHandOverBody =>
      'Paket myhmana berilýär. «Berildi» belligini kassada soň aýryp bolmaýar.';

  @override
  String get ordersGlassPreorder => 'Öňünden sargyt';

  @override
  String get ordersGlassCourierPaid => 'Kurýer töledi';

  @override
  String get secGlassRailManage => 'Dolandyr.';

  @override
  String get secGlassRailReview => 'Barlagda';

  @override
  String get secGlassRailAccounting => 'Buhgalter';

  @override
  String get secGlassRailPromotions => 'Aksiýalar';

  @override
  String get secGlassNavSubMenu =>
      'Kategoriýalar, tagamlar, goşmaçalar we kombolar';

  @override
  String get secGlassMenuShowcase => 'Witrina';

  @override
  String get secGlassStockCountShort => 'Sanamak';

  @override
  String get secGlassBackToStock => 'Ammara';

  @override
  String get secGlassBackToReceiving => 'Kabul edişe';

  @override
  String get secGlassBackToCount => 'Sanawa';

  @override
  String get secGlassBackToMenu => 'Menýua';

  @override
  String secGlassMenuOnSale(int count) {
    return 'satuwda $count';
  }

  @override
  String get secGlassMenuNewDish => 'Täze tagam';

  @override
  String get secGlassMenuCategory => 'Kategoriýa';

  @override
  String get secGlassMenuOrder => 'Tertip';

  @override
  String get secGlassMenuOrderDone => 'Taýýar';

  @override
  String get secGlassMenuNoCategory => 'Çepden kategoriýa saýlaň';

  @override
  String get secGlassMenuAllExtras => 'Ähli goşmaçalar';

  @override
  String get secGlassMenuAllCombos => 'Ähli kombolar';

  @override
  String secGlassMenuInDishes(int count) {
    return 'Tagamlarda: $count';
  }

  @override
  String get secGlassPickRow => 'Çepden setir saýlaň';

  @override
  String secGlassCountCounted(int count) {
    return 'sanaldy $count';
  }

  @override
  String get secGlassCountDiff => 'Tapawut';

  @override
  String get secGlassCountReason => 'Tapawudyň sebäbi';

  @override
  String secGlassCountReasonOf(String reason) {
    return 'Sebäbi: $reason';
  }

  @override
  String get secGlassCountReasonMissing => 'Sebäbini görkeziň';

  @override
  String get secGlassHallRename => 'Adyny üýtget';

  @override
  String get secGlassHallNoWaiter => 'Ofisiant bellenmedik';

  @override
  String secGlassHallTables(int count) {
    return '$count stol';
  }

  @override
  String get secGlassDishMain => 'Esasy';

  @override
  String get secGlassDishPrice => 'Baha we porsiýalar';

  @override
  String get secGlassTillPrinterTile => 'Kassa printeri';

  @override
  String get secGlassHandOverTile => 'Kassany geçirmek';

  @override
  String get secGlassMoveUp => 'Ýokaryk';

  @override
  String get secGlassMoveDown => 'Aşak';

  @override
  String get secGlassMenuFind => 'Tap';

  @override
  String get secGlassMenuSearchHint => 'Kategoriýa ýa-da tagam';

  @override
  String secGlassMenuFound(int count) {
    return 'Tapyldy: $count';
  }

  @override
  String get secGlassNothingFound => 'Hiç zat tapylmady';

  @override
  String secGlassTillPrinterAsk(String name) {
    return 'Bu kassanyň çeklerini «$name» printerinde çap etmelimi?';
  }

  @override
  String secGlassTillPrinterSet(String name) {
    return 'Bu kassanyň çekleri «$name» printerinde çap edilýär';
  }

  @override
  String get orderTilesSplit => 'Bölmek';

  @override
  String get orderTilesNote => 'Bellik';

  @override
  String get orderTilesCancel => 'Ýatyrmak';

  @override
  String get orderTilesRefuse => 'Ret etmek';

  @override
  String get orderTilesNotTaken => 'Almady';

  @override
  String get orderTilesCourier => 'Kurýer';

  @override
  String get orderTilesCardReceived => 'Kart alyndy';

  @override
  String get orderTilesDelivered => 'Eltildi';

  @override
  String get orderTilesNoCourier => 'Kurýer bellenmedi';

  @override
  String get orderTilesPayNeedsBill => 'Ilki hasaby çap ediň';

  @override
  String get orderTilesUnsavedTitle => 'Ilki üýtgetmeleri ýatda saklaň';

  @override
  String get orderTilesUnsavedBody =>
      'Bu hereket sargydyň ýatda saklanan görnüşi bilen işleýär. Ekrandaky üýtgetmeler entek ýatda saklanmady.';

  @override
  String get orderTilesSaveAndGo => 'Ýatda sakla we dowam et';

  @override
  String get orderTilesSearch => 'Nahar gözle';

  @override
  String get orderTilesSearchNone => 'Hiç zat tapylmady';

  @override
  String get orderTilesSearchClose => 'Gözlegi ýap';

  @override
  String orderTilesTitle(String kind, String number) {
    return '$kind № $number';
  }

  @override
  String get orderTilesActionGone =>
      'Bu hereket sargyt üçin häzir elýeterli däl';

  @override
  String get orderTilesOrderClosed => 'Sargyt eýýäm ýapyldy';

  @override
  String get repGlassComplex => 'Umumy hasabat';

  @override
  String get repGlassPayments => 'Tölegler';

  @override
  String get repGlassOrderTypes => 'Sargyt görnüşleri';

  @override
  String get repGlassOrdersGuests => 'Sargytlar we myhmanlar';

  @override
  String get repGlassCancelsDebts => 'Ýatyrmalar we bergiler';

  @override
  String get repGlassTill => 'Kassa';

  @override
  String get repGlassUnitOrders => 'sargyt';

  @override
  String get repGlassUnitPieces => 'sany';

  @override
  String get repGlassDeliveryFee => 'Eltip bermek tölegi';

  @override
  String get repGlassOpeningCash => 'Açylanda kassada';

  @override
  String get repGlassExpectedCash => 'Kassada bolmaly';

  @override
  String get repGlassAllDishes => 'Ähli tagamlar';

  @override
  String get repGlassAllSections => 'Jemi';

  @override
  String get repGlassBack => 'Yza';

  @override
  String get repGlassAdd => 'Goş';

  @override
  String repGlassShown(int shown, int total) {
    return '$total sanydan $shown görkezilýär · galany aýlanýar';
  }

  @override
  String get repGlassScrollUp => 'Ýokary';

  @override
  String get repGlassScrollDown => 'Aşak';

  @override
  String get repGlassShiftCurrent => 'Häzirki smena';

  @override
  String get repGlassPickShifts => 'Smenalary saýla';

  @override
  String get repGlassMoney => 'Pul';

  @override
  String get repGlassShiftRunning => 'dowam edýär';

  @override
  String get repGlassCashSection => 'Kassa we smenalar';

  @override
  String get repGlassTapOpensCategory => 'basanyňda kategoriýa açylýar';

  @override
  String repGlassCategoryIs(String name) {
    return 'Kategoriýa: $name';
  }

  @override
  String get repGlassCategoryAll => 'Kategoriýa: ählisi';

  @override
  String get repGlassShareInCategory => 'paý kategoriýanyň içinde hasaplanýar';

  @override
  String get repGlassCashiers => 'Kassirler';

  @override
  String get repGlassAll => 'Ählisi';

  @override
  String get repGlassWhat => 'Näme';

  @override
  String get repGlassLineOff => 'Aýrylan pozisiýa';

  @override
  String get repGlassCancelledOrder => 'Ýatyrylan sargyt';

  @override
  String repGlassOrderNo(String number) {
    return 'Sargyt № $number';
  }

  @override
  String repGlassOrderLower(String number) {
    return 'sargyt № $number';
  }

  @override
  String get repGlassCreated => 'döredildi';

  @override
  String get repGlassLinesAndSum => 'pozisiýa · jemi';

  @override
  String get repGlassFind => 'Tap';

  @override
  String get repGlassTableTimeHint =>
      'Köp gazanýan stollar ýokarda; zolak — stoluň girdejisi';

  @override
  String get repGlassToAccounting => 'Buhgalteriýa';

  @override
  String get repGlassCalendarToday => 'Şu gün, senenama güni';

  @override
  String get repGlassCalendarYesterday => 'Düýn, senenama güni';

  @override
  String repGlassShiftsOfDate(String date) {
    return '$date smenalary';
  }

  @override
  String repGlassCalendarDay(String label) {
    return '$label, senenama güni';
  }

  @override
  String repGlassDebtClosedOn(String when) {
    return '$when üzüldi';
  }

  @override
  String repGlassDebtPaymentOn(String when) {
    return 'töleg $when';
  }

  @override
  String get repGlassRevenueByHour => 'Sagatlar boýunça girdeji';

  @override
  String get repGlassRevenueByWeekday => 'Hepde günleri boýunça girdeji';

  @override
  String repGlassCategoriesSub(int count, int accrual, int archived) {
    return 'Maddalar: $count · aýyň günlerine bölünýär: $accrual · arhiwde: $archived';
  }

  @override
  String get repGlassReadOnly => 'Diňe görmek';

  @override
  String get repGlassAccrualExplain =>
      'Çykdajy tutuş aýa degişli: günler boýunça girdejide onuň möçberi aýyň ähli günlerine bölünýär.';

  @override
  String get repGlassArchivedExplain =>
      'Täze çykdajyda beýle maddany saýlap bolmaýar. Öňki çykdajylar galýar.';

  @override
  String get repGlassAtOpening => 'Açylanda';

  @override
  String get repGlassGuestsCount => 'Myhmanlar';

  @override
  String get repGlassAddRecurring => 'Yzygiderli\ngoş';

  @override
  String get repGlassProfitNote =>
      'özüne düşýän gymmatdan, hasapdan çykarmalardan, inwentarizasiýadan we çykdajylardan soň';

  @override
  String get repGlassAccrualSpread =>
      '«Aýyň günlerine bölünýär» maddasynyň çykdajysy günlere paýlanan';

  @override
  String get repGlassPickEmployee => 'Sanawdan işgäri saýlaň';
}
