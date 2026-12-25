// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Zakazet Cashier';

  @override
  String get menu => 'Menu';

  @override
  String get orders => 'Orders';

  @override
  String get settings => 'Settings';

  @override
  String get systemSettings => 'System settings';

  @override
  String get serverAddress => 'Server address';

  @override
  String get menuPassword => 'Menu tablet password';

  @override
  String get menuPasswordSub =>
      'One for the whole cafe. The menu tablets ask for it before the table settings';

  @override
  String get menuPasswordSet => 'A password is set';

  @override
  String get menuPasswordUnset =>
      'No password set — the tablets let nobody through';

  @override
  String get menuPasswordChange => 'Set';

  @override
  String get menuPasswordClear => 'Remove the password';

  @override
  String get menuPasswordField => 'New password';

  @override
  String get menuPasswordTooShort => 'Four characters at least';

  @override
  String get menuPasswordSaved => 'Password saved';

  @override
  String get menuPasswordNote =>
      'It is never shown again: only a fingerprint of it is kept. Forgotten means set a new one.';

  @override
  String get serverAddressSub => 'Where this till goes for orders and the menu';

  @override
  String get serverAddressChange => 'Change';

  @override
  String get serverAddressHint => '192.168.2.110:3000';

  @override
  String get serverAddressCheck => 'Check';

  @override
  String get serverAddressReset => 'Back to the build\'s address';

  @override
  String get serverAddressReachable => 'The server answers';

  @override
  String get serverAddressUnreachable => 'Nothing answers at that address';

  @override
  String get serverAddressWarning =>
      'Changing the address signs this till out: a session belongs to the machine that issued it.';

  @override
  String get navSubSystem => 'Cafe settings and hardware';

  @override
  String get manageTab => 'Manage';

  @override
  String get all => 'All';

  @override
  String get categories => 'Categories';

  @override
  String get modificators => 'Modificators';

  @override
  String get addDishes => 'Add dishes';

  @override
  String get addDishesHint => 'Pick from the menu what to add to this order';

  @override
  String get addToOrder => 'Add to the order';

  @override
  String addDishesToOrderTitle(int number) {
    return 'Add to order #$number';
  }

  @override
  String dishesAddedToOrder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines added',
      one: '$count line added',
    );
    return '$_temp0';
  }

  @override
  String get menuDishGoneHint =>
      'Some dishes are no longer on the menu — pick them again';

  @override
  String get changeOrderType => 'Change the kind of order';

  @override
  String get changeOrderTypeToTakeawayHint =>
      'The guest is coming for it themselves. Nobody will be sent to deliver it.';

  @override
  String get changeOrderTypeToDeliveryHint =>
      'The order is going out to the guest. Say where to.';

  @override
  String deliveryFeeComesOff(String amount) {
    return 'The delivery charge of $amount comes off the bill';
  }

  @override
  String get deliveryFeeWillBeAdded =>
      'The branch\'s delivery charge goes onto the bill';

  @override
  String get billReprintHint =>
      'The total changes, so a bill already printed is void — print it again';

  @override
  String get deliveryHasNoPhoneHint =>
      'This order has no phone on it — the courier will have no one to call';

  @override
  String orderTypeChangedTo(String kind) {
    return 'The order is now $kind';
  }

  @override
  String get addCategory => 'Add Category';

  @override
  String get addExtra => 'Add Extra';

  @override
  String get noCategoriesYet => 'No categories yet. Add your first category!';

  @override
  String get noModificatorsYet => 'No modificators yet. Add your first extra!';

  @override
  String get categoryName => 'Category name';

  @override
  String get modificatorName => 'Extra name';

  @override
  String get price => 'Price';

  @override
  String get enterCategoryName => 'Enter a category name';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get addDish => 'Create dish';

  @override
  String get addExistingDish => 'Add existing';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get deleteCategory => 'Delete category';

  @override
  String get deleteModificator => 'Delete Extra';

  @override
  String deleteCategoryConfirm(Object name) {
    return 'Delete \"$name\"? Products in this category may be affected.';
  }

  @override
  String deleteModificatorConfirm(Object name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String get name => 'Name';

  @override
  String get pleaseEnterName => 'Please enter a name';

  @override
  String get deleteProduct => 'Delete Product';

  @override
  String deleteProductConfirm(Object name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String items(Object count) {
    return '$count items';
  }

  @override
  String get orderGuestName => 'Guest name';

  @override
  String get orderAddGuestName => 'Add a name';

  @override
  String get orderEditGuestName => 'Edit name';

  @override
  String get comment => 'Comment';

  @override
  String get nothingInComments => 'Nothing in comments';

  @override
  String get reprint => 'Reprint';

  @override
  String get accept => 'Accept';

  @override
  String get cancelOrder => 'Cancel';

  @override
  String orderAccepted(Object orderId) {
    return '$orderId accepted!';
  }

  @override
  String orderRejected(Object orderId) {
    return '$orderId rejected';
  }

  @override
  String get cancelOrderTitle => 'Cancel Order?';

  @override
  String cancelOrderConfirm(Object orderId) {
    return 'Are you sure you want to cancel $orderId?';
  }

  @override
  String get no => 'No';

  @override
  String get yesCancel => 'Yes, Cancel';

  @override
  String orderCancelled(Object orderId) {
    return '$orderId cancelled';
  }

  @override
  String errorAcceptingOrder(Object error) {
    return 'Error accepting order: $error';
  }

  @override
  String errorRejectingOrder(Object error) {
    return 'Error rejecting order: $error';
  }

  @override
  String errorCancellingOrder(Object error) {
    return 'Error cancelling order: $error';
  }

  @override
  String printingOrder(Object orderId) {
    return 'Printing $orderId...';
  }

  @override
  String orderPrintedSuccess(Object orderId) {
    return '✓ $orderId printed successfully';
  }

  @override
  String printerError(Object message) {
    return 'Printer error: $message';
  }

  @override
  String get details => 'Details';

  @override
  String get printerErrorTitle => 'Printer Error';

  @override
  String get troubleshooting => 'Troubleshooting:';

  @override
  String get checkPrinterConnected => '• Check if printer is connected';

  @override
  String get verifyPrinterOn => '• Verify printer is powered on';

  @override
  String get checkCable => '• Check USB/Network cable';

  @override
  String get scanAgain => '• Try scanning for printers again';

  @override
  String get close => 'Close';

  @override
  String get scanAndRetry => 'Scan & Retry';

  @override
  String get scanningForPrinters => 'Scanning for printers...';

  @override
  String get noPrintersFound => 'No printers found';

  @override
  String foundPrintersRetry(Object count) {
    return 'Found $count printer(s). Retrying...';
  }

  @override
  String errorPrinting(Object error) {
    return 'Error printing: $error';
  }

  @override
  String scanFailed(Object error) {
    return 'Scan failed: $error';
  }

  @override
  String get basketCheckout => 'Check out';

  @override
  String get basket => 'Basket';

  @override
  String get noDishes => 'No dishes';

  @override
  String get total => 'Total';

  @override
  String get searchById => 'Search by ID';

  @override
  String get sortByDate => 'Sort by date';

  @override
  String get retry => 'Retry';

  @override
  String errorLabel(Object error) {
    return 'Error: $error';
  }

  @override
  String get noPendingOrders => 'No pending orders';

  @override
  String get noAcceptedOrders => 'No accepted orders';

  @override
  String get noCancelledOrders => 'No cancelled orders';

  @override
  String get noOrders => 'No orders';

  @override
  String get pending => 'Pending';

  @override
  String get accepted => 'Accepted';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get orderTypeDineIn => 'Dine In';

  @override
  String get orderTypeTakeaway => 'Takeaway';

  @override
  String get orderTypeDelivery => 'Delivery';

  @override
  String get productCreatedSuccess => 'Product created successfully';

  @override
  String get productUpdatedSuccess => 'Product updated successfully';

  @override
  String get productDeletedSuccess => 'Product deleted successfully';

  @override
  String get productMadeAvailable => 'Product made available';

  @override
  String get productMadeUnavailable => 'Product made unavailable';

  @override
  String get notesPlaceholder => 'Write your comment here';

  @override
  String get deliveryPrice => 'Delivery price';

  @override
  String get deliveryPriceFromBranch => 'As the branch charges';

  @override
  String get addToCart => 'Add to Cart';

  @override
  String get addedToCart => 'Added to Cart';

  @override
  String get orderSubmitted => 'Your order has been submitted!';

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
  String get saveChanges => 'Save changes';

  @override
  String get adminPasswordTitle => 'Admin access';

  @override
  String get adminPasswordPrompt => 'Enter password to switch to admin mode';

  @override
  String get enterPassword => 'Password';

  @override
  String get wrongPassword => 'Wrong password';

  @override
  String get unlock => 'Unlock';

  @override
  String get printers => 'Printers';

  @override
  String get tableGroupTimed => 'By the hour';

  @override
  String get tableGroupPlain => 'Tables';

  @override
  String get allOrders => 'All orders';

  @override
  String allOrdersSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open',
      one: '$count open',
      zero: 'none open',
    );
    return '$_temp0';
  }

  @override
  String get ordersFilterLive => 'Still open';

  @override
  String ordersFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders',
      one: '$count order',
      zero: 'nothing found',
    );
    return '$_temp0';
  }

  @override
  String get allSales => 'All sales';

  @override
  String get allCancelled => 'All cancelled';

  @override
  String get todaysOrders => 'Today\'s orders';

  @override
  String get todaysSales => 'Today\'s sales';

  @override
  String get todaysCancelled => 'Today\'s cancelled';

  @override
  String get dateFrom => 'From:';

  @override
  String get dateTo => 'To:';

  @override
  String get select => 'Select';

  @override
  String get deletePrinter => 'Delete printer';

  @override
  String deletePrinterConfirm(Object name) {
    return 'Are you sure you want to delete \"$name\"?';
  }

  @override
  String deleteAllPrintersConfirm(Object count) {
    return 'Delete all $count printers? This cannot be undone.';
  }

  @override
  String get activePrinter => 'Active printer';

  @override
  String get none => 'None';

  @override
  String get addPrinter => 'Add printer';

  @override
  String get noPrintersYet => 'No printers yet. Add your first printer!';

  @override
  String get pleaseEnterPrinterName => 'Please enter a printer name';

  @override
  String get pleaseEnterIpAddress => 'Please enter an IP address';

  @override
  String get ipAddress => 'IP address';

  @override
  String get kitchen => 'Kitchen';

  @override
  String get receipt => 'Receipt';

  @override
  String errorLoadingPrinters(Object error) {
    return 'Error loading printers: $error';
  }

  @override
  String errorDeletingPrinter(Object error) {
    return 'Error deleting printer: $error';
  }

  @override
  String errorSaving(Object error) {
    return 'Error saving: $error';
  }

  @override
  String get extras => 'Extras';

  @override
  String get turkmenName => 'Turkmen Name';

  @override
  String get russianName => 'Russian name';

  @override
  String get turkishName => 'Turkish name';

  @override
  String get englishName => 'English name';

  @override
  String get extraAdded => 'Extra added';

  @override
  String get addingExtra => 'Adding extra';

  @override
  String get addNewExtra => 'Add new extra';

  @override
  String get product => 'Product';

  @override
  String get imageUploaded => 'Image uploaded';

  @override
  String uploadFailed(Object error) {
    return 'Upload failed: $error';
  }

  @override
  String errorLoadingModificators(Object error) {
    return 'Error loading modificators: $error';
  }

  @override
  String errorDeletingModificator(Object error) {
    return 'Error deleting modificator: $error';
  }

  @override
  String deleteAllExtrasConfirm(Object count) {
    return 'Delete all $count extras? This cannot be undone.';
  }

  @override
  String get deleteAll => 'Delete All';

  @override
  String get choosePrinter => 'Choose printer';

  @override
  String get noPrinterFound =>
      'No printer found. Please connect a thermal printer.';

  @override
  String get yes => 'Yes';

  @override
  String get mostSold => 'Most sold';

  @override
  String get productName => 'Product';

  @override
  String get quantity => 'Qty';

  @override
  String get logout => 'Logout';

  @override
  String get requestBill => 'Request bill';

  @override
  String get billNotAllServedTitle => 'Not everything has gone out';

  @override
  String billNotAllServedBody(int count) {
    return '$count dish(es) on this order have not reached the guest yet. Print the bill?';
  }

  @override
  String get billPrintAnyway => 'Print';

  @override
  String get payOrder => 'Pay';

  @override
  String get halls => 'Halls';

  @override
  String get addHall => 'Add hall';

  @override
  String get noHallsYet => 'No halls yet. Add your first hall!';

  @override
  String get hallName => 'Hall name';

  @override
  String get enterHallName => 'Enter a hall name';

  @override
  String get deleteHall => 'Delete hall';

  @override
  String deleteHallConfirm(Object name) {
    return 'Delete \"$name\"? All tables in this hall will also be removed.';
  }

  @override
  String get addTable => 'Add table';

  @override
  String get tableName => 'Table name';

  @override
  String get enterTableName => 'Enter a table name';

  @override
  String get deleteTable => 'Delete table';

  @override
  String deleteTableConfirm(Object name) {
    return 'Delete table \"$name\"?';
  }

  @override
  String get maxPeople => 'Seats';

  @override
  String get tableTimeOnly => 'Time only';

  @override
  String get staff => 'Staff';

  @override
  String get addStaff => 'Add staff';

  @override
  String get noStaffYet => 'No staff yet. Add your first team member!';

  @override
  String get username => 'Username';

  @override
  String get enterUsername => 'Enter a username';

  @override
  String get phone => 'Phone';

  @override
  String get enterPhoneNumber => 'Enter phone number as +993 ## ######';

  @override
  String get role => 'Role';

  @override
  String get selectRole => 'Select a role';

  @override
  String get staffRoles => 'Roles';

  @override
  String get staffManyRolesLocked =>
      'This person holds more than one role. The till cannot change it — assignments are edited in the web admin.';

  @override
  String get initialPin => 'Initial PIN';

  @override
  String get enterInitialPin => 'Enter a PIN (4–6 digits)';

  @override
  String get permissions => 'Permissions';

  @override
  String get staffCard => 'Staff member';

  @override
  String get resetPin => 'New PIN';

  @override
  String get resetPinHint => 'Leave empty to keep the current one';

  @override
  String get deleteStaff => 'Delete';

  @override
  String get staffSaved => 'Saved';

  @override
  String deleteStaffConfirm(Object name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String get permissionOverrides => 'Permission overrides';

  @override
  String get permissionDefault => 'Default';

  @override
  String get permissionGrant => 'Grant';

  @override
  String get permissionDeny => 'Deny';

  @override
  String get roleDefaultGranted => 'Role default: granted';

  @override
  String get roleDefaultDenied => 'Role default: denied';

  @override
  String get deactivateStaff => 'Deactivate staff';

  @override
  String deactivateStaffConfirm(Object name) {
    return 'Deactivate \"$name\"? They will not be able to log in.';
  }

  @override
  String get deactivate => 'Deactivate';

  @override
  String get mustChangePin => 'PIN change required';

  @override
  String get roleBranchAdmin => 'Branch admin';

  @override
  String get roleCashier => 'Cashier';

  @override
  String get roleWaiter => 'Waiter';

  @override
  String get roleKitchen => 'Kitchen';

  @override
  String get waiters => 'Waiters';

  @override
  String get assignWaiter => 'Assign waiter';

  @override
  String get noWaitersAssigned => 'No waiters assigned';

  @override
  String get noWaitersAvailable =>
      'No waiters available. Create a waiter in Staff first.';

  @override
  String get assignTables => 'Assign tables';

  @override
  String get noTablesInHall => 'No tables in this hall';

  @override
  String get phoneAlreadyRegistered =>
      'This phone number is already registered. Use a different number or assign the existing user on the backend.';

  @override
  String get noStaffForRole => 'No staff members with this role.';

  @override
  String get shiftOpen => 'Shift open';

  @override
  String get shiftClosed => 'Shift closed';

  @override
  String get openShift => 'Open shift';

  @override
  String get closeShift => 'Close shift';

  @override
  String get openShiftDescription =>
      'Enter the opening cash amount in the register.';

  @override
  String get closeShiftDescription =>
      'Enter the closing cash amount. Unfinished orders must be closed first.';

  @override
  String get openingCash => 'Opening cash';

  @override
  String get closingCash => 'Closing cash';

  @override
  String get shiftNotes => 'Notes (optional)';

  @override
  String get shiftClosedBanner =>
      'Shift is closed. Open a shift to create orders.';

  @override
  String get promotions => 'Promotions';

  @override
  String get newPromotion => 'New promotion';

  @override
  String get editPromotion => 'Edit promotion';

  @override
  String get noPromotions => 'No promotions yet. Tap “New promotion”.';

  @override
  String deletePromotionConfirm(Object name) {
    return 'Delete “$name”? Past orders keep their discount.';
  }

  @override
  String get promoTypePercent => 'Percent (−%)';

  @override
  String get promoTypeFixedOff => 'Fixed discount';

  @override
  String get promoTypeFixedPrice => 'Fixed item price';

  @override
  String get promoTypeBuyGet => 'Buy X get Y';

  @override
  String get promoNameEnField => 'Name (EN) *';

  @override
  String get promoNameRuField => 'Name (RU)';

  @override
  String get promoNameTmField => 'Name (TM)';

  @override
  String get promoTypeField => 'Type';

  @override
  String get promoScopeField => 'Level';

  @override
  String get promoScopeItems => 'Per item';

  @override
  String get promoScopeOrder => 'Whole order';

  @override
  String get promoPercentField => 'Discount percent *';

  @override
  String get promoMaxDiscountField => 'Max discount amount (optional)';

  @override
  String get promoAmountField => 'Discount amount *';

  @override
  String get promoNewPriceField => 'New item price *';

  @override
  String get promoMaxRewardSetsField => 'Max reward sets per order (optional)';

  @override
  String get promoBuyGetHint =>
      'The condition and reward are set by the BUY and GET targets below';

  @override
  String get promoDaysField => 'Days of week (empty = every day)';

  @override
  String promoTimeFromBtn(Object time) {
    return 'From $time';
  }

  @override
  String promoTimeToBtn(Object time) {
    return 'To $time';
  }

  @override
  String get promoResetTime => 'Reset time';

  @override
  String get promoMinOrderField => 'Min order amount';

  @override
  String get promoMaxUsesField => 'Usage limit';

  @override
  String get promoPriorityField => 'Priority';

  @override
  String get promoExclusiveField => 'Exclusive (does not combine)';

  @override
  String get promoActiveField => 'Active';

  @override
  String get promoTargetsBuyGet => 'Targets (BUY = condition, GET = reward)';

  @override
  String get promoAppliesTo => 'Applies to';

  @override
  String get promoAddBtn => 'Add';

  @override
  String get promoRoleField => 'Role';

  @override
  String get promoTargetItemField => 'Item / category';

  @override
  String get promoQtyField => 'Qty';

  @override
  String get promoGetPercentField => 'Discount %';

  @override
  String get promoFreeHint => '100 = free';

  @override
  String get promoEnterNumber => 'Enter a number';

  @override
  String get promoRequiredField => 'Required';

  @override
  String get promoNeedTarget => 'Add at least one target';

  @override
  String get promoOnOrder => 'order';

  @override
  String get promoOnItems => 'items';

  @override
  String get promoOffTag => 'off';

  @override
  String get promoExclusiveTag => 'exclusive';

  @override
  String get promoMaxTag => 'max';

  @override
  String get back => 'Back';

  @override
  String get promoSectionBasics => 'Promotion';

  @override
  String get promoSectionType => 'Discount type';

  @override
  String get promoSectionTargets => 'What it applies to';

  @override
  String get promoSectionTargetsBuyGet => 'Condition and reward';

  @override
  String get promoSectionSchedule => 'When it runs';

  @override
  String get promoSectionAdvanced => 'Advanced';

  @override
  String get promoTypePercentHint => 'Takes a percentage off the price';

  @override
  String get promoTypeFixedOffHint => 'Takes a fixed amount off the price';

  @override
  String get promoTypeFixedPriceHint => 'Sets a new price for the item';

  @override
  String get promoTypeBuyGetHint => 'Buy N items, get another at a discount';

  @override
  String get promoActiveOnHint => 'Applied to new orders right away';

  @override
  String get promoActiveOffHint => 'Saved but never applied';

  @override
  String get promoScopeItemsHint => 'Discount hits the chosen items';

  @override
  String get promoScopeOrderHint => 'Discount hits the order total';

  @override
  String get promoSelectItems => 'Select';

  @override
  String promoSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get promoTargetsEmpty => 'Nothing selected yet';

  @override
  String get promoBuyGroup => 'Customer buys';

  @override
  String get promoGetGroup => 'Customer gets';

  @override
  String get promoTargetMissing => 'no longer in the menu';

  @override
  String get promoTargetMissingHint => 'Remove it or pick a replacement';

  @override
  String get promoResolveMissingTargets =>
      'Some targets are no longer in the menu — remove or replace them';

  @override
  String get promoNeedBuyTarget => 'Add what the customer has to buy';

  @override
  String get promoNeedGetTarget => 'Add what the customer gets';

  @override
  String get promoPickerTitle => 'Select items';

  @override
  String get promoPickerSearch => 'Search by name';

  @override
  String get promoTabCategories => 'Categories';

  @override
  String get promoTabDishes => 'Dishes';

  @override
  String get promoTabCombos => 'Combos';

  @override
  String get promoPickerNothing => 'Nothing found';

  @override
  String get promoPickerDone => 'Done';

  @override
  String get promoPickerClear => 'Clear';

  @override
  String get promoTimeField => 'Time of day (both or neither)';

  @override
  String get promoOvernightHint =>
      'The window crosses midnight — that is allowed';

  @override
  String get promoTimeBothRequired =>
      'Set both the start and the end time, or clear them';

  @override
  String get promoDateRangeField => 'Campaign period';

  @override
  String promoDateFromBtn(Object date) {
    return 'From $date';
  }

  @override
  String promoDateToBtn(Object date) {
    return 'To $date';
  }

  @override
  String get promoResetDates => 'Reset period';

  @override
  String get promoDateRangeInvalid => 'The end date is before the start date';

  @override
  String get promoPriorityHint =>
      'Higher number wins when several promotions match';

  @override
  String get promoExclusiveHint => 'Blocks every other promotion on the order';

  @override
  String get promoSummaryNoValue => 'value not set';

  @override
  String get billPrinted => 'Bill printed';

  @override
  String get hallsAndTables => 'Halls & tables';

  @override
  String get serviceCharge => 'Service charge';

  @override
  String get addOrderService => 'Put a service on the order';

  @override
  String get addOrderServiceHint =>
      'Charges are added to the bill, discounts come off it. A percentage counts from the food after promotions.';

  @override
  String get orderServiceAdd => 'Service';

  @override
  String get serviceCharges => 'Services and discounts';

  @override
  String get serviceChargesHint =>
      'What the branch adds to the bill on top of the food — service, a VIP room, corkage — and what it takes off: “Staff, minus 20%”. Priced as a sum or a percentage. A service marked “applied automatically” lands on every dine-in order; with a hall, only on that hall’s. The rest the cashier adds by hand.';

  @override
  String get noServiceCharges => 'No services yet';

  @override
  String get addServiceCharge => 'Add a service';

  @override
  String get serviceChargeNameField => 'Name';

  @override
  String get serviceChargeNameHint => 'VIP room';

  @override
  String get serviceDirectionCharge => 'Charge';

  @override
  String get serviceDirectionDiscount => 'Discount';

  @override
  String get serviceChargeFixed => 'Amount';

  @override
  String get serviceChargePercentType => 'Per cent';

  @override
  String get serviceChargeAmountField => 'Price';

  @override
  String get serviceChargeHall => 'Hall';

  @override
  String get serviceChargeByHand => 'No hall — by hand';

  @override
  String get serviceChargeNameRequired => 'Name the service';

  @override
  String get serviceChargeAmountInvalid =>
      'Bad price: a percentage cannot be over 100';

  @override
  String get deleteServiceCharge => 'Delete the service';

  @override
  String deleteServiceChargeConfirm(Object name) {
    return 'Delete \"$name\"? Bills that already carry it keep it.';
  }

  @override
  String get bookingFee => 'Table booking fee';

  @override
  String get bookingFeeHint =>
      'Charged once per booking, on top of the order and after any discount — like the delivery fee. The service percentage is not applied to it.';

  @override
  String get bookingFeeField => 'Amount';

  @override
  String get bookingFeeOff => 'Zero — a booking costs nothing.';

  @override
  String get bookingFeeSaved => 'Booking fee saved';

  @override
  String get bookingFeeInvalid => 'Enter an amount of zero or more';

  @override
  String bookingFeeCurrent(Object value) {
    return 'Now: $value m';
  }

  @override
  String get serviceChargeHint =>
      'Added to every bill on top of what was ordered, after any discount.';

  @override
  String get serviceChargePercentField => 'Percent';

  @override
  String get serviceChargeInvalid => 'Enter a number from 0 to 100';

  @override
  String get serviceChargeSaved => 'Service charge saved';

  @override
  String get serviceChargeOff => 'At 0% nothing is added to the bill.';

  @override
  String serviceChargeCurrent(Object percent) {
    return 'Currently in force: $percent%';
  }

  @override
  String serviceChargeExample(Object order, Object charge, Object total) {
    return 'An order of $order is charged $charge service — $total in total';
  }

  @override
  String get subtotal => 'Subtotal';

  @override
  String get discount => 'Discount';

  @override
  String get youSave => 'You save';

  @override
  String promoAddMoreFree(Object count) {
    return 'Add $count more for the reward';
  }

  @override
  String promoSpendMore(Object amount, Object name) {
    return '$amount more and $name';
  }

  @override
  String get serviceChargeTab => 'Service';

  @override
  String get navSectionConsole => 'Console';

  @override
  String get navSubMenu => 'Take an order from the counter';

  @override
  String get navSubOrders => 'Live tickets, payment and refunds';

  @override
  String get navSubSettings => 'Categories, extras and combos';

  @override
  String get navSubPrinters => 'Kitchen stations on the cafe LAN';

  @override
  String get navSubStaff => 'People, roles, halls and tables';

  @override
  String get navSubPromotions => 'Discounts applied at every recalculation';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get signInSubtitle => 'Phone and PIN · offline LAN';

  @override
  String get signInAction => 'Log in';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get pinFourDigits => 'Enter your PIN — 4 to 6 digits.';

  @override
  String get usePasswordInstead => 'Use a password';

  @override
  String get usePinInstead => 'Use a PIN';

  @override
  String get clearEntry => 'Clear';

  @override
  String get deleteDigit => 'Delete digit';

  @override
  String get chooseOptions => 'Choose options';

  @override
  String get combos => 'Combos';

  @override
  String get addCombo => 'Add combo';

  @override
  String get noCombosYet =>
      'No combos yet. Build the first one — dishes at one price.';

  @override
  String get comboSelectDishes => 'Select dishes';

  @override
  String get comboNoDishes => 'No dishes available';

  @override
  String get comboSlots => 'Slots';

  @override
  String get comboAddSlot => 'Add slot';

  @override
  String get comboAddDishes => 'Add dishes';

  @override
  String comboSlotN(int index) {
    return 'Slot $index';
  }

  @override
  String get comboActive => 'Active';

  @override
  String get comboCategories => 'Categories';

  @override
  String get comboNeedsSlot => 'Add at least one slot with a dish';

  @override
  String get menuControlNotConnected =>
      'This section is not wired to the box yet';

  @override
  String get comboLabel => 'Combo';

  @override
  String get offersSection => 'Offers';

  @override
  String dishesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dishes',
      one: '$count dish',
    );
    return '$_temp0';
  }

  @override
  String inCartTimes(int count) {
    return '$count×';
  }

  @override
  String get promoBuy => 'Buy';

  @override
  String get promoGet => 'Get';

  @override
  String get promoFree => 'free';

  @override
  String get searchOrders => 'Number, table, dish, guest';

  @override
  String get salesStats => 'Sales statistics';

  @override
  String get dateRange => 'Date range';

  @override
  String newItemsFromGuest(int count) {
    return '$count new dishes from the guest';
  }

  @override
  String get acceptNewItems => 'Accept and send to the kitchen';

  @override
  String get awaitingAcceptance => 'Waiting to be accepted';

  @override
  String get printerOnline => 'Configured';

  @override
  String get printerNoIp => 'No printer';

  @override
  String get printerDisabled => 'Disabled';

  @override
  String get stationName => 'Station name';

  @override
  String get printerPort => 'Port';

  @override
  String get stationActive => 'Active';

  @override
  String get deliveryAddressLabel => 'Delivery address';

  @override
  String get noTablesConfigured => 'No tables configured';

  @override
  String get chooseTable => 'Select a table';

  @override
  String get refusedDish => 'Refused dish';

  @override
  String get refusedByWaiter => 'The waiter asks to remove it';

  @override
  String get writeOff => 'Take off the bill';

  @override
  String get keepCharge => 'Keep on the bill';

  @override
  String get rejectRequest => 'Turn down';

  @override
  String get cancelledLabel => 'Removed';

  @override
  String get stillCharged => 'Billed';

  @override
  String get reasonLabel => 'Reason';

  @override
  String get cancelReasonGuestChangedMind => 'Changed their mind';

  @override
  String get cancelReasonTooSlow => 'Took too long';

  @override
  String get cancelReasonWrongItem => 'Wrong dish brought';

  @override
  String get cancelReasonQuality => 'Did not like it';

  @override
  String get cancelReasonOutOfStock => 'Ran out of ingredients';

  @override
  String get cancelReasonOther => 'Other';

  @override
  String get editLineSubtitle =>
      'The kitchen already has this — changes go straight there';

  @override
  String get morePortionsAsNewLine =>
      'More portions go on a separate line from the menu';

  @override
  String get comboSlotsEditFromMenu =>
      'Change a combo by refusing it and adding a new line';

  @override
  String get editLine => 'Change';

  @override
  String get comboNotInCatalog =>
      'This combo is not in the catalogue — its contents cannot be changed';

  @override
  String get collapseMenu => 'Collapse the menu';

  @override
  String get tablesTitle => 'Tables';

  @override
  String get searchTable => 'Search table';

  @override
  String get filterBusy => 'Busy';

  @override
  String get filterFree => 'Free';

  @override
  String tablesBusySummary(int busy, int total) {
    return '$busy of $total tables busy';
  }

  @override
  String hallBusySummary(int busy, int total) {
    return '$busy of $total busy';
  }

  @override
  String seatsCount(int count) {
    return '$count seats';
  }

  @override
  String get noWaiterAssigned => 'No waiter';

  @override
  String get tapToOpen => 'Tap to open';

  @override
  String get tableFree => 'Free';

  @override
  String get tableOccupied => 'Busy';

  @override
  String get tableReserved => 'Reserved';

  @override
  String tableReservedAt(String time) {
    return 'Booked $time';
  }

  @override
  String tableReservedSeated(String name) {
    return 'Seated $name';
  }

  @override
  String tableNewOrders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new',
      one: '$count new',
    );
    return '$_temp0';
  }

  @override
  String get noTablesMatch => 'No tables match';

  @override
  String get noTablesMatchHint => 'Clear the search or switch the filter';

  @override
  String get backToTables => 'Tables';

  @override
  String get noOpenTicket => 'no open ticket';

  @override
  String openOrdersDue(int count, String due) {
    return '$count open · $due due';
  }

  @override
  String get noOrdersForTable => 'No orders on this table for this filter';

  @override
  String get searchPhoneOrOrder => 'Phone or order number';

  @override
  String get searchTableOrOrder => 'Table or order number';

  @override
  String assignedWaitersCount(int count) {
    return '$count waiters';
  }

  @override
  String get billRest => 'Bill the rest';

  @override
  String get billAgain => 'Print the bill again';

  @override
  String get billPickerTitle => 'Print a bill';

  @override
  String get billPickerByRounds => 'bills print by round';

  @override
  String get billPickerAllInOne => 'Every round on one bill';

  @override
  String billPickerRound(int round) {
    return 'Round $round';
  }

  @override
  String billPickerRoundsCount(int count) {
    return '$count rounds';
  }

  @override
  String billPickerDishes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dishes',
      one: '$count dish',
    );
    return '$_temp0';
  }

  @override
  String billPickerCancelled(int count) {
    return '$count cancelled';
  }

  @override
  String get billPickerAlreadyPrinted => 'already on a bill';

  @override
  String get billPickerReprint => 'Print it again';

  @override
  String get billPickerTimeOnly =>
      'No dishes on this bill — the paper will carry the game time';

  @override
  String get billPickerNothingPicked => 'Nothing picked';

  @override
  String billPickerService(int percent) {
    return 'Service $percent%';
  }

  @override
  String get billPickerDiscountShare => 'Discount (this round\'s share)';

  @override
  String get billPickerOnTheBill => 'On the bill';

  @override
  String get billPickerPrintAll => 'Print one bill for everything';

  @override
  String billPickerPrintRound(int round) {
    return 'Print the bill for round $round';
  }

  @override
  String billPickerPrintRounds(int count) {
    return 'Print a bill · $count rounds';
  }

  @override
  String billPickerAlready(int count) {
    return '$count already billed';
  }

  @override
  String get ingredientsHint => 'Ingredients (comma separated)';

  @override
  String get prepTimeHint => 'Prep time';

  @override
  String get minutesShort => 'min';

  @override
  String get cancelRequestBannerTitle => 'A dish refusal is waiting';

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
      other: 'Combo · $count dishes',
      one: 'Combo · $count dish',
    );
    return '$_temp0';
  }

  @override
  String comboSlotIncluded(int index, int total) {
    return '$index of $total · included';
  }

  @override
  String comboSlotChoice(int index, int total, String slot) {
    return '$index of $total · $slot to choose';
  }

  @override
  String get comboSwap => 'Change';

  @override
  String comboPrice(String price) {
    return 'Combo $price';
  }

  @override
  String comboPriceWithExtras(String price, String extras) {
    return 'Combo $price + extras $extras';
  }

  @override
  String comboSaving(String amount) {
    return 'you save $amount';
  }

  @override
  String get addToCartShort => 'Add';

  @override
  String get addPortion => 'Add portion';

  @override
  String get portionNameHint => 'Small / 30 cm';

  @override
  String get portionDeltaHint => 'Adds to the price';

  @override
  String get portionLabel => 'Portion';

  @override
  String get portionRequired => 'Choose a portion';

  @override
  String get addOnsLabel => 'Add-ons';

  @override
  String get basketEmpty => 'Basket is empty';

  @override
  String get orderDetails => 'Order details';

  @override
  String get orderDetailsUntouched => 'Dine in · no comment';

  @override
  String get listJoinAnd => 'and';

  @override
  String orderDetailsMissing(String what) {
    return 'Please add $what';
  }

  @override
  String get change => 'Change';

  @override
  String get servingMethod => 'Serving';

  @override
  String get fieldPhone => 'phone';

  @override
  String get fieldAddress => 'address';

  @override
  String get done => 'Done';

  @override
  String orderNumberSent(int number) {
    return 'Order № $number sent';
  }

  @override
  String get fieldTable => 'table';

  @override
  String get writeOffOpen => 'Close without paying';

  @override
  String writeOffExplain(String amount) {
    return '$amount will not be collected. It is recorded against this order, with your name on it.';
  }

  @override
  String get writeOffReason => 'Why';

  @override
  String get writeOffReasonHint => 'e.g. the manager ate on the house';

  @override
  String writeOffConfirm(String amount) {
    return 'Write off $amount and close';
  }

  @override
  String get moneyDialogTitle => 'Money on this bill';

  @override
  String get moneyDialogHowMuch => 'How it adds up';

  @override
  String get moneyDialogHowPaid => 'How it was paid';

  @override
  String get moneyDialogNothingPaid => 'Nothing has been taken yet';

  @override
  String get moneyDialogWrittenOff => 'Written off';

  @override
  String get moneyDialogOpen => 'Details';

  @override
  String roundLabel(int number) {
    return 'ROUND $number';
  }

  @override
  String get paymentReceived => 'Amount received';

  @override
  String get paymentReceivedHintCash =>
      'More than owed — we work out the change';

  @override
  String get paymentReceivedHintCard => 'No more than the remainder';

  @override
  String get paymentCardTooBig => 'A card cannot be charged more than is owed';

  @override
  String get paymentApplied => 'Goes to the bill';

  @override
  String get paymentTitle => 'Payment';

  @override
  String get paymentCash => 'Cash';

  @override
  String get paymentCard => 'Card';

  @override
  String get paymentTotal => 'Total';

  @override
  String get paymentPaid => 'Paid';

  @override
  String get paymentDue => 'Due';

  @override
  String get paymentChange => 'Change';

  @override
  String get paymentCardLastFour => 'Last 4 digits';

  @override
  String paymentTake(String amount) {
    return 'Take $amount';
  }

  @override
  String get paymentHalf => 'Half';

  @override
  String get paymentAll => 'All';

  @override
  String get statusServed => 'Served';

  @override
  String get stoplisted => 'Out of stock';

  @override
  String get printerRoleLabel => 'Role';

  @override
  String get printerRoleKitchen => 'Kitchen station';

  @override
  String get printerRoleReceipt => 'Receipt printer';

  @override
  String get receiptPrinter => 'Receipt printer';

  @override
  String get oneReceiptPerBranch =>
      'One receipt printer per branch — saving replaces the current one.';

  @override
  String get deleteReceiptPrinter => 'Remove the receipt printer';

  @override
  String get deleteReceiptPrinterConfirm =>
      'Receipts will stop printing until another is set. Remove it?';

  @override
  String get pleaseEnterPrinterIp => 'Enter the printer IP address';

  @override
  String get invalidIpAddress => 'Enter a valid IPv4 address';

  @override
  String get invalidPort => 'Port must be between 1 and 65535';

  @override
  String deleteStationDetach(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dishes route here and will be left without a printer.',
      one: '$count dish routes here and will be left without a printer.',
    );
    return '$_temp0';
  }

  @override
  String get kitchenStation => 'Kitchen station';

  @override
  String get kitchenStationHint => 'Where this dish\'s ticket prints';

  @override
  String get noKitchenStation => 'Not routed';

  @override
  String get noStationsConfigured => 'No stations yet — add one under Printers';

  @override
  String stationDishesNotPrinting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dishes route here and are not printing',
      one: '$count dish routes here and is not printing',
    );
    return '$_temp0';
  }

  @override
  String get testPrinter => 'Test';

  @override
  String get printerReady => 'Ready';

  @override
  String get printerPaperLow => 'Paper low';

  @override
  String get printerFaultPaperOut => 'Out of paper';

  @override
  String get printerFaultCoverOpen => 'Cover open';

  @override
  String get printerFaultOffline => 'Offline';

  @override
  String get printerFaultUnreachable => 'Not answering';

  @override
  String get printerStatusUnknown => 'Answered, but reports no status';

  @override
  String get pleaseSelectStation => 'Choose where this dish is made';

  @override
  String get kitchenStationRequired => 'Every dish prints somewhere';

  @override
  String get stationHasDishes => 'Move its dishes to another station first';

  @override
  String get ticketDestination => 'Tickets go to';

  @override
  String get ticketModePrinter => 'Printer';

  @override
  String get ticketModeScreen => 'Screen';

  @override
  String get ticketModeBoth => 'Both';

  @override
  String get stationOnScreen => 'On screen';

  @override
  String get joinTables => 'Join tables';

  @override
  String get joinedTables => 'Joined tables';

  @override
  String joinTablesHint(String name) {
    return 'Tables in this hall. An open bill at a joined table moves to $name as a separate bill.';
  }

  @override
  String get noFreeTablesToJoin => 'No free tables left in this hall';

  @override
  String get splitTables => 'Split them apart';

  @override
  String get joinAction => 'Join';

  @override
  String get moveOrder => 'Move to another table';

  @override
  String get moveOrderHint =>
      'Free tables. The order keeps its number and everything on it.';

  @override
  String get noFreeTablesToMove => 'No free tables right now';

  @override
  String get moveAction => 'Move';

  @override
  String orderMoved(String name) {
    return 'Order moved to $name';
  }

  @override
  String get orderTypeStaff => 'Staff';

  @override
  String get staffForWhom => 'For whom (optional)';

  @override
  String get moveOrderAnywhereHint =>
      'Any table: at a busy one the order becomes a separate bill. Or take it off the tables.';

  @override
  String get moveTableBusy => 'busy — a separate bill';

  @override
  String get moveWithoutTable => 'Without a table';

  @override
  String orderMovedToKind(String kind) {
    return 'Order moved: $kind';
  }

  @override
  String get moveNeedsAddress => 'A delivery needs an address';

  @override
  String get moveIntoOrder => 'Into another order';

  @override
  String get moveIntoOrderHint =>
      'The dishes go into the chosen order and this one is cancelled empty. The address, courier and delivery stay the chosen order\'s.';

  @override
  String get moveIntoOrderNone => 'No other open orders of this kind';

  @override
  String orderMergedInto(String number) {
    return 'Order merged into #$number';
  }

  @override
  String get mergeNeedsNewerBox =>
      'The box cannot merge orders yet — update the box';

  @override
  String get noLiveOrders => 'No open orders';

  @override
  String get reservations => 'Bookings';

  @override
  String reservationsSummary(int count) {
    return '$count today';
  }

  @override
  String get bookingNew => 'New booking';

  @override
  String get bookingConfirm => 'Confirm';

  @override
  String get bookingDecline => 'Decline';

  @override
  String get bookingSeat => 'Seat them';

  @override
  String get bookingNoShow => 'No show';

  @override
  String get bookingAssignTable => 'Give it a table';

  @override
  String get bookingChangeTable => 'Change table';

  @override
  String get receiptLogoTitle => 'Logo on the bill';

  @override
  String get receiptLogoSubtitle => 'Printed at the top of the guest receipt';

  @override
  String get receiptLogoNone => 'No logo on the bill';

  @override
  String get receiptLogoHint =>
      'A PNG, flat black on white. The printer has no grey: pale colours and thin lines disappear.';

  @override
  String get receiptLogoChoose => 'Choose a file';

  @override
  String get receiptLogoReplace => 'Replace';

  @override
  String get receiptLogoRemove => 'Remove';

  @override
  String receiptLogoSize(int width, int height) {
    return '$width×$height dots on paper';
  }

  @override
  String get loginOtherTenant => 'Hand this till to another branch';

  @override
  String get setupCancel => 'Leave it as it is';

  @override
  String get setupHandoverTitle => 'Hand this till to another branch';

  @override
  String get setupHandoverSubtitle =>
      'This till already belongs to a branch. Signing in with a different owner account erases it and pulls their branch instead.';

  @override
  String get setupTitle => 'Set up this till';

  @override
  String get setupSubtitle =>
      'This box does not belong to a branch yet. Sign in with the owner account to bind it.';

  @override
  String get setupWipeWarning =>
      'Binding erases everything on this box and pulls the branch fresh from the server. Orders and payments not yet sent to the server are lost for good. Do not do this on a till that is working a shift.';

  @override
  String get setupWipeConfirm =>
      'I understand this box will be wiped and unsent orders lost';

  @override
  String get setupOwnerLogin => 'Owner phone';

  @override
  String get setupOwnerPassword => 'Password';

  @override
  String get setupBind => 'Bind to a branch';

  @override
  String get setupWorking =>
      'Wiping the box and pulling the branch. This can take a few minutes.';

  @override
  String get setupWrongCredentials =>
      'The server did not accept that phone or password';

  @override
  String get setupFailed => 'Could not bind this box';

  @override
  String get setupNeedsManager =>
      'Sign in as the owner or a manager, then open System settings → Printers.';

  @override
  String get loginHandoverInSettings =>
      'To hand this till to another branch, sign in as the owner or a manager and open System settings → Printers.';

  @override
  String get setupNeedsLoginTitle => 'Your session has ended';

  @override
  String get setupNeedsManagerTitle => 'Only a manager can hand this till over';

  @override
  String get setupNeedsLogin => 'Sign in again and repeat the handover.';

  @override
  String setupUnsentCount(int count) {
    return 'Not yet sent to the server, records: $count';
  }

  @override
  String get loginTillStopped => 'This till is not syncing with the server';

  @override
  String get setupPickBranch => 'Which branch is this till?';

  @override
  String get setupPickBranchHint =>
      'This account runs several. The one you pick is the one this box will hold.';

  @override
  String get setupBackToOwner => 'Sign in as someone else';

  @override
  String setupBound(String branch) {
    return 'Bound to $branch';
  }

  @override
  String get setupBoundHint =>
      'The data is being pulled. Staff can sign in now.';

  @override
  String get setupContinue => 'Go to sign in';

  @override
  String get bookingOverrideTitle => 'Seated at a booked table';

  @override
  String bookingOverrideBody(String table, String name, String time) {
    return '$table was held for $name at $time';
  }

  @override
  String bookingOverrideBy(String who) {
    return 'Seated by $who';
  }

  @override
  String get bookingPreorder => 'Ordered ahead';

  @override
  String bookingPreorderWaiting(String time) {
    return 'The kitchen is told at $time';
  }

  @override
  String bookingPreorderCooking(String time) {
    return 'With the kitchen since $time';
  }

  @override
  String get bookingPreorderHeld => 'Waiting for its hour';

  @override
  String get bookingPreorderCancelled => 'Called off';

  @override
  String get bookingNoTable => 'no table yet';

  @override
  String bookingGuests(int count) {
    return '$count guests';
  }

  @override
  String get bookingsNoTable => 'No table yet';

  @override
  String bookingsOnTable(int count, Object at) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$at · $count bookings',
      one: '$at · one booking',
    );
    return '$_temp0';
  }

  @override
  String get bookingsEmpty => 'Nothing booked yet';

  @override
  String bookingArrived(String name) {
    return 'New booking: $name';
  }

  @override
  String get bookingStatusPending => 'Not answered';

  @override
  String get bookingStatusConfirmed => 'Confirmed';

  @override
  String get bookingStatusSeated => 'Seated';

  @override
  String get bookingStatusCompleted => 'Done';

  @override
  String get bookingStatusCancelled => 'Cancelled';

  @override
  String get bookingStatusNoShow => 'Nobody came';

  @override
  String get bookingGuestName => 'Guest';

  @override
  String get bookingPhone => 'Phone';

  @override
  String get bookingWhen => 'When';

  @override
  String get bookingGuestsCount => 'Guests';

  @override
  String get bookingUntil => 'Until';

  @override
  String get bookingUntilAny => 'As long as they like';

  @override
  String bookingFreeFrom(String at) {
    return 'Table free from $at';
  }

  @override
  String get bookingClearEnd => 'Clear the time';

  @override
  String bookingLastsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String bookingLastsMinutes(int count) {
    return '$count min';
  }

  @override
  String get bookingTooLong => 'No longer than 12 hours';

  @override
  String get bookingNotes => 'Notes';

  @override
  String get orderStatusPending => 'New';

  @override
  String orderSettledAt(String when) {
    return 'closed $when';
  }

  @override
  String orderWaiting(String age) {
    return 'waiting $age';
  }

  @override
  String ageMinutes(int m) {
    return '$m min';
  }

  @override
  String ageHours(int h, int m) {
    return '$h h $m min';
  }

  @override
  String ageDays(int d, int h) {
    return '$d d $h h';
  }

  @override
  String get orderStatusAwaitingAcceptance => 'Waiting to be accepted';

  @override
  String get orderStatusAccepted => 'Accepted';

  @override
  String get orderStatusCooking => 'Cooking';

  @override
  String get orderStatusReady => 'Ready';

  @override
  String get orderStatusServed => 'Served';

  @override
  String get orderStatusOutForDelivery => 'On the way';

  @override
  String get orderStatusDelivered => 'Delivered';

  @override
  String get handOverOrder => 'Hand over';

  @override
  String get orderHandedOver => 'Handed over';

  @override
  String get orderStatusClosed => 'Completed';

  @override
  String get orderStatusCancelled => 'Cancelled';

  @override
  String get dishNote => 'Note for the kitchen';

  @override
  String get dishNoteHint => 'no onions, well done…';

  @override
  String get summary => 'Summary';

  @override
  String get navSubSummary => 'How the day is going';

  @override
  String get periodToday => 'Today';

  @override
  String get periodWeek => 'Week';

  @override
  String get periodMonth => 'Month';

  @override
  String get periodAll => 'All time';

  @override
  String get reportTurnover => 'Takings';

  @override
  String get reportRefresh => 'Refresh';

  @override
  String get reportPrint => 'Print';

  @override
  String get reportPrintNothing =>
      'The report has not loaded yet — nothing to print';

  @override
  String get reportOrders => 'Orders';

  @override
  String get reportAverageCheck => 'Average bill';

  @override
  String get reportServiceCharge => 'Service charge';

  @override
  String get reportDiscounts => 'Discounts';

  @override
  String get reportWriteOff => 'Written off';

  @override
  String get reportCancelled => 'Cancelled orders';

  @override
  String get reportByHour => 'When the room fills up';

  @override
  String get reportGroupHours => 'By hour';

  @override
  String get reportGroupWeekdays => 'By weekday';

  @override
  String get weekdayMonShort => 'Mon';

  @override
  String get weekdayTueShort => 'Tue';

  @override
  String get weekdayWedShort => 'Wed';

  @override
  String get weekdayThuShort => 'Thu';

  @override
  String get weekdayFriShort => 'Fri';

  @override
  String get weekdaySatShort => 'Sat';

  @override
  String get weekdaySunShort => 'Sun';

  @override
  String get reportTopDishes => 'What sells';

  @override
  String get reportKitchen => 'Kitchen';

  @override
  String get reportCookTime => 'Time to ready';

  @override
  String get reportForgottenTickets => 'Left on the screen';

  @override
  String get reportForgottenHint =>
      'Dishes marked ready more than 2 hours after they were sent to the kitchen. Not counted in the time above.';

  @override
  String get reportCooked => 'Dishes put up';

  @override
  String get reportRefusals => 'Refused by the kitchen';

  @override
  String get reportNoScreenKitchen =>
      'No kitchen screen has answered in this period';

  @override
  String get reportNothingYet => 'Nothing has been settled in this period yet';

  @override
  String reportMinutes(int count) {
    return '$count min';
  }

  @override
  String reportPieces(int count) {
    return '$count pcs';
  }

  @override
  String get printerLanguage => 'Prints in';

  @override
  String deliveryOrdersSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders in progress',
      one: '$count order in progress',
      zero: 'no orders in progress',
    );
    return '$_temp0';
  }

  @override
  String get noDeliveryOrders => 'No delivery orders yet';

  @override
  String get menuEmptyHint =>
      'The catalog on this server has no active categories with dishes';

  @override
  String get needsSettingsRight =>
      'Only a manager can change the receipt printer';

  @override
  String get newOrder => 'New order';

  @override
  String get newOrderClearsBasketTitle => 'Start a new order?';

  @override
  String newOrderClearsBasket(int count, String type) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '$count line',
    );
    return 'The basket still holds $_temp0 for another order — $type. Starting a new one empties it.';
  }

  @override
  String get newOrderStart => 'Start a new one';

  @override
  String newOrderBannerTitle(String number) {
    return 'New order #$number';
  }

  @override
  String newOrderBannerBody(String where) {
    return 'Arrived at $where';
  }

  @override
  String get couriers => 'Couriers';

  @override
  String get courierPhone => 'Phone';

  @override
  String get courierName => 'Name';

  @override
  String get courierVehicle => 'Vehicle';

  @override
  String get vehicleBike => 'Bike';

  @override
  String get vehicleCar => 'Car';

  @override
  String get vehicleOnFoot => 'On foot';

  @override
  String get noCouriersYet => 'No couriers yet. Add the first one!';

  @override
  String get courierFree => 'Free';

  @override
  String get waitingForCourier => 'Waiting for a courier';

  @override
  String get assignCourier => 'Assign';

  @override
  String get pickCourier => 'Who takes it';

  @override
  String get statusPickedUp => 'On the way';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get statusFailed => 'Not delivered';

  @override
  String get reassignCourier => 'Hand to someone else';

  @override
  String get couriersInStaff => 'Couriers';

  @override
  String get pickCourierNote =>
      'The courier gets a notification and accepts or declines';

  @override
  String get courierOffline => 'Offline';

  @override
  String get courierBusy => 'On a run';

  @override
  String get statusPendingAcceptance => 'Waiting for their answer';

  @override
  String get statusAccepted => 'Accepted';

  @override
  String get statusRejected => 'Declined';

  @override
  String get statusOnTheRoad => 'On the road';

  @override
  String get unassignCourier => 'Take off the order';

  @override
  String get addCourier => 'Add courier';

  @override
  String get addCourierNote =>
      'A password, not a PIN — the courier signs in to their own app with it';

  @override
  String get courierPassword => 'Password';

  @override
  String get courierPasswordTooShort =>
      'The password needs at least four characters';

  @override
  String get standCourierDown => 'Stand down';

  @override
  String standCourierDownConfirm(Object name) {
    return 'Take $name off the roster? Their finished runs stay on record.';
  }

  @override
  String get courierStoodDown => 'Off the line';

  @override
  String get bringCourierBack => 'Put back on';

  @override
  String get receiptDesign => 'Receipt design';

  @override
  String get receiptDesignSub =>
      'The words around the order, as the printer will set them';

  @override
  String get receiptSlogan => 'Slogan';

  @override
  String get receiptSloganHint => 'Fresh every morning';

  @override
  String get receiptAddressField => 'Address';

  @override
  String get receiptAddressHint => 'Garassyzlyk 12, Ashgabat';

  @override
  String get receiptPhoneField => 'Phone';

  @override
  String get receiptFooterField => 'Last words';

  @override
  String get receiptFooterHint => 'Thank you — see you soon';

  @override
  String get receiptSizeNormal => 'Normal';

  @override
  String get receiptSizeTall => 'Tall';

  @override
  String get receiptSizeBig => 'Large';

  @override
  String get receiptShowLogo => 'Print the logo';

  @override
  String get receiptShowQr => 'Print the QR';

  @override
  String get receiptPreview => 'On paper';

  @override
  String get receiptPreviewQr => 'QR code';

  @override
  String receiptFontNote(int width) {
    return 'A thermal printer prints with its own font, $width characters to the line. Size, bold and centring are all it can be told.';
  }

  @override
  String get receiptSaved => 'Receipt design saved';

  @override
  String get receiptTapHint =>
      'On the left, what prints; on the right, how it lands on paper';

  @override
  String get receiptSectionTop => 'Top';

  @override
  String get receiptSectionTopSub => 'Everything printed above the order';

  @override
  String get receiptSectionTable => 'The table';

  @override
  String get receiptSectionTableSub =>
      'The dishes and the figures, inside the frame';

  @override
  String get receiptSectionBottom => 'Bottom';

  @override
  String get receiptSectionBottomSub => 'Everything printed below the figures';

  @override
  String get receiptSameWords =>
      'The same words as above — they change together';

  @override
  String get receiptPrintHere => 'Print here';

  @override
  String get receiptNotPrinted => 'not printed';

  @override
  String get receiptStyleBoldShort => 'bold';

  @override
  String get receiptStyleBold => 'Bold';

  @override
  String get receiptStyleSize => 'Size';

  @override
  String get receiptStyleFramedNote =>
      'This block sits inside the table frame. A bigger face is twice as wide and the columns stop lining up, so only the weight changes here.';

  @override
  String get receiptStyleReset => 'Back to default';

  @override
  String get receiptBlockName => 'Cafe name';

  @override
  String get receiptBlockSlogan => 'Slogan';

  @override
  String get receiptBlockAddress => 'Address';

  @override
  String get receiptBlockPhone => 'Phone';

  @override
  String get receiptBlockOrder => 'Order number and table';

  @override
  String get receiptBlockStamp => 'Date and time';

  @override
  String get receiptBlockTableHeader => 'Table header';

  @override
  String get receiptBlockItems => 'Order lines';

  @override
  String get receiptBlockSummary => 'Subtotals';

  @override
  String get receiptBlockTotal => 'Total';

  @override
  String get receiptBlockQrCaption => 'QR caption';

  @override
  String get receiptBlockFooter => 'The last words';

  @override
  String get deliveryTab => 'Delivery';

  @override
  String get orderingTab => 'Taking orders';

  @override
  String get openingHoursTab => 'Opening hours';

  @override
  String get deliveryHint =>
      'Every delivery order is charged this. It used to be typed in by hand, so the same trip cost different amounts.';

  @override
  String get deliveryFeeField => 'Delivery fee';

  @override
  String get minOrderField => 'Smallest order';

  @override
  String get freeDeliveryFromField => 'Free from';

  @override
  String get freeDeliveryOff => 'Never free';

  @override
  String get freeDeliveryHint =>
      'Empty means delivery is never free. Zero would make it free for everyone.';

  @override
  String get deliveryEtaField => 'Delivery time, min';

  @override
  String get deliveryEtaFrom => 'from';

  @override
  String get deliveryEtaTo => 'to';

  @override
  String get deliveryRadiusField => 'Delivery radius, km';

  @override
  String get courierFeeField => 'Courier fee';

  @override
  String get orderingChannels => 'Which orders we take';

  @override
  String get orderingChannelsHint =>
      'These switches are about the guest — the tablets and the site. The till takes an order either way.';

  @override
  String get channelDineIn => 'At the table';

  @override
  String get channelDelivery => 'Delivery';

  @override
  String get channelTakeaway => 'Takeaway';

  @override
  String get pauseOrders => 'Pause new orders';

  @override
  String get pauseOrdersHint =>
      'The pause lifts itself; nobody has to remember to turn ordering back on.';

  @override
  String pauseForMinutes(int minutes) {
    return 'For $minutes min';
  }

  @override
  String pausedUntil(String time) {
    return 'Orders paused until $time';
  }

  @override
  String get resumeOrders => 'Resume orders';

  @override
  String get bookingRules => 'Booking rules';

  @override
  String get acceptsReservationsLabel => 'Take bookings';

  @override
  String get allowsPreorderLabel => 'Allow preorder';

  @override
  String get guestOnlySetting => 'Applies on the guest side';

  @override
  String get bookingSlotLabel => 'Slot step';

  @override
  String get bookingHorizonLabel => 'Booked ahead, days';

  @override
  String get tableHoldLabel => 'Hold the table, min';

  @override
  String get lastSeatingLabel => 'Last seating, min before closing';

  @override
  String get hoursHint =>
      'A day may hold several ranges — a lunch break, say. A range that closes before it opens runs past midnight.';

  @override
  String hoursOpenNow(String time) {
    return 'Open now, until $time';
  }

  @override
  String hoursClosedNow(String time) {
    return 'Closed now, opens at $time';
  }

  @override
  String get hoursNotSet => 'No hours set — the branch counts as open';

  @override
  String get hoursClosedDay => 'Closed';

  @override
  String get hoursAddRange => 'Another range';

  @override
  String get hoursSaved => 'Opening hours saved';

  @override
  String get settingsSavedToast => 'Settings saved';

  @override
  String get specialDays => 'Special dates';

  @override
  String get specialDaysHint =>
      'Holidays and short days. They replace the weekly pattern on their own date.';

  @override
  String get specialDayAdd => 'Add a date';

  @override
  String get specialDayClosed => 'Closed all day';

  @override
  String get specialDayNote => 'Note';

  @override
  String get weekdaySun => 'Sunday';

  @override
  String get weekdayMon => 'Monday';

  @override
  String get weekdayTue => 'Tuesday';

  @override
  String get weekdayWed => 'Wednesday';

  @override
  String get weekdayThu => 'Thursday';

  @override
  String get weekdayFri => 'Friday';

  @override
  String get weekdaySat => 'Saturday';

  @override
  String get syncOnline => 'In sync';

  @override
  String get syncOffline => 'No link to the server';

  @override
  String syncPending(int count) {
    return '$count waiting to send';
  }

  @override
  String get syncUnknown => 'Link not checked yet';

  @override
  String get syncOffNote => 'Syncing is switched off';

  @override
  String courierPaidAction(String amount) {
    return 'Courier paid $amount';
  }

  @override
  String courierWillCollect(String amount) {
    return 'Collects $amount from the guest';
  }

  @override
  String courierWillPayOnPickup(String amount) {
    return 'Courier pays $amount on pickup';
  }

  @override
  String get courierPaysCafe => 'Courier pays the cafe';

  @override
  String courierPaidConfirmTitle(String amount) {
    return 'Take $amount from the courier?';
  }

  @override
  String courierPaidConfirmBody(String courier, String guestAmount) {
    return 'Cash, into this shift. $courier collects $guestAmount from the guest.';
  }

  @override
  String get stageCourierToPay => 'Ready · courier to pay';

  @override
  String get stageTakenUnpaid => 'Taken unpaid';

  @override
  String stageTakenUnpaidOwes(String courier, String amount) {
    return '$courier owes $amount';
  }

  @override
  String get stagePaidOnTheWay => 'Paid by courier · on the way';

  @override
  String get stagePaidWaiting => 'Paid by courier';

  @override
  String stagePaidWaitingSub(String amount) {
    return '$amount · waiting for the food';
  }

  @override
  String stageOnTheWayFor(String amount, int minutes) {
    return '$amount · on the way $minutes min';
  }

  @override
  String get stagePaidOnline => 'Paid online';

  @override
  String stageNotDelivered(String reason) {
    return 'Not delivered · $reason';
  }

  @override
  String get failReasonNoAnswer => 'No answer';

  @override
  String get failReasonWrongAddress => 'Wrong address';

  @override
  String get failReasonRefused => 'Guest refused';

  @override
  String get failReasonOther => 'Other';

  @override
  String deliveredSummary(String courier, String amount, String time) {
    return '$courier · paid $amount · delivered $time';
  }

  @override
  String deliveredAtTime(String time) {
    return 'Delivered $time';
  }

  @override
  String get foodReturned => 'Food is back';

  @override
  String foodReturnedCaption(String amount) {
    return 'Give the courier $amount back; the order is cancelled';
  }

  @override
  String get foodReturnedCaptionNoMoney =>
      'The courier paid nothing — just cancel the order';

  @override
  String get waitingForFoodBack =>
      'Wait until the courier brings the food back';

  @override
  String foodReturnedConfirmTitle(String amount) {
    return 'Give $amount back to the courier?';
  }

  @override
  String get foodReturnedConfirmBody =>
      'Only once the food is back at the counter. The cash comes out of this shift and the order is cancelled.';

  @override
  String get foodReturnedConfirmBodyNoMoney =>
      'Only once the food is back at the counter. The order is cancelled.';

  @override
  String giveBack(String amount) {
    return 'Give back $amount';
  }

  @override
  String reassignRefundBody(String amount, String courier) {
    return 'Give $amount back to $courier? The new courier pays on pickup.';
  }

  @override
  String get paidByCourierRow => 'Paid by courier';

  @override
  String get courierKeepsFeeRow => 'Delivery, collected by courier';

  @override
  String get otherPayment => 'Other payment';

  @override
  String get moneyNotSaved =>
      'Didn\'t go through, no money recorded. Try again.';

  @override
  String get courierLoadFailed => 'Couldn\'t load the courier';

  @override
  String get deliveryFilterFailed => 'Not delivered';

  @override
  String get deliveryFilterDelivered => 'Delivered';

  @override
  String get deliveryFilterCourierPaid => 'Paid by courier';

  @override
  String get noDeliveriesCourierPaid => 'No orders paid by a courier';

  @override
  String courierPaidListSummary(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders for $amount',
      one: '$count order for $amount',
    );
    return '$_temp0';
  }

  @override
  String get closeAllOrders => 'Close all orders';

  @override
  String closeAllConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Close $count orders?',
      one: 'Close $count order?',
    );
    return '$_temp0';
  }

  @override
  String closeAllConfirmBody(String amount) {
    return 'The couriers have already paid $amount. Every order goes delivered and closes; no new payment is taken.';
  }

  @override
  String closeAllResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders closed',
      one: '$count order closed',
      zero: 'Nothing was closed',
    );
    return '$_temp0';
  }

  @override
  String closeAllFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count could not be closed:',
      one: '$count could not be closed:',
    );
    return '$_temp0';
  }

  @override
  String get noDeliveriesLive => 'No deliveries in progress';

  @override
  String get noDeliveriesFailed => 'Every delivery is on track';

  @override
  String get needsPaymentRight => 'Needs the right to take payments';

  @override
  String get cancelOrderAction => 'Cancel the order';

  @override
  String get needsAssignRight => 'Needs the right to assign couriers';

  @override
  String get stageDeliveredAwaitingCard => 'Delivered · awaiting card payment';

  @override
  String get cardPaymentReceivedAction => 'Card payment received';

  @override
  String cardPaymentConfirmTitle(String amount) {
    return 'Take $amount by card?';
  }

  @override
  String get cardPaymentConfirmBody =>
      'The guest paid by card at the door. The order closes.';

  @override
  String cardPaymentAmountCaption(String amount) {
    return '$amount — the whole order';
  }

  @override
  String get stockTab => 'Stock';

  @override
  String get navSubStock => 'Batches and what is on hand';

  @override
  String get stockOnHand => 'On hand';

  @override
  String get productionTitle => 'Record a batch';

  @override
  String get productionBatches => 'Batches';

  @override
  String get productionOutput => 'Came out';

  @override
  String get productionOutputHint => 'Weighed it? Correct the number';

  @override
  String get productionOutputRequired => 'Say how much came out';

  @override
  String get productionWillTake => 'This takes off the shelf';

  @override
  String get productionSave => 'Done';

  @override
  String productionSaved(String name) {
    return '$name: written down';
  }

  @override
  String get productionNothingToMake => 'Nothing to make yet';

  @override
  String get productionNothingToMakeHint =>
      'A broth, a marinade, a dough — give one a recipe in the admin and it appears here';

  @override
  String get productionLoadFailed => 'Could not load what the kitchen can make';

  @override
  String get unitG => 'g';

  @override
  String get unitMl => 'ml';

  @override
  String get unitPcs => 'pcs';

  @override
  String get receivingTitle => 'Goods in';

  @override
  String get receivingSubtitle => 'What came from the supplier';

  @override
  String get receivingNumber => 'Invoice number';

  @override
  String get receivingNumberHint => 'As written on the paper';

  @override
  String get receivingSupplier => 'Supplier';

  @override
  String get receivingSearch => 'Find a product';

  @override
  String get receivingPrintNote => 'Print the note';

  @override
  String get receivingQty => 'How many';

  @override
  String get receivingPrice => 'Price each';

  @override
  String get receivingLineTotal => 'Line total';

  @override
  String get receivingTotal => 'Invoice total';

  @override
  String get receivingPost => 'Take it in';

  @override
  String get receivingNothingTyped => 'Put a quantity against what came';

  @override
  String get receivingNoProducts => 'No product by that name';

  @override
  String get receivingDone => 'Taken in';

  @override
  String get receivingInStock => 'In stock';

  @override
  String get receivingLastPrice => 'Last price';

  @override
  String get receivingUseLastPrice => 'Use it';

  @override
  String get countTitle => 'Stocktake';

  @override
  String get countSubtitle => 'What is actually on the shelf';

  @override
  String get countPlace => 'Where';

  @override
  String get countPrintSheet => 'Print the sheet';

  @override
  String get countPrintWithExpected => 'Print the expected quantities';

  @override
  String get countPrintCategories => 'Categories to print';

  @override
  String get countWholeBranch => 'Everywhere';

  @override
  String get countExpected => 'Books say';

  @override
  String get countFound => 'Found';

  @override
  String get countDifferences => 'Lines that differ';

  @override
  String get countPost => 'Post the count';

  @override
  String get countNothingTyped => 'Write down what you counted';

  @override
  String countReasonNeeded(String product) {
    return 'Say why $product differs';
  }

  @override
  String get countReasonMisposted => 'Typed in wrong';

  @override
  String get countReasonShrinkage => 'Dried out';

  @override
  String get countOpen => 'Stocktake';

  @override
  String get countDone => 'Count posted';

  @override
  String get stockBalances => 'On hand';

  @override
  String get stockSemiFinished => 'Batches';

  @override
  String get stockValue => 'Worth';

  @override
  String get stockLow => 'Running low';

  @override
  String stockBelowZero(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count products are in the minus — batches nobody recorded?',
      one: '$count product is in the minus — a batch nobody recorded?',
    );
    return '$_temp0';
  }

  @override
  String get stockShowThem => 'Show them';

  @override
  String get stockShowAll => 'Show all';

  @override
  String get stockNothingHeld => 'Nothing is held yet';

  @override
  String get stockNothingHeldHint => 'Take a delivery in and it appears here';

  @override
  String get stockWriteOffTitle => 'Write off';

  @override
  String get stockWriteOffSubtitle => 'Gone, and nobody sold it';

  @override
  String get stockWriteOffReason => 'Why';

  @override
  String get stockWriteOffNote => 'Note';

  @override
  String get stockWriteOffNoteHint => 'What happened, in a few words';

  @override
  String get stockWriteOffPost => 'Write it off';

  @override
  String get stockWrittenOff => 'Written off';

  @override
  String get stockTransferTitle => 'Move it';

  @override
  String get stockTransferSubtitle => 'Same branch, another place';

  @override
  String get stockTransferFrom => 'From';

  @override
  String get stockTransferTo => 'To';

  @override
  String get stockTransferPost => 'Move';

  @override
  String get stockTransferred => 'Moved';

  @override
  String get stockMoveQty => 'How much';

  @override
  String get stockMoveQtyRequired => 'Say how much';

  @override
  String get stockMovePickProduct => 'Pick a product first';

  @override
  String get stockHistory => 'History';

  @override
  String get stockHistorySubtitle => 'Every movement, newest first';

  @override
  String get stockHistoryEmpty => 'Nothing has moved yet';

  @override
  String get stockHistoryEmptyHint =>
      'A delivery, a sale or a write-off and it appears here';

  @override
  String get stockHistoryWeek => '7 days';

  @override
  String get stockHistoryMonth => '30 days';

  @override
  String get stockHistoryAll => 'All of it';

  @override
  String get stockHistoryIn => 'Came in';

  @override
  String get stockHistoryOut => 'Went out';

  @override
  String get stockHistoryWasted => 'Written off';

  @override
  String get stockHistoryAllReasons => 'Everything';

  @override
  String get stockHistoryMore => 'Show more';

  @override
  String stockHistoryShowing(int shown, int total) {
    return 'Showing $shown of $total';
  }

  @override
  String get stockHistoryNowHolding => 'On hand now';

  @override
  String get moveReasonPurchase => 'Delivery';

  @override
  String get moveReasonSale => 'Sold';

  @override
  String get moveReasonSaleReturn => 'Back from a bill';

  @override
  String get moveReasonProductionIn => 'Made';

  @override
  String get moveReasonProductionOut => 'Into a batch';

  @override
  String get moveReasonWaste => 'Written off';

  @override
  String get moveReasonTransferIn => 'Moved in';

  @override
  String get moveReasonTransferOut => 'Moved out';

  @override
  String get moveReasonCountAdj => 'Stocktake';

  @override
  String get folderPickSubtitle => 'Which folder it sits in';

  @override
  String get folderTakeOut => 'Take out to the top level';

  @override
  String get folderPutInto => 'Put into a folder';

  @override
  String get folderNoCandidates => 'No folder to put it in';

  @override
  String get folderNoCandidatesHint =>
      'A folder is an empty category: make one with no dishes, then put this inside it';

  @override
  String get folderIsAFolderHint =>
      'Folders go one level deep: folder → category → dishes';

  @override
  String folderIsAFolder(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This is already a folder: $count categories inside',
      one: 'This is already a folder: $count category inside',
    );
    return '$_temp0';
  }

  @override
  String folderHolds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Folder · $count categories',
      one: 'Folder · $count category',
    );
    return '$_temp0';
  }

  @override
  String get wasteSpoiled => 'Spoiled';

  @override
  String get wasteExpired => 'Out of date';

  @override
  String get wasteBroken => 'Broken';

  @override
  String get wasteOther => 'Something else';

  @override
  String get editDish => 'Edit dish';

  @override
  String get newDish => 'New dish';

  @override
  String get dishPhotoAndName => 'Photo and name';

  @override
  String get dishPhotoHint => 'Tap to add a photo';

  @override
  String get dishIngredientsSection => 'What is in it';

  @override
  String get dishPriceSection => 'Price and prep time';

  @override
  String get dishWhereShown => 'Where it is shown';

  @override
  String get dishWhereShownHint => 'A dish is always in at least one category.';

  @override
  String get dishPortionsSection => 'Portions';

  @override
  String get dishExtrasSection => 'Extras';

  @override
  String get searchCategoryHint => 'Search categories';

  @override
  String get removeFromCategory => 'Remove from category';

  @override
  String removeFromCategoryConfirm(String category) {
    return 'Remove this dish from «$category»? It stays in the others.';
  }

  @override
  String get removeFromCategoryConfirmPlain =>
      'Remove this dish from this category?';

  @override
  String get remove => 'Remove';

  @override
  String get discardChangesTitle => 'Leave without saving?';

  @override
  String get discardChangesMessage => 'What has been typed will be lost.';

  @override
  String get discardChanges => 'Leave';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get dishPortionsHint =>
      'A size and what it adds to the price. No portions means the dish is sold one way.';

  @override
  String get addAction => 'Add';

  @override
  String get dishPhotoChangeHint => 'Tap to change the photo';

  @override
  String get stockCatalog => 'Catalogue';

  @override
  String get catalogNewProduct => 'New ingredient';

  @override
  String get catalogNewProductHint => 'Something the kitchen holds and counts';

  @override
  String get catalogEditProduct => 'Ingredient';

  @override
  String get catalogAdd => 'Add it';

  @override
  String get catalogCountedIn => 'COUNTED IN';

  @override
  String get catalogUnitLocked =>
      'It has stock already — changing the unit would reinterpret every number written against it.';

  @override
  String get catalogMinQty => 'Warn below';

  @override
  String get catalogMinQtyHint => 'Empty: no warning';

  @override
  String get catalogPlannedYield => 'One batch yields';

  @override
  String get catalogPlannedYieldHint => 'Only for something the kitchen makes';

  @override
  String get catalogNameRequired => 'Give it a name in at least one language';

  @override
  String get catalogRetire => 'Retire';

  @override
  String get catalogDeleteForever => 'Delete for good';

  @override
  String catalogDeleteForeverConfirm(String name) {
    return 'Delete «$name» from the catalogue? Only possible while nothing anywhere names it — and it cannot be brought back.';
  }

  @override
  String get catalogDeleteForeverHint =>
      'Deleting works while nothing names it: no recipe, no delivery, no stocktake.';

  @override
  String catalogRetireConfirm(String name) {
    return 'Retire «$name»? It keeps its history and stops being offered on new lines.';
  }

  @override
  String get catalogTechCard => 'Tech card';

  @override
  String get catalogAddLine => 'Add an ingredient';

  @override
  String get catalogNoLines =>
      'Nothing yet — with no tech card this is an ingredient, not a batch.';

  @override
  String get catalogPerPortion => 'Per portion';

  @override
  String get catalogPortionHint =>
      'How much of it one portion takes off the shelf — that is what the cost is counted from, and what a sale writes off.';

  @override
  String get catalogLineNeedsQty => 'Every line needs a gross quantity';

  @override
  String get catalogEmpty => 'Nothing named yet';

  @override
  String get catalogEmptyHint =>
      'Add what the kitchen holds — flour, rice, a broth it boils itself';

  @override
  String get catalogBatch => 'Batch';

  @override
  String get catalogRetired => 'Retired';

  @override
  String get catalogShowRetired => 'Show retired';

  @override
  String get catalogGroups => 'Groups';

  @override
  String get catalogNewGroup => 'New group';

  @override
  String get catalogGroup => 'Group';

  @override
  String get catalogGroupRest => 'The rest';

  @override
  String get stockPlaceNone => 'No place';

  @override
  String get catalogPlace => 'Storage place';

  @override
  String get catalogGroupsEmpty =>
      'No groups yet — the whole shelf is one list';

  @override
  String get catalogGroupInUse => 'In use';

  @override
  String get catalogGroupInUseHint =>
      'Switched off, its ingredients keep it and wait under «the rest».';

  @override
  String get catalogGroupOff => 'Switched off';

  @override
  String get catalogSuppliers => 'Suppliers';

  @override
  String get catalogPlaces => 'Storage places';

  @override
  String get catalogNewSupplier => 'New supplier';

  @override
  String get catalogNewPlace => 'New storage place';

  @override
  String get catalogSupplierName => 'Name';

  @override
  String get catalogSupplierPhone => 'Phone';

  @override
  String get catalogSupplierNote => 'Note';

  @override
  String get catalogSupplierNoteHint => 'Delivers on Tuesdays';

  @override
  String get catalogStillDelivering => 'Still delivering';

  @override
  String get catalogStillDeliveringHint =>
      'Switched off, they stay on old invoices but are not offered on new ones.';

  @override
  String get catalogPlaceInUse => 'In use';

  @override
  String get catalogPlaceInUseHint =>
      'Switched off, it keeps its history but takes nothing new.';

  @override
  String get catalogPlaceDefault => 'Goods arrive here by default';

  @override
  String get catalogDirectoryEmpty => 'Nothing here yet';

  @override
  String licenceBannerWarning(int days) {
    return 'The licence ends soon. Days left: $days. Contact Zakazet.';
  }

  @override
  String licenceBannerGrace(int days) {
    return 'The licence has run out. Everything still works. Days left: $days. Contact Zakazet.';
  }

  @override
  String licenceBannerLimited(int days) {
    return 'The licence has run out and online services are off. Days until new orders close: $days. Contact Zakazet.';
  }

  @override
  String get licenceBannerBlocked =>
      'The licence has run out. New orders close from the next shift; open orders can still be paid and closed. Check the date on the till. Contact Zakazet.';

  @override
  String get licenceOrderRefused =>
      'New orders are closed: the licence has run out. Open orders can still be paid and closed. Check the date on the till. Contact Zakazet.';

  @override
  String get licenceImportTitle => 'Licence';

  @override
  String get licenceImportSubtitle =>
      'For a cafe long without internet: paste the licence Zakazet sent';

  @override
  String get licenceImportField => 'Licence text';

  @override
  String get licenceImportPaste => 'Paste';

  @override
  String get licenceImportAction => 'Load the licence';

  @override
  String get licenceImportDone => 'Licence loaded';

  @override
  String get licenceImportNotJson =>
      'This is not a licence. Copy the whole text Zakazet sent.';

  @override
  String get licenceImportInvalid => 'This licence is not valid for this cafe.';

  @override
  String get licenceImportShorter =>
      'This till already holds a longer licence.';

  @override
  String get licenceImportOff => 'Licences are not switched on for this till.';

  @override
  String get licenceImportFailed => 'The licence did not load. Try again.';

  @override
  String get dishNeedsTechCard =>
      'A new dish needs a tech card: say what it takes off the shelf';

  @override
  String get dishTechCard => 'Tech card';

  @override
  String get dishTechCardEmpty => 'Not described yet';

  @override
  String dishTechCardLines(int count) {
    return '$count ingredients';
  }

  @override
  String get dishTechCardNoShelf =>
      'No ingredients on the shelf yet — add them under Stock first';

  @override
  String get dishNoTechCard => 'no tech card';

  @override
  String get foodCost => 'Food cost';

  @override
  String get paperWidth => 'Paper width';

  @override
  String paperWidthMm(int mm) {
    return '$mm mm';
  }

  @override
  String get paperWidthHint => '58 mm is also right for 50 and 57 mm printers.';

  @override
  String get testPagePrinted =>
      'Test page printed. Both frames on it should close at the right edge of the paper.';

  @override
  String testPageNotPrinted(String reason) {
    return 'The test page did not print: $reason';
  }

  @override
  String get printerModel => 'Printer model';

  @override
  String get printerModelHint =>
      'Xprinter covers most printers. Choose Zywell if Russian letters or the table lines do not print.';

  @override
  String get onShiftNow => 'On shift now:';

  @override
  String get nobodyOnShift => 'Nobody is on shift right now';

  @override
  String onShiftSince(String time) {
    return 'since $time';
  }

  @override
  String get markDeliveredAction => 'Delivered — finish';

  @override
  String get markDeliveredCaption =>
      'If the courier has not marked it in the app';

  @override
  String get markDeliveredConfirmTitle => 'Order delivered?';

  @override
  String get markDeliveredConfirmBody =>
      'The courier handed the order to the guest. It will be finished and move to history.';

  @override
  String get markDeliveredNeedsBoxUpdate =>
      'The box is out of date — update it to mark deliveries here';

  @override
  String get cancelReasonClientNoShow => 'Customer did not take the order';

  @override
  String get kitchenCancelWindow => 'Cancelling after the kitchen';

  @override
  String get kitchenCancelWindowHint =>
      'For this many minutes after an order reaches the kitchen a cashier may still cancel it; after that only a branch admin can. The kitchen gets a cancellation slip. 0 — only an admin, once the kitchen has it. Deliveries are not limited.';

  @override
  String get kitchenCancelMinutesLabel => 'Cashier may cancel, min';

  @override
  String get notTakenConfirmTitle => 'Customer did not take the order?';

  @override
  String get notTakenConfirmBody =>
      'The order will be cancelled with this reason.';

  @override
  String notTakenConfirmBodyPaid(String amount) {
    return 'The courier gets $amount back, and the order is cancelled with this reason.';
  }

  @override
  String get alsoPrintsAt => 'Also prints at';

  @override
  String get alsoPrintsAtHint =>
      'The whole line prints there too. The main station marks it ready.';

  @override
  String get orderServices => 'Services on the order';

  @override
  String get orderServicesHint =>
      'Tick what goes on the bill. Service stands here too — take the tick off and it comes off the bill.';

  @override
  String get orderServiceWaiveNote => 'Why a service was taken off';

  @override
  String get orderServiceWaiveNoteHint =>
      'A banquet by contract, an apology to the guest…';

  @override
  String get serviceChargeStaffShare => 'Staff share';

  @override
  String get serviceChargeStaffShareHint =>
      'How much of this charge goes to the waiters. Empty means the charge is not their money.';

  @override
  String get serviceChargeStaffShareInvalid =>
      'The staff share is 0 to 100 percent';

  @override
  String get serviceChargeOnBooking => 'Charged for a booking';

  @override
  String get serviceChargeOnBookingHint =>
      'Lands on the order of a guest who booked the table — once per booking, not on every order.';

  @override
  String get serviceChargeAuto => 'Applied automatically';

  @override
  String get serviceChargeAutoHint =>
      'Lands on every dine-in order without the cashier. With a hall, only on that hall’s orders.';

  @override
  String get serviceChargeAutoEverywhere =>
      'Applied automatically, every table';

  @override
  String serviceChargeAutoInHall(String hall) {
    return 'Applied automatically · $hall';
  }

  @override
  String get serviceChargeTable => 'Table';

  @override
  String get serviceChargeAnyTable => 'Any table';

  @override
  String get editOrder => 'Edit';

  @override
  String editOrderTitle(int number) {
    return 'Edit order #$number';
  }

  @override
  String get editOrderHint =>
      'Take a dish off, fix the address or the phone — then save';

  @override
  String get orderLinesTitle => 'On the order';

  @override
  String get orderKind => 'Kind of order';

  @override
  String get removeFromOrder => 'Take off';

  @override
  String removeDishQuestion(String name) {
    return 'Take «$name» off the order?';
  }

  @override
  String get kitchenAlreadyHasDish =>
      'The kitchen already has this dish — a cancellation slip goes out to them.';

  @override
  String get whoPaysForDish => 'Who pays for it?';

  @override
  String get dishComingOff => 'Coming off';

  @override
  String get orderSaved => 'Order saved';

  @override
  String get orderMustKeepADish =>
      'An order is never empty — leave at least one dish on it';

  @override
  String orderFullId(int number) {
    return 'ID $number';
  }

  @override
  String get dishComposition => 'Composition';

  @override
  String get passStationLabel => 'Pass station — gets every dish';

  @override
  String get passStationHint =>
      'Every dish of the order prints here too, whatever station cooks it.';

  @override
  String get passStationBadge => 'Pass';

  @override
  String get barStationLabel => 'Bar — not on the pass';

  @override
  String get barStationHint =>
      'Dishes only this station makes do not print on the pass station.';

  @override
  String get barStationBadge => 'Bar';

  @override
  String get tillPrintersTitle => 'Till printers';

  @override
  String get tillPrintersSubtitle =>
      'Each till can have its own receipt printer';

  @override
  String get thisTillPrinter => 'This till\'s printer';

  @override
  String get thisTillPrinterHint =>
      'Stored on this device: bills from this till print on the chosen printer.';

  @override
  String get branchDefaultPrinter => 'Branch default printer';

  @override
  String get receiptPrinterDefaultTag => 'default';

  @override
  String get addTillPrinter => 'Add till printer';

  @override
  String get tillPrinterNameHint => 'e.g. Till 2';

  @override
  String get courierReceiptSwitch => 'Courier receipt';

  @override
  String get courierReceiptHint =>
      'The courier\'s receipt for delivery orders prints here. There is only one such printer: marking a new one unmarks the old one.';

  @override
  String get courierBadge => 'Courier';

  @override
  String get thisTillBadge => 'This till';

  @override
  String get noTillPrintersYet =>
      'No till printers yet — bills print on the branch printer.';

  @override
  String get printerActive => 'Active';

  @override
  String get printerOff => 'Off';

  @override
  String get scheduledForLabel => 'Ready by';

  @override
  String get scheduledForAsap => 'As soon as possible';

  @override
  String scheduledForAt(String time) {
    return 'for $time';
  }

  @override
  String get splitOrder => 'Split order';

  @override
  String get splitOrderHint =>
      'the picked dishes go to a separate bill at the same table';

  @override
  String get splitOrderConfirm => 'Move to a new order';

  @override
  String get splitOrderNothingPicked => 'Pick the dishes to move';

  @override
  String get splitOrderKeepOne =>
      'At least one dish has to stay on this order — to move all of it, move the table instead';

  @override
  String get splitOrderDone =>
      'Order split — the new bill is at the same table';

  @override
  String get printReceipt => 'Print receipt';

  @override
  String get receiptSentToPrinter => 'Receipt sent to the printer';

  @override
  String get updateBoxToReprintClosed =>
      'Update the box to print the receipt of a closed order';

  @override
  String get voidPaymentTitle => 'Void payment';

  @override
  String voidPaymentConfirm(String amount) {
    return 'Void the payment of $amount? The order will be unpaid again.';
  }

  @override
  String get voidPaymentAction => 'Void';

  @override
  String get voidPaymentNone => 'No payments on this order';

  @override
  String get voidPaymentVoided => 'voided';

  @override
  String get voidPaymentRefunded => 'refund';

  @override
  String get serviceChargeWhere => 'Where it applies';

  @override
  String get serviceChargeAllTables => 'All tables';

  @override
  String get serviceChargeWholeHall => 'Whole hall';

  @override
  String get serviceChargeWhereHint =>
      'Mark whole halls or single tables — one service goes on all of them. Nothing marked — every table.';

  @override
  String serviceChargeTablesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tables',
      one: '$count table',
    );
    return '$_temp0';
  }

  @override
  String orderClosedBy(String name, String when) {
    return 'closed by $name, $when';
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
  String get chargeGuestAnyway => 'Charge anyway';

  @override
  String get removedByWaiter => 'Removed by the waiter';

  @override
  String get dontCharge => 'Don’t charge';

  @override
  String get debtsTab => 'Debts';

  @override
  String get navSubDebts => 'Bills on a tab and paying them back';

  @override
  String get putOnTab => 'On tab';

  @override
  String get debtorCustomers => 'Customers';

  @override
  String get debtorStaff => 'Staff';

  @override
  String get debtorSearch => 'Name or phone';

  @override
  String get debtorNone => 'Nobody found';

  @override
  String get debtNewCustomer => 'New customer';

  @override
  String get debtCustomerName => 'Name';

  @override
  String get debtCustomerPhone => 'Phone';

  @override
  String get debtNote => 'Note';

  @override
  String get debtsOpen => 'Owed';

  @override
  String get debtsClosed => 'Repaid';

  @override
  String get debtsAll => 'All';

  @override
  String get debtsEmpty => 'No debts';

  @override
  String get debtRepay => 'Repay';

  @override
  String get debtRepayTitle => 'Debt repayment';

  @override
  String get costPriceLabel => 'At cost';

  @override
  String debtConfirm(String amount) {
    return 'Put $amount on the tab';
  }

  @override
  String debtsTotalOwed(String amount) {
    return 'Owed in total: $amount';
  }

  @override
  String debtRemaining(String amount) {
    return 'Left: $amount';
  }

  @override
  String get rpTab => 'Reports';

  @override
  String get navSubReports => 'Every cabinet report, offline too';

  @override
  String get rpSales => 'Sales';

  @override
  String get rpDishes => 'Dishes';

  @override
  String get rpCancellationsTab => 'Cancellations';

  @override
  String get rpJournal => 'Journal';

  @override
  String get rpDelivery => 'Delivery';

  @override
  String get rpYesterday => 'Yesterday';

  @override
  String get rp7Days => '7 days';

  @override
  String get rp30Days => '30 days';

  @override
  String get rpCustomPeriod => 'Custom period';

  @override
  String get rpNoRights => 'Reports need the reports or stock permission.';

  @override
  String get rpBoxTooOldTitle => 'Update the box to 1.1.13';

  @override
  String get rpBoxTooOldBody =>
      'This report is built by the box itself, so it works without the internet. The box in this cafe is older than 1.1.13 and does not have it yet — update the box, and the report appears here.';

  @override
  String get rpLoadFailed => 'Couldn\'t build the report.';

  @override
  String get rpNoData => 'Nothing in this period';

  @override
  String get rpTotal => 'Total';

  @override
  String get rpVsPrevious => 'vs the previous period';

  @override
  String get rpOrders => 'Orders';

  @override
  String get rpGuests => 'Guests';

  @override
  String get rpPaidAtTill => 'Paid at the till';

  @override
  String get rpRefunds => 'Refunds';

  @override
  String get rpOnTab => 'On a tab';

  @override
  String get rpDebtsRepaid => 'Debts paid back';

  @override
  String get rpMoneyReceived => 'Money received';

  @override
  String get rpMoneyReceivedHint => 'Paid + debts paid back − refunds';

  @override
  String get rpInclDebtsRepaid => 'incl. debts paid back';

  @override
  String get rpCancelledOrders => 'Cancelled orders';

  @override
  String get rpOnTheHouse => 'On the house';

  @override
  String get rpRevenueByDay => 'Revenue by day';

  @override
  String get rpSources => 'Where the money came from';

  @override
  String get rpSourceTableTime => 'Table time';

  @override
  String get rpSourceCharges => 'Service percentages';

  @override
  String get rpSourceNoStation => 'No station';

  @override
  String get rpChargesByService => 'Which percentages';

  @override
  String get rpDiscountsByService => 'Which discounts';

  @override
  String get rpSourcesHint =>
      'The same takings, split by where they came from: each station, the time tables were played for, and the percentages on top.';

  @override
  String get rpByChannel => 'By channel';

  @override
  String get rpPaymentsTaken => 'Payments taken';

  @override
  String get rpPaymentsPlanned => 'Payment method (as ordered)';

  @override
  String get rpDayByDay => 'Day by day';

  @override
  String get rpDate => 'Date';

  @override
  String get rpNoSales => 'No sales in this period';

  @override
  String get rpChannelDineIn => 'Dine-in';

  @override
  String get rpChannelDelivery => 'Delivery';

  @override
  String get rpChannelTakeaway => 'Takeaway';

  @override
  String get rpMethodCash => 'Cash';

  @override
  String get rpMethodCard => 'Card';

  @override
  String get rpMethodGiftCard => 'Gift card';

  @override
  String get rpMethodUnknown => 'Not stated';

  @override
  String get rpDishRevenue => 'Dish revenue';

  @override
  String get rpAfterLineDiscounts => 'after line discounts';

  @override
  String get rpPortionsSold => 'Portions sold';

  @override
  String get rpDishesSold => 'Dishes sold';

  @override
  String get rpLineDiscounts => 'Line discounts';

  @override
  String get rpByCategory => 'By category';

  @override
  String get rpAbcTitle => 'ABC analysis';

  @override
  String get rpAbcHint =>
      'A — the dishes that bring the first 80% of the money, B — the next 15%, C — the last 5%. C dishes are the first to review: rework, reprice or take off the menu.';

  @override
  String get rpCategory => 'Category';

  @override
  String get rpAllCategories => 'All categories';

  @override
  String get rpNoCategory => 'No category';

  @override
  String get rpDish => 'Dish';

  @override
  String get rpQty => 'Qty';

  @override
  String get rpAvgPrice => 'Avg price';

  @override
  String get rpShare => 'Share';

  @override
  String get rpCombo => 'combo';

  @override
  String get rpWaitersTitle => 'Waiters — orders served';

  @override
  String get rpWaitersHint =>
      'Waiters do not take money: this is the sum of the orders they served, not cash. An order counts for the waiter who served it, or whoever opened it.';

  @override
  String get rpCashiersTitle => 'Cashiers — money received';

  @override
  String get rpOrdersSum => 'Orders sum';

  @override
  String get rpCashiersHint =>
      'Money each cashier took at the till: payments for orders and debts paid back, minus refunds.';

  @override
  String get rpEmployee => 'Employee';

  @override
  String get rpCancellations => 'Cancellations';

  @override
  String get rpPayments => 'Payments';

  @override
  String get rpNobodyRecorded => 'Online / not recorded';

  @override
  String get rpNoOrders => 'No orders in this period';

  @override
  String get rpNoTillPayments =>
      'The till has not sent any payments for this period.';

  @override
  String get rpLinesOff => 'Lines taken off bills';

  @override
  String get rpLostTotal => 'Lost in total';

  @override
  String get rpWhyLinesOff => 'Why lines were taken off';

  @override
  String get rpOrder => 'Order';

  @override
  String get rpPlaced => 'Placed';

  @override
  String get rpReason => 'Reason';

  @override
  String get rpCancelledBy => 'Cancelled by';

  @override
  String get rpAmount => 'Amount';

  @override
  String get rpWhen => 'When';

  @override
  String get rpBy => 'By';

  @override
  String get rpNotStated => 'Not stated';

  @override
  String get rpNoCancelledOrders => 'No cancelled orders in this period';

  @override
  String get rpNoLinesOff => 'Nothing was taken off a bill in this period';

  @override
  String get rpNoWriteOffs => 'No bills were written off in this period';

  @override
  String get rpStaffMember => 'Staff member';

  @override
  String get rpAllStaff => 'All staff';

  @override
  String get rpAction => 'Action';

  @override
  String get rpAllActions => 'All actions';

  @override
  String get rpOrderNumber => 'Order №';

  @override
  String get rpJournalTitle => 'Activity log';

  @override
  String get rpTime => 'Time';

  @override
  String get rpDetails => 'Details';

  @override
  String get rpGuest => 'Guest';

  @override
  String get rpNothingRecorded => 'Nothing was recorded in this period';

  @override
  String get rpJournalTruncated =>
      'Only the latest entries are shown — narrow the period or add a filter.';

  @override
  String get rpOwedToCafe => 'Owed to the cafe';

  @override
  String get rpAllOpenDebts => 'all open debts';

  @override
  String get rpOpenDebts => 'Open debts';

  @override
  String get rpRepaidShown => 'Repaid (shown)';

  @override
  String get rpDebtsNotRepaid => 'Not repaid';

  @override
  String get rpDebtsRepaidFilter => 'Repaid';

  @override
  String get rpDebtsAll => 'All debts';

  @override
  String get rpNameOrPhone => 'Name or phone';

  @override
  String get rpDebtsPeriodNote =>
      'The period does not apply: a debt stays here until it is repaid.';

  @override
  String get rpNoDebts => 'No debts';

  @override
  String get rpDebtor => 'Debtor';

  @override
  String get rpTaken => 'Taken';

  @override
  String get rpRepaid => 'Repaid';

  @override
  String get rpLeftToPay => 'Left to pay';

  @override
  String get rpRepaidOn => 'Repaid on';

  @override
  String get rpNote => 'Note';

  @override
  String get rpLeftInList => 'Left to pay in this list';

  @override
  String get rpDeliveryFees => 'Delivery fees';

  @override
  String get rpDeliveries => 'Deliveries';

  @override
  String get rpAvgDeliveryFee => 'Average delivery fee';

  @override
  String get rpFreeDeliveries => 'Free deliveries';

  @override
  String get rpCouriersEarned => 'Couriers earned';

  @override
  String get rpCourierEarned => 'Courier earned';

  @override
  String get rpLeftToCafe => 'Left to the cafe';

  @override
  String get rpClosed => 'Closed';

  @override
  String get rpStillOpen => 'Still open';

  @override
  String get rpCancelledDeliveries => 'Cancelled deliveries';

  @override
  String get rpDeliveryFeesByDay => 'Delivery fees by day';

  @override
  String get rpByCourier => 'By courier';

  @override
  String get rpByDay => 'By day';

  @override
  String get rpByDeliveryPrice => 'By delivery price';

  @override
  String get rpNoCourier => 'No courier assigned';

  @override
  String get rpCourier => 'Courier';

  @override
  String get rpCourierMoneyHint =>
      'Courier money shows once deliveries are given to couriers at the till or in the courier app.';

  @override
  String get rpNoDeliveries => 'No deliveries in this period';

  @override
  String get rpDelivered => 'Delivered';

  @override
  String get rpCashCollected => 'Cash collected';

  @override
  String get rpCashNotHandedOver => 'Cash not handed over';

  @override
  String get rpPrice => 'Price';

  @override
  String get rpFree => 'Free';

  @override
  String get rpStockTurnover => 'Turnover sheet';

  @override
  String get periodPickHelp => 'Period · for one day, tap it twice';

  @override
  String get stockHistoryCustom => 'Own period';

  @override
  String get stockHistoryDay => 'Day';

  @override
  String get rpStockReceipts => 'Deliveries';

  @override
  String get rpStockCounts => 'Stocktakes';

  @override
  String get rpReceiptsCount => 'Deliveries';

  @override
  String get rpReceiptLines => 'Lines';

  @override
  String get rpBySupplier => 'By supplier';

  @override
  String get rpNoSupplier => 'No supplier';

  @override
  String get rpNoReceipts => 'Nothing came in over this period';

  @override
  String get rpReceiptNumber => 'No.';

  @override
  String get rpReceivedBy => 'Taken in by';

  @override
  String get rpCountsMade => 'Stocktakes';

  @override
  String get rpCountedLines => 'Lines counted';

  @override
  String get rpCountDiffs => 'Differences';

  @override
  String get rpCountedBy => 'Counted by';

  @override
  String get rpNoCounts => 'Nothing was counted over this period';

  @override
  String get rpCountOpen => 'open';

  @override
  String get rpCountAgreed => 'all agreed';

  @override
  String get rpCancelledReceipt => 'cancelled';

  @override
  String get rpStockBalances => 'Balances';

  @override
  String get rpStockMovements => 'Movements';

  @override
  String get rpStockWaste => 'Write-offs';

  @override
  String rpStockAsOf(String when) {
    return 'as of $when';
  }

  @override
  String get rpStockNoBooksYet => 'the books had not started yet';

  @override
  String get rpStockAtStart => 'Stock at start';

  @override
  String get rpCameIn => 'Came in';

  @override
  String get rpWentOut => 'Went out';

  @override
  String get rpStockAtEnd => 'Stock at end';

  @override
  String get rpWrittenOff => 'Written off';

  @override
  String get rpTurnoverByProduct => 'Turnover by product';

  @override
  String get rpTurnoverHint =>
      'At start + came in − went out ± moves and stocktake = at end. Money at average purchase cost.';

  @override
  String get rpNoStockMovements =>
      'No stock movements yet. Stock is counted once the cafe receives goods and sells from the warehouse.';

  @override
  String get rpProduct => 'Product';

  @override
  String get rpAtStart => 'At start';

  @override
  String get rpBought => 'Bought';

  @override
  String get rpProduced => 'Produced';

  @override
  String get rpUsedInSales => 'Used in sales';

  @override
  String get rpIntoProduction => 'Into production';

  @override
  String get rpMovesReturns => 'Moves & returns';

  @override
  String get rpStocktake => 'Stocktake';

  @override
  String get rpAtEnd => 'At end';

  @override
  String get rpValue => 'Value';

  @override
  String get rpWasteByReason => 'Write-offs by reason';

  @override
  String get rpMostWrittenOff => 'Most written off';

  @override
  String get rpStockValue => 'Stock value';

  @override
  String get rpBelowMinimum => 'Below minimum';

  @override
  String get rpBalancesHint =>
      'What is on the shelf now, by storage place. Money at average purchase cost.';

  @override
  String get rpStoragePlace => 'Storage place';

  @override
  String get rpOnHand => 'On hand';

  @override
  String get rpMinimum => 'Minimum';

  @override
  String get rpUnitKg => 'kg';

  @override
  String get rpUnitL => 'l';

  @override
  String rpOrdersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders',
      one: '$count order',
    );
    return '$_temp0';
  }

  @override
  String rpPaymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments',
      one: '$count payment',
    );
    return '$_temp0';
  }

  @override
  String rpLinesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '$count line',
    );
    return '$_temp0';
  }

  @override
  String rpBillsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '$count bill',
    );
    return '$_temp0';
  }

  @override
  String rpDishesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dishes',
      one: '$count dish',
    );
    return '$_temp0';
  }

  @override
  String rpShowAll(int count) {
    return 'All $count';
  }

  @override
  String rpShowMore(int count) {
    return 'Show $count more';
  }

  @override
  String rpShownOf(int shown, int total) {
    return 'Showing $shown of $total';
  }

  @override
  String get staffNewPassword => 'New password';

  @override
  String get staffNewPasswordHint =>
      'For the admin sign-in on the till and in the cabinet. Leave empty to keep the current one';

  @override
  String get staffNoPasswordYet =>
      'No password yet — set one to let them sign in as an admin';

  @override
  String get staffPasswordLength => 'Password: 8 to 72 characters';

  @override
  String get rpHours => 'Hours';

  @override
  String get rpHoursAllDay => 'All day';

  @override
  String get rpHoursEveryDay => 'every day';

  @override
  String get rpHoursModeDaily => 'Every day';

  @override
  String get rpHoursModeSpan => 'Start to end';

  @override
  String get rpHoursFrom => 'From';

  @override
  String get rpHoursTo => 'To';

  @override
  String get rpHoursHint =>
      '«Every day» — these hours on each day of the period; 22:00–03:00 runs past midnight. «Start to end» — from the first day\'s time to the last day\'s.';

  @override
  String get rpHoursBackwards => 'The end is before the start on the same day.';

  @override
  String get rpHoursApply => 'Apply';

  @override
  String get rpHoursNeedBox => 'Hours: update the box to 1.1.16';

  @override
  String get rpHoursBoxTooOldTitle => 'Update the box to 1.1.16';

  @override
  String get rpHoursBoxTooOldBody =>
      'The box builds the hours filter itself. The box in this cafe is older than 1.1.16, so the report shows whole days — update the box to pick hours.';

  @override
  String get rvTab => 'To review';

  @override
  String get navSubReview => 'Discounts, cancels and unpaid bills to check';

  @override
  String get rvOpen => 'To check';

  @override
  String get rvQuestions => 'Questions';

  @override
  String get rvCheckedList => 'Checked';

  @override
  String get rvAll => 'All';

  @override
  String get rvToday => 'Today';

  @override
  String get rvWeek => '7 days';

  @override
  String get rvMonth => '30 days';

  @override
  String get rvMarkChecked => 'Checked';

  @override
  String get rvMarkQuestion => 'Question';

  @override
  String get rvQuestionTitle => 'What is unclear?';

  @override
  String get rvNoteHint => 'Note for the staff';

  @override
  String get rvSave => 'Save';

  @override
  String get rvEmptyOpen => 'Nothing to check — all clear';

  @override
  String get rvEmpty => 'Nothing here';

  @override
  String get rvKindDiscount => 'Discount';

  @override
  String get rvKindLineCancel => 'Dish cancelled after the kitchen';

  @override
  String get rvKindOrderCancel => 'Order cancelled';

  @override
  String get rvKindWriteOff => 'Written off';

  @override
  String get rvKindServiceWaived => 'Service taken off';

  @override
  String get rvKindUnpaidClose => 'Closed without payment';

  @override
  String get rvKindRefund => 'Money returned';

  @override
  String get rvKindPaymentVoid => 'Payment voided';

  @override
  String get rvOnTab => 'on tab';

  @override
  String get rvNoPayment => 'no payment';

  @override
  String get rvNothingPaid => 'nothing was paid';

  @override
  String get rvGuestPays => 'guest pays';

  @override
  String get rvUnknown => 'unknown';

  @override
  String get rvBoxTooOld => 'Update the box to 1.1.15 to see this list.';

  @override
  String rvSummary(int open, int total) {
    return '$open to check · $total in the period';
  }

  @override
  String rvCheckedBy(String who) {
    return 'Checked · $who';
  }

  @override
  String rvQuestionBy(String who) {
    return 'Question · $who';
  }

  @override
  String get tillCashMenu => 'Till cash';

  @override
  String get cashExpense => 'Expense from the till';

  @override
  String get cashAdvance => 'Advance to staff';

  @override
  String get cashAmount => 'Amount';

  @override
  String get cashComment => 'Comment';

  @override
  String get cashCommentHint => 'What the money went on — required';

  @override
  String get cashCategory => 'Expense category';

  @override
  String get cashCategoryHint => 'Choose a category (optional)';

  @override
  String get cashStaff => 'Staff member';

  @override
  String get cashStaffHint => 'Who gets the advance';

  @override
  String get cashStaffNone => 'No staff found';

  @override
  String cashTakeOut(String amount) {
    return 'Take $amount from the till';
  }

  @override
  String cashSaved(String amount) {
    return 'Recorded: $amount from the till';
  }

  @override
  String get expectedCash => 'Expected in the till';

  @override
  String get cashDifference => 'Difference';

  @override
  String get cashMatches => 'Matches';

  @override
  String get cashShort => 'Short';

  @override
  String get cashOver => 'Over';

  @override
  String get drawerOpening => 'At the start of the shift';

  @override
  String get drawerCashPayments => 'Cash payments';

  @override
  String get drawerCashRefunds => 'Cash refunds';

  @override
  String get drawerDebtRepaid => 'Debts repaid in cash';

  @override
  String get drawerCashIn => 'Cash put in';

  @override
  String get drawerExpenses => 'Expenses from the till';

  @override
  String get drawerAdvances => 'Advances';

  @override
  String get drawerCashOut => 'Cash taken out';

  @override
  String get catalogUsage => 'Where it is used';

  @override
  String catalogUsageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count dishes',
      one: 'in $count dish',
      zero: 'used nowhere',
    );
    return '$_temp0';
  }

  @override
  String get catalogUsageDishes => 'Dishes';

  @override
  String get catalogUsageExtras => 'Extras';

  @override
  String get catalogUsageCombos => 'Combos';

  @override
  String get catalogUsageBatches => 'Batches';

  @override
  String get catalogUsageEmpty => 'No tech card takes this one yet';

  @override
  String get expectedCard => 'Expected on the card terminal';

  @override
  String get countedCard => 'Card terminal total';

  @override
  String get countedCardHint => 'The total from the terminal\'s shift report';

  @override
  String get cardDifference => 'Card difference';

  @override
  String get rpShiftCash => 'Cash by shift';

  @override
  String get rpShiftCashRule =>
      'A difference nobody explained counts as real money at once: profit takes the counted cash, and the gap is its own line «Till shortage / surplus». An admin can explain it later in the cabinet.';

  @override
  String get rpShiftCashNeedsBox => 'This report needs box 1.1.20 or newer.';

  @override
  String get rpShiftStillOpen => 'open';

  @override
  String rpShiftLabel(String start, String end) {
    return 'Shift $start – $end';
  }

  @override
  String rpShiftCashier(String name) {
    return 'cashier $name';
  }

  @override
  String rpShiftClosedBy(String name) {
    return 'Closed by $name';
  }

  @override
  String rpShiftsCount(int count) {
    return 'Shifts: $count';
  }

  @override
  String get rpByDays => 'By day';

  @override
  String get rpByShifts => 'By shift';

  @override
  String get rpShiftCurrent => 'Current';

  @override
  String get rpShiftPrevious => 'Previous';

  @override
  String get rpShiftPick => 'Pick…';

  @override
  String get rpPickShifts => 'Which shifts to show';

  @override
  String get rpPickShiftsHint => 'More than one can be ticked';

  @override
  String get rpShiftRunning => 'running';

  @override
  String get rpShiftEven => 'even';

  @override
  String get rpNoShifts => 'No shifts in these days';

  @override
  String get rpNoShiftsHint =>
      'Reports by shift appear once a shift has been opened and closed.';

  @override
  String get rpShiftsNeedBox => 'Reports by shift need box 1.1.21 or newer.';

  @override
  String get rpShiftSoFar => 'the shift is still running — figures so far';

  @override
  String get rpOpenReports => 'Reports for this shift';

  @override
  String get rpShiftSales => 'Sales';

  @override
  String get rpShiftBills => 'Bills';

  @override
  String get rpShiftAverage => 'Average bill';

  @override
  String get rpShiftDishes => 'Food and drink';

  @override
  String get rpShiftTableTime => 'Table time';

  @override
  String get rpShiftService => 'Service';

  @override
  String get rpShiftBooking => 'Booking';

  @override
  String get rpShiftTax => 'Tax';

  @override
  String get rpShiftDiscounts => 'Discounts';

  @override
  String get rpShiftRevenue => 'Revenue';

  @override
  String get rpShiftOnCredit => 'On credit';

  @override
  String get rpShiftCancels => 'Cancellations';

  @override
  String get rpShiftCancelled => 'Cancelled orders';

  @override
  String get rpShiftVoidedItems => 'Voided items';

  @override
  String rpShiftPortions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count portions',
      one: '$count portion',
    );
    return '$_temp0';
  }

  @override
  String get menuFolderTooDeep =>
      'A folder with categories inside cannot go into another folder';

  @override
  String get extraNeedsTechCard =>
      'A new extra needs a tech card: say what it takes off the shelf';

  @override
  String get rpRevenueByShift => 'Revenue by shift';

  @override
  String get rpShiftByShift => 'Shift by shift';

  @override
  String get rpByShiftColumn => 'Shift';

  @override
  String get rpShiftsColumn => 'Shifts';

  @override
  String get rpSystemTotal => 'By the system';

  @override
  String get rpCountedCash => 'Cash counted';

  @override
  String get rpTillShortSurplus => 'Till shortage / surplus';

  @override
  String get rpRealMoney => 'Real money';

  @override
  String get rpOtherMethods => 'Other';

  @override
  String get rpTillMoney => 'Till money not for orders';

  @override
  String get rpExpected => 'Expected';

  @override
  String get rpDrawerCash => 'Cash in the drawer';

  @override
  String get rpCardTerminal => 'Card terminal';

  @override
  String get rpCounted => 'Counted';

  @override
  String get rpNotCounted => 'not entered';

  @override
  String get rpExplained => 'Explained';

  @override
  String get reconKindLatePayment => 'A payment entered later';

  @override
  String get reconKindWrongMethod => 'Wrong payment method';

  @override
  String get reconKindUnrecordedExpense => 'An expense not entered';

  @override
  String get reconKindCountError => 'Counting mistake';

  @override
  String get reconKindOther => 'Other';

  @override
  String get guestNameLabel => 'Guest name (optional)';

  @override
  String get guestNoName => 'No name';

  @override
  String get guestNewHere => 'has not ordered here yet';

  @override
  String guestOrdersHere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders here',
      one: '$count order here',
    );
    return '$_temp0';
  }

  @override
  String get summaryTurnoverHint =>
      'Charged on closed bills, delivery fee included';

  @override
  String get salesRevenueHint => 'Charged on bills, delivery fee excluded';

  @override
  String get guestsTab => 'Guests';

  @override
  String get navSubGuests => 'The branch\'s own book: who comes, and how often';

  @override
  String get guestsSearchHint => 'Name or number';

  @override
  String get guestsAdd => 'New guest';

  @override
  String get guestEditTitle => 'Guest';

  @override
  String get guestSheetSubtitle =>
      'Name and number are what they are known by next time';

  @override
  String get guestNotesLabel => 'Note';

  @override
  String get guestNotesHint =>
      'What to remember: no onion, table by the window';

  @override
  String get guestsEmpty =>
      'No guests yet. They arrive on their own, with closed bills';

  @override
  String get guestsNothingFound => 'Nobody found';

  @override
  String guestsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count guests',
      one: '$count guest',
    );
    return '$_temp0';
  }

  @override
  String guestVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits',
      one: '$count visit',
    );
    return '$_temp0';
  }

  @override
  String get guestFullNameLabel => 'Name';

  @override
  String get guestAddressLabel => 'Delivery address';

  @override
  String get guestAddressHint => 'Saved on its own after a delivery';

  @override
  String get guestBirthdayLabel => 'Birthday';

  @override
  String get guestBirthdayBad => 'No such date';

  @override
  String guestBornOn(String date) {
    return 'b. $date';
  }

  @override
  String get accTab => 'Accounting';

  @override
  String get navSubAccounting => 'Expenses, profit and payroll';

  @override
  String get accExpenses => 'Expenses';

  @override
  String get accCategories => 'Categories';

  @override
  String get accRecurring => 'Recurring';

  @override
  String get accProfit => 'Profit';

  @override
  String get accCash => 'Till';

  @override
  String get accPayroll => 'Payroll';

  @override
  String get accMonth => 'Month';

  @override
  String get accAddExpense => 'Add expense';

  @override
  String get accEditExpense => 'Edit expense';

  @override
  String get accCategory => 'Category';

  @override
  String get accPickCategory => 'Pick a category';

  @override
  String get accAmount => 'Amount';

  @override
  String get accPaidOn => 'Paid on (DD.MM.YYYY)';

  @override
  String get accPeriodMonth => 'Belongs to month (MM.YYYY)';

  @override
  String get accPeriodMonthHint => 'Empty — the month it was paid in';

  @override
  String get accComment => 'Comment';

  @override
  String get accTotal => 'Total';

  @override
  String get accShowDeleted => 'Deleted';

  @override
  String get accDelete => 'Delete';

  @override
  String get accRestore => 'Restore';

  @override
  String get accConfirmDelete =>
      'Delete this expense? It can be restored later.';

  @override
  String get accSalaryRow => 'Salary payout — changed in Payroll';

  @override
  String get accFromRecurring => 'Recurring';

  @override
  String get accNoExpenses => 'No expenses this month.';

  @override
  String get accCategoriesNote =>
      'The company\'s expense categories are kept by the owner in the cabinet; the till uses them as they come with sync.';

  @override
  String get accNoCategories =>
      'No categories yet: they come from the cabinet with sync.';

  @override
  String get accAccrual => 'Spread over the month\'s days';

  @override
  String get accArchived => 'Archived';

  @override
  String get accAddRecurring => 'Add recurring expense';

  @override
  String get accDayOfMonth => 'Day of month (1–31)';

  @override
  String get accStartMonth => 'First month (MM.YYYY)';

  @override
  String get accEndMonth => 'Last month (MM.YYYY, optional)';

  @override
  String get accStop => 'Stop';

  @override
  String get accConfirmStop =>
      'Stop this recurring expense? The months already made stay.';

  @override
  String get accStopped => 'Stopped';

  @override
  String accEveryMonth(int day) {
    return 'day $day of every month';
  }

  @override
  String accFromTo(String from, String to) {
    return 'from $from to $to';
  }

  @override
  String accFromOn(String from) {
    return 'from $from, until stopped';
  }

  @override
  String get accNoTemplates => 'No recurring expenses.';

  @override
  String get accRecurringNote =>
      'A recurring expense makes its row each month by itself, up to the current month.';

  @override
  String get accByDay => 'By day';

  @override
  String get accByMonth => 'By month';

  @override
  String get accMoneyIn => 'Money in';

  @override
  String get accCogs => 'Cost of goods';

  @override
  String get accGross => 'Gross profit';

  @override
  String get accWaste => 'Write-offs';

  @override
  String get accStocktake => 'Stocktake';

  @override
  String get accCashDiff => 'Till shortage / surplus';

  @override
  String get accNetProfit => 'Profit';

  @override
  String accOfWhichTill(String amount) {
    return 'of which from the till: $amount';
  }

  @override
  String accOfWhichAdvances(String amount) {
    return 'of which advances: $amount';
  }

  @override
  String accUnpriced(int n) {
    return '$n products sold have no purchase price: their cost is missing.';
  }

  @override
  String get accExpensesByCategory => 'Expenses by category';

  @override
  String get accDay => 'Day';

  @override
  String get accCashNote =>
      'Money taken from the till or put in it, not for an order. Written at the till in the open shift.';

  @override
  String get accTypeExpense => 'Expense from the till';

  @override
  String get accTypeAdvance => 'Salary advance';

  @override
  String get accTypeCashIn => 'Cash in';

  @override
  String get accTypeCashOut => 'Cash out';

  @override
  String get accReversal => 'reversal';

  @override
  String get accNoMovements => 'No till money this month.';

  @override
  String get accTime => 'Time';

  @override
  String get accType => 'Type';

  @override
  String get accEmployee => 'Employee';

  @override
  String get accRate => 'Rate';

  @override
  String get accAccrued => 'Accrued';

  @override
  String get accBonuses => 'Bonuses';

  @override
  String get accDeductions => 'Deductions';

  @override
  String get accAdvances => 'Advances';

  @override
  String get accPaid => 'Paid';

  @override
  String get accLeft => 'Left to pay';

  @override
  String get accPayout => 'Pay out';

  @override
  String get accBonus => 'Bonus';

  @override
  String get accDeduction => 'Deduction';

  @override
  String get accRatesNote =>
      'Rates are set in the cabinet; hours come from «Working time». A payout makes a «Payroll» expense of the month.';

  @override
  String accRateMonthly(String amount) {
    return '$amount a month';
  }

  @override
  String accRateHourly(String amount) {
    return '$amount an hour';
  }

  @override
  String get accRateNone => 'no pay';

  @override
  String get accNoRate => 'No rate';

  @override
  String accHours(String h) {
    return '$h h';
  }

  @override
  String get accSayWhy => 'Say why';

  @override
  String get accDate => 'Date (DD.MM.YYYY)';

  @override
  String accEntryFor(String kind, String name) {
    return '$kind: $name';
  }

  @override
  String get accEntries => 'Entries';

  @override
  String get accNoStaff => 'Nobody on the payroll this month.';

  @override
  String get accBadDate => 'Not a date';

  @override
  String get accBadMonth => 'Not a month';

  @override
  String get accBadAmount => 'Enter the amount';

  @override
  String get accBoxTooOldTitle => 'Update the box to 1.1.26';

  @override
  String get accBoxTooOldBody =>
      'Accounting on the till is kept by the box itself, so it works without internet. The box in this cafe is older than 1.1.26 and does not know it yet — update the box and the section appears here.';

  @override
  String get accNoRights => 'Accounting needs the accounting.view right.';

  @override
  String get accDeletedBadge => 'Deleted';

  @override
  String get debtUnlinked => 'Not linked to anyone';

  @override
  String get debtMove => 'Move';

  @override
  String get debtLink => 'Link';

  @override
  String get debtUnlink => 'Unlink';

  @override
  String get debtMoveTitle => 'Move the debt';

  @override
  String get debtLinkTitle => 'Link the debt to a person';

  @override
  String get debtUnlinkTitle => 'Unlink the debt';

  @override
  String debtMoveConfirm(String amount) {
    return 'Move $amount';
  }

  @override
  String get debtMoveHint =>
      'The person you pick owes what is left. Payments already taken stay in the debt\'s history.';

  @override
  String get debtReason => 'Reason (required)';

  @override
  String get debtUnlinkHint =>
      'The debt stays on the order, owed by nobody yet. It can be repaid as it is or linked to someone later.';

  @override
  String debtMoveUpdateBox(String version) {
    return 'Update the box to $version to move or unlink debts';
  }

  @override
  String get debtHistoryMoved => 'Moved';

  @override
  String get debtHistoryUnlinked => 'Unlinked';

  @override
  String get debtHistoryLinked => 'Linked';

  @override
  String get bookingAddPreorder => 'Pre-order';

  @override
  String get bookingEditPreorder => 'Change pre-order';

  @override
  String bookingPreorderTitle(String name) {
    return 'Pre-order · $name';
  }

  @override
  String get bookingPreorderHint =>
      'The kitchen gets it when the guests are seated';

  @override
  String get bookingPreorderEmpty => 'Pick dishes from the menu';

  @override
  String get dishNeedsStockPerson =>
      'This cafe keeps stock: a new dish is added with its tech card by the chef, storekeeper or owner';

  @override
  String get orderViewTitle => 'Order';

  @override
  String get orderViewFailed => 'Could not load the order';

  @override
  String get orderViewDelivery => 'Delivery';

  @override
  String get orderViewPayments => 'Payments';

  @override
  String get debtOrder => 'Order';

  @override
  String get accAdvance => 'Advance';

  @override
  String get joinBillMoves => 'its bill moves as a separate bill';

  @override
  String get stockSearchHint => 'Search by name';

  @override
  String get stockFilterAll => 'All';

  @override
  String get stockFilterLow => 'Running low';

  @override
  String get stockFilterOut => 'Out';

  @override
  String get stockSortName => 'A–Z';

  @override
  String get stockSortQty => 'Least first';

  @override
  String get stockSortValue => 'Most money';

  @override
  String get stockQuickActions => 'Write off or move';

  @override
  String stockShownTotal(int count, String sum) {
    return '$count items · $sum';
  }

  @override
  String get cashDesksMenu => 'Cash desks and transfers';

  @override
  String get cashFromDesk => 'From which cash desk';

  @override
  String get cashDrawer => 'Shift drawer';

  @override
  String get cashDrawerCaption => 'The till of the open shift';

  @override
  String get cashDeskNoHolder => 'No holder';

  @override
  String cashDeskHolder(String name) {
    return 'Holder: $name';
  }

  @override
  String get cashDesksNone =>
      'No other cash desks yet — they are added in the cabinet, «Accounting → Cash desks».';

  @override
  String get cashTransferSend => 'Hand over money';

  @override
  String cashTransferSendAmount(String amount) {
    return 'Hand over $amount';
  }

  @override
  String get cashTransfersPending => 'Waiting for a decision';

  @override
  String get cashTransfersRecent => 'Recent transfers';

  @override
  String cashOnTheWay(String amount, int count) {
    return 'On the way: $amount · $count';
  }

  @override
  String get cashSendFrom => 'Send from here';

  @override
  String get cashSendTo => 'Send here';

  @override
  String get cashTransferAccepted => 'Accepted';

  @override
  String get cashTransferRejected => 'Turned away';

  @override
  String get cashTransferCancelled => 'Called back';

  @override
  String get cashTransferWaiting => 'Waiting to be accepted';

  @override
  String get cashTransferAccept => 'Accept';

  @override
  String get cashTransferReject => 'Turn away';

  @override
  String get cashTransferCancel => 'Call back';

  @override
  String get cashTransferFrom => 'From';

  @override
  String get cashTransferTo => 'To';

  @override
  String cashTransferTooMuch(String amount) {
    return 'There is only $amount in this cash desk';
  }

  @override
  String get cashTransferHint =>
      'The money leaves at once and arrives when the other cash desk\'s holder accepts it. Turned away — it is back where it was.';

  @override
  String get drawerDeliveryToCouriers => 'Delivery — kept by couriers';

  @override
  String get deliveryFeeGoesTo => 'Who gets the delivery fee';

  @override
  String get deliveryFeeGoesToHint =>
      'Changes «Money received», revenue and what a courier hands in to the till.';

  @override
  String get deliveryFeeToCafe => 'Delivery fee goes to the restaurant';

  @override
  String get deliveryFeeToCafeOn =>
      'The restaurant pays couriers a salary. The courier hands in everything; the delivery fee counts as money received.';

  @override
  String get deliveryFeeToCafeOff =>
      'Couriers keep the delivery fee. The courier hands in the order without delivery.';

  @override
  String get feeToCafeShort => 'Restaurant';

  @override
  String get feeToCourierShort => 'Courier';

  @override
  String get ttTab => 'Table time';

  @override
  String get navSubTableTime => 'Billiards and the clock';

  @override
  String get ttTariffs => 'Prices';

  @override
  String get ttTariffsHint =>
      'The price of an hour by hall, table, weekday and time of day. A table no rule covers does not sell time.';

  @override
  String get ttReport => 'Tables report';

  @override
  String get ttReportHint =>
      'Hours played and takings per table. Time and food apart.';

  @override
  String get ttStart => 'Start';

  @override
  String get ttStop => 'Stop';

  @override
  String ttStopTitle(String table) {
    return 'Stop the clock on «$table»?';
  }

  @override
  String get ttStopQuestion =>
      'The clock stops and the game goes onto the table\'s bill. This cannot be undone.';

  @override
  String get ttPause => 'Pause';

  @override
  String get ttPauseHint =>
      'A pause is for trouble: the lights went out, a cue broke. Every pause is journalled and shows up in Review.';

  @override
  String get ttResume => 'Resume';

  @override
  String get ttMove => 'Move to another table';

  @override
  String get ttMoveTo => 'Which table';

  @override
  String get ttMoveHint =>
      'No time is lost: the game carries on at the new table as one line on the bill.';

  @override
  String get ttNoFreeTable => 'No free table with a price';

  @override
  String get ttAddTime => 'Add paid time';

  @override
  String get ttPlaying => 'Playing';

  @override
  String get ttPaused => 'Paused';

  @override
  String get ttFree => 'Free';

  @override
  String get ttNoTariff => 'No price';

  @override
  String get ttNoTariffHere =>
      'This table has no price for time. Set an hourly price and it gets a clock.';

  @override
  String get ttNoRight =>
      'Only staff with the table-time right may open a table.';

  @override
  String get ttOnTheClock => 'On the clock';

  @override
  String get ttDue => 'Due';

  @override
  String get ttGuests => 'Guests';

  @override
  String get ttPrepaid => 'Paid in advance';

  @override
  String get ttElapsed => 'Already running, min';

  @override
  String get ttElapsedHint => '10';

  @override
  String get ttElapsedTooMuch => 'No more than 12 hours — check the minutes';

  @override
  String get ttNoPrepaid => 'No limit';

  @override
  String get ttNote => 'Note';

  @override
  String get ttNoteHint => 'Who is playing, what was agreed';

  @override
  String get ttSeatAnyway => 'Seat them anyway';

  @override
  String get ttEmpty =>
      'No table sells time yet. Set a price and a table gets its clock.';

  @override
  String get ttTariffAdd => 'New rule';

  @override
  String get ttTariffName => 'Name';

  @override
  String get ttTariffNameHint => 'Evening, weekend, night';

  @override
  String get ttTariffHint =>
      'The evening costs more than the day — that is two rules, not two fields. A table\'s rule beats a hall\'s, a hall\'s beats the branch\'s.';

  @override
  String get ttTariffBad =>
      'Check the name, the price and the times: a time looks like 18:00.';

  @override
  String get ttTariffDelete => 'Remove the rule?';

  @override
  String get ttTariffDeleteHint =>
      'Running sessions finish at their own price, and closed bills do not change.';

  @override
  String get ttPrice => 'Price an hour';

  @override
  String get ttFrom => 'From';

  @override
  String get ttTo => 'To';

  @override
  String get ttDays => 'Days';

  @override
  String get ttMin => 'Minimum, min';

  @override
  String get ttRounding => 'Rounding step, min';

  @override
  String get ttSave => 'Save';

  @override
  String get ttDelete => 'Remove';

  @override
  String get ttAllDay => 'all day';

  @override
  String get ttEveryDay => 'every day';

  @override
  String get ttMon => 'Mon';

  @override
  String get ttTue => 'Tue';

  @override
  String get ttWed => 'Wed';

  @override
  String get ttThu => 'Thu';

  @override
  String get ttFri => 'Fri';

  @override
  String get ttSat => 'Sat';

  @override
  String get ttSun => 'Sun';

  @override
  String get ttToday => 'Today';

  @override
  String get ttReportByTable => 'Revenue by table';

  @override
  String get ttReportTables => 'Table by table';

  @override
  String get ttReportTable => 'Table';

  @override
  String get ttReportSessions => 'Sessions';

  @override
  String get ttReportOccupancy => 'Occupancy';

  @override
  String get ttReportEmpty => 'No table was played in this period';

  @override
  String ttReportShareOfTime(String percent) {
    return '$percent% of the takings';
  }

  @override
  String get ttReportHours => 'Hours';

  @override
  String get ttReportTime => 'Time';

  @override
  String get ttReportFood => 'Food';

  @override
  String get ttReportTotal => 'Total';

  @override
  String ttPerHour(String price) {
    return '$price an hour';
  }

  @override
  String ttBill(int number) {
    return 'Bill #$number';
  }

  @override
  String ttOpenBill(int number) {
    return 'Open bill #$number';
  }

  @override
  String ttPlayed(String minutes) {
    return 'played $minutes';
  }

  @override
  String ttBilledFor(String minutes) {
    return 'billed for $minutes';
  }

  @override
  String ttGameClosed(int number) {
    return 'Game closed · bill #$number is waiting for payment';
  }

  @override
  String get ttScope => 'Applies to';

  @override
  String get ttScopeBranch => 'Whole branch';

  @override
  String get ttScopeHall => 'Hall';

  @override
  String ttSessionRange(String from, String to) {
    return '$from — $to';
  }

  @override
  String get ttSessionNow => 'playing now';

  @override
  String get ttSellsTime => 'This table sells time';

  @override
  String get ttTime => 'Time';

  @override
  String get ttOpenOrders => 'The table\'s orders';

  @override
  String get ttTariffsSection => 'Table time';

  @override
  String get ttTariffsSectionHint =>
      'The price of an hour: billiards, a console, karaoke — whatever is sold by the hour.';

  @override
  String ttPrepaidUntil(String time) {
    return 'paid until $time';
  }

  @override
  String get ttPrepaidOver => 'The paid time is up';

  @override
  String ttPlayingNow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tables playing',
      one: '$count table playing',
      zero: 'Nobody is playing',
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
      other: '$count h',
      one: '$count h',
    );
    return '$_temp0';
  }

  @override
  String ttPrepaidLeft(int count) {
    return '$count min paid left';
  }

  @override
  String ttReportSessionsN(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '$count session',
    );
    return '$_temp0';
  }

  @override
  String ttReportOccupancyN(int count) {
    return '$count% busy';
  }

  @override
  String ttPausedFor(int count) {
    return 'paused $count min';
  }

  @override
  String ttLastDays(int count) {
    return '$count days';
  }

  @override
  String ttMinLabel(int count) {
    return 'minimum $count min';
  }

  @override
  String ttRoundingLabel(int count) {
    return 'step $count min';
  }

  @override
  String get billChoiceTitle =>
      'This table already has a bill. Where do the dishes go?';

  @override
  String billChoiceAdd(int number) {
    return 'Add to bill №$number';
  }

  @override
  String get billChoiceNew => 'New bill';

  @override
  String get billChoiceNewHint => 'For other guests at this table';

  @override
  String get billAsked => 'Bill requested';

  @override
  String get tableBills => 'Table bills';

  @override
  String get ttToOtherBill => 'To another bill…';

  @override
  String get ttSeparateBill => 'Separate bill';

  @override
  String get ttSeparateBillHint => 'The time gets its own bill at this table';

  @override
  String get ttNewCompany => 'New party — new bill';

  @override
  String get ttNewCompanyHint =>
      'The previous bill stays open and is paid separately.';

  @override
  String get ttBoxTooOld =>
      'Update the box to 1.1.43 — this one cannot do it yet';

  @override
  String get ttGameStopped => 'The game is stopped, the time is on the bill';

  @override
  String get ttSettleGuest => 'Settle who is leaving';

  @override
  String get ttSettleHint =>
      'Someone is leaving early. The clock keeps running for the rest.';

  @override
  String get ttSettleParts => 'How many are playing, including the one leaving';

  @override
  String get ttSettleEqual => 'Equally';

  @override
  String get ttSettleByRounds => 'By games lost';

  @override
  String get ttSettleWho => 'Who is leaving';

  @override
  String get ttSettleDishes => 'Their dishes';

  @override
  String ttSettleTime(String total, int parts, String share) {
    return 'Time: $total ÷ $parts = $share';
  }

  @override
  String ttSettlePayerTime(String name, String share) {
    return 'Games · $name: $share';
  }

  @override
  String ttSettleAlready(String total, String settled) {
    return '$total on the clock, $settled already settled';
  }

  @override
  String ttSettleFood(String sum) {
    return 'Dishes: $sum';
  }

  @override
  String get ttSettleLeaving => 'How many are leaving';

  @override
  String get ttSettleBills => 'How many receipts to print';

  @override
  String get ttSettleOneBill => 'One for all';

  @override
  String ttSettleApart(int count) {
    return '$count apart';
  }

  @override
  String ttSettleTimeMany(String total, int parts, int leaving, String share) {
    return 'Time: $total ÷ $parts × $leaving = $share';
  }

  @override
  String ttSettleEachBill(int count, String each) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count receipts, $each each',
      one: 'One receipt for $each',
    );
    return '$_temp0';
  }

  @override
  String ttSettleMakeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Make $count bills',
      one: 'Make the guest\'s bill',
    );
    return '$_temp0';
  }

  @override
  String get ttSettleMake => 'Make the guest\'s bill';

  @override
  String ttGuestSettled(String name, int number, String sum) {
    return '$name settled · bill №$number · −$sum';
  }

  @override
  String get ttGuestNotPaid => 'not paid yet';

  @override
  String get ttTimeDue => 'Time still due';

  @override
  String get ttRoundOver => 'Game over — who lost?';

  @override
  String get ttRoundHint =>
      'The time since the last game goes to them. The clock keeps running.';

  @override
  String get ttRoundNewName => 'Player\'s name';

  @override
  String get ttRoundAddName => 'Add';

  @override
  String get ttRoundSave => 'Record the game';

  @override
  String ttRoundSaveFor(String names) {
    return 'Record the game: $names';
  }

  @override
  String get ttRoundTotal => 'Time in all';

  @override
  String get ttRounds => 'Games';

  @override
  String ttRoundN(int number) {
    return 'Game $number';
  }

  @override
  String get ttRoundUndo => 'Undo the last one';

  @override
  String get ttWhoOwes => 'Who owes what';

  @override
  String get ttShared => 'Shared';

  @override
  String get ttStillPlaying => 'The game is still on';

  @override
  String get ttStopGame => 'Stop the game';

  @override
  String get ttWhoPlays => 'Who is playing?';

  @override
  String get ttWhoPlaysHint => 'The time goes onto the bill you pick.';

  @override
  String get ttNewGuests => 'New guests — new bill';

  @override
  String get ttMoveBill => 'Which bill gets the time';

  @override
  String get ttMoveBillHint => 'The game goes on — only the bill changes.';

  @override
  String ttSameGuests(int number) {
    return 'Same guests — bill №$number';
  }

  @override
  String get ttBilliard => 'Billiards';

  @override
  String get ttBilliardHint => 'The time starts with the order';

  @override
  String get ttGameStarted => 'Billiards: the clock is running';

  @override
  String get ttGameNotStarted =>
      'The order is sent, but the clock did not start. Start it at the table with “Start”.';

  @override
  String get countsHistoryTitle => 'Past counts';

  @override
  String get countsHistorySubtitle =>
      'When the shelf was counted, and what disagreed';

  @override
  String get countsHistoryEmpty => 'Nobody has counted yet';

  @override
  String get countsHistoryOpen => 'Past counts';

  @override
  String get countsHistoryLines => 'lines';

  @override
  String get countsHistoryDiff => 'disagreed';

  @override
  String get countsHistoryAgreed => 'all agreed';

  @override
  String get countsHistoryWho => 'counted by';

  @override
  String get catalogCardCost => 'cost';

  @override
  String get invoicesHistoryTitle => 'Past deliveries';

  @override
  String get invoicesHistorySubtitle =>
      'What came in, how much of it and at what price';

  @override
  String get invoicesHistoryEmpty => 'Nothing has been taken in yet';

  @override
  String get invoicesHistoryOpen => 'Past deliveries';

  @override
  String get invoicesHistoryNoSupplier => 'no supplier';

  @override
  String get invoicesHistoryWho => 'taken in by';

  @override
  String get invoicesHistoryCancelled => 'cancelled';

  @override
  String get invoicesHistoryCancelledBy => 'Cancelled';

  @override
  String get moveReasonPurchaseCancelled => 'Delivery cancelled';

  @override
  String get moveReasonWasteCancelled => 'Write-off cancelled';

  @override
  String get stockHistoryQuarter => '90 days';

  @override
  String get writeOffsTitle => 'Write-offs';

  @override
  String get writeOffsSubtitle => 'What was thrown away, and why';

  @override
  String get writeOffsEmpty => 'Nothing was written off';

  @override
  String get writeOffsEmptyHint =>
      'Over this period nothing was thrown away — try a longer one';

  @override
  String get writeOffsAllPlaces => 'Every place';

  @override
  String get writeOffsTotal => 'Written off';

  @override
  String writeOffsCount(int count) {
    return '$count rows';
  }

  @override
  String get invoicesHistoryAllSuppliers => 'Every supplier';

  @override
  String get invoicesHistoryAllPlaces => 'Every place';

  @override
  String get invoicesHistoryTotal => 'Received';

  @override
  String get countsHistoryAllPlaces => 'Every place';

  @override
  String get stockWriteOffsOpen => 'Write-offs';

  @override
  String get stockFiltersBoxTooOld =>
      'Update the box to 1.1.49 — this one cannot filter the history yet, so the whole list is shown';

  @override
  String get delayCardTitle => 'Running behind? Add time for guests';

  @override
  String get delayCardHint =>
      'Guests see cooking and delivery times longer by this much — on the tablets and the website. The till and kitchen timers stay as they are.';

  @override
  String get delayRunningBehindBy => 'We\'re running behind by';

  @override
  String delayExample(int minutes, int shown) {
    return 'Example: a dish of $minutes min → guests see $shown min';
  }

  @override
  String delayRange(int max) {
    return 'From 0 to $max%';
  }

  @override
  String get deliveryRegion => 'District';

  @override
  String get deliveryRegionHint =>
      'The city courier service delivers, at its own price';

  @override
  String get deliveryRegionNone => 'No district';

  @override
  String get deliveryRegionNoneHint =>
      'Your own courier delivers, at the restaurant’s price';

  @override
  String get deliveryRegionSearch => 'Find a district';

  @override
  String get deliveryRegionNotFound => 'No such district';

  @override
  String get deliveryRegionNeedsPhone =>
      'The courier service needs the guest’s full phone number';

  @override
  String get glassLookTitle => 'Look on this device';

  @override
  String get glassBlurSwitch => 'Blur behind glass';

  @override
  String get glassBlurHint =>
      'Softer to look at, but heavy for an old POS computer. If the till has become slow, turn it off — nothing else changes.';

  @override
  String get kbDone => 'Done';

  @override
  String get kbSpace => 'Space';

  @override
  String get kbClearAll => 'Clear all';

  @override
  String get kbHide => 'Hide the keyboard';

  @override
  String get kbShift => 'Capitals';

  @override
  String get kbBackspace => 'Erase';

  @override
  String get kbSwitchLanguage => 'Switch language';

  @override
  String get kbCursorLeft => 'Cursor left';

  @override
  String get kbCursorRight => 'Cursor right';

  @override
  String get navShortSystem => 'Settings';

  @override
  String get expandMenu => 'Open the menu';

  @override
  String get glassMore => 'More';

  @override
  String get ordersGlassAllHalls => 'All halls';

  @override
  String get ordersGlassHall => 'Hall';

  @override
  String get ordersGlassTable => 'Table';

  @override
  String get ordersGlassJoin => 'Join';

  @override
  String get ordersGlassJoinHint => 'Tap the table the others are joined to';

  @override
  String get ordersGlassOpen => 'Open';

  @override
  String get ordersGlassCollapse => 'Collapse';

  @override
  String get ordersGlassOpenAndAccept => 'Open and accept';

  @override
  String get ordersGlassNewOrderTitle => 'Which order to start?';

  @override
  String get ordersGlassNewOrderHint =>
      'For an order at a table, tap the table in the hall.';

  @override
  String get ordersGlassLegendGame => 'Time running';

  @override
  String ordersGlassDue(String amount) {
    return 'due $amount';
  }

  @override
  String ordersGlassWaiting(int count) {
    return '$count waiting to be accepted';
  }

  @override
  String ordersGlassBookingsPending(int count) {
    return '$count unanswered';
  }

  @override
  String ordersGlassBills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills',
      one: '$count bill',
    );
    return '$_temp0';
  }

  @override
  String ordersGlassDishes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dishes',
      one: '$count dish',
    );
    return '$_temp0';
  }

  @override
  String get ordersGlassToday => 'Today';

  @override
  String get orderGlassSend => 'To kitchen';

  @override
  String get orderGlassDetails => 'Details';

  @override
  String get orderGlassClear => 'Clear';

  @override
  String get orderGlassNewLines => 'New · not saved yet';

  @override
  String get orderGlassCartLines => 'New · not sent yet';

  @override
  String get orderGlassStop => 'Stop';

  @override
  String get orderGlassRegionOwnPrice => 'restaurant price';

  @override
  String get orderGlassBasketEmpty => 'Basket is empty';

  @override
  String get orderGlassNoDishesYet => 'no dishes yet';

  @override
  String get orderGlassToOrders => 'To orders';

  @override
  String get orderGlassPagePrev => 'Previous page';

  @override
  String get orderGlassPageNext => 'Next page';

  @override
  String get orderGlassDetailsDeliveryHint =>
      'guest and address first, then dishes';

  @override
  String get orderGlassEnterAddress => 'Add the address';

  @override
  String get orderGlassEnterPhone => 'Add the phone';

  @override
  String get orderGlassNoComment => 'No comment';

  @override
  String get orderGlassGuestName => 'Guest name';

  @override
  String get orderGlassDishes => 'Dishes';

  @override
  String get orderGlassLineWaiting => 'Not in the kitchen yet';

  @override
  String get orderGlassLineCancelAsked => 'Awaiting cancel decision';

  @override
  String orderGlassCookBy(String time) {
    return 'Ready by $time';
  }

  @override
  String orderGlassPerUnit(String price) {
    return '$price per portion';
  }

  @override
  String get orderGlassFeeFromBranch =>
      'The branch delivery price will be added to the bill';

  @override
  String orderGlassMoreRegions(int count) {
    return '$count more';
  }

  @override
  String get orderWinGlassToOrder => 'To order';

  @override
  String get orderWinGlassMoveToTable => 'To a table';

  @override
  String get orderWinGlassMoveWhere => 'Where to';

  @override
  String get orderWinGlassMovePick => 'Pick a table or an order type';

  @override
  String get orderWinGlassBooked => 'booked';

  @override
  String orderWinGlassSeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seats',
      one: '$count seat',
    );
    return '$_temp0';
  }

  @override
  String orderWinGlassOf(int picked, int total) {
    return '$picked of $total';
  }

  @override
  String get orderWinGlassSplitInto => 'To the new bill';

  @override
  String get orderWinGlassVoidHint =>
      'A voided payment comes off the order; the order becomes unpaid again';

  @override
  String get orderWinGlassCourierNow => 'On the order now';

  @override
  String orderWinGlassAssignedAt(String time) {
    return 'named at $time';
  }

  @override
  String get orderWinGlassCourierPays => 'Courier pays at pickup';

  @override
  String get orderWinGlassFromGuest => 'Collects from the guest';

  @override
  String get orderWinGlassFeeToCourier =>
      'Delivery fee the courier takes from the guest';

  @override
  String get payGlassToOrder => 'To order';

  @override
  String payGlassBillCaption(int number, int count) {
    return 'Order #$number · items: $count';
  }

  @override
  String get payGlassPin => 'PIN';

  @override
  String get payGlassAlreadyPaid => 'Already paid';

  @override
  String get payGlassDebtsTapHint => 'Tap a row to pick the debt';

  @override
  String get payGlassDebtPartHint =>
      'A part can be taken — the rest stays a debt';

  @override
  String get payGlassDebtPick => 'Pick a debt from the list';

  @override
  String get payGlassPromoEveryDay => 'Every day';

  @override
  String payGlassPromoMinOrder(String amount) {
    return 'Order from $amount';
  }

  @override
  String payGlassPromoPrice(String amount) {
    return 'Price $amount';
  }

  @override
  String payGlassDebtTaken(String amount) {
    return 'Taken: $amount';
  }

  @override
  String get payGlassGuestUnsaved =>
      'Changes are not saved. Save them, or close with × to discard.';

  @override
  String get payGlassShowPassword => 'Show password';

  @override
  String get payGlassHidePassword => 'Hide password';

  @override
  String get ordersGlassAssignCourier => 'Assign courier';

  @override
  String get ordersGlassHandToCourier => 'Hand to courier';

  @override
  String get ordersGlassCourierMoney => 'Courier paid in';

  @override
  String get ordersGlassReceipt => 'Receipt';

  @override
  String get ordersGlassBill => 'Bill';

  @override
  String ordersGlassCourierIs(String name) {
    return 'Courier: $name';
  }

  @override
  String get ordersGlassGuestPaysCourier => 'Guest pays the courier';

  @override
  String get ordersGlassGuestPaysCard => 'Guest pays by card';

  @override
  String ordersGlassRange(int first, int last, int total) {
    return '$first–$last of $total';
  }

  @override
  String get ordersGlassTomorrow => 'Tomorrow';

  @override
  String get ordersGlassThisWeek => 'This week';

  @override
  String get ordersGlassPast => 'Past';

  @override
  String get ordersGlassFindBooking => 'Guest name or phone';

  @override
  String get ordersGlassBookingChange => 'Change';

  @override
  String get ordersGlassNoPreorder => 'No pre-order';

  @override
  String ordersGlassPreorderFor(String amount) {
    return 'Pre-order for $amount';
  }

  @override
  String get ordersGlassBookingsNone => 'No bookings here';

  @override
  String ordersGlassJoinWhich(String table) {
    return 'Join to $table';
  }

  @override
  String ordersGlassJoinPicked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tables picked',
      one: '$count table picked',
      zero: 'No tables picked',
    );
    return '$_temp0';
  }

  @override
  String ordersGlassOrderNo(String number) {
    return 'Order № $number';
  }

  @override
  String ordersGlassHandOverTitle(String number) {
    return 'Hand over order № $number?';
  }

  @override
  String get ordersGlassHandOverBody =>
      'The bag goes to the guest. “Handed over” cannot be undone at the till.';

  @override
  String get ordersGlassPreorder => 'Preorder';

  @override
  String get ordersGlassCourierPaid => 'Courier paid';

  @override
  String get secGlassRailManage => 'Manage';

  @override
  String get secGlassRailReview => 'To review';

  @override
  String get secGlassRailAccounting => 'Accounting';

  @override
  String get secGlassRailPromotions => 'Promos';

  @override
  String get secGlassNavSubMenu => 'Categories, dishes, extras and combos';

  @override
  String get secGlassMenuShowcase => 'Showcase';

  @override
  String get secGlassStockCountShort => 'Stocktake';

  @override
  String get secGlassBackToStock => 'To stock';

  @override
  String get secGlassBackToReceiving => 'To receiving';

  @override
  String get secGlassBackToCount => 'To the count';

  @override
  String get secGlassBackToMenu => 'To the menu';

  @override
  String secGlassMenuOnSale(int count) {
    return '$count on sale';
  }

  @override
  String get secGlassMenuNewDish => 'New dish';

  @override
  String get secGlassMenuCategory => 'Category';

  @override
  String get secGlassMenuOrder => 'Order';

  @override
  String get secGlassMenuOrderDone => 'Done';

  @override
  String get secGlassMenuNoCategory => 'Pick a category on the left';

  @override
  String get secGlassMenuAllExtras => 'All extras';

  @override
  String get secGlassMenuAllCombos => 'All combos';

  @override
  String secGlassMenuInDishes(int count) {
    return 'In dishes: $count';
  }

  @override
  String get secGlassPickRow => 'Pick a row on the left';

  @override
  String secGlassCountCounted(int count) {
    return 'counted $count';
  }

  @override
  String get secGlassCountDiff => 'Difference';

  @override
  String get secGlassCountReason => 'Reason for the difference';

  @override
  String secGlassCountReasonOf(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get secGlassCountReasonMissing => 'Pick a reason';

  @override
  String get secGlassHallRename => 'Rename';

  @override
  String get secGlassHallNoWaiter => 'No waiter assigned';

  @override
  String secGlassHallTables(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tables',
      one: '$count table',
    );
    return '$_temp0';
  }

  @override
  String get secGlassDishMain => 'Main';

  @override
  String get secGlassDishPrice => 'Price and portions';

  @override
  String get secGlassTillPrinterTile => 'Till printer';

  @override
  String get secGlassHandOverTile => 'Hand over till';

  @override
  String get secGlassMoveUp => 'Move up';

  @override
  String get secGlassMoveDown => 'Move down';

  @override
  String get secGlassMenuFind => 'Find';

  @override
  String get secGlassMenuSearchHint => 'Category or dish';

  @override
  String secGlassMenuFound(int count) {
    return 'Found: $count';
  }

  @override
  String get secGlassNothingFound => 'Nothing found';

  @override
  String secGlassTillPrinterAsk(String name) {
    return 'Print this till\'s receipts on \"$name\"?';
  }

  @override
  String secGlassTillPrinterSet(String name) {
    return 'This till now prints receipts on \"$name\"';
  }

  @override
  String get orderTilesSplit => 'Split';

  @override
  String get orderTilesNote => 'Note';

  @override
  String get orderTilesCancel => 'Cancel';

  @override
  String get orderTilesRefuse => 'Refuse';

  @override
  String get orderTilesNotTaken => 'Not taken';

  @override
  String get orderTilesCourier => 'Courier';

  @override
  String get orderTilesCardReceived => 'Card paid';

  @override
  String get orderTilesDelivered => 'Delivered';

  @override
  String get orderTilesNoCourier => 'No courier yet';

  @override
  String get orderTilesPayNeedsBill => 'Print the bill first';

  @override
  String get orderTilesUnsavedTitle => 'Save the changes first';

  @override
  String get orderTilesUnsavedBody =>
      'This action works with the order as it is saved. The changes on screen have not been saved yet.';

  @override
  String get orderTilesSaveAndGo => 'Save and continue';

  @override
  String get orderTilesSearch => 'Find a dish';

  @override
  String get orderTilesSearchNone => 'Nothing found';

  @override
  String get orderTilesSearchClose => 'Close search';

  @override
  String orderTilesTitle(String kind, String number) {
    return '$kind No. $number';
  }

  @override
  String get orderTilesActionGone =>
      'This action is not available for the order now';

  @override
  String get orderTilesOrderClosed => 'The order is already closed';

  @override
  String get repGlassComplex => 'General report';

  @override
  String get repGlassPayments => 'Payments';

  @override
  String get repGlassOrderTypes => 'Order types';

  @override
  String get repGlassOrdersGuests => 'Orders and guests';

  @override
  String get repGlassCancelsDebts => 'Cancellations and debts';

  @override
  String get repGlassTill => 'Till';

  @override
  String get repGlassUnitOrders => 'orders';

  @override
  String get repGlassUnitPieces => 'pcs';

  @override
  String get repGlassDeliveryFee => 'Delivery fees';

  @override
  String get repGlassOpeningCash => 'Cash at opening';

  @override
  String get repGlassExpectedCash => 'Should be in the drawer';

  @override
  String get repGlassAllDishes => 'All dishes';

  @override
  String get repGlassAllSections => 'All';

  @override
  String get repGlassBack => 'Back';

  @override
  String get repGlassAdd => 'Add';

  @override
  String repGlassShown(int shown, int total) {
    return 'Showing $shown of $total · scroll for the rest';
  }

  @override
  String get repGlassScrollUp => 'Up';

  @override
  String get repGlassScrollDown => 'Down';

  @override
  String get repGlassShiftCurrent => 'Current shift';

  @override
  String get repGlassPickShifts => 'Pick shifts';

  @override
  String get repGlassMoney => 'Money';

  @override
  String get repGlassShiftRunning => 'running';

  @override
  String get repGlassCashSection => 'Till and shifts';

  @override
  String get repGlassTapOpensCategory => 'tap opens the category';

  @override
  String repGlassCategoryIs(String name) {
    return 'Category: $name';
  }

  @override
  String get repGlassCategoryAll => 'Category: all';

  @override
  String get repGlassShareInCategory => 'share is counted within the category';

  @override
  String get repGlassCashiers => 'Cashiers';

  @override
  String get repGlassAll => 'All';

  @override
  String get repGlassWhat => 'What';

  @override
  String get repGlassLineOff => 'Line taken off';

  @override
  String get repGlassCancelledOrder => 'Cancelled order';

  @override
  String repGlassOrderNo(String number) {
    return 'Order № $number';
  }

  @override
  String repGlassOrderLower(String number) {
    return 'order № $number';
  }

  @override
  String get repGlassCreated => 'placed';

  @override
  String get repGlassLinesAndSum => 'lines · amount';

  @override
  String get repGlassFind => 'Find';

  @override
  String get repGlassTableTimeHint =>
      'Top earners first; the bar is the table\'s revenue';

  @override
  String get repGlassToAccounting => 'To accounting';

  @override
  String get repGlassCalendarToday => 'Today, calendar day';

  @override
  String get repGlassCalendarYesterday => 'Yesterday, calendar day';

  @override
  String repGlassShiftsOfDate(String date) {
    return 'shifts of $date';
  }

  @override
  String repGlassCalendarDay(String label) {
    return '$label, calendar day';
  }

  @override
  String repGlassDebtClosedOn(String when) {
    return 'repaid $when';
  }

  @override
  String repGlassDebtPaymentOn(String when) {
    return 'payment $when';
  }

  @override
  String get repGlassRevenueByHour => 'Revenue by hour';

  @override
  String get repGlassRevenueByWeekday => 'Revenue by weekday';

  @override
  String repGlassCategoriesSub(int count, int accrual, int archived) {
    return 'Categories: $count · spread over the month: $accrual · archived: $archived';
  }

  @override
  String get repGlassReadOnly => 'View only';

  @override
  String get repGlassAccrualExplain =>
      'The expense belongs to the whole month: in profit by day its amount is spread over every day of the month.';

  @override
  String get repGlassArchivedExplain =>
      'Such a category cannot be picked for a new expense. Earlier expenses keep it.';

  @override
  String get repGlassAtOpening => 'At opening';

  @override
  String get repGlassGuestsCount => 'Guests';

  @override
  String get repGlassAddRecurring => 'Add\nrecurring';

  @override
  String get repGlassProfitNote =>
      'after cost of goods, write-offs, stocktake and expenses';

  @override
  String get repGlassAccrualSpread =>
      'An expense of a “Spread over the month\'s days” category is spread by day';

  @override
  String get repGlassPickEmployee => 'Pick an employee in the list';
}
