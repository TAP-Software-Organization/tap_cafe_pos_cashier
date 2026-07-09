// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Bistro';

  @override
  String get menu => 'Menu';

  @override
  String get orders => 'Orders';

  @override
  String get settings => 'Settings';

  @override
  String get all => 'All';

  @override
  String get categories => 'Categories';

  @override
  String get modificators => 'Modificators';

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
  String get addDish => 'Add dish';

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
  String get man => 'man';

  @override
  String get dishView => 'Dish view';

  @override
  String get addToCart => 'Add to Cart';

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
  String get allOrders => 'All orders';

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
}
