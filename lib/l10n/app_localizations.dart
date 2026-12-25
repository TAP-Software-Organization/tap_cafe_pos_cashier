import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_tk.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
    Locale('tk'),
    Locale('tr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Zakazet Cashier'**
  String get appTitle;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @orders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @systemSettings.
  ///
  /// In en, this message translates to:
  /// **'System settings'**
  String get systemSettings;

  /// No description provided for @serverAddress.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get serverAddress;

  /// No description provided for @menuPassword.
  ///
  /// In en, this message translates to:
  /// **'Menu tablet password'**
  String get menuPassword;

  /// No description provided for @menuPasswordSub.
  ///
  /// In en, this message translates to:
  /// **'One for the whole cafe. The menu tablets ask for it before the table settings'**
  String get menuPasswordSub;

  /// No description provided for @menuPasswordSet.
  ///
  /// In en, this message translates to:
  /// **'A password is set'**
  String get menuPasswordSet;

  /// No description provided for @menuPasswordUnset.
  ///
  /// In en, this message translates to:
  /// **'No password set — the tablets let nobody through'**
  String get menuPasswordUnset;

  /// No description provided for @menuPasswordChange.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get menuPasswordChange;

  /// No description provided for @menuPasswordClear.
  ///
  /// In en, this message translates to:
  /// **'Remove the password'**
  String get menuPasswordClear;

  /// No description provided for @menuPasswordField.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get menuPasswordField;

  /// No description provided for @menuPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Four characters at least'**
  String get menuPasswordTooShort;

  /// No description provided for @menuPasswordSaved.
  ///
  /// In en, this message translates to:
  /// **'Password saved'**
  String get menuPasswordSaved;

  /// No description provided for @menuPasswordNote.
  ///
  /// In en, this message translates to:
  /// **'It is never shown again: only a fingerprint of it is kept. Forgotten means set a new one.'**
  String get menuPasswordNote;

  /// No description provided for @serverAddressSub.
  ///
  /// In en, this message translates to:
  /// **'Where this till goes for orders and the menu'**
  String get serverAddressSub;

  /// No description provided for @serverAddressChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get serverAddressChange;

  /// No description provided for @serverAddressHint.
  ///
  /// In en, this message translates to:
  /// **'192.168.2.110:3000'**
  String get serverAddressHint;

  /// No description provided for @serverAddressCheck.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get serverAddressCheck;

  /// No description provided for @serverAddressReset.
  ///
  /// In en, this message translates to:
  /// **'Back to the build\'s address'**
  String get serverAddressReset;

  /// No description provided for @serverAddressReachable.
  ///
  /// In en, this message translates to:
  /// **'The server answers'**
  String get serverAddressReachable;

  /// No description provided for @serverAddressUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Nothing answers at that address'**
  String get serverAddressUnreachable;

  /// No description provided for @serverAddressWarning.
  ///
  /// In en, this message translates to:
  /// **'Changing the address signs this till out: a session belongs to the machine that issued it.'**
  String get serverAddressWarning;

  /// No description provided for @navSubSystem.
  ///
  /// In en, this message translates to:
  /// **'Cafe settings and hardware'**
  String get navSubSystem;

  /// No description provided for @manageTab.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manageTab;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @modificators.
  ///
  /// In en, this message translates to:
  /// **'Modificators'**
  String get modificators;

  /// The panel on the append screen: what is about to be put on an order that already exists
  ///
  /// In en, this message translates to:
  /// **'Add dishes'**
  String get addDishes;

  /// No description provided for @addDishesHint.
  ///
  /// In en, this message translates to:
  /// **'Pick from the menu what to add to this order'**
  String get addDishesHint;

  /// No description provided for @addToOrder.
  ///
  /// In en, this message translates to:
  /// **'Add to the order'**
  String get addToOrder;

  /// No description provided for @addDishesToOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to order #{number}'**
  String addDishesToOrderTitle(int number);

  /// No description provided for @dishesAddedToOrder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} line added} other{{count} lines added}}'**
  String dishesAddedToOrder(int count);

  /// No description provided for @menuDishGoneHint.
  ///
  /// In en, this message translates to:
  /// **'Some dishes are no longer on the menu — pick them again'**
  String get menuDishGoneHint;

  /// Moves an order between takeaway and delivery — the guest changed their mind
  ///
  /// In en, this message translates to:
  /// **'Change the kind of order'**
  String get changeOrderType;

  /// No description provided for @changeOrderTypeToTakeawayHint.
  ///
  /// In en, this message translates to:
  /// **'The guest is coming for it themselves. Nobody will be sent to deliver it.'**
  String get changeOrderTypeToTakeawayHint;

  /// No description provided for @changeOrderTypeToDeliveryHint.
  ///
  /// In en, this message translates to:
  /// **'The order is going out to the guest. Say where to.'**
  String get changeOrderTypeToDeliveryHint;

  /// No description provided for @deliveryFeeComesOff.
  ///
  /// In en, this message translates to:
  /// **'The delivery charge of {amount} comes off the bill'**
  String deliveryFeeComesOff(String amount);

  /// No description provided for @deliveryFeeWillBeAdded.
  ///
  /// In en, this message translates to:
  /// **'The branch\'s delivery charge goes onto the bill'**
  String get deliveryFeeWillBeAdded;

  /// No description provided for @billReprintHint.
  ///
  /// In en, this message translates to:
  /// **'The total changes, so a bill already printed is void — print it again'**
  String get billReprintHint;

  /// No description provided for @deliveryHasNoPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'This order has no phone on it — the courier will have no one to call'**
  String get deliveryHasNoPhoneHint;

  /// No description provided for @orderTypeChangedTo.
  ///
  /// In en, this message translates to:
  /// **'The order is now {kind}'**
  String orderTypeChangedTo(String kind);

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add Category'**
  String get addCategory;

  /// No description provided for @addExtra.
  ///
  /// In en, this message translates to:
  /// **'Add Extra'**
  String get addExtra;

  /// No description provided for @noCategoriesYet.
  ///
  /// In en, this message translates to:
  /// **'No categories yet. Add your first category!'**
  String get noCategoriesYet;

  /// No description provided for @noModificatorsYet.
  ///
  /// In en, this message translates to:
  /// **'No modificators yet. Add your first extra!'**
  String get noModificatorsYet;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Category name'**
  String get categoryName;

  /// No description provided for @modificatorName.
  ///
  /// In en, this message translates to:
  /// **'Extra name'**
  String get modificatorName;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @enterCategoryName.
  ///
  /// In en, this message translates to:
  /// **'Enter a category name'**
  String get enterCategoryName;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @addDish.
  ///
  /// In en, this message translates to:
  /// **'Create dish'**
  String get addDish;

  /// No description provided for @addExistingDish.
  ///
  /// In en, this message translates to:
  /// **'Add existing'**
  String get addExistingDish;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteCategory.
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get deleteCategory;

  /// No description provided for @deleteModificator.
  ///
  /// In en, this message translates to:
  /// **'Delete Extra'**
  String get deleteModificator;

  /// No description provided for @deleteCategoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? Products in this category may be affected.'**
  String deleteCategoryConfirm(Object name);

  /// No description provided for @deleteModificatorConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String deleteModificatorConfirm(Object name);

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @pleaseEnterName.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get pleaseEnterName;

  /// No description provided for @deleteProduct.
  ///
  /// In en, this message translates to:
  /// **'Delete Product'**
  String get deleteProduct;

  /// No description provided for @deleteProductConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String deleteProductConfirm(Object name);

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String items(Object count);

  /// No description provided for @orderGuestName.
  ///
  /// In en, this message translates to:
  /// **'Guest name'**
  String get orderGuestName;

  /// No description provided for @orderAddGuestName.
  ///
  /// In en, this message translates to:
  /// **'Add a name'**
  String get orderAddGuestName;

  /// No description provided for @orderEditGuestName.
  ///
  /// In en, this message translates to:
  /// **'Edit name'**
  String get orderEditGuestName;

  /// No description provided for @comment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get comment;

  /// No description provided for @nothingInComments.
  ///
  /// In en, this message translates to:
  /// **'Nothing in comments'**
  String get nothingInComments;

  /// No description provided for @reprint.
  ///
  /// In en, this message translates to:
  /// **'Reprint'**
  String get reprint;

  /// No description provided for @accept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get accept;

  /// No description provided for @cancelOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelOrder;

  /// No description provided for @orderAccepted.
  ///
  /// In en, this message translates to:
  /// **'{orderId} accepted!'**
  String orderAccepted(Object orderId);

  /// No description provided for @orderRejected.
  ///
  /// In en, this message translates to:
  /// **'{orderId} rejected'**
  String orderRejected(Object orderId);

  /// No description provided for @cancelOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel Order?'**
  String get cancelOrderTitle;

  /// No description provided for @cancelOrderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel {orderId}?'**
  String cancelOrderConfirm(Object orderId);

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @yesCancel.
  ///
  /// In en, this message translates to:
  /// **'Yes, Cancel'**
  String get yesCancel;

  /// No description provided for @orderCancelled.
  ///
  /// In en, this message translates to:
  /// **'{orderId} cancelled'**
  String orderCancelled(Object orderId);

  /// No description provided for @errorAcceptingOrder.
  ///
  /// In en, this message translates to:
  /// **'Error accepting order: {error}'**
  String errorAcceptingOrder(Object error);

  /// No description provided for @errorRejectingOrder.
  ///
  /// In en, this message translates to:
  /// **'Error rejecting order: {error}'**
  String errorRejectingOrder(Object error);

  /// No description provided for @errorCancellingOrder.
  ///
  /// In en, this message translates to:
  /// **'Error cancelling order: {error}'**
  String errorCancellingOrder(Object error);

  /// No description provided for @printingOrder.
  ///
  /// In en, this message translates to:
  /// **'Printing {orderId}...'**
  String printingOrder(Object orderId);

  /// No description provided for @orderPrintedSuccess.
  ///
  /// In en, this message translates to:
  /// **'✓ {orderId} printed successfully'**
  String orderPrintedSuccess(Object orderId);

  /// No description provided for @printerError.
  ///
  /// In en, this message translates to:
  /// **'Printer error: {message}'**
  String printerError(Object message);

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @printerErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Printer Error'**
  String get printerErrorTitle;

  /// No description provided for @troubleshooting.
  ///
  /// In en, this message translates to:
  /// **'Troubleshooting:'**
  String get troubleshooting;

  /// No description provided for @checkPrinterConnected.
  ///
  /// In en, this message translates to:
  /// **'• Check if printer is connected'**
  String get checkPrinterConnected;

  /// No description provided for @verifyPrinterOn.
  ///
  /// In en, this message translates to:
  /// **'• Verify printer is powered on'**
  String get verifyPrinterOn;

  /// No description provided for @checkCable.
  ///
  /// In en, this message translates to:
  /// **'• Check USB/Network cable'**
  String get checkCable;

  /// No description provided for @scanAgain.
  ///
  /// In en, this message translates to:
  /// **'• Try scanning for printers again'**
  String get scanAgain;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @scanAndRetry.
  ///
  /// In en, this message translates to:
  /// **'Scan & Retry'**
  String get scanAndRetry;

  /// No description provided for @scanningForPrinters.
  ///
  /// In en, this message translates to:
  /// **'Scanning for printers...'**
  String get scanningForPrinters;

  /// No description provided for @noPrintersFound.
  ///
  /// In en, this message translates to:
  /// **'No printers found'**
  String get noPrintersFound;

  /// No description provided for @foundPrintersRetry.
  ///
  /// In en, this message translates to:
  /// **'Found {count} printer(s). Retrying...'**
  String foundPrintersRetry(Object count);

  /// No description provided for @errorPrinting.
  ///
  /// In en, this message translates to:
  /// **'Error printing: {error}'**
  String errorPrinting(Object error);

  /// No description provided for @scanFailed.
  ///
  /// In en, this message translates to:
  /// **'Scan failed: {error}'**
  String scanFailed(Object error);

  /// The bar under the menu takes the cashier to the basket, where the order is completed
  ///
  /// In en, this message translates to:
  /// **'Check out'**
  String get basketCheckout;

  /// No description provided for @basket.
  ///
  /// In en, this message translates to:
  /// **'Basket'**
  String get basket;

  /// No description provided for @noDishes.
  ///
  /// In en, this message translates to:
  /// **'No dishes'**
  String get noDishes;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @searchById.
  ///
  /// In en, this message translates to:
  /// **'Search by ID'**
  String get searchById;

  /// No description provided for @sortByDate.
  ///
  /// In en, this message translates to:
  /// **'Sort by date'**
  String get sortByDate;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @errorLabel.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String errorLabel(Object error);

  /// No description provided for @noPendingOrders.
  ///
  /// In en, this message translates to:
  /// **'No pending orders'**
  String get noPendingOrders;

  /// No description provided for @noAcceptedOrders.
  ///
  /// In en, this message translates to:
  /// **'No accepted orders'**
  String get noAcceptedOrders;

  /// No description provided for @noCancelledOrders.
  ///
  /// In en, this message translates to:
  /// **'No cancelled orders'**
  String get noCancelledOrders;

  /// No description provided for @noOrders.
  ///
  /// In en, this message translates to:
  /// **'No orders'**
  String get noOrders;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @accepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get accepted;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @orderTypeDineIn.
  ///
  /// In en, this message translates to:
  /// **'Dine In'**
  String get orderTypeDineIn;

  /// No description provided for @orderTypeTakeaway.
  ///
  /// In en, this message translates to:
  /// **'Takeaway'**
  String get orderTypeTakeaway;

  /// No description provided for @orderTypeDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get orderTypeDelivery;

  /// No description provided for @productCreatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Product created successfully'**
  String get productCreatedSuccess;

  /// No description provided for @productUpdatedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Product updated successfully'**
  String get productUpdatedSuccess;

  /// No description provided for @productDeletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Product deleted successfully'**
  String get productDeletedSuccess;

  /// No description provided for @productMadeAvailable.
  ///
  /// In en, this message translates to:
  /// **'Product made available'**
  String get productMadeAvailable;

  /// No description provided for @productMadeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Product made unavailable'**
  String get productMadeUnavailable;

  /// No description provided for @notesPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Write your comment here'**
  String get notesPlaceholder;

  /// No description provided for @deliveryPrice.
  ///
  /// In en, this message translates to:
  /// **'Delivery price'**
  String get deliveryPrice;

  /// No description provided for @deliveryPriceFromBranch.
  ///
  /// In en, this message translates to:
  /// **'As the branch charges'**
  String get deliveryPriceFromBranch;

  /// No description provided for @addToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to Cart'**
  String get addToCart;

  /// No description provided for @addedToCart.
  ///
  /// In en, this message translates to:
  /// **'Added to Cart'**
  String get addedToCart;

  /// No description provided for @orderSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Your order has been submitted!'**
  String get orderSubmitted;

  /// No description provided for @checkOrderInOrdersPage.
  ///
  /// In en, this message translates to:
  /// **'You can check the order in orders page.'**
  String get checkOrderInOrdersPage;

  /// No description provided for @trackOrder.
  ///
  /// In en, this message translates to:
  /// **'Track Order'**
  String get trackOrder;

  /// No description provided for @addToBasket.
  ///
  /// In en, this message translates to:
  /// **'Add to basket'**
  String get addToBasket;

  /// No description provided for @addOnsOptional.
  ///
  /// In en, this message translates to:
  /// **'Add-ons (optional)'**
  String get addOnsOptional;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @adminPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Admin access'**
  String get adminPasswordTitle;

  /// No description provided for @adminPasswordPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter password to switch to admin mode'**
  String get adminPasswordPrompt;

  /// No description provided for @enterPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get enterPassword;

  /// No description provided for @wrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password'**
  String get wrongPassword;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @printers.
  ///
  /// In en, this message translates to:
  /// **'Printers'**
  String get printers;

  /// Заголовок группы столов, которые продаются только часами
  ///
  /// In en, this message translates to:
  /// **'By the hour'**
  String get tableGroupTimed;

  /// Заголовок группы обычных столов в том же зале
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get tableGroupPlain;

  /// No description provided for @allOrders.
  ///
  /// In en, this message translates to:
  /// **'All orders'**
  String get allOrders;

  /// No description provided for @allOrdersSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{none open} one{{count} open} other{{count} open}}'**
  String allOrdersSummary(int count);

  /// No description provided for @ordersFilterLive.
  ///
  /// In en, this message translates to:
  /// **'Still open'**
  String get ordersFilterLive;

  /// No description provided for @ordersFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{nothing found} one{{count} order} other{{count} orders}}'**
  String ordersFound(int count);

  /// No description provided for @allSales.
  ///
  /// In en, this message translates to:
  /// **'All sales'**
  String get allSales;

  /// No description provided for @allCancelled.
  ///
  /// In en, this message translates to:
  /// **'All cancelled'**
  String get allCancelled;

  /// No description provided for @todaysOrders.
  ///
  /// In en, this message translates to:
  /// **'Today\'s orders'**
  String get todaysOrders;

  /// No description provided for @todaysSales.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get todaysSales;

  /// No description provided for @todaysCancelled.
  ///
  /// In en, this message translates to:
  /// **'Today\'s cancelled'**
  String get todaysCancelled;

  /// No description provided for @dateFrom.
  ///
  /// In en, this message translates to:
  /// **'From:'**
  String get dateFrom;

  /// No description provided for @dateTo.
  ///
  /// In en, this message translates to:
  /// **'To:'**
  String get dateTo;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @deletePrinter.
  ///
  /// In en, this message translates to:
  /// **'Delete printer'**
  String get deletePrinter;

  /// No description provided for @deletePrinterConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"?'**
  String deletePrinterConfirm(Object name);

  /// No description provided for @deleteAllPrintersConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all {count} printers? This cannot be undone.'**
  String deleteAllPrintersConfirm(Object count);

  /// No description provided for @activePrinter.
  ///
  /// In en, this message translates to:
  /// **'Active printer'**
  String get activePrinter;

  /// No description provided for @none.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get none;

  /// No description provided for @addPrinter.
  ///
  /// In en, this message translates to:
  /// **'Add printer'**
  String get addPrinter;

  /// No description provided for @noPrintersYet.
  ///
  /// In en, this message translates to:
  /// **'No printers yet. Add your first printer!'**
  String get noPrintersYet;

  /// No description provided for @pleaseEnterPrinterName.
  ///
  /// In en, this message translates to:
  /// **'Please enter a printer name'**
  String get pleaseEnterPrinterName;

  /// No description provided for @pleaseEnterIpAddress.
  ///
  /// In en, this message translates to:
  /// **'Please enter an IP address'**
  String get pleaseEnterIpAddress;

  /// No description provided for @ipAddress.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get ipAddress;

  /// No description provided for @kitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get kitchen;

  /// No description provided for @receipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receipt;

  /// No description provided for @errorLoadingPrinters.
  ///
  /// In en, this message translates to:
  /// **'Error loading printers: {error}'**
  String errorLoadingPrinters(Object error);

  /// No description provided for @errorDeletingPrinter.
  ///
  /// In en, this message translates to:
  /// **'Error deleting printer: {error}'**
  String errorDeletingPrinter(Object error);

  /// No description provided for @errorSaving.
  ///
  /// In en, this message translates to:
  /// **'Error saving: {error}'**
  String errorSaving(Object error);

  /// No description provided for @extras.
  ///
  /// In en, this message translates to:
  /// **'Extras'**
  String get extras;

  /// No description provided for @turkmenName.
  ///
  /// In en, this message translates to:
  /// **'Turkmen Name'**
  String get turkmenName;

  /// No description provided for @russianName.
  ///
  /// In en, this message translates to:
  /// **'Russian name'**
  String get russianName;

  /// No description provided for @turkishName.
  ///
  /// In en, this message translates to:
  /// **'Turkish name'**
  String get turkishName;

  /// No description provided for @englishName.
  ///
  /// In en, this message translates to:
  /// **'English name'**
  String get englishName;

  /// No description provided for @extraAdded.
  ///
  /// In en, this message translates to:
  /// **'Extra added'**
  String get extraAdded;

  /// No description provided for @addingExtra.
  ///
  /// In en, this message translates to:
  /// **'Adding extra'**
  String get addingExtra;

  /// No description provided for @addNewExtra.
  ///
  /// In en, this message translates to:
  /// **'Add new extra'**
  String get addNewExtra;

  /// No description provided for @product.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// No description provided for @imageUploaded.
  ///
  /// In en, this message translates to:
  /// **'Image uploaded'**
  String get imageUploaded;

  /// No description provided for @uploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed: {error}'**
  String uploadFailed(Object error);

  /// No description provided for @errorLoadingModificators.
  ///
  /// In en, this message translates to:
  /// **'Error loading modificators: {error}'**
  String errorLoadingModificators(Object error);

  /// No description provided for @errorDeletingModificator.
  ///
  /// In en, this message translates to:
  /// **'Error deleting modificator: {error}'**
  String errorDeletingModificator(Object error);

  /// No description provided for @deleteAllExtrasConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all {count} extras? This cannot be undone.'**
  String deleteAllExtrasConfirm(Object count);

  /// No description provided for @deleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete All'**
  String get deleteAll;

  /// No description provided for @choosePrinter.
  ///
  /// In en, this message translates to:
  /// **'Choose printer'**
  String get choosePrinter;

  /// No description provided for @noPrinterFound.
  ///
  /// In en, this message translates to:
  /// **'No printer found. Please connect a thermal printer.'**
  String get noPrinterFound;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @mostSold.
  ///
  /// In en, this message translates to:
  /// **'Most sold'**
  String get mostSold;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get productName;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get quantity;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @requestBill.
  ///
  /// In en, this message translates to:
  /// **'Request bill'**
  String get requestBill;

  /// No description provided for @billNotAllServedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not everything has gone out'**
  String get billNotAllServedTitle;

  /// No description provided for @billNotAllServedBody.
  ///
  /// In en, this message translates to:
  /// **'{count} dish(es) on this order have not reached the guest yet. Print the bill?'**
  String billNotAllServedBody(int count);

  /// No description provided for @billPrintAnyway.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get billPrintAnyway;

  /// No description provided for @payOrder.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get payOrder;

  /// No description provided for @halls.
  ///
  /// In en, this message translates to:
  /// **'Halls'**
  String get halls;

  /// No description provided for @addHall.
  ///
  /// In en, this message translates to:
  /// **'Add hall'**
  String get addHall;

  /// No description provided for @noHallsYet.
  ///
  /// In en, this message translates to:
  /// **'No halls yet. Add your first hall!'**
  String get noHallsYet;

  /// No description provided for @hallName.
  ///
  /// In en, this message translates to:
  /// **'Hall name'**
  String get hallName;

  /// No description provided for @enterHallName.
  ///
  /// In en, this message translates to:
  /// **'Enter a hall name'**
  String get enterHallName;

  /// No description provided for @deleteHall.
  ///
  /// In en, this message translates to:
  /// **'Delete hall'**
  String get deleteHall;

  /// No description provided for @deleteHallConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? All tables in this hall will also be removed.'**
  String deleteHallConfirm(Object name);

  /// No description provided for @addTable.
  ///
  /// In en, this message translates to:
  /// **'Add table'**
  String get addTable;

  /// No description provided for @tableName.
  ///
  /// In en, this message translates to:
  /// **'Table name'**
  String get tableName;

  /// No description provided for @enterTableName.
  ///
  /// In en, this message translates to:
  /// **'Enter a table name'**
  String get enterTableName;

  /// No description provided for @deleteTable.
  ///
  /// In en, this message translates to:
  /// **'Delete table'**
  String get deleteTable;

  /// No description provided for @deleteTableConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete table \"{name}\"?'**
  String deleteTableConfirm(Object name);

  /// No description provided for @maxPeople.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get maxPeople;

  /// No description provided for @tableTimeOnly.
  ///
  /// In en, this message translates to:
  /// **'Time only'**
  String get tableTimeOnly;

  /// No description provided for @staff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staff;

  /// No description provided for @addStaff.
  ///
  /// In en, this message translates to:
  /// **'Add staff'**
  String get addStaff;

  /// No description provided for @noStaffYet.
  ///
  /// In en, this message translates to:
  /// **'No staff yet. Add your first team member!'**
  String get noStaffYet;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @enterUsername.
  ///
  /// In en, this message translates to:
  /// **'Enter a username'**
  String get enterUsername;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @enterPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter phone number as +993 ## ######'**
  String get enterPhoneNumber;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @selectRole.
  ///
  /// In en, this message translates to:
  /// **'Select a role'**
  String get selectRole;

  /// No description provided for @staffRoles.
  ///
  /// In en, this message translates to:
  /// **'Roles'**
  String get staffRoles;

  /// No description provided for @staffManyRolesLocked.
  ///
  /// In en, this message translates to:
  /// **'This person holds more than one role. The till cannot change it — assignments are edited in the web admin.'**
  String get staffManyRolesLocked;

  /// No description provided for @initialPin.
  ///
  /// In en, this message translates to:
  /// **'Initial PIN'**
  String get initialPin;

  /// No description provided for @enterInitialPin.
  ///
  /// In en, this message translates to:
  /// **'Enter a PIN (4–6 digits)'**
  String get enterInitialPin;

  /// No description provided for @permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get permissions;

  /// No description provided for @staffCard.
  ///
  /// In en, this message translates to:
  /// **'Staff member'**
  String get staffCard;

  /// No description provided for @resetPin.
  ///
  /// In en, this message translates to:
  /// **'New PIN'**
  String get resetPin;

  /// No description provided for @resetPinHint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to keep the current one'**
  String get resetPinHint;

  /// No description provided for @deleteStaff.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteStaff;

  /// No description provided for @staffSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get staffSaved;

  /// No description provided for @deleteStaffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String deleteStaffConfirm(Object name);

  /// No description provided for @permissionOverrides.
  ///
  /// In en, this message translates to:
  /// **'Permission overrides'**
  String get permissionOverrides;

  /// No description provided for @permissionDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get permissionDefault;

  /// No description provided for @permissionGrant.
  ///
  /// In en, this message translates to:
  /// **'Grant'**
  String get permissionGrant;

  /// No description provided for @permissionDeny.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get permissionDeny;

  /// No description provided for @roleDefaultGranted.
  ///
  /// In en, this message translates to:
  /// **'Role default: granted'**
  String get roleDefaultGranted;

  /// No description provided for @roleDefaultDenied.
  ///
  /// In en, this message translates to:
  /// **'Role default: denied'**
  String get roleDefaultDenied;

  /// No description provided for @deactivateStaff.
  ///
  /// In en, this message translates to:
  /// **'Deactivate staff'**
  String get deactivateStaff;

  /// No description provided for @deactivateStaffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Deactivate \"{name}\"? They will not be able to log in.'**
  String deactivateStaffConfirm(Object name);

  /// No description provided for @deactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivate;

  /// No description provided for @mustChangePin.
  ///
  /// In en, this message translates to:
  /// **'PIN change required'**
  String get mustChangePin;

  /// No description provided for @roleBranchAdmin.
  ///
  /// In en, this message translates to:
  /// **'Branch admin'**
  String get roleBranchAdmin;

  /// No description provided for @roleCashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get roleCashier;

  /// No description provided for @roleWaiter.
  ///
  /// In en, this message translates to:
  /// **'Waiter'**
  String get roleWaiter;

  /// No description provided for @roleKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get roleKitchen;

  /// No description provided for @waiters.
  ///
  /// In en, this message translates to:
  /// **'Waiters'**
  String get waiters;

  /// No description provided for @assignWaiter.
  ///
  /// In en, this message translates to:
  /// **'Assign waiter'**
  String get assignWaiter;

  /// No description provided for @noWaitersAssigned.
  ///
  /// In en, this message translates to:
  /// **'No waiters assigned'**
  String get noWaitersAssigned;

  /// No description provided for @noWaitersAvailable.
  ///
  /// In en, this message translates to:
  /// **'No waiters available. Create a waiter in Staff first.'**
  String get noWaitersAvailable;

  /// No description provided for @assignTables.
  ///
  /// In en, this message translates to:
  /// **'Assign tables'**
  String get assignTables;

  /// No description provided for @noTablesInHall.
  ///
  /// In en, this message translates to:
  /// **'No tables in this hall'**
  String get noTablesInHall;

  /// No description provided for @phoneAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This phone number is already registered. Use a different number or assign the existing user on the backend.'**
  String get phoneAlreadyRegistered;

  /// No description provided for @noStaffForRole.
  ///
  /// In en, this message translates to:
  /// **'No staff members with this role.'**
  String get noStaffForRole;

  /// No description provided for @shiftOpen.
  ///
  /// In en, this message translates to:
  /// **'Shift open'**
  String get shiftOpen;

  /// No description provided for @shiftClosed.
  ///
  /// In en, this message translates to:
  /// **'Shift closed'**
  String get shiftClosed;

  /// No description provided for @openShift.
  ///
  /// In en, this message translates to:
  /// **'Open shift'**
  String get openShift;

  /// No description provided for @closeShift.
  ///
  /// In en, this message translates to:
  /// **'Close shift'**
  String get closeShift;

  /// No description provided for @openShiftDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter the opening cash amount in the register.'**
  String get openShiftDescription;

  /// No description provided for @closeShiftDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter the closing cash amount. Unfinished orders must be closed first.'**
  String get closeShiftDescription;

  /// No description provided for @openingCash.
  ///
  /// In en, this message translates to:
  /// **'Opening cash'**
  String get openingCash;

  /// No description provided for @closingCash.
  ///
  /// In en, this message translates to:
  /// **'Closing cash'**
  String get closingCash;

  /// No description provided for @shiftNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get shiftNotes;

  /// No description provided for @shiftClosedBanner.
  ///
  /// In en, this message translates to:
  /// **'Shift is closed. Open a shift to create orders.'**
  String get shiftClosedBanner;

  /// No description provided for @promotions.
  ///
  /// In en, this message translates to:
  /// **'Promotions'**
  String get promotions;

  /// No description provided for @newPromotion.
  ///
  /// In en, this message translates to:
  /// **'New promotion'**
  String get newPromotion;

  /// No description provided for @editPromotion.
  ///
  /// In en, this message translates to:
  /// **'Edit promotion'**
  String get editPromotion;

  /// No description provided for @noPromotions.
  ///
  /// In en, this message translates to:
  /// **'No promotions yet. Tap “New promotion”.'**
  String get noPromotions;

  /// No description provided for @deletePromotionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”? Past orders keep their discount.'**
  String deletePromotionConfirm(Object name);

  /// No description provided for @promoTypePercent.
  ///
  /// In en, this message translates to:
  /// **'Percent (−%)'**
  String get promoTypePercent;

  /// No description provided for @promoTypeFixedOff.
  ///
  /// In en, this message translates to:
  /// **'Fixed discount'**
  String get promoTypeFixedOff;

  /// No description provided for @promoTypeFixedPrice.
  ///
  /// In en, this message translates to:
  /// **'Fixed item price'**
  String get promoTypeFixedPrice;

  /// No description provided for @promoTypeBuyGet.
  ///
  /// In en, this message translates to:
  /// **'Buy X get Y'**
  String get promoTypeBuyGet;

  /// No description provided for @promoNameEnField.
  ///
  /// In en, this message translates to:
  /// **'Name (EN) *'**
  String get promoNameEnField;

  /// No description provided for @promoNameRuField.
  ///
  /// In en, this message translates to:
  /// **'Name (RU)'**
  String get promoNameRuField;

  /// No description provided for @promoNameTmField.
  ///
  /// In en, this message translates to:
  /// **'Name (TM)'**
  String get promoNameTmField;

  /// No description provided for @promoTypeField.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get promoTypeField;

  /// No description provided for @promoScopeField.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get promoScopeField;

  /// No description provided for @promoScopeItems.
  ///
  /// In en, this message translates to:
  /// **'Per item'**
  String get promoScopeItems;

  /// No description provided for @promoScopeOrder.
  ///
  /// In en, this message translates to:
  /// **'Whole order'**
  String get promoScopeOrder;

  /// No description provided for @promoPercentField.
  ///
  /// In en, this message translates to:
  /// **'Discount percent *'**
  String get promoPercentField;

  /// No description provided for @promoMaxDiscountField.
  ///
  /// In en, this message translates to:
  /// **'Max discount amount (optional)'**
  String get promoMaxDiscountField;

  /// No description provided for @promoAmountField.
  ///
  /// In en, this message translates to:
  /// **'Discount amount *'**
  String get promoAmountField;

  /// No description provided for @promoNewPriceField.
  ///
  /// In en, this message translates to:
  /// **'New item price *'**
  String get promoNewPriceField;

  /// No description provided for @promoMaxRewardSetsField.
  ///
  /// In en, this message translates to:
  /// **'Max reward sets per order (optional)'**
  String get promoMaxRewardSetsField;

  /// No description provided for @promoBuyGetHint.
  ///
  /// In en, this message translates to:
  /// **'The condition and reward are set by the BUY and GET targets below'**
  String get promoBuyGetHint;

  /// No description provided for @promoDaysField.
  ///
  /// In en, this message translates to:
  /// **'Days of week (empty = every day)'**
  String get promoDaysField;

  /// No description provided for @promoTimeFromBtn.
  ///
  /// In en, this message translates to:
  /// **'From {time}'**
  String promoTimeFromBtn(Object time);

  /// No description provided for @promoTimeToBtn.
  ///
  /// In en, this message translates to:
  /// **'To {time}'**
  String promoTimeToBtn(Object time);

  /// No description provided for @promoResetTime.
  ///
  /// In en, this message translates to:
  /// **'Reset time'**
  String get promoResetTime;

  /// No description provided for @promoMinOrderField.
  ///
  /// In en, this message translates to:
  /// **'Min order amount'**
  String get promoMinOrderField;

  /// No description provided for @promoMaxUsesField.
  ///
  /// In en, this message translates to:
  /// **'Usage limit'**
  String get promoMaxUsesField;

  /// No description provided for @promoPriorityField.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get promoPriorityField;

  /// No description provided for @promoExclusiveField.
  ///
  /// In en, this message translates to:
  /// **'Exclusive (does not combine)'**
  String get promoExclusiveField;

  /// No description provided for @promoActiveField.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get promoActiveField;

  /// No description provided for @promoTargetsBuyGet.
  ///
  /// In en, this message translates to:
  /// **'Targets (BUY = condition, GET = reward)'**
  String get promoTargetsBuyGet;

  /// No description provided for @promoAppliesTo.
  ///
  /// In en, this message translates to:
  /// **'Applies to'**
  String get promoAppliesTo;

  /// No description provided for @promoAddBtn.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get promoAddBtn;

  /// No description provided for @promoRoleField.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get promoRoleField;

  /// No description provided for @promoTargetItemField.
  ///
  /// In en, this message translates to:
  /// **'Item / category'**
  String get promoTargetItemField;

  /// No description provided for @promoQtyField.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get promoQtyField;

  /// No description provided for @promoGetPercentField.
  ///
  /// In en, this message translates to:
  /// **'Discount %'**
  String get promoGetPercentField;

  /// No description provided for @promoFreeHint.
  ///
  /// In en, this message translates to:
  /// **'100 = free'**
  String get promoFreeHint;

  /// No description provided for @promoEnterNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get promoEnterNumber;

  /// No description provided for @promoRequiredField.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get promoRequiredField;

  /// No description provided for @promoNeedTarget.
  ///
  /// In en, this message translates to:
  /// **'Add at least one target'**
  String get promoNeedTarget;

  /// No description provided for @promoOnOrder.
  ///
  /// In en, this message translates to:
  /// **'order'**
  String get promoOnOrder;

  /// No description provided for @promoOnItems.
  ///
  /// In en, this message translates to:
  /// **'items'**
  String get promoOnItems;

  /// No description provided for @promoOffTag.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get promoOffTag;

  /// No description provided for @promoExclusiveTag.
  ///
  /// In en, this message translates to:
  /// **'exclusive'**
  String get promoExclusiveTag;

  /// No description provided for @promoMaxTag.
  ///
  /// In en, this message translates to:
  /// **'max'**
  String get promoMaxTag;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @promoSectionBasics.
  ///
  /// In en, this message translates to:
  /// **'Promotion'**
  String get promoSectionBasics;

  /// No description provided for @promoSectionType.
  ///
  /// In en, this message translates to:
  /// **'Discount type'**
  String get promoSectionType;

  /// No description provided for @promoSectionTargets.
  ///
  /// In en, this message translates to:
  /// **'What it applies to'**
  String get promoSectionTargets;

  /// No description provided for @promoSectionTargetsBuyGet.
  ///
  /// In en, this message translates to:
  /// **'Condition and reward'**
  String get promoSectionTargetsBuyGet;

  /// No description provided for @promoSectionSchedule.
  ///
  /// In en, this message translates to:
  /// **'When it runs'**
  String get promoSectionSchedule;

  /// No description provided for @promoSectionAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get promoSectionAdvanced;

  /// No description provided for @promoTypePercentHint.
  ///
  /// In en, this message translates to:
  /// **'Takes a percentage off the price'**
  String get promoTypePercentHint;

  /// No description provided for @promoTypeFixedOffHint.
  ///
  /// In en, this message translates to:
  /// **'Takes a fixed amount off the price'**
  String get promoTypeFixedOffHint;

  /// No description provided for @promoTypeFixedPriceHint.
  ///
  /// In en, this message translates to:
  /// **'Sets a new price for the item'**
  String get promoTypeFixedPriceHint;

  /// No description provided for @promoTypeBuyGetHint.
  ///
  /// In en, this message translates to:
  /// **'Buy N items, get another at a discount'**
  String get promoTypeBuyGetHint;

  /// No description provided for @promoActiveOnHint.
  ///
  /// In en, this message translates to:
  /// **'Applied to new orders right away'**
  String get promoActiveOnHint;

  /// No description provided for @promoActiveOffHint.
  ///
  /// In en, this message translates to:
  /// **'Saved but never applied'**
  String get promoActiveOffHint;

  /// No description provided for @promoScopeItemsHint.
  ///
  /// In en, this message translates to:
  /// **'Discount hits the chosen items'**
  String get promoScopeItemsHint;

  /// No description provided for @promoScopeOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Discount hits the order total'**
  String get promoScopeOrderHint;

  /// No description provided for @promoSelectItems.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get promoSelectItems;

  /// No description provided for @promoSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String promoSelectedCount(int count);

  /// No description provided for @promoTargetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing selected yet'**
  String get promoTargetsEmpty;

  /// No description provided for @promoBuyGroup.
  ///
  /// In en, this message translates to:
  /// **'Customer buys'**
  String get promoBuyGroup;

  /// No description provided for @promoGetGroup.
  ///
  /// In en, this message translates to:
  /// **'Customer gets'**
  String get promoGetGroup;

  /// No description provided for @promoTargetMissing.
  ///
  /// In en, this message translates to:
  /// **'no longer in the menu'**
  String get promoTargetMissing;

  /// No description provided for @promoTargetMissingHint.
  ///
  /// In en, this message translates to:
  /// **'Remove it or pick a replacement'**
  String get promoTargetMissingHint;

  /// No description provided for @promoResolveMissingTargets.
  ///
  /// In en, this message translates to:
  /// **'Some targets are no longer in the menu — remove or replace them'**
  String get promoResolveMissingTargets;

  /// No description provided for @promoNeedBuyTarget.
  ///
  /// In en, this message translates to:
  /// **'Add what the customer has to buy'**
  String get promoNeedBuyTarget;

  /// No description provided for @promoNeedGetTarget.
  ///
  /// In en, this message translates to:
  /// **'Add what the customer gets'**
  String get promoNeedGetTarget;

  /// No description provided for @promoPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Select items'**
  String get promoPickerTitle;

  /// No description provided for @promoPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get promoPickerSearch;

  /// No description provided for @promoTabCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get promoTabCategories;

  /// No description provided for @promoTabDishes.
  ///
  /// In en, this message translates to:
  /// **'Dishes'**
  String get promoTabDishes;

  /// No description provided for @promoTabCombos.
  ///
  /// In en, this message translates to:
  /// **'Combos'**
  String get promoTabCombos;

  /// No description provided for @promoPickerNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get promoPickerNothing;

  /// No description provided for @promoPickerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get promoPickerDone;

  /// No description provided for @promoPickerClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get promoPickerClear;

  /// No description provided for @promoTimeField.
  ///
  /// In en, this message translates to:
  /// **'Time of day (both or neither)'**
  String get promoTimeField;

  /// No description provided for @promoOvernightHint.
  ///
  /// In en, this message translates to:
  /// **'The window crosses midnight — that is allowed'**
  String get promoOvernightHint;

  /// No description provided for @promoTimeBothRequired.
  ///
  /// In en, this message translates to:
  /// **'Set both the start and the end time, or clear them'**
  String get promoTimeBothRequired;

  /// No description provided for @promoDateRangeField.
  ///
  /// In en, this message translates to:
  /// **'Campaign period'**
  String get promoDateRangeField;

  /// No description provided for @promoDateFromBtn.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String promoDateFromBtn(Object date);

  /// No description provided for @promoDateToBtn.
  ///
  /// In en, this message translates to:
  /// **'To {date}'**
  String promoDateToBtn(Object date);

  /// No description provided for @promoResetDates.
  ///
  /// In en, this message translates to:
  /// **'Reset period'**
  String get promoResetDates;

  /// No description provided for @promoDateRangeInvalid.
  ///
  /// In en, this message translates to:
  /// **'The end date is before the start date'**
  String get promoDateRangeInvalid;

  /// No description provided for @promoPriorityHint.
  ///
  /// In en, this message translates to:
  /// **'Higher number wins when several promotions match'**
  String get promoPriorityHint;

  /// No description provided for @promoExclusiveHint.
  ///
  /// In en, this message translates to:
  /// **'Blocks every other promotion on the order'**
  String get promoExclusiveHint;

  /// No description provided for @promoSummaryNoValue.
  ///
  /// In en, this message translates to:
  /// **'value not set'**
  String get promoSummaryNoValue;

  /// No description provided for @billPrinted.
  ///
  /// In en, this message translates to:
  /// **'Bill printed'**
  String get billPrinted;

  /// No description provided for @hallsAndTables.
  ///
  /// In en, this message translates to:
  /// **'Halls & tables'**
  String get hallsAndTables;

  /// No description provided for @serviceCharge.
  ///
  /// In en, this message translates to:
  /// **'Service charge'**
  String get serviceCharge;

  /// No description provided for @addOrderService.
  ///
  /// In en, this message translates to:
  /// **'Put a service on the order'**
  String get addOrderService;

  /// No description provided for @addOrderServiceHint.
  ///
  /// In en, this message translates to:
  /// **'Charges are added to the bill, discounts come off it. A percentage counts from the food after promotions.'**
  String get addOrderServiceHint;

  /// No description provided for @orderServiceAdd.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get orderServiceAdd;

  /// No description provided for @serviceCharges.
  ///
  /// In en, this message translates to:
  /// **'Services and discounts'**
  String get serviceCharges;

  /// No description provided for @serviceChargesHint.
  ///
  /// In en, this message translates to:
  /// **'What the branch adds to the bill on top of the food — service, a VIP room, corkage — and what it takes off: “Staff, minus 20%”. Priced as a sum or a percentage. A service marked “applied automatically” lands on every dine-in order; with a hall, only on that hall’s. The rest the cashier adds by hand.'**
  String get serviceChargesHint;

  /// No description provided for @noServiceCharges.
  ///
  /// In en, this message translates to:
  /// **'No services yet'**
  String get noServiceCharges;

  /// No description provided for @addServiceCharge.
  ///
  /// In en, this message translates to:
  /// **'Add a service'**
  String get addServiceCharge;

  /// No description provided for @serviceChargeNameField.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get serviceChargeNameField;

  /// No description provided for @serviceChargeNameHint.
  ///
  /// In en, this message translates to:
  /// **'VIP room'**
  String get serviceChargeNameHint;

  /// No description provided for @serviceDirectionCharge.
  ///
  /// In en, this message translates to:
  /// **'Charge'**
  String get serviceDirectionCharge;

  /// No description provided for @serviceDirectionDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get serviceDirectionDiscount;

  /// No description provided for @serviceChargeFixed.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get serviceChargeFixed;

  /// No description provided for @serviceChargePercentType.
  ///
  /// In en, this message translates to:
  /// **'Per cent'**
  String get serviceChargePercentType;

  /// No description provided for @serviceChargeAmountField.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get serviceChargeAmountField;

  /// No description provided for @serviceChargeHall.
  ///
  /// In en, this message translates to:
  /// **'Hall'**
  String get serviceChargeHall;

  /// No description provided for @serviceChargeByHand.
  ///
  /// In en, this message translates to:
  /// **'No hall — by hand'**
  String get serviceChargeByHand;

  /// No description provided for @serviceChargeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name the service'**
  String get serviceChargeNameRequired;

  /// No description provided for @serviceChargeAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Bad price: a percentage cannot be over 100'**
  String get serviceChargeAmountInvalid;

  /// No description provided for @deleteServiceCharge.
  ///
  /// In en, this message translates to:
  /// **'Delete the service'**
  String get deleteServiceCharge;

  /// No description provided for @deleteServiceChargeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? Bills that already carry it keep it.'**
  String deleteServiceChargeConfirm(Object name);

  /// No description provided for @bookingFee.
  ///
  /// In en, this message translates to:
  /// **'Table booking fee'**
  String get bookingFee;

  /// No description provided for @bookingFeeHint.
  ///
  /// In en, this message translates to:
  /// **'Charged once per booking, on top of the order and after any discount — like the delivery fee. The service percentage is not applied to it.'**
  String get bookingFeeHint;

  /// No description provided for @bookingFeeField.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get bookingFeeField;

  /// No description provided for @bookingFeeOff.
  ///
  /// In en, this message translates to:
  /// **'Zero — a booking costs nothing.'**
  String get bookingFeeOff;

  /// No description provided for @bookingFeeSaved.
  ///
  /// In en, this message translates to:
  /// **'Booking fee saved'**
  String get bookingFeeSaved;

  /// No description provided for @bookingFeeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount of zero or more'**
  String get bookingFeeInvalid;

  /// No description provided for @bookingFeeCurrent.
  ///
  /// In en, this message translates to:
  /// **'Now: {value} m'**
  String bookingFeeCurrent(Object value);

  /// No description provided for @serviceChargeHint.
  ///
  /// In en, this message translates to:
  /// **'Added to every bill on top of what was ordered, after any discount.'**
  String get serviceChargeHint;

  /// No description provided for @serviceChargePercentField.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get serviceChargePercentField;

  /// No description provided for @serviceChargeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 0 to 100'**
  String get serviceChargeInvalid;

  /// No description provided for @serviceChargeSaved.
  ///
  /// In en, this message translates to:
  /// **'Service charge saved'**
  String get serviceChargeSaved;

  /// No description provided for @serviceChargeOff.
  ///
  /// In en, this message translates to:
  /// **'At 0% nothing is added to the bill.'**
  String get serviceChargeOff;

  /// No description provided for @serviceChargeCurrent.
  ///
  /// In en, this message translates to:
  /// **'Currently in force: {percent}%'**
  String serviceChargeCurrent(Object percent);

  /// No description provided for @serviceChargeExample.
  ///
  /// In en, this message translates to:
  /// **'An order of {order} is charged {charge} service — {total} in total'**
  String serviceChargeExample(Object order, Object charge, Object total);

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @youSave.
  ///
  /// In en, this message translates to:
  /// **'You save'**
  String get youSave;

  /// No description provided for @promoAddMoreFree.
  ///
  /// In en, this message translates to:
  /// **'Add {count} more for the reward'**
  String promoAddMoreFree(Object count);

  /// No description provided for @promoSpendMore.
  ///
  /// In en, this message translates to:
  /// **'{amount} more and {name}'**
  String promoSpendMore(Object amount, Object name);

  /// No description provided for @serviceChargeTab.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get serviceChargeTab;

  /// No description provided for @navSectionConsole.
  ///
  /// In en, this message translates to:
  /// **'Console'**
  String get navSectionConsole;

  /// No description provided for @navSubMenu.
  ///
  /// In en, this message translates to:
  /// **'Take an order from the counter'**
  String get navSubMenu;

  /// No description provided for @navSubOrders.
  ///
  /// In en, this message translates to:
  /// **'Live tickets, payment and refunds'**
  String get navSubOrders;

  /// No description provided for @navSubSettings.
  ///
  /// In en, this message translates to:
  /// **'Categories, extras and combos'**
  String get navSubSettings;

  /// No description provided for @navSubPrinters.
  ///
  /// In en, this message translates to:
  /// **'Kitchen stations on the cafe LAN'**
  String get navSubPrinters;

  /// No description provided for @navSubStaff.
  ///
  /// In en, this message translates to:
  /// **'People, roles, halls and tables'**
  String get navSubStaff;

  /// No description provided for @navSubPromotions.
  ///
  /// In en, this message translates to:
  /// **'Discounts applied at every recalculation'**
  String get navSubPromotions;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @signInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Phone and PIN · offline LAN'**
  String get signInSubtitle;

  /// No description provided for @signInAction.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get signInAction;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @pinFourDigits.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN — 4 to 6 digits.'**
  String get pinFourDigits;

  /// No description provided for @usePasswordInstead.
  ///
  /// In en, this message translates to:
  /// **'Use a password'**
  String get usePasswordInstead;

  /// No description provided for @usePinInstead.
  ///
  /// In en, this message translates to:
  /// **'Use a PIN'**
  String get usePinInstead;

  /// No description provided for @clearEntry.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearEntry;

  /// No description provided for @deleteDigit.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get deleteDigit;

  /// No description provided for @chooseOptions.
  ///
  /// In en, this message translates to:
  /// **'Choose options'**
  String get chooseOptions;

  /// No description provided for @combos.
  ///
  /// In en, this message translates to:
  /// **'Combos'**
  String get combos;

  /// No description provided for @addCombo.
  ///
  /// In en, this message translates to:
  /// **'Add combo'**
  String get addCombo;

  /// No description provided for @noCombosYet.
  ///
  /// In en, this message translates to:
  /// **'No combos yet. Build the first one — dishes at one price.'**
  String get noCombosYet;

  /// No description provided for @comboSelectDishes.
  ///
  /// In en, this message translates to:
  /// **'Select dishes'**
  String get comboSelectDishes;

  /// No description provided for @comboNoDishes.
  ///
  /// In en, this message translates to:
  /// **'No dishes available'**
  String get comboNoDishes;

  /// No description provided for @comboSlots.
  ///
  /// In en, this message translates to:
  /// **'Slots'**
  String get comboSlots;

  /// No description provided for @comboAddSlot.
  ///
  /// In en, this message translates to:
  /// **'Add slot'**
  String get comboAddSlot;

  /// No description provided for @comboAddDishes.
  ///
  /// In en, this message translates to:
  /// **'Add dishes'**
  String get comboAddDishes;

  /// No description provided for @comboSlotN.
  ///
  /// In en, this message translates to:
  /// **'Slot {index}'**
  String comboSlotN(int index);

  /// No description provided for @comboActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get comboActive;

  /// No description provided for @comboCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get comboCategories;

  /// No description provided for @comboNeedsSlot.
  ///
  /// In en, this message translates to:
  /// **'Add at least one slot with a dish'**
  String get comboNeedsSlot;

  /// No description provided for @menuControlNotConnected.
  ///
  /// In en, this message translates to:
  /// **'This section is not wired to the box yet'**
  String get menuControlNotConnected;

  /// No description provided for @comboLabel.
  ///
  /// In en, this message translates to:
  /// **'Combo'**
  String get comboLabel;

  /// No description provided for @offersSection.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get offersSection;

  /// No description provided for @dishesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} dish} other{{count} dishes}}'**
  String dishesCount(int count);

  /// No description provided for @inCartTimes.
  ///
  /// In en, this message translates to:
  /// **'{count}×'**
  String inCartTimes(int count);

  /// No description provided for @promoBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy'**
  String get promoBuy;

  /// No description provided for @promoGet.
  ///
  /// In en, this message translates to:
  /// **'Get'**
  String get promoGet;

  /// No description provided for @promoFree.
  ///
  /// In en, this message translates to:
  /// **'free'**
  String get promoFree;

  /// No description provided for @searchOrders.
  ///
  /// In en, this message translates to:
  /// **'Number, table, dish, guest'**
  String get searchOrders;

  /// No description provided for @salesStats.
  ///
  /// In en, this message translates to:
  /// **'Sales statistics'**
  String get salesStats;

  /// No description provided for @dateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get dateRange;

  /// No description provided for @newItemsFromGuest.
  ///
  /// In en, this message translates to:
  /// **'{count} new dishes from the guest'**
  String newItemsFromGuest(int count);

  /// No description provided for @acceptNewItems.
  ///
  /// In en, this message translates to:
  /// **'Accept and send to the kitchen'**
  String get acceptNewItems;

  /// No description provided for @awaitingAcceptance.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be accepted'**
  String get awaitingAcceptance;

  /// No description provided for @printerOnline.
  ///
  /// In en, this message translates to:
  /// **'Configured'**
  String get printerOnline;

  /// No description provided for @printerNoIp.
  ///
  /// In en, this message translates to:
  /// **'No printer'**
  String get printerNoIp;

  /// No description provided for @printerDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get printerDisabled;

  /// No description provided for @stationName.
  ///
  /// In en, this message translates to:
  /// **'Station name'**
  String get stationName;

  /// No description provided for @printerPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get printerPort;

  /// No description provided for @stationActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get stationActive;

  /// No description provided for @deliveryAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Delivery address'**
  String get deliveryAddressLabel;

  /// No description provided for @noTablesConfigured.
  ///
  /// In en, this message translates to:
  /// **'No tables configured'**
  String get noTablesConfigured;

  /// No description provided for @chooseTable.
  ///
  /// In en, this message translates to:
  /// **'Select a table'**
  String get chooseTable;

  /// No description provided for @refusedDish.
  ///
  /// In en, this message translates to:
  /// **'Refused dish'**
  String get refusedDish;

  /// No description provided for @refusedByWaiter.
  ///
  /// In en, this message translates to:
  /// **'The waiter asks to remove it'**
  String get refusedByWaiter;

  /// No description provided for @writeOff.
  ///
  /// In en, this message translates to:
  /// **'Take off the bill'**
  String get writeOff;

  /// No description provided for @keepCharge.
  ///
  /// In en, this message translates to:
  /// **'Keep on the bill'**
  String get keepCharge;

  /// No description provided for @rejectRequest.
  ///
  /// In en, this message translates to:
  /// **'Turn down'**
  String get rejectRequest;

  /// No description provided for @cancelledLabel.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get cancelledLabel;

  /// No description provided for @stillCharged.
  ///
  /// In en, this message translates to:
  /// **'Billed'**
  String get stillCharged;

  /// No description provided for @reasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reasonLabel;

  /// No description provided for @cancelReasonGuestChangedMind.
  ///
  /// In en, this message translates to:
  /// **'Changed their mind'**
  String get cancelReasonGuestChangedMind;

  /// No description provided for @cancelReasonTooSlow.
  ///
  /// In en, this message translates to:
  /// **'Took too long'**
  String get cancelReasonTooSlow;

  /// No description provided for @cancelReasonWrongItem.
  ///
  /// In en, this message translates to:
  /// **'Wrong dish brought'**
  String get cancelReasonWrongItem;

  /// No description provided for @cancelReasonQuality.
  ///
  /// In en, this message translates to:
  /// **'Did not like it'**
  String get cancelReasonQuality;

  /// No description provided for @cancelReasonOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Ran out of ingredients'**
  String get cancelReasonOutOfStock;

  /// No description provided for @cancelReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get cancelReasonOther;

  /// No description provided for @editLineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The kitchen already has this — changes go straight there'**
  String get editLineSubtitle;

  /// No description provided for @morePortionsAsNewLine.
  ///
  /// In en, this message translates to:
  /// **'More portions go on a separate line from the menu'**
  String get morePortionsAsNewLine;

  /// No description provided for @comboSlotsEditFromMenu.
  ///
  /// In en, this message translates to:
  /// **'Change a combo by refusing it and adding a new line'**
  String get comboSlotsEditFromMenu;

  /// No description provided for @editLine.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get editLine;

  /// No description provided for @comboNotInCatalog.
  ///
  /// In en, this message translates to:
  /// **'This combo is not in the catalogue — its contents cannot be changed'**
  String get comboNotInCatalog;

  /// No description provided for @collapseMenu.
  ///
  /// In en, this message translates to:
  /// **'Collapse the menu'**
  String get collapseMenu;

  /// No description provided for @tablesTitle.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get tablesTitle;

  /// No description provided for @searchTable.
  ///
  /// In en, this message translates to:
  /// **'Search table'**
  String get searchTable;

  /// No description provided for @filterBusy.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get filterBusy;

  /// No description provided for @filterFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get filterFree;

  /// No description provided for @tablesBusySummary.
  ///
  /// In en, this message translates to:
  /// **'{busy} of {total} tables busy'**
  String tablesBusySummary(int busy, int total);

  /// No description provided for @hallBusySummary.
  ///
  /// In en, this message translates to:
  /// **'{busy} of {total} busy'**
  String hallBusySummary(int busy, int total);

  /// No description provided for @seatsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} seats'**
  String seatsCount(int count);

  /// No description provided for @noWaiterAssigned.
  ///
  /// In en, this message translates to:
  /// **'No waiter'**
  String get noWaiterAssigned;

  /// No description provided for @tapToOpen.
  ///
  /// In en, this message translates to:
  /// **'Tap to open'**
  String get tapToOpen;

  /// No description provided for @tableFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get tableFree;

  /// No description provided for @tableOccupied.
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get tableOccupied;

  /// No description provided for @tableReserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get tableReserved;

  /// Table card state line when a booking is holding the table; {time} is the hour it was booked for
  ///
  /// In en, this message translates to:
  /// **'Booked {time}'**
  String tableReservedAt(String time);

  /// Table card state line once the booked party has been sat down
  ///
  /// In en, this message translates to:
  /// **'Seated {name}'**
  String tableReservedSeated(String name);

  /// Pill on a busy table card: orders on it nobody has accepted yet
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} new} other{{count} new}}'**
  String tableNewOrders(int count);

  /// No description provided for @noTablesMatch.
  ///
  /// In en, this message translates to:
  /// **'No tables match'**
  String get noTablesMatch;

  /// No description provided for @noTablesMatchHint.
  ///
  /// In en, this message translates to:
  /// **'Clear the search or switch the filter'**
  String get noTablesMatchHint;

  /// No description provided for @backToTables.
  ///
  /// In en, this message translates to:
  /// **'Tables'**
  String get backToTables;

  /// No description provided for @noOpenTicket.
  ///
  /// In en, this message translates to:
  /// **'no open ticket'**
  String get noOpenTicket;

  /// No description provided for @openOrdersDue.
  ///
  /// In en, this message translates to:
  /// **'{count} open · {due} due'**
  String openOrdersDue(int count, String due);

  /// No description provided for @noOrdersForTable.
  ///
  /// In en, this message translates to:
  /// **'No orders on this table for this filter'**
  String get noOrdersForTable;

  /// No description provided for @searchPhoneOrOrder.
  ///
  /// In en, this message translates to:
  /// **'Phone or order number'**
  String get searchPhoneOrOrder;

  /// No description provided for @searchTableOrOrder.
  ///
  /// In en, this message translates to:
  /// **'Table or order number'**
  String get searchTableOrOrder;

  /// No description provided for @assignedWaitersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} waiters'**
  String assignedWaitersCount(int count);

  /// No description provided for @billRest.
  ///
  /// In en, this message translates to:
  /// **'Bill the rest'**
  String get billRest;

  /// No description provided for @billAgain.
  ///
  /// In en, this message translates to:
  /// **'Print the bill again'**
  String get billAgain;

  /// No description provided for @billPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Print a bill'**
  String get billPickerTitle;

  /// No description provided for @billPickerByRounds.
  ///
  /// In en, this message translates to:
  /// **'bills print by round'**
  String get billPickerByRounds;

  /// No description provided for @billPickerAllInOne.
  ///
  /// In en, this message translates to:
  /// **'Every round on one bill'**
  String get billPickerAllInOne;

  /// No description provided for @billPickerRound.
  ///
  /// In en, this message translates to:
  /// **'Round {round}'**
  String billPickerRound(int round);

  /// No description provided for @billPickerRoundsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} rounds'**
  String billPickerRoundsCount(int count);

  /// No description provided for @billPickerDishes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} dish} other{{count} dishes}}'**
  String billPickerDishes(int count);

  /// No description provided for @billPickerCancelled.
  ///
  /// In en, this message translates to:
  /// **'{count} cancelled'**
  String billPickerCancelled(int count);

  /// No description provided for @billPickerAlreadyPrinted.
  ///
  /// In en, this message translates to:
  /// **'already on a bill'**
  String get billPickerAlreadyPrinted;

  /// No description provided for @billPickerReprint.
  ///
  /// In en, this message translates to:
  /// **'Print it again'**
  String get billPickerReprint;

  /// No description provided for @billPickerTimeOnly.
  ///
  /// In en, this message translates to:
  /// **'No dishes on this bill — the paper will carry the game time'**
  String get billPickerTimeOnly;

  /// No description provided for @billPickerNothingPicked.
  ///
  /// In en, this message translates to:
  /// **'Nothing picked'**
  String get billPickerNothingPicked;

  /// No description provided for @billPickerService.
  ///
  /// In en, this message translates to:
  /// **'Service {percent}%'**
  String billPickerService(int percent);

  /// No description provided for @billPickerDiscountShare.
  ///
  /// In en, this message translates to:
  /// **'Discount (this round\'s share)'**
  String get billPickerDiscountShare;

  /// No description provided for @billPickerOnTheBill.
  ///
  /// In en, this message translates to:
  /// **'On the bill'**
  String get billPickerOnTheBill;

  /// No description provided for @billPickerPrintAll.
  ///
  /// In en, this message translates to:
  /// **'Print one bill for everything'**
  String get billPickerPrintAll;

  /// No description provided for @billPickerPrintRound.
  ///
  /// In en, this message translates to:
  /// **'Print the bill for round {round}'**
  String billPickerPrintRound(int round);

  /// No description provided for @billPickerPrintRounds.
  ///
  /// In en, this message translates to:
  /// **'Print a bill · {count} rounds'**
  String billPickerPrintRounds(int count);

  /// No description provided for @billPickerAlready.
  ///
  /// In en, this message translates to:
  /// **'{count} already billed'**
  String billPickerAlready(int count);

  /// No description provided for @ingredientsHint.
  ///
  /// In en, this message translates to:
  /// **'Ingredients (comma separated)'**
  String get ingredientsHint;

  /// No description provided for @prepTimeHint.
  ///
  /// In en, this message translates to:
  /// **'Prep time'**
  String get prepTimeHint;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get minutesShort;

  /// No description provided for @cancelRequestBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'A dish refusal is waiting'**
  String get cancelRequestBannerTitle;

  /// No description provided for @cancelRequestBannerBody.
  ///
  /// In en, this message translates to:
  /// **'{dish} · {table}'**
  String cancelRequestBannerBody(String dish, String table);

  /// No description provided for @cancelRequestBannerBodyNoTable.
  ///
  /// In en, this message translates to:
  /// **'{dish}'**
  String cancelRequestBannerBodyNoTable(String dish);

  /// No description provided for @comboOfDishes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Combo · {count} dish} other{Combo · {count} dishes}}'**
  String comboOfDishes(int count);

  /// No description provided for @comboSlotIncluded.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total} · included'**
  String comboSlotIncluded(int index, int total);

  /// No description provided for @comboSlotChoice.
  ///
  /// In en, this message translates to:
  /// **'{index} of {total} · {slot} to choose'**
  String comboSlotChoice(int index, int total, String slot);

  /// No description provided for @comboSwap.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get comboSwap;

  /// No description provided for @comboPrice.
  ///
  /// In en, this message translates to:
  /// **'Combo {price}'**
  String comboPrice(String price);

  /// No description provided for @comboPriceWithExtras.
  ///
  /// In en, this message translates to:
  /// **'Combo {price} + extras {extras}'**
  String comboPriceWithExtras(String price, String extras);

  /// No description provided for @comboSaving.
  ///
  /// In en, this message translates to:
  /// **'you save {amount}'**
  String comboSaving(String amount);

  /// No description provided for @addToCartShort.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addToCartShort;

  /// No description provided for @addPortion.
  ///
  /// In en, this message translates to:
  /// **'Add portion'**
  String get addPortion;

  /// No description provided for @portionNameHint.
  ///
  /// In en, this message translates to:
  /// **'Small / 30 cm'**
  String get portionNameHint;

  /// No description provided for @portionDeltaHint.
  ///
  /// In en, this message translates to:
  /// **'Adds to the price'**
  String get portionDeltaHint;

  /// No description provided for @portionLabel.
  ///
  /// In en, this message translates to:
  /// **'Portion'**
  String get portionLabel;

  /// No description provided for @portionRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a portion'**
  String get portionRequired;

  /// No description provided for @addOnsLabel.
  ///
  /// In en, this message translates to:
  /// **'Add-ons'**
  String get addOnsLabel;

  /// No description provided for @basketEmpty.
  ///
  /// In en, this message translates to:
  /// **'Basket is empty'**
  String get basketEmpty;

  /// No description provided for @orderDetails.
  ///
  /// In en, this message translates to:
  /// **'Order details'**
  String get orderDetails;

  /// No description provided for @orderDetailsUntouched.
  ///
  /// In en, this message translates to:
  /// **'Dine in · no comment'**
  String get orderDetailsUntouched;

  /// Joins the last two items of a short list named in a sentence: address and phone
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get listJoinAnd;

  /// No description provided for @orderDetailsMissing.
  ///
  /// In en, this message translates to:
  /// **'Please add {what}'**
  String orderDetailsMissing(String what);

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @servingMethod.
  ///
  /// In en, this message translates to:
  /// **'Serving'**
  String get servingMethod;

  /// No description provided for @fieldPhone.
  ///
  /// In en, this message translates to:
  /// **'phone'**
  String get fieldPhone;

  /// No description provided for @fieldAddress.
  ///
  /// In en, this message translates to:
  /// **'address'**
  String get fieldAddress;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @orderNumberSent.
  ///
  /// In en, this message translates to:
  /// **'Order № {number} sent'**
  String orderNumberSent(int number);

  /// No description provided for @fieldTable.
  ///
  /// In en, this message translates to:
  /// **'table'**
  String get fieldTable;

  /// No description provided for @writeOffOpen.
  ///
  /// In en, this message translates to:
  /// **'Close without paying'**
  String get writeOffOpen;

  /// No description provided for @writeOffExplain.
  ///
  /// In en, this message translates to:
  /// **'{amount} will not be collected. It is recorded against this order, with your name on it.'**
  String writeOffExplain(String amount);

  /// No description provided for @writeOffReason.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get writeOffReason;

  /// No description provided for @writeOffReasonHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. the manager ate on the house'**
  String get writeOffReasonHint;

  /// No description provided for @writeOffConfirm.
  ///
  /// In en, this message translates to:
  /// **'Write off {amount} and close'**
  String writeOffConfirm(String amount);

  /// No description provided for @moneyDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Money on this bill'**
  String get moneyDialogTitle;

  /// No description provided for @moneyDialogHowMuch.
  ///
  /// In en, this message translates to:
  /// **'How it adds up'**
  String get moneyDialogHowMuch;

  /// No description provided for @moneyDialogHowPaid.
  ///
  /// In en, this message translates to:
  /// **'How it was paid'**
  String get moneyDialogHowPaid;

  /// No description provided for @moneyDialogNothingPaid.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been taken yet'**
  String get moneyDialogNothingPaid;

  /// No description provided for @moneyDialogWrittenOff.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get moneyDialogWrittenOff;

  /// No description provided for @moneyDialogOpen.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get moneyDialogOpen;

  /// No description provided for @roundLabel.
  ///
  /// In en, this message translates to:
  /// **'ROUND {number}'**
  String roundLabel(int number);

  /// No description provided for @paymentReceived.
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get paymentReceived;

  /// No description provided for @paymentReceivedHintCash.
  ///
  /// In en, this message translates to:
  /// **'More than owed — we work out the change'**
  String get paymentReceivedHintCash;

  /// No description provided for @paymentReceivedHintCard.
  ///
  /// In en, this message translates to:
  /// **'No more than the remainder'**
  String get paymentReceivedHintCard;

  /// No description provided for @paymentCardTooBig.
  ///
  /// In en, this message translates to:
  /// **'A card cannot be charged more than is owed'**
  String get paymentCardTooBig;

  /// No description provided for @paymentApplied.
  ///
  /// In en, this message translates to:
  /// **'Goes to the bill'**
  String get paymentApplied;

  /// No description provided for @paymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentTitle;

  /// No description provided for @paymentCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentCash;

  /// No description provided for @paymentCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get paymentCard;

  /// No description provided for @paymentTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get paymentTotal;

  /// No description provided for @paymentPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentPaid;

  /// No description provided for @paymentDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get paymentDue;

  /// No description provided for @paymentChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get paymentChange;

  /// No description provided for @paymentCardLastFour.
  ///
  /// In en, this message translates to:
  /// **'Last 4 digits'**
  String get paymentCardLastFour;

  /// No description provided for @paymentTake.
  ///
  /// In en, this message translates to:
  /// **'Take {amount}'**
  String paymentTake(String amount);

  /// No description provided for @paymentHalf.
  ///
  /// In en, this message translates to:
  /// **'Half'**
  String get paymentHalf;

  /// No description provided for @paymentAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get paymentAll;

  /// No description provided for @statusServed.
  ///
  /// In en, this message translates to:
  /// **'Served'**
  String get statusServed;

  /// No description provided for @stoplisted.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get stoplisted;

  /// No description provided for @printerRoleLabel.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get printerRoleLabel;

  /// No description provided for @printerRoleKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen station'**
  String get printerRoleKitchen;

  /// No description provided for @printerRoleReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get printerRoleReceipt;

  /// No description provided for @receiptPrinter.
  ///
  /// In en, this message translates to:
  /// **'Receipt printer'**
  String get receiptPrinter;

  /// No description provided for @oneReceiptPerBranch.
  ///
  /// In en, this message translates to:
  /// **'One receipt printer per branch — saving replaces the current one.'**
  String get oneReceiptPerBranch;

  /// No description provided for @deleteReceiptPrinter.
  ///
  /// In en, this message translates to:
  /// **'Remove the receipt printer'**
  String get deleteReceiptPrinter;

  /// No description provided for @deleteReceiptPrinterConfirm.
  ///
  /// In en, this message translates to:
  /// **'Receipts will stop printing until another is set. Remove it?'**
  String get deleteReceiptPrinterConfirm;

  /// No description provided for @pleaseEnterPrinterIp.
  ///
  /// In en, this message translates to:
  /// **'Enter the printer IP address'**
  String get pleaseEnterPrinterIp;

  /// No description provided for @invalidIpAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid IPv4 address'**
  String get invalidIpAddress;

  /// No description provided for @invalidPort.
  ///
  /// In en, this message translates to:
  /// **'Port must be between 1 and 65535'**
  String get invalidPort;

  /// No description provided for @deleteStationDetach.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} dish routes here and will be left without a printer.} other{{count} dishes route here and will be left without a printer.}}'**
  String deleteStationDetach(int count);

  /// No description provided for @kitchenStation.
  ///
  /// In en, this message translates to:
  /// **'Kitchen station'**
  String get kitchenStation;

  /// No description provided for @kitchenStationHint.
  ///
  /// In en, this message translates to:
  /// **'Where this dish\'s ticket prints'**
  String get kitchenStationHint;

  /// No description provided for @noKitchenStation.
  ///
  /// In en, this message translates to:
  /// **'Not routed'**
  String get noKitchenStation;

  /// No description provided for @noStationsConfigured.
  ///
  /// In en, this message translates to:
  /// **'No stations yet — add one under Printers'**
  String get noStationsConfigured;

  /// No description provided for @stationDishesNotPrinting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} dish routes here and is not printing} other{{count} dishes route here and are not printing}}'**
  String stationDishesNotPrinting(int count);

  /// No description provided for @testPrinter.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get testPrinter;

  /// No description provided for @printerReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get printerReady;

  /// No description provided for @printerPaperLow.
  ///
  /// In en, this message translates to:
  /// **'Paper low'**
  String get printerPaperLow;

  /// No description provided for @printerFaultPaperOut.
  ///
  /// In en, this message translates to:
  /// **'Out of paper'**
  String get printerFaultPaperOut;

  /// No description provided for @printerFaultCoverOpen.
  ///
  /// In en, this message translates to:
  /// **'Cover open'**
  String get printerFaultCoverOpen;

  /// No description provided for @printerFaultOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get printerFaultOffline;

  /// No description provided for @printerFaultUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Not answering'**
  String get printerFaultUnreachable;

  /// No description provided for @printerStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Answered, but reports no status'**
  String get printerStatusUnknown;

  /// No description provided for @pleaseSelectStation.
  ///
  /// In en, this message translates to:
  /// **'Choose where this dish is made'**
  String get pleaseSelectStation;

  /// No description provided for @kitchenStationRequired.
  ///
  /// In en, this message translates to:
  /// **'Every dish prints somewhere'**
  String get kitchenStationRequired;

  /// No description provided for @stationHasDishes.
  ///
  /// In en, this message translates to:
  /// **'Move its dishes to another station first'**
  String get stationHasDishes;

  /// No description provided for @ticketDestination.
  ///
  /// In en, this message translates to:
  /// **'Tickets go to'**
  String get ticketDestination;

  /// No description provided for @ticketModePrinter.
  ///
  /// In en, this message translates to:
  /// **'Printer'**
  String get ticketModePrinter;

  /// No description provided for @ticketModeScreen.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get ticketModeScreen;

  /// No description provided for @ticketModeBoth.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get ticketModeBoth;

  /// No description provided for @stationOnScreen.
  ///
  /// In en, this message translates to:
  /// **'On screen'**
  String get stationOnScreen;

  /// No description provided for @joinTables.
  ///
  /// In en, this message translates to:
  /// **'Join tables'**
  String get joinTables;

  /// No description provided for @joinedTables.
  ///
  /// In en, this message translates to:
  /// **'Joined tables'**
  String get joinedTables;

  /// No description provided for @joinTablesHint.
  ///
  /// In en, this message translates to:
  /// **'Tables in this hall. An open bill at a joined table moves to {name} as a separate bill.'**
  String joinTablesHint(String name);

  /// No description provided for @noFreeTablesToJoin.
  ///
  /// In en, this message translates to:
  /// **'No free tables left in this hall'**
  String get noFreeTablesToJoin;

  /// No description provided for @splitTables.
  ///
  /// In en, this message translates to:
  /// **'Split them apart'**
  String get splitTables;

  /// No description provided for @joinAction.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinAction;

  /// No description provided for @moveOrder.
  ///
  /// In en, this message translates to:
  /// **'Move to another table'**
  String get moveOrder;

  /// No description provided for @moveOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Free tables. The order keeps its number and everything on it.'**
  String get moveOrderHint;

  /// No description provided for @noFreeTablesToMove.
  ///
  /// In en, this message translates to:
  /// **'No free tables right now'**
  String get noFreeTablesToMove;

  /// No description provided for @moveAction.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get moveAction;

  /// No description provided for @orderMoved.
  ///
  /// In en, this message translates to:
  /// **'Order moved to {name}'**
  String orderMoved(String name);

  /// No description provided for @orderTypeStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get orderTypeStaff;

  /// No description provided for @staffForWhom.
  ///
  /// In en, this message translates to:
  /// **'For whom (optional)'**
  String get staffForWhom;

  /// No description provided for @moveOrderAnywhereHint.
  ///
  /// In en, this message translates to:
  /// **'Any table: at a busy one the order becomes a separate bill. Or take it off the tables.'**
  String get moveOrderAnywhereHint;

  /// No description provided for @moveTableBusy.
  ///
  /// In en, this message translates to:
  /// **'busy — a separate bill'**
  String get moveTableBusy;

  /// No description provided for @moveWithoutTable.
  ///
  /// In en, this message translates to:
  /// **'Without a table'**
  String get moveWithoutTable;

  /// No description provided for @orderMovedToKind.
  ///
  /// In en, this message translates to:
  /// **'Order moved: {kind}'**
  String orderMovedToKind(String kind);

  /// No description provided for @moveNeedsAddress.
  ///
  /// In en, this message translates to:
  /// **'A delivery needs an address'**
  String get moveNeedsAddress;

  /// No description provided for @moveIntoOrder.
  ///
  /// In en, this message translates to:
  /// **'Into another order'**
  String get moveIntoOrder;

  /// No description provided for @moveIntoOrderHint.
  ///
  /// In en, this message translates to:
  /// **'The dishes go into the chosen order and this one is cancelled empty. The address, courier and delivery stay the chosen order\'s.'**
  String get moveIntoOrderHint;

  /// No description provided for @moveIntoOrderNone.
  ///
  /// In en, this message translates to:
  /// **'No other open orders of this kind'**
  String get moveIntoOrderNone;

  /// No description provided for @orderMergedInto.
  ///
  /// In en, this message translates to:
  /// **'Order merged into #{number}'**
  String orderMergedInto(String number);

  /// No description provided for @mergeNeedsNewerBox.
  ///
  /// In en, this message translates to:
  /// **'The box cannot merge orders yet — update the box'**
  String get mergeNeedsNewerBox;

  /// No description provided for @noLiveOrders.
  ///
  /// In en, this message translates to:
  /// **'No open orders'**
  String get noLiveOrders;

  /// No description provided for @reservations.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get reservations;

  /// No description provided for @reservationsSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} today'**
  String reservationsSummary(int count);

  /// No description provided for @bookingNew.
  ///
  /// In en, this message translates to:
  /// **'New booking'**
  String get bookingNew;

  /// No description provided for @bookingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get bookingConfirm;

  /// No description provided for @bookingDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get bookingDecline;

  /// No description provided for @bookingSeat.
  ///
  /// In en, this message translates to:
  /// **'Seat them'**
  String get bookingSeat;

  /// No description provided for @bookingNoShow.
  ///
  /// In en, this message translates to:
  /// **'No show'**
  String get bookingNoShow;

  /// No description provided for @bookingAssignTable.
  ///
  /// In en, this message translates to:
  /// **'Give it a table'**
  String get bookingAssignTable;

  /// No description provided for @bookingChangeTable.
  ///
  /// In en, this message translates to:
  /// **'Change table'**
  String get bookingChangeTable;

  /// No description provided for @receiptLogoTitle.
  ///
  /// In en, this message translates to:
  /// **'Logo on the bill'**
  String get receiptLogoTitle;

  /// No description provided for @receiptLogoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Printed at the top of the guest receipt'**
  String get receiptLogoSubtitle;

  /// No description provided for @receiptLogoNone.
  ///
  /// In en, this message translates to:
  /// **'No logo on the bill'**
  String get receiptLogoNone;

  /// No description provided for @receiptLogoHint.
  ///
  /// In en, this message translates to:
  /// **'A PNG, flat black on white. The printer has no grey: pale colours and thin lines disappear.'**
  String get receiptLogoHint;

  /// No description provided for @receiptLogoChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get receiptLogoChoose;

  /// No description provided for @receiptLogoReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get receiptLogoReplace;

  /// No description provided for @receiptLogoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get receiptLogoRemove;

  /// No description provided for @receiptLogoSize.
  ///
  /// In en, this message translates to:
  /// **'{width}×{height} dots on paper'**
  String receiptLogoSize(int width, int height);

  /// No description provided for @loginOtherTenant.
  ///
  /// In en, this message translates to:
  /// **'Hand this till to another branch'**
  String get loginOtherTenant;

  /// No description provided for @setupCancel.
  ///
  /// In en, this message translates to:
  /// **'Leave it as it is'**
  String get setupCancel;

  /// No description provided for @setupHandoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Hand this till to another branch'**
  String get setupHandoverTitle;

  /// No description provided for @setupHandoverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This till already belongs to a branch. Signing in with a different owner account erases it and pulls their branch instead.'**
  String get setupHandoverSubtitle;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up this till'**
  String get setupTitle;

  /// No description provided for @setupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This box does not belong to a branch yet. Sign in with the owner account to bind it.'**
  String get setupSubtitle;

  /// No description provided for @setupWipeWarning.
  ///
  /// In en, this message translates to:
  /// **'Binding erases everything on this box and pulls the branch fresh from the server. Orders and payments not yet sent to the server are lost for good. Do not do this on a till that is working a shift.'**
  String get setupWipeWarning;

  /// No description provided for @setupWipeConfirm.
  ///
  /// In en, this message translates to:
  /// **'I understand this box will be wiped and unsent orders lost'**
  String get setupWipeConfirm;

  /// No description provided for @setupOwnerLogin.
  ///
  /// In en, this message translates to:
  /// **'Owner phone'**
  String get setupOwnerLogin;

  /// No description provided for @setupOwnerPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get setupOwnerPassword;

  /// No description provided for @setupBind.
  ///
  /// In en, this message translates to:
  /// **'Bind to a branch'**
  String get setupBind;

  /// No description provided for @setupWorking.
  ///
  /// In en, this message translates to:
  /// **'Wiping the box and pulling the branch. This can take a few minutes.'**
  String get setupWorking;

  /// No description provided for @setupWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'The server did not accept that phone or password'**
  String get setupWrongCredentials;

  /// No description provided for @setupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not bind this box'**
  String get setupFailed;

  /// No description provided for @setupNeedsManager.
  ///
  /// In en, this message translates to:
  /// **'Sign in as the owner or a manager, then open System settings → Printers.'**
  String get setupNeedsManager;

  /// No description provided for @loginHandoverInSettings.
  ///
  /// In en, this message translates to:
  /// **'To hand this till to another branch, sign in as the owner or a manager and open System settings → Printers.'**
  String get loginHandoverInSettings;

  /// No description provided for @setupNeedsLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended'**
  String get setupNeedsLoginTitle;

  /// No description provided for @setupNeedsManagerTitle.
  ///
  /// In en, this message translates to:
  /// **'Only a manager can hand this till over'**
  String get setupNeedsManagerTitle;

  /// No description provided for @setupNeedsLogin.
  ///
  /// In en, this message translates to:
  /// **'Sign in again and repeat the handover.'**
  String get setupNeedsLogin;

  /// No description provided for @setupUnsentCount.
  ///
  /// In en, this message translates to:
  /// **'Not yet sent to the server, records: {count}'**
  String setupUnsentCount(int count);

  /// No description provided for @loginTillStopped.
  ///
  /// In en, this message translates to:
  /// **'This till is not syncing with the server'**
  String get loginTillStopped;

  /// No description provided for @setupPickBranch.
  ///
  /// In en, this message translates to:
  /// **'Which branch is this till?'**
  String get setupPickBranch;

  /// No description provided for @setupPickBranchHint.
  ///
  /// In en, this message translates to:
  /// **'This account runs several. The one you pick is the one this box will hold.'**
  String get setupPickBranchHint;

  /// No description provided for @setupBackToOwner.
  ///
  /// In en, this message translates to:
  /// **'Sign in as someone else'**
  String get setupBackToOwner;

  /// No description provided for @setupBound.
  ///
  /// In en, this message translates to:
  /// **'Bound to {branch}'**
  String setupBound(String branch);

  /// No description provided for @setupBoundHint.
  ///
  /// In en, this message translates to:
  /// **'The data is being pulled. Staff can sign in now.'**
  String get setupBoundHint;

  /// No description provided for @setupContinue.
  ///
  /// In en, this message translates to:
  /// **'Go to sign in'**
  String get setupContinue;

  /// No description provided for @bookingOverrideTitle.
  ///
  /// In en, this message translates to:
  /// **'Seated at a booked table'**
  String get bookingOverrideTitle;

  /// No description provided for @bookingOverrideBody.
  ///
  /// In en, this message translates to:
  /// **'{table} was held for {name} at {time}'**
  String bookingOverrideBody(String table, String name, String time);

  /// No description provided for @bookingOverrideBy.
  ///
  /// In en, this message translates to:
  /// **'Seated by {who}'**
  String bookingOverrideBy(String who);

  /// No description provided for @bookingPreorder.
  ///
  /// In en, this message translates to:
  /// **'Ordered ahead'**
  String get bookingPreorder;

  /// No description provided for @bookingPreorderWaiting.
  ///
  /// In en, this message translates to:
  /// **'The kitchen is told at {time}'**
  String bookingPreorderWaiting(String time);

  /// No description provided for @bookingPreorderCooking.
  ///
  /// In en, this message translates to:
  /// **'With the kitchen since {time}'**
  String bookingPreorderCooking(String time);

  /// No description provided for @bookingPreorderHeld.
  ///
  /// In en, this message translates to:
  /// **'Waiting for its hour'**
  String get bookingPreorderHeld;

  /// No description provided for @bookingPreorderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Called off'**
  String get bookingPreorderCancelled;

  /// No description provided for @bookingNoTable.
  ///
  /// In en, this message translates to:
  /// **'no table yet'**
  String get bookingNoTable;

  /// No description provided for @bookingGuests.
  ///
  /// In en, this message translates to:
  /// **'{count} guests'**
  String bookingGuests(int count);

  /// No description provided for @bookingsNoTable.
  ///
  /// In en, this message translates to:
  /// **'No table yet'**
  String get bookingsNoTable;

  /// Сводка стола в списке броней: ближайший час и сколько броней
  ///
  /// In en, this message translates to:
  /// **'{count,plural, =1{{at} · one booking} other{{at} · {count} bookings}}'**
  String bookingsOnTable(int count, Object at);

  /// No description provided for @bookingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing booked yet'**
  String get bookingsEmpty;

  /// No description provided for @bookingArrived.
  ///
  /// In en, this message translates to:
  /// **'New booking: {name}'**
  String bookingArrived(String name);

  /// No description provided for @bookingStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Not answered'**
  String get bookingStatusPending;

  /// No description provided for @bookingStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get bookingStatusConfirmed;

  /// No description provided for @bookingStatusSeated.
  ///
  /// In en, this message translates to:
  /// **'Seated'**
  String get bookingStatusSeated;

  /// No description provided for @bookingStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get bookingStatusCompleted;

  /// No description provided for @bookingStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bookingStatusCancelled;

  /// No description provided for @bookingStatusNoShow.
  ///
  /// In en, this message translates to:
  /// **'Nobody came'**
  String get bookingStatusNoShow;

  /// No description provided for @bookingGuestName.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get bookingGuestName;

  /// No description provided for @bookingPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get bookingPhone;

  /// No description provided for @bookingWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get bookingWhen;

  /// No description provided for @bookingGuestsCount.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get bookingGuestsCount;

  /// No description provided for @bookingUntil.
  ///
  /// In en, this message translates to:
  /// **'Until'**
  String get bookingUntil;

  /// No description provided for @bookingUntilAny.
  ///
  /// In en, this message translates to:
  /// **'As long as they like'**
  String get bookingUntilAny;

  /// No description provided for @bookingFreeFrom.
  ///
  /// In en, this message translates to:
  /// **'Table free from {at}'**
  String bookingFreeFrom(String at);

  /// No description provided for @bookingClearEnd.
  ///
  /// In en, this message translates to:
  /// **'Clear the time'**
  String get bookingClearEnd;

  /// No description provided for @bookingLastsHours.
  ///
  /// In en, this message translates to:
  /// **'{count,plural, =1{1 hour} other{{count} hours}}'**
  String bookingLastsHours(int count);

  /// No description provided for @bookingLastsMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String bookingLastsMinutes(int count);

  /// No description provided for @bookingTooLong.
  ///
  /// In en, this message translates to:
  /// **'No longer than 12 hours'**
  String get bookingTooLong;

  /// No description provided for @bookingNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get bookingNotes;

  /// No description provided for @orderStatusPending.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get orderStatusPending;

  /// No description provided for @orderSettledAt.
  ///
  /// In en, this message translates to:
  /// **'closed {when}'**
  String orderSettledAt(String when);

  /// No description provided for @orderWaiting.
  ///
  /// In en, this message translates to:
  /// **'waiting {age}'**
  String orderWaiting(String age);

  /// No description provided for @ageMinutes.
  ///
  /// In en, this message translates to:
  /// **'{m} min'**
  String ageMinutes(int m);

  /// No description provided for @ageHours.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String ageHours(int h, int m);

  /// No description provided for @ageDays.
  ///
  /// In en, this message translates to:
  /// **'{d} d {h} h'**
  String ageDays(int d, int h);

  /// No description provided for @orderStatusAwaitingAcceptance.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be accepted'**
  String get orderStatusAwaitingAcceptance;

  /// No description provided for @orderStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get orderStatusAccepted;

  /// No description provided for @orderStatusCooking.
  ///
  /// In en, this message translates to:
  /// **'Cooking'**
  String get orderStatusCooking;

  /// No description provided for @orderStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get orderStatusReady;

  /// No description provided for @orderStatusServed.
  ///
  /// In en, this message translates to:
  /// **'Served'**
  String get orderStatusServed;

  /// No description provided for @orderStatusOutForDelivery.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get orderStatusOutForDelivery;

  /// No description provided for @orderStatusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderStatusDelivered;

  /// No description provided for @handOverOrder.
  ///
  /// In en, this message translates to:
  /// **'Hand over'**
  String get handOverOrder;

  /// No description provided for @orderHandedOver.
  ///
  /// In en, this message translates to:
  /// **'Handed over'**
  String get orderHandedOver;

  /// No description provided for @orderStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get orderStatusClosed;

  /// No description provided for @orderStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderStatusCancelled;

  /// No description provided for @dishNote.
  ///
  /// In en, this message translates to:
  /// **'Note for the kitchen'**
  String get dishNote;

  /// No description provided for @dishNoteHint.
  ///
  /// In en, this message translates to:
  /// **'no onions, well done…'**
  String get dishNoteHint;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summary;

  /// No description provided for @navSubSummary.
  ///
  /// In en, this message translates to:
  /// **'How the day is going'**
  String get navSubSummary;

  /// No description provided for @periodToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get periodToday;

  /// No description provided for @periodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get periodWeek;

  /// No description provided for @periodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get periodMonth;

  /// No description provided for @periodAll.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get periodAll;

  /// No description provided for @reportTurnover.
  ///
  /// In en, this message translates to:
  /// **'Takings'**
  String get reportTurnover;

  /// No description provided for @reportRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get reportRefresh;

  /// No description provided for @reportPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get reportPrint;

  /// No description provided for @reportPrintNothing.
  ///
  /// In en, this message translates to:
  /// **'The report has not loaded yet — nothing to print'**
  String get reportPrintNothing;

  /// No description provided for @reportOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get reportOrders;

  /// No description provided for @reportAverageCheck.
  ///
  /// In en, this message translates to:
  /// **'Average bill'**
  String get reportAverageCheck;

  /// No description provided for @reportServiceCharge.
  ///
  /// In en, this message translates to:
  /// **'Service charge'**
  String get reportServiceCharge;

  /// No description provided for @reportDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Discounts'**
  String get reportDiscounts;

  /// No description provided for @reportWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get reportWriteOff;

  /// No description provided for @reportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled orders'**
  String get reportCancelled;

  /// No description provided for @reportByHour.
  ///
  /// In en, this message translates to:
  /// **'When the room fills up'**
  String get reportByHour;

  /// No description provided for @reportGroupHours.
  ///
  /// In en, this message translates to:
  /// **'By hour'**
  String get reportGroupHours;

  /// No description provided for @reportGroupWeekdays.
  ///
  /// In en, this message translates to:
  /// **'By weekday'**
  String get reportGroupWeekdays;

  /// No description provided for @weekdayMonShort.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get weekdayMonShort;

  /// No description provided for @weekdayTueShort.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get weekdayTueShort;

  /// No description provided for @weekdayWedShort.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get weekdayWedShort;

  /// No description provided for @weekdayThuShort.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get weekdayThuShort;

  /// No description provided for @weekdayFriShort.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get weekdayFriShort;

  /// No description provided for @weekdaySatShort.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get weekdaySatShort;

  /// No description provided for @weekdaySunShort.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get weekdaySunShort;

  /// No description provided for @reportTopDishes.
  ///
  /// In en, this message translates to:
  /// **'What sells'**
  String get reportTopDishes;

  /// No description provided for @reportKitchen.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get reportKitchen;

  /// No description provided for @reportCookTime.
  ///
  /// In en, this message translates to:
  /// **'Time to ready'**
  String get reportCookTime;

  /// Summary figure: dishes marked ready far too late to be cooking time
  ///
  /// In en, this message translates to:
  /// **'Left on the screen'**
  String get reportForgottenTickets;

  /// Note under the kitchen figures saying what the forgotten count is
  ///
  /// In en, this message translates to:
  /// **'Dishes marked ready more than 2 hours after they were sent to the kitchen. Not counted in the time above.'**
  String get reportForgottenHint;

  /// No description provided for @reportCooked.
  ///
  /// In en, this message translates to:
  /// **'Dishes put up'**
  String get reportCooked;

  /// No description provided for @reportRefusals.
  ///
  /// In en, this message translates to:
  /// **'Refused by the kitchen'**
  String get reportRefusals;

  /// No description provided for @reportNoScreenKitchen.
  ///
  /// In en, this message translates to:
  /// **'No kitchen screen has answered in this period'**
  String get reportNoScreenKitchen;

  /// No description provided for @reportNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been settled in this period yet'**
  String get reportNothingYet;

  /// No description provided for @reportMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String reportMinutes(int count);

  /// No description provided for @reportPieces.
  ///
  /// In en, this message translates to:
  /// **'{count} pcs'**
  String reportPieces(int count);

  /// No description provided for @printerLanguage.
  ///
  /// In en, this message translates to:
  /// **'Prints in'**
  String get printerLanguage;

  /// No description provided for @deliveryOrdersSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no orders in progress} one{{count} order in progress} other{{count} orders in progress}}'**
  String deliveryOrdersSummary(int count);

  /// No description provided for @noDeliveryOrders.
  ///
  /// In en, this message translates to:
  /// **'No delivery orders yet'**
  String get noDeliveryOrders;

  /// No description provided for @menuEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'The catalog on this server has no active categories with dishes'**
  String get menuEmptyHint;

  /// No description provided for @needsSettingsRight.
  ///
  /// In en, this message translates to:
  /// **'Only a manager can change the receipt printer'**
  String get needsSettingsRight;

  /// Starts a delivery or takeaway order from the orders screen, where the cashier already is when the phone rings
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get newOrder;

  /// No description provided for @newOrderClearsBasketTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new order?'**
  String get newOrderClearsBasketTitle;

  /// No description provided for @newOrderClearsBasket.
  ///
  /// In en, this message translates to:
  /// **'The basket still holds {count, plural, one{{count} line} other{{count} lines}} for another order — {type}. Starting a new one empties it.'**
  String newOrderClearsBasket(int count, String type);

  /// No description provided for @newOrderStart.
  ///
  /// In en, this message translates to:
  /// **'Start a new one'**
  String get newOrderStart;

  /// No description provided for @newOrderBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'New order #{number}'**
  String newOrderBannerTitle(String number);

  /// No description provided for @newOrderBannerBody.
  ///
  /// In en, this message translates to:
  /// **'Arrived at {where}'**
  String newOrderBannerBody(String where);

  /// No description provided for @couriers.
  ///
  /// In en, this message translates to:
  /// **'Couriers'**
  String get couriers;

  /// No description provided for @courierPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get courierPhone;

  /// No description provided for @courierName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get courierName;

  /// No description provided for @courierVehicle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get courierVehicle;

  /// No description provided for @vehicleBike.
  ///
  /// In en, this message translates to:
  /// **'Bike'**
  String get vehicleBike;

  /// No description provided for @vehicleCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get vehicleCar;

  /// No description provided for @vehicleOnFoot.
  ///
  /// In en, this message translates to:
  /// **'On foot'**
  String get vehicleOnFoot;

  /// No description provided for @noCouriersYet.
  ///
  /// In en, this message translates to:
  /// **'No couriers yet. Add the first one!'**
  String get noCouriersYet;

  /// No description provided for @courierFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get courierFree;

  /// No description provided for @waitingForCourier.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a courier'**
  String get waitingForCourier;

  /// No description provided for @assignCourier.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get assignCourier;

  /// No description provided for @pickCourier.
  ///
  /// In en, this message translates to:
  /// **'Who takes it'**
  String get pickCourier;

  /// No description provided for @statusPickedUp.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get statusPickedUp;

  /// No description provided for @statusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get statusDelivered;

  /// No description provided for @statusFailed.
  ///
  /// In en, this message translates to:
  /// **'Not delivered'**
  String get statusFailed;

  /// No description provided for @reassignCourier.
  ///
  /// In en, this message translates to:
  /// **'Hand to someone else'**
  String get reassignCourier;

  /// No description provided for @couriersInStaff.
  ///
  /// In en, this message translates to:
  /// **'Couriers'**
  String get couriersInStaff;

  /// No description provided for @pickCourierNote.
  ///
  /// In en, this message translates to:
  /// **'The courier gets a notification and accepts or declines'**
  String get pickCourierNote;

  /// No description provided for @courierOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get courierOffline;

  /// No description provided for @courierBusy.
  ///
  /// In en, this message translates to:
  /// **'On a run'**
  String get courierBusy;

  /// No description provided for @statusPendingAcceptance.
  ///
  /// In en, this message translates to:
  /// **'Waiting for their answer'**
  String get statusPendingAcceptance;

  /// No description provided for @statusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get statusAccepted;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get statusRejected;

  /// No description provided for @statusOnTheRoad.
  ///
  /// In en, this message translates to:
  /// **'On the road'**
  String get statusOnTheRoad;

  /// No description provided for @unassignCourier.
  ///
  /// In en, this message translates to:
  /// **'Take off the order'**
  String get unassignCourier;

  /// No description provided for @addCourier.
  ///
  /// In en, this message translates to:
  /// **'Add courier'**
  String get addCourier;

  /// No description provided for @addCourierNote.
  ///
  /// In en, this message translates to:
  /// **'A password, not a PIN — the courier signs in to their own app with it'**
  String get addCourierNote;

  /// No description provided for @courierPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get courierPassword;

  /// No description provided for @courierPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'The password needs at least four characters'**
  String get courierPasswordTooShort;

  /// No description provided for @standCourierDown.
  ///
  /// In en, this message translates to:
  /// **'Stand down'**
  String get standCourierDown;

  /// No description provided for @standCourierDownConfirm.
  ///
  /// In en, this message translates to:
  /// **'Take {name} off the roster? Their finished runs stay on record.'**
  String standCourierDownConfirm(Object name);

  /// No description provided for @courierStoodDown.
  ///
  /// In en, this message translates to:
  /// **'Off the line'**
  String get courierStoodDown;

  /// No description provided for @bringCourierBack.
  ///
  /// In en, this message translates to:
  /// **'Put back on'**
  String get bringCourierBack;

  /// No description provided for @receiptDesign.
  ///
  /// In en, this message translates to:
  /// **'Receipt design'**
  String get receiptDesign;

  /// No description provided for @receiptDesignSub.
  ///
  /// In en, this message translates to:
  /// **'The words around the order, as the printer will set them'**
  String get receiptDesignSub;

  /// No description provided for @receiptSlogan.
  ///
  /// In en, this message translates to:
  /// **'Slogan'**
  String get receiptSlogan;

  /// No description provided for @receiptSloganHint.
  ///
  /// In en, this message translates to:
  /// **'Fresh every morning'**
  String get receiptSloganHint;

  /// No description provided for @receiptAddressField.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get receiptAddressField;

  /// No description provided for @receiptAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Garassyzlyk 12, Ashgabat'**
  String get receiptAddressHint;

  /// No description provided for @receiptPhoneField.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get receiptPhoneField;

  /// No description provided for @receiptFooterField.
  ///
  /// In en, this message translates to:
  /// **'Last words'**
  String get receiptFooterField;

  /// No description provided for @receiptFooterHint.
  ///
  /// In en, this message translates to:
  /// **'Thank you — see you soon'**
  String get receiptFooterHint;

  /// No description provided for @receiptSizeNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get receiptSizeNormal;

  /// No description provided for @receiptSizeTall.
  ///
  /// In en, this message translates to:
  /// **'Tall'**
  String get receiptSizeTall;

  /// No description provided for @receiptSizeBig.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get receiptSizeBig;

  /// No description provided for @receiptShowLogo.
  ///
  /// In en, this message translates to:
  /// **'Print the logo'**
  String get receiptShowLogo;

  /// No description provided for @receiptShowQr.
  ///
  /// In en, this message translates to:
  /// **'Print the QR'**
  String get receiptShowQr;

  /// No description provided for @receiptPreview.
  ///
  /// In en, this message translates to:
  /// **'On paper'**
  String get receiptPreview;

  /// No description provided for @receiptPreviewQr.
  ///
  /// In en, this message translates to:
  /// **'QR code'**
  String get receiptPreviewQr;

  /// No description provided for @receiptFontNote.
  ///
  /// In en, this message translates to:
  /// **'A thermal printer prints with its own font, {width} characters to the line. Size, bold and centring are all it can be told.'**
  String receiptFontNote(int width);

  /// No description provided for @receiptSaved.
  ///
  /// In en, this message translates to:
  /// **'Receipt design saved'**
  String get receiptSaved;

  /// No description provided for @receiptTapHint.
  ///
  /// In en, this message translates to:
  /// **'On the left, what prints; on the right, how it lands on paper'**
  String get receiptTapHint;

  /// No description provided for @receiptSectionTop.
  ///
  /// In en, this message translates to:
  /// **'Top'**
  String get receiptSectionTop;

  /// No description provided for @receiptSectionTopSub.
  ///
  /// In en, this message translates to:
  /// **'Everything printed above the order'**
  String get receiptSectionTopSub;

  /// No description provided for @receiptSectionTable.
  ///
  /// In en, this message translates to:
  /// **'The table'**
  String get receiptSectionTable;

  /// No description provided for @receiptSectionTableSub.
  ///
  /// In en, this message translates to:
  /// **'The dishes and the figures, inside the frame'**
  String get receiptSectionTableSub;

  /// No description provided for @receiptSectionBottom.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get receiptSectionBottom;

  /// No description provided for @receiptSectionBottomSub.
  ///
  /// In en, this message translates to:
  /// **'Everything printed below the figures'**
  String get receiptSectionBottomSub;

  /// No description provided for @receiptSameWords.
  ///
  /// In en, this message translates to:
  /// **'The same words as above — they change together'**
  String get receiptSameWords;

  /// No description provided for @receiptPrintHere.
  ///
  /// In en, this message translates to:
  /// **'Print here'**
  String get receiptPrintHere;

  /// No description provided for @receiptNotPrinted.
  ///
  /// In en, this message translates to:
  /// **'not printed'**
  String get receiptNotPrinted;

  /// No description provided for @receiptStyleBoldShort.
  ///
  /// In en, this message translates to:
  /// **'bold'**
  String get receiptStyleBoldShort;

  /// No description provided for @receiptStyleBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get receiptStyleBold;

  /// No description provided for @receiptStyleSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get receiptStyleSize;

  /// No description provided for @receiptStyleFramedNote.
  ///
  /// In en, this message translates to:
  /// **'This block sits inside the table frame. A bigger face is twice as wide and the columns stop lining up, so only the weight changes here.'**
  String get receiptStyleFramedNote;

  /// No description provided for @receiptStyleReset.
  ///
  /// In en, this message translates to:
  /// **'Back to default'**
  String get receiptStyleReset;

  /// No description provided for @receiptBlockName.
  ///
  /// In en, this message translates to:
  /// **'Cafe name'**
  String get receiptBlockName;

  /// No description provided for @receiptBlockSlogan.
  ///
  /// In en, this message translates to:
  /// **'Slogan'**
  String get receiptBlockSlogan;

  /// No description provided for @receiptBlockAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get receiptBlockAddress;

  /// No description provided for @receiptBlockPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get receiptBlockPhone;

  /// No description provided for @receiptBlockOrder.
  ///
  /// In en, this message translates to:
  /// **'Order number and table'**
  String get receiptBlockOrder;

  /// No description provided for @receiptBlockStamp.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get receiptBlockStamp;

  /// No description provided for @receiptBlockTableHeader.
  ///
  /// In en, this message translates to:
  /// **'Table header'**
  String get receiptBlockTableHeader;

  /// No description provided for @receiptBlockItems.
  ///
  /// In en, this message translates to:
  /// **'Order lines'**
  String get receiptBlockItems;

  /// No description provided for @receiptBlockSummary.
  ///
  /// In en, this message translates to:
  /// **'Subtotals'**
  String get receiptBlockSummary;

  /// No description provided for @receiptBlockTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get receiptBlockTotal;

  /// No description provided for @receiptBlockQrCaption.
  ///
  /// In en, this message translates to:
  /// **'QR caption'**
  String get receiptBlockQrCaption;

  /// No description provided for @receiptBlockFooter.
  ///
  /// In en, this message translates to:
  /// **'The last words'**
  String get receiptBlockFooter;

  /// No description provided for @deliveryTab.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get deliveryTab;

  /// No description provided for @orderingTab.
  ///
  /// In en, this message translates to:
  /// **'Taking orders'**
  String get orderingTab;

  /// No description provided for @openingHoursTab.
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get openingHoursTab;

  /// No description provided for @deliveryHint.
  ///
  /// In en, this message translates to:
  /// **'Every delivery order is charged this. It used to be typed in by hand, so the same trip cost different amounts.'**
  String get deliveryHint;

  /// No description provided for @deliveryFeeField.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee'**
  String get deliveryFeeField;

  /// No description provided for @minOrderField.
  ///
  /// In en, this message translates to:
  /// **'Smallest order'**
  String get minOrderField;

  /// No description provided for @freeDeliveryFromField.
  ///
  /// In en, this message translates to:
  /// **'Free from'**
  String get freeDeliveryFromField;

  /// No description provided for @freeDeliveryOff.
  ///
  /// In en, this message translates to:
  /// **'Never free'**
  String get freeDeliveryOff;

  /// No description provided for @freeDeliveryHint.
  ///
  /// In en, this message translates to:
  /// **'Empty means delivery is never free. Zero would make it free for everyone.'**
  String get freeDeliveryHint;

  /// No description provided for @deliveryEtaField.
  ///
  /// In en, this message translates to:
  /// **'Delivery time, min'**
  String get deliveryEtaField;

  /// No description provided for @deliveryEtaFrom.
  ///
  /// In en, this message translates to:
  /// **'from'**
  String get deliveryEtaFrom;

  /// No description provided for @deliveryEtaTo.
  ///
  /// In en, this message translates to:
  /// **'to'**
  String get deliveryEtaTo;

  /// No description provided for @deliveryRadiusField.
  ///
  /// In en, this message translates to:
  /// **'Delivery radius, km'**
  String get deliveryRadiusField;

  /// No description provided for @courierFeeField.
  ///
  /// In en, this message translates to:
  /// **'Courier fee'**
  String get courierFeeField;

  /// No description provided for @orderingChannels.
  ///
  /// In en, this message translates to:
  /// **'Which orders we take'**
  String get orderingChannels;

  /// No description provided for @orderingChannelsHint.
  ///
  /// In en, this message translates to:
  /// **'These switches are about the guest — the tablets and the site. The till takes an order either way.'**
  String get orderingChannelsHint;

  /// No description provided for @channelDineIn.
  ///
  /// In en, this message translates to:
  /// **'At the table'**
  String get channelDineIn;

  /// No description provided for @channelDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get channelDelivery;

  /// No description provided for @channelTakeaway.
  ///
  /// In en, this message translates to:
  /// **'Takeaway'**
  String get channelTakeaway;

  /// No description provided for @pauseOrders.
  ///
  /// In en, this message translates to:
  /// **'Pause new orders'**
  String get pauseOrders;

  /// No description provided for @pauseOrdersHint.
  ///
  /// In en, this message translates to:
  /// **'The pause lifts itself; nobody has to remember to turn ordering back on.'**
  String get pauseOrdersHint;

  /// No description provided for @pauseForMinutes.
  ///
  /// In en, this message translates to:
  /// **'For {minutes} min'**
  String pauseForMinutes(int minutes);

  /// No description provided for @pausedUntil.
  ///
  /// In en, this message translates to:
  /// **'Orders paused until {time}'**
  String pausedUntil(String time);

  /// No description provided for @resumeOrders.
  ///
  /// In en, this message translates to:
  /// **'Resume orders'**
  String get resumeOrders;

  /// No description provided for @bookingRules.
  ///
  /// In en, this message translates to:
  /// **'Booking rules'**
  String get bookingRules;

  /// No description provided for @acceptsReservationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Take bookings'**
  String get acceptsReservationsLabel;

  /// No description provided for @allowsPreorderLabel.
  ///
  /// In en, this message translates to:
  /// **'Allow preorder'**
  String get allowsPreorderLabel;

  /// No description provided for @guestOnlySetting.
  ///
  /// In en, this message translates to:
  /// **'Applies on the guest side'**
  String get guestOnlySetting;

  /// No description provided for @bookingSlotLabel.
  ///
  /// In en, this message translates to:
  /// **'Slot step'**
  String get bookingSlotLabel;

  /// No description provided for @bookingHorizonLabel.
  ///
  /// In en, this message translates to:
  /// **'Booked ahead, days'**
  String get bookingHorizonLabel;

  /// No description provided for @tableHoldLabel.
  ///
  /// In en, this message translates to:
  /// **'Hold the table, min'**
  String get tableHoldLabel;

  /// No description provided for @lastSeatingLabel.
  ///
  /// In en, this message translates to:
  /// **'Last seating, min before closing'**
  String get lastSeatingLabel;

  /// No description provided for @hoursHint.
  ///
  /// In en, this message translates to:
  /// **'A day may hold several ranges — a lunch break, say. A range that closes before it opens runs past midnight.'**
  String get hoursHint;

  /// No description provided for @hoursOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open now, until {time}'**
  String hoursOpenNow(String time);

  /// No description provided for @hoursClosedNow.
  ///
  /// In en, this message translates to:
  /// **'Closed now, opens at {time}'**
  String hoursClosedNow(String time);

  /// No description provided for @hoursNotSet.
  ///
  /// In en, this message translates to:
  /// **'No hours set — the branch counts as open'**
  String get hoursNotSet;

  /// No description provided for @hoursClosedDay.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get hoursClosedDay;

  /// No description provided for @hoursAddRange.
  ///
  /// In en, this message translates to:
  /// **'Another range'**
  String get hoursAddRange;

  /// No description provided for @hoursSaved.
  ///
  /// In en, this message translates to:
  /// **'Opening hours saved'**
  String get hoursSaved;

  /// No description provided for @settingsSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSavedToast;

  /// No description provided for @specialDays.
  ///
  /// In en, this message translates to:
  /// **'Special dates'**
  String get specialDays;

  /// No description provided for @specialDaysHint.
  ///
  /// In en, this message translates to:
  /// **'Holidays and short days. They replace the weekly pattern on their own date.'**
  String get specialDaysHint;

  /// No description provided for @specialDayAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a date'**
  String get specialDayAdd;

  /// No description provided for @specialDayClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed all day'**
  String get specialDayClosed;

  /// No description provided for @specialDayNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get specialDayNote;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get weekdaySun;

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get weekdaySat;

  /// No description provided for @syncOnline.
  ///
  /// In en, this message translates to:
  /// **'In sync'**
  String get syncOnline;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'No link to the server'**
  String get syncOffline;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting to send'**
  String syncPending(int count);

  /// No description provided for @syncUnknown.
  ///
  /// In en, this message translates to:
  /// **'Link not checked yet'**
  String get syncUnknown;

  /// No description provided for @syncOffNote.
  ///
  /// In en, this message translates to:
  /// **'Syncing is switched off'**
  String get syncOffNote;

  /// No description provided for @courierPaidAction.
  ///
  /// In en, this message translates to:
  /// **'Courier paid {amount}'**
  String courierPaidAction(String amount);

  /// No description provided for @courierWillCollect.
  ///
  /// In en, this message translates to:
  /// **'Collects {amount} from the guest'**
  String courierWillCollect(String amount);

  /// No description provided for @courierWillPayOnPickup.
  ///
  /// In en, this message translates to:
  /// **'Courier pays {amount} on pickup'**
  String courierWillPayOnPickup(String amount);

  /// No description provided for @courierPaysCafe.
  ///
  /// In en, this message translates to:
  /// **'Courier pays the cafe'**
  String get courierPaysCafe;

  /// No description provided for @courierPaidConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Take {amount} from the courier?'**
  String courierPaidConfirmTitle(String amount);

  /// No description provided for @courierPaidConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Cash, into this shift. {courier} collects {guestAmount} from the guest.'**
  String courierPaidConfirmBody(String courier, String guestAmount);

  /// No description provided for @stageCourierToPay.
  ///
  /// In en, this message translates to:
  /// **'Ready · courier to pay'**
  String get stageCourierToPay;

  /// No description provided for @stageTakenUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Taken unpaid'**
  String get stageTakenUnpaid;

  /// No description provided for @stageTakenUnpaidOwes.
  ///
  /// In en, this message translates to:
  /// **'{courier} owes {amount}'**
  String stageTakenUnpaidOwes(String courier, String amount);

  /// No description provided for @stagePaidOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'Paid by courier · on the way'**
  String get stagePaidOnTheWay;

  /// No description provided for @stagePaidWaiting.
  ///
  /// In en, this message translates to:
  /// **'Paid by courier'**
  String get stagePaidWaiting;

  /// No description provided for @stagePaidWaitingSub.
  ///
  /// In en, this message translates to:
  /// **'{amount} · waiting for the food'**
  String stagePaidWaitingSub(String amount);

  /// No description provided for @stageOnTheWayFor.
  ///
  /// In en, this message translates to:
  /// **'{amount} · on the way {minutes} min'**
  String stageOnTheWayFor(String amount, int minutes);

  /// No description provided for @stagePaidOnline.
  ///
  /// In en, this message translates to:
  /// **'Paid online'**
  String get stagePaidOnline;

  /// No description provided for @stageNotDelivered.
  ///
  /// In en, this message translates to:
  /// **'Not delivered · {reason}'**
  String stageNotDelivered(String reason);

  /// No description provided for @failReasonNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get failReasonNoAnswer;

  /// No description provided for @failReasonWrongAddress.
  ///
  /// In en, this message translates to:
  /// **'Wrong address'**
  String get failReasonWrongAddress;

  /// No description provided for @failReasonRefused.
  ///
  /// In en, this message translates to:
  /// **'Guest refused'**
  String get failReasonRefused;

  /// No description provided for @failReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get failReasonOther;

  /// No description provided for @deliveredSummary.
  ///
  /// In en, this message translates to:
  /// **'{courier} · paid {amount} · delivered {time}'**
  String deliveredSummary(String courier, String amount, String time);

  /// No description provided for @deliveredAtTime.
  ///
  /// In en, this message translates to:
  /// **'Delivered {time}'**
  String deliveredAtTime(String time);

  /// No description provided for @foodReturned.
  ///
  /// In en, this message translates to:
  /// **'Food is back'**
  String get foodReturned;

  /// No description provided for @foodReturnedCaption.
  ///
  /// In en, this message translates to:
  /// **'Give the courier {amount} back; the order is cancelled'**
  String foodReturnedCaption(String amount);

  /// No description provided for @foodReturnedCaptionNoMoney.
  ///
  /// In en, this message translates to:
  /// **'The courier paid nothing — just cancel the order'**
  String get foodReturnedCaptionNoMoney;

  /// No description provided for @waitingForFoodBack.
  ///
  /// In en, this message translates to:
  /// **'Wait until the courier brings the food back'**
  String get waitingForFoodBack;

  /// No description provided for @foodReturnedConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Give {amount} back to the courier?'**
  String foodReturnedConfirmTitle(String amount);

  /// No description provided for @foodReturnedConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Only once the food is back at the counter. The cash comes out of this shift and the order is cancelled.'**
  String get foodReturnedConfirmBody;

  /// No description provided for @foodReturnedConfirmBodyNoMoney.
  ///
  /// In en, this message translates to:
  /// **'Only once the food is back at the counter. The order is cancelled.'**
  String get foodReturnedConfirmBodyNoMoney;

  /// No description provided for @giveBack.
  ///
  /// In en, this message translates to:
  /// **'Give back {amount}'**
  String giveBack(String amount);

  /// No description provided for @reassignRefundBody.
  ///
  /// In en, this message translates to:
  /// **'Give {amount} back to {courier}? The new courier pays on pickup.'**
  String reassignRefundBody(String amount, String courier);

  /// No description provided for @paidByCourierRow.
  ///
  /// In en, this message translates to:
  /// **'Paid by courier'**
  String get paidByCourierRow;

  /// No description provided for @courierKeepsFeeRow.
  ///
  /// In en, this message translates to:
  /// **'Delivery, collected by courier'**
  String get courierKeepsFeeRow;

  /// No description provided for @otherPayment.
  ///
  /// In en, this message translates to:
  /// **'Other payment'**
  String get otherPayment;

  /// No description provided for @moneyNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t go through, no money recorded. Try again.'**
  String get moneyNotSaved;

  /// No description provided for @courierLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the courier'**
  String get courierLoadFailed;

  /// No description provided for @deliveryFilterFailed.
  ///
  /// In en, this message translates to:
  /// **'Not delivered'**
  String get deliveryFilterFailed;

  /// No description provided for @deliveryFilterDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get deliveryFilterDelivered;

  /// No description provided for @deliveryFilterCourierPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid by courier'**
  String get deliveryFilterCourierPaid;

  /// No description provided for @noDeliveriesCourierPaid.
  ///
  /// In en, this message translates to:
  /// **'No orders paid by a courier'**
  String get noDeliveriesCourierPaid;

  /// No description provided for @courierPaidListSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} order for {amount}} other{{count} orders for {amount}}}'**
  String courierPaidListSummary(int count, String amount);

  /// No description provided for @closeAllOrders.
  ///
  /// In en, this message translates to:
  /// **'Close all orders'**
  String get closeAllOrders;

  /// No description provided for @closeAllConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Close {count} order?} other{Close {count} orders?}}'**
  String closeAllConfirmTitle(int count);

  /// No description provided for @closeAllConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The couriers have already paid {amount}. Every order goes delivered and closes; no new payment is taken.'**
  String closeAllConfirmBody(String amount);

  /// No description provided for @closeAllResult.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing was closed} one{{count} order closed} other{{count} orders closed}}'**
  String closeAllResult(int count);

  /// No description provided for @closeAllFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} could not be closed:} other{{count} could not be closed:}}'**
  String closeAllFailed(int count);

  /// No description provided for @noDeliveriesLive.
  ///
  /// In en, this message translates to:
  /// **'No deliveries in progress'**
  String get noDeliveriesLive;

  /// No description provided for @noDeliveriesFailed.
  ///
  /// In en, this message translates to:
  /// **'Every delivery is on track'**
  String get noDeliveriesFailed;

  /// No description provided for @needsPaymentRight.
  ///
  /// In en, this message translates to:
  /// **'Needs the right to take payments'**
  String get needsPaymentRight;

  /// No description provided for @cancelOrderAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel the order'**
  String get cancelOrderAction;

  /// No description provided for @needsAssignRight.
  ///
  /// In en, this message translates to:
  /// **'Needs the right to assign couriers'**
  String get needsAssignRight;

  /// No description provided for @stageDeliveredAwaitingCard.
  ///
  /// In en, this message translates to:
  /// **'Delivered · awaiting card payment'**
  String get stageDeliveredAwaitingCard;

  /// No description provided for @cardPaymentReceivedAction.
  ///
  /// In en, this message translates to:
  /// **'Card payment received'**
  String get cardPaymentReceivedAction;

  /// No description provided for @cardPaymentConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Take {amount} by card?'**
  String cardPaymentConfirmTitle(String amount);

  /// No description provided for @cardPaymentConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The guest paid by card at the door. The order closes.'**
  String get cardPaymentConfirmBody;

  /// No description provided for @cardPaymentAmountCaption.
  ///
  /// In en, this message translates to:
  /// **'{amount} — the whole order'**
  String cardPaymentAmountCaption(String amount);

  /// No description provided for @stockTab.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stockTab;

  /// No description provided for @navSubStock.
  ///
  /// In en, this message translates to:
  /// **'Batches and what is on hand'**
  String get navSubStock;

  /// No description provided for @stockOnHand.
  ///
  /// In en, this message translates to:
  /// **'On hand'**
  String get stockOnHand;

  /// No description provided for @productionTitle.
  ///
  /// In en, this message translates to:
  /// **'Record a batch'**
  String get productionTitle;

  /// No description provided for @productionBatches.
  ///
  /// In en, this message translates to:
  /// **'Batches'**
  String get productionBatches;

  /// No description provided for @productionOutput.
  ///
  /// In en, this message translates to:
  /// **'Came out'**
  String get productionOutput;

  /// No description provided for @productionOutputHint.
  ///
  /// In en, this message translates to:
  /// **'Weighed it? Correct the number'**
  String get productionOutputHint;

  /// No description provided for @productionOutputRequired.
  ///
  /// In en, this message translates to:
  /// **'Say how much came out'**
  String get productionOutputRequired;

  /// No description provided for @productionWillTake.
  ///
  /// In en, this message translates to:
  /// **'This takes off the shelf'**
  String get productionWillTake;

  /// No description provided for @productionSave.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get productionSave;

  /// No description provided for @productionSaved.
  ///
  /// In en, this message translates to:
  /// **'{name}: written down'**
  String productionSaved(String name);

  /// No description provided for @productionNothingToMake.
  ///
  /// In en, this message translates to:
  /// **'Nothing to make yet'**
  String get productionNothingToMake;

  /// No description provided for @productionNothingToMakeHint.
  ///
  /// In en, this message translates to:
  /// **'A broth, a marinade, a dough — give one a recipe in the admin and it appears here'**
  String get productionNothingToMakeHint;

  /// No description provided for @productionLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load what the kitchen can make'**
  String get productionLoadFailed;

  /// No description provided for @unitG.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get unitG;

  /// No description provided for @unitMl.
  ///
  /// In en, this message translates to:
  /// **'ml'**
  String get unitMl;

  /// No description provided for @unitPcs.
  ///
  /// In en, this message translates to:
  /// **'pcs'**
  String get unitPcs;

  /// No description provided for @receivingTitle.
  ///
  /// In en, this message translates to:
  /// **'Goods in'**
  String get receivingTitle;

  /// No description provided for @receivingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What came from the supplier'**
  String get receivingSubtitle;

  /// No description provided for @receivingNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice number'**
  String get receivingNumber;

  /// No description provided for @receivingNumberHint.
  ///
  /// In en, this message translates to:
  /// **'As written on the paper'**
  String get receivingNumberHint;

  /// No description provided for @receivingSupplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get receivingSupplier;

  /// No description provided for @receivingSearch.
  ///
  /// In en, this message translates to:
  /// **'Find a product'**
  String get receivingSearch;

  /// No description provided for @receivingPrintNote.
  ///
  /// In en, this message translates to:
  /// **'Print the note'**
  String get receivingPrintNote;

  /// No description provided for @receivingQty.
  ///
  /// In en, this message translates to:
  /// **'How many'**
  String get receivingQty;

  /// No description provided for @receivingPrice.
  ///
  /// In en, this message translates to:
  /// **'Price each'**
  String get receivingPrice;

  /// No description provided for @receivingLineTotal.
  ///
  /// In en, this message translates to:
  /// **'Line total'**
  String get receivingLineTotal;

  /// No description provided for @receivingTotal.
  ///
  /// In en, this message translates to:
  /// **'Invoice total'**
  String get receivingTotal;

  /// No description provided for @receivingPost.
  ///
  /// In en, this message translates to:
  /// **'Take it in'**
  String get receivingPost;

  /// No description provided for @receivingNothingTyped.
  ///
  /// In en, this message translates to:
  /// **'Put a quantity against what came'**
  String get receivingNothingTyped;

  /// No description provided for @receivingNoProducts.
  ///
  /// In en, this message translates to:
  /// **'No product by that name'**
  String get receivingNoProducts;

  /// No description provided for @receivingDone.
  ///
  /// In en, this message translates to:
  /// **'Taken in'**
  String get receivingDone;

  /// No description provided for @receivingInStock.
  ///
  /// In en, this message translates to:
  /// **'In stock'**
  String get receivingInStock;

  /// No description provided for @receivingLastPrice.
  ///
  /// In en, this message translates to:
  /// **'Last price'**
  String get receivingLastPrice;

  /// No description provided for @receivingUseLastPrice.
  ///
  /// In en, this message translates to:
  /// **'Use it'**
  String get receivingUseLastPrice;

  /// No description provided for @countTitle.
  ///
  /// In en, this message translates to:
  /// **'Stocktake'**
  String get countTitle;

  /// No description provided for @countSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What is actually on the shelf'**
  String get countSubtitle;

  /// No description provided for @countPlace.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get countPlace;

  /// No description provided for @countPrintSheet.
  ///
  /// In en, this message translates to:
  /// **'Print the sheet'**
  String get countPrintSheet;

  /// No description provided for @countPrintWithExpected.
  ///
  /// In en, this message translates to:
  /// **'Print the expected quantities'**
  String get countPrintWithExpected;

  /// No description provided for @countPrintCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories to print'**
  String get countPrintCategories;

  /// No description provided for @countWholeBranch.
  ///
  /// In en, this message translates to:
  /// **'Everywhere'**
  String get countWholeBranch;

  /// No description provided for @countExpected.
  ///
  /// In en, this message translates to:
  /// **'Books say'**
  String get countExpected;

  /// No description provided for @countFound.
  ///
  /// In en, this message translates to:
  /// **'Found'**
  String get countFound;

  /// No description provided for @countDifferences.
  ///
  /// In en, this message translates to:
  /// **'Lines that differ'**
  String get countDifferences;

  /// No description provided for @countPost.
  ///
  /// In en, this message translates to:
  /// **'Post the count'**
  String get countPost;

  /// No description provided for @countNothingTyped.
  ///
  /// In en, this message translates to:
  /// **'Write down what you counted'**
  String get countNothingTyped;

  /// Asks the counter to explain one line's difference
  ///
  /// In en, this message translates to:
  /// **'Say why {product} differs'**
  String countReasonNeeded(String product);

  /// No description provided for @countReasonMisposted.
  ///
  /// In en, this message translates to:
  /// **'Typed in wrong'**
  String get countReasonMisposted;

  /// No description provided for @countReasonShrinkage.
  ///
  /// In en, this message translates to:
  /// **'Dried out'**
  String get countReasonShrinkage;

  /// No description provided for @countOpen.
  ///
  /// In en, this message translates to:
  /// **'Stocktake'**
  String get countOpen;

  /// No description provided for @countDone.
  ///
  /// In en, this message translates to:
  /// **'Count posted'**
  String get countDone;

  /// No description provided for @stockBalances.
  ///
  /// In en, this message translates to:
  /// **'On hand'**
  String get stockBalances;

  /// No description provided for @stockSemiFinished.
  ///
  /// In en, this message translates to:
  /// **'Batches'**
  String get stockSemiFinished;

  /// No description provided for @stockValue.
  ///
  /// In en, this message translates to:
  /// **'Worth'**
  String get stockValue;

  /// No description provided for @stockLow.
  ///
  /// In en, this message translates to:
  /// **'Running low'**
  String get stockLow;

  /// Warning above the stock list: how many products are below zero
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} product is in the minus — a batch nobody recorded?} other{{count} products are in the minus — batches nobody recorded?}}'**
  String stockBelowZero(int count);

  /// No description provided for @stockShowThem.
  ///
  /// In en, this message translates to:
  /// **'Show them'**
  String get stockShowThem;

  /// No description provided for @stockShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get stockShowAll;

  /// No description provided for @stockNothingHeld.
  ///
  /// In en, this message translates to:
  /// **'Nothing is held yet'**
  String get stockNothingHeld;

  /// No description provided for @stockNothingHeldHint.
  ///
  /// In en, this message translates to:
  /// **'Take a delivery in and it appears here'**
  String get stockNothingHeldHint;

  /// No description provided for @stockWriteOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Write off'**
  String get stockWriteOffTitle;

  /// No description provided for @stockWriteOffSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Gone, and nobody sold it'**
  String get stockWriteOffSubtitle;

  /// No description provided for @stockWriteOffReason.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get stockWriteOffReason;

  /// No description provided for @stockWriteOffNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get stockWriteOffNote;

  /// No description provided for @stockWriteOffNoteHint.
  ///
  /// In en, this message translates to:
  /// **'What happened, in a few words'**
  String get stockWriteOffNoteHint;

  /// No description provided for @stockWriteOffPost.
  ///
  /// In en, this message translates to:
  /// **'Write it off'**
  String get stockWriteOffPost;

  /// No description provided for @stockWrittenOff.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get stockWrittenOff;

  /// No description provided for @stockTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Move it'**
  String get stockTransferTitle;

  /// No description provided for @stockTransferSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Same branch, another place'**
  String get stockTransferSubtitle;

  /// No description provided for @stockTransferFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get stockTransferFrom;

  /// No description provided for @stockTransferTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get stockTransferTo;

  /// No description provided for @stockTransferPost.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get stockTransferPost;

  /// No description provided for @stockTransferred.
  ///
  /// In en, this message translates to:
  /// **'Moved'**
  String get stockTransferred;

  /// No description provided for @stockMoveQty.
  ///
  /// In en, this message translates to:
  /// **'How much'**
  String get stockMoveQty;

  /// No description provided for @stockMoveQtyRequired.
  ///
  /// In en, this message translates to:
  /// **'Say how much'**
  String get stockMoveQtyRequired;

  /// No description provided for @stockMovePickProduct.
  ///
  /// In en, this message translates to:
  /// **'Pick a product first'**
  String get stockMovePickProduct;

  /// No description provided for @stockHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get stockHistory;

  /// No description provided for @stockHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every movement, newest first'**
  String get stockHistorySubtitle;

  /// No description provided for @stockHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing has moved yet'**
  String get stockHistoryEmpty;

  /// No description provided for @stockHistoryEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'A delivery, a sale or a write-off and it appears here'**
  String get stockHistoryEmptyHint;

  /// No description provided for @stockHistoryWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get stockHistoryWeek;

  /// No description provided for @stockHistoryMonth.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get stockHistoryMonth;

  /// No description provided for @stockHistoryAll.
  ///
  /// In en, this message translates to:
  /// **'All of it'**
  String get stockHistoryAll;

  /// No description provided for @stockHistoryIn.
  ///
  /// In en, this message translates to:
  /// **'Came in'**
  String get stockHistoryIn;

  /// No description provided for @stockHistoryOut.
  ///
  /// In en, this message translates to:
  /// **'Went out'**
  String get stockHistoryOut;

  /// No description provided for @stockHistoryWasted.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get stockHistoryWasted;

  /// No description provided for @stockHistoryAllReasons.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get stockHistoryAllReasons;

  /// No description provided for @stockHistoryMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get stockHistoryMore;

  /// How much of a long ledger is on screen
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total}'**
  String stockHistoryShowing(int shown, int total);

  /// No description provided for @stockHistoryNowHolding.
  ///
  /// In en, this message translates to:
  /// **'On hand now'**
  String get stockHistoryNowHolding;

  /// No description provided for @moveReasonPurchase.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get moveReasonPurchase;

  /// No description provided for @moveReasonSale.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get moveReasonSale;

  /// No description provided for @moveReasonSaleReturn.
  ///
  /// In en, this message translates to:
  /// **'Back from a bill'**
  String get moveReasonSaleReturn;

  /// No description provided for @moveReasonProductionIn.
  ///
  /// In en, this message translates to:
  /// **'Made'**
  String get moveReasonProductionIn;

  /// No description provided for @moveReasonProductionOut.
  ///
  /// In en, this message translates to:
  /// **'Into a batch'**
  String get moveReasonProductionOut;

  /// No description provided for @moveReasonWaste.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get moveReasonWaste;

  /// No description provided for @moveReasonTransferIn.
  ///
  /// In en, this message translates to:
  /// **'Moved in'**
  String get moveReasonTransferIn;

  /// No description provided for @moveReasonTransferOut.
  ///
  /// In en, this message translates to:
  /// **'Moved out'**
  String get moveReasonTransferOut;

  /// No description provided for @moveReasonCountAdj.
  ///
  /// In en, this message translates to:
  /// **'Stocktake'**
  String get moveReasonCountAdj;

  /// No description provided for @folderPickSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which folder it sits in'**
  String get folderPickSubtitle;

  /// No description provided for @folderTakeOut.
  ///
  /// In en, this message translates to:
  /// **'Take out to the top level'**
  String get folderTakeOut;

  /// No description provided for @folderPutInto.
  ///
  /// In en, this message translates to:
  /// **'Put into a folder'**
  String get folderPutInto;

  /// No description provided for @folderNoCandidates.
  ///
  /// In en, this message translates to:
  /// **'No folder to put it in'**
  String get folderNoCandidates;

  /// No description provided for @folderNoCandidatesHint.
  ///
  /// In en, this message translates to:
  /// **'A folder is an empty category: make one with no dishes, then put this inside it'**
  String get folderNoCandidatesHint;

  /// No description provided for @folderIsAFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Folders go one level deep: folder → category → dishes'**
  String get folderIsAFolderHint;

  /// Said when the category being moved already holds others
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{This is already a folder: {count} category inside} other{This is already a folder: {count} categories inside}}'**
  String folderIsAFolder(int count);

  /// The folder button: how many categories sit inside
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Folder · {count} category} other{Folder · {count} categories}}'**
  String folderHolds(int count);

  /// No description provided for @wasteSpoiled.
  ///
  /// In en, this message translates to:
  /// **'Spoiled'**
  String get wasteSpoiled;

  /// No description provided for @wasteExpired.
  ///
  /// In en, this message translates to:
  /// **'Out of date'**
  String get wasteExpired;

  /// No description provided for @wasteBroken.
  ///
  /// In en, this message translates to:
  /// **'Broken'**
  String get wasteBroken;

  /// No description provided for @wasteOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get wasteOther;

  /// No description provided for @editDish.
  ///
  /// In en, this message translates to:
  /// **'Edit dish'**
  String get editDish;

  /// No description provided for @newDish.
  ///
  /// In en, this message translates to:
  /// **'New dish'**
  String get newDish;

  /// No description provided for @dishPhotoAndName.
  ///
  /// In en, this message translates to:
  /// **'Photo and name'**
  String get dishPhotoAndName;

  /// No description provided for @dishPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to add a photo'**
  String get dishPhotoHint;

  /// No description provided for @dishIngredientsSection.
  ///
  /// In en, this message translates to:
  /// **'What is in it'**
  String get dishIngredientsSection;

  /// No description provided for @dishPriceSection.
  ///
  /// In en, this message translates to:
  /// **'Price and prep time'**
  String get dishPriceSection;

  /// No description provided for @dishWhereShown.
  ///
  /// In en, this message translates to:
  /// **'Where it is shown'**
  String get dishWhereShown;

  /// No description provided for @dishWhereShownHint.
  ///
  /// In en, this message translates to:
  /// **'A dish is always in at least one category.'**
  String get dishWhereShownHint;

  /// No description provided for @dishPortionsSection.
  ///
  /// In en, this message translates to:
  /// **'Portions'**
  String get dishPortionsSection;

  /// No description provided for @dishExtrasSection.
  ///
  /// In en, this message translates to:
  /// **'Extras'**
  String get dishExtrasSection;

  /// No description provided for @searchCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Search categories'**
  String get searchCategoryHint;

  /// No description provided for @removeFromCategory.
  ///
  /// In en, this message translates to:
  /// **'Remove from category'**
  String get removeFromCategory;

  /// No description provided for @removeFromCategoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this dish from «{category}»? It stays in the others.'**
  String removeFromCategoryConfirm(String category);

  /// No description provided for @removeFromCategoryConfirmPlain.
  ///
  /// In en, this message translates to:
  /// **'Remove this dish from this category?'**
  String get removeFromCategoryConfirmPlain;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesMessage.
  ///
  /// In en, this message translates to:
  /// **'What has been typed will be lost.'**
  String get discardChangesMessage;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get discardChanges;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @dishPortionsHint.
  ///
  /// In en, this message translates to:
  /// **'A size and what it adds to the price. No portions means the dish is sold one way.'**
  String get dishPortionsHint;

  /// No description provided for @addAction.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addAction;

  /// No description provided for @dishPhotoChangeHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to change the photo'**
  String get dishPhotoChangeHint;

  /// No description provided for @stockCatalog.
  ///
  /// In en, this message translates to:
  /// **'Catalogue'**
  String get stockCatalog;

  /// No description provided for @catalogNewProduct.
  ///
  /// In en, this message translates to:
  /// **'New ingredient'**
  String get catalogNewProduct;

  /// No description provided for @catalogNewProductHint.
  ///
  /// In en, this message translates to:
  /// **'Something the kitchen holds and counts'**
  String get catalogNewProductHint;

  /// No description provided for @catalogEditProduct.
  ///
  /// In en, this message translates to:
  /// **'Ingredient'**
  String get catalogEditProduct;

  /// No description provided for @catalogAdd.
  ///
  /// In en, this message translates to:
  /// **'Add it'**
  String get catalogAdd;

  /// No description provided for @catalogCountedIn.
  ///
  /// In en, this message translates to:
  /// **'COUNTED IN'**
  String get catalogCountedIn;

  /// No description provided for @catalogUnitLocked.
  ///
  /// In en, this message translates to:
  /// **'It has stock already — changing the unit would reinterpret every number written against it.'**
  String get catalogUnitLocked;

  /// No description provided for @catalogMinQty.
  ///
  /// In en, this message translates to:
  /// **'Warn below'**
  String get catalogMinQty;

  /// No description provided for @catalogMinQtyHint.
  ///
  /// In en, this message translates to:
  /// **'Empty: no warning'**
  String get catalogMinQtyHint;

  /// No description provided for @catalogPlannedYield.
  ///
  /// In en, this message translates to:
  /// **'One batch yields'**
  String get catalogPlannedYield;

  /// No description provided for @catalogPlannedYieldHint.
  ///
  /// In en, this message translates to:
  /// **'Only for something the kitchen makes'**
  String get catalogPlannedYieldHint;

  /// No description provided for @catalogNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give it a name in at least one language'**
  String get catalogNameRequired;

  /// No description provided for @catalogRetire.
  ///
  /// In en, this message translates to:
  /// **'Retire'**
  String get catalogRetire;

  /// No description provided for @catalogDeleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get catalogDeleteForever;

  /// No description provided for @catalogDeleteForeverConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete «{name}» from the catalogue? Only possible while nothing anywhere names it — and it cannot be brought back.'**
  String catalogDeleteForeverConfirm(String name);

  /// No description provided for @catalogDeleteForeverHint.
  ///
  /// In en, this message translates to:
  /// **'Deleting works while nothing names it: no recipe, no delivery, no stocktake.'**
  String get catalogDeleteForeverHint;

  /// No description provided for @catalogRetireConfirm.
  ///
  /// In en, this message translates to:
  /// **'Retire «{name}»? It keeps its history and stops being offered on new lines.'**
  String catalogRetireConfirm(String name);

  /// No description provided for @catalogTechCard.
  ///
  /// In en, this message translates to:
  /// **'Tech card'**
  String get catalogTechCard;

  /// No description provided for @catalogAddLine.
  ///
  /// In en, this message translates to:
  /// **'Add an ingredient'**
  String get catalogAddLine;

  /// No description provided for @catalogNoLines.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet — with no tech card this is an ingredient, not a batch.'**
  String get catalogNoLines;

  /// No description provided for @catalogPerPortion.
  ///
  /// In en, this message translates to:
  /// **'Per portion'**
  String get catalogPerPortion;

  /// No description provided for @catalogPortionHint.
  ///
  /// In en, this message translates to:
  /// **'How much of it one portion takes off the shelf — that is what the cost is counted from, and what a sale writes off.'**
  String get catalogPortionHint;

  /// No description provided for @catalogLineNeedsQty.
  ///
  /// In en, this message translates to:
  /// **'Every line needs a gross quantity'**
  String get catalogLineNeedsQty;

  /// No description provided for @catalogEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing named yet'**
  String get catalogEmpty;

  /// No description provided for @catalogEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add what the kitchen holds — flour, rice, a broth it boils itself'**
  String get catalogEmptyHint;

  /// No description provided for @catalogBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get catalogBatch;

  /// No description provided for @catalogRetired.
  ///
  /// In en, this message translates to:
  /// **'Retired'**
  String get catalogRetired;

  /// No description provided for @catalogShowRetired.
  ///
  /// In en, this message translates to:
  /// **'Show retired'**
  String get catalogShowRetired;

  /// No description provided for @catalogGroups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get catalogGroups;

  /// No description provided for @catalogNewGroup.
  ///
  /// In en, this message translates to:
  /// **'New group'**
  String get catalogNewGroup;

  /// No description provided for @catalogGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get catalogGroup;

  /// No description provided for @catalogGroupRest.
  ///
  /// In en, this message translates to:
  /// **'The rest'**
  String get catalogGroupRest;

  /// Heading over products the cafe gave no storage place
  ///
  /// In en, this message translates to:
  /// **'No place'**
  String get stockPlaceNone;

  /// Label of the product card's storage place field
  ///
  /// In en, this message translates to:
  /// **'Storage place'**
  String get catalogPlace;

  /// No description provided for @catalogGroupsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No groups yet — the whole shelf is one list'**
  String get catalogGroupsEmpty;

  /// No description provided for @catalogGroupInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get catalogGroupInUse;

  /// No description provided for @catalogGroupInUseHint.
  ///
  /// In en, this message translates to:
  /// **'Switched off, its ingredients keep it and wait under «the rest».'**
  String get catalogGroupInUseHint;

  /// No description provided for @catalogGroupOff.
  ///
  /// In en, this message translates to:
  /// **'Switched off'**
  String get catalogGroupOff;

  /// No description provided for @catalogSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Suppliers'**
  String get catalogSuppliers;

  /// No description provided for @catalogPlaces.
  ///
  /// In en, this message translates to:
  /// **'Storage places'**
  String get catalogPlaces;

  /// No description provided for @catalogNewSupplier.
  ///
  /// In en, this message translates to:
  /// **'New supplier'**
  String get catalogNewSupplier;

  /// No description provided for @catalogNewPlace.
  ///
  /// In en, this message translates to:
  /// **'New storage place'**
  String get catalogNewPlace;

  /// No description provided for @catalogSupplierName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get catalogSupplierName;

  /// No description provided for @catalogSupplierPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get catalogSupplierPhone;

  /// No description provided for @catalogSupplierNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get catalogSupplierNote;

  /// No description provided for @catalogSupplierNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Delivers on Tuesdays'**
  String get catalogSupplierNoteHint;

  /// No description provided for @catalogStillDelivering.
  ///
  /// In en, this message translates to:
  /// **'Still delivering'**
  String get catalogStillDelivering;

  /// No description provided for @catalogStillDeliveringHint.
  ///
  /// In en, this message translates to:
  /// **'Switched off, they stay on old invoices but are not offered on new ones.'**
  String get catalogStillDeliveringHint;

  /// No description provided for @catalogPlaceInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get catalogPlaceInUse;

  /// No description provided for @catalogPlaceInUseHint.
  ///
  /// In en, this message translates to:
  /// **'Switched off, it keeps its history but takes nothing new.'**
  String get catalogPlaceInUseHint;

  /// No description provided for @catalogPlaceDefault.
  ///
  /// In en, this message translates to:
  /// **'Goods arrive here by default'**
  String get catalogPlaceDefault;

  /// No description provided for @catalogDirectoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get catalogDirectoryEmpty;

  /// No description provided for @licenceBannerWarning.
  ///
  /// In en, this message translates to:
  /// **'The licence ends soon. Days left: {days}. Contact Zakazet.'**
  String licenceBannerWarning(int days);

  /// No description provided for @licenceBannerGrace.
  ///
  /// In en, this message translates to:
  /// **'The licence has run out. Everything still works. Days left: {days}. Contact Zakazet.'**
  String licenceBannerGrace(int days);

  /// No description provided for @licenceBannerLimited.
  ///
  /// In en, this message translates to:
  /// **'The licence has run out and online services are off. Days until new orders close: {days}. Contact Zakazet.'**
  String licenceBannerLimited(int days);

  /// No description provided for @licenceBannerBlocked.
  ///
  /// In en, this message translates to:
  /// **'The licence has run out. New orders close from the next shift; open orders can still be paid and closed. Check the date on the till. Contact Zakazet.'**
  String get licenceBannerBlocked;

  /// No description provided for @licenceOrderRefused.
  ///
  /// In en, this message translates to:
  /// **'New orders are closed: the licence has run out. Open orders can still be paid and closed. Check the date on the till. Contact Zakazet.'**
  String get licenceOrderRefused;

  /// No description provided for @licenceImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Licence'**
  String get licenceImportTitle;

  /// No description provided for @licenceImportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For a cafe long without internet: paste the licence Zakazet sent'**
  String get licenceImportSubtitle;

  /// No description provided for @licenceImportField.
  ///
  /// In en, this message translates to:
  /// **'Licence text'**
  String get licenceImportField;

  /// No description provided for @licenceImportPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get licenceImportPaste;

  /// No description provided for @licenceImportAction.
  ///
  /// In en, this message translates to:
  /// **'Load the licence'**
  String get licenceImportAction;

  /// No description provided for @licenceImportDone.
  ///
  /// In en, this message translates to:
  /// **'Licence loaded'**
  String get licenceImportDone;

  /// No description provided for @licenceImportNotJson.
  ///
  /// In en, this message translates to:
  /// **'This is not a licence. Copy the whole text Zakazet sent.'**
  String get licenceImportNotJson;

  /// No description provided for @licenceImportInvalid.
  ///
  /// In en, this message translates to:
  /// **'This licence is not valid for this cafe.'**
  String get licenceImportInvalid;

  /// No description provided for @licenceImportShorter.
  ///
  /// In en, this message translates to:
  /// **'This till already holds a longer licence.'**
  String get licenceImportShorter;

  /// No description provided for @licenceImportOff.
  ///
  /// In en, this message translates to:
  /// **'Licences are not switched on for this till.'**
  String get licenceImportOff;

  /// No description provided for @licenceImportFailed.
  ///
  /// In en, this message translates to:
  /// **'The licence did not load. Try again.'**
  String get licenceImportFailed;

  /// No description provided for @dishNeedsTechCard.
  ///
  /// In en, this message translates to:
  /// **'A new dish needs a tech card: say what it takes off the shelf'**
  String get dishNeedsTechCard;

  /// No description provided for @dishTechCard.
  ///
  /// In en, this message translates to:
  /// **'Tech card'**
  String get dishTechCard;

  /// No description provided for @dishTechCardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not described yet'**
  String get dishTechCardEmpty;

  /// No description provided for @dishTechCardLines.
  ///
  /// In en, this message translates to:
  /// **'{count} ingredients'**
  String dishTechCardLines(int count);

  /// No description provided for @dishTechCardNoShelf.
  ///
  /// In en, this message translates to:
  /// **'No ingredients on the shelf yet — add them under Stock first'**
  String get dishTechCardNoShelf;

  /// No description provided for @dishNoTechCard.
  ///
  /// In en, this message translates to:
  /// **'no tech card'**
  String get dishNoTechCard;

  /// No description provided for @foodCost.
  ///
  /// In en, this message translates to:
  /// **'Food cost'**
  String get foodCost;

  /// No description provided for @paperWidth.
  ///
  /// In en, this message translates to:
  /// **'Paper width'**
  String get paperWidth;

  /// No description provided for @paperWidthMm.
  ///
  /// In en, this message translates to:
  /// **'{mm} mm'**
  String paperWidthMm(int mm);

  /// No description provided for @paperWidthHint.
  ///
  /// In en, this message translates to:
  /// **'58 mm is also right for 50 and 57 mm printers.'**
  String get paperWidthHint;

  /// No description provided for @testPagePrinted.
  ///
  /// In en, this message translates to:
  /// **'Test page printed. Both frames on it should close at the right edge of the paper.'**
  String get testPagePrinted;

  /// No description provided for @testPageNotPrinted.
  ///
  /// In en, this message translates to:
  /// **'The test page did not print: {reason}'**
  String testPageNotPrinted(String reason);

  /// No description provided for @printerModel.
  ///
  /// In en, this message translates to:
  /// **'Printer model'**
  String get printerModel;

  /// No description provided for @printerModelHint.
  ///
  /// In en, this message translates to:
  /// **'Xprinter covers most printers. Choose Zywell if Russian letters or the table lines do not print.'**
  String get printerModelHint;

  /// No description provided for @onShiftNow.
  ///
  /// In en, this message translates to:
  /// **'On shift now:'**
  String get onShiftNow;

  /// No description provided for @nobodyOnShift.
  ///
  /// In en, this message translates to:
  /// **'Nobody is on shift right now'**
  String get nobodyOnShift;

  /// No description provided for @onShiftSince.
  ///
  /// In en, this message translates to:
  /// **'since {time}'**
  String onShiftSince(String time);

  /// No description provided for @markDeliveredAction.
  ///
  /// In en, this message translates to:
  /// **'Delivered — finish'**
  String get markDeliveredAction;

  /// No description provided for @markDeliveredCaption.
  ///
  /// In en, this message translates to:
  /// **'If the courier has not marked it in the app'**
  String get markDeliveredCaption;

  /// No description provided for @markDeliveredConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Order delivered?'**
  String get markDeliveredConfirmTitle;

  /// No description provided for @markDeliveredConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The courier handed the order to the guest. It will be finished and move to history.'**
  String get markDeliveredConfirmBody;

  /// No description provided for @markDeliveredNeedsBoxUpdate.
  ///
  /// In en, this message translates to:
  /// **'The box is out of date — update it to mark deliveries here'**
  String get markDeliveredNeedsBoxUpdate;

  /// No description provided for @cancelReasonClientNoShow.
  ///
  /// In en, this message translates to:
  /// **'Customer did not take the order'**
  String get cancelReasonClientNoShow;

  /// No description provided for @kitchenCancelWindow.
  ///
  /// In en, this message translates to:
  /// **'Cancelling after the kitchen'**
  String get kitchenCancelWindow;

  /// No description provided for @kitchenCancelWindowHint.
  ///
  /// In en, this message translates to:
  /// **'For this many minutes after an order reaches the kitchen a cashier may still cancel it; after that only a branch admin can. The kitchen gets a cancellation slip. 0 — only an admin, once the kitchen has it. Deliveries are not limited.'**
  String get kitchenCancelWindowHint;

  /// No description provided for @kitchenCancelMinutesLabel.
  ///
  /// In en, this message translates to:
  /// **'Cashier may cancel, min'**
  String get kitchenCancelMinutesLabel;

  /// No description provided for @notTakenConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer did not take the order?'**
  String get notTakenConfirmTitle;

  /// No description provided for @notTakenConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The order will be cancelled with this reason.'**
  String get notTakenConfirmBody;

  /// No description provided for @notTakenConfirmBodyPaid.
  ///
  /// In en, this message translates to:
  /// **'The courier gets {amount} back, and the order is cancelled with this reason.'**
  String notTakenConfirmBodyPaid(String amount);

  /// No description provided for @alsoPrintsAt.
  ///
  /// In en, this message translates to:
  /// **'Also prints at'**
  String get alsoPrintsAt;

  /// No description provided for @alsoPrintsAtHint.
  ///
  /// In en, this message translates to:
  /// **'The whole line prints there too. The main station marks it ready.'**
  String get alsoPrintsAtHint;

  /// No description provided for @orderServices.
  ///
  /// In en, this message translates to:
  /// **'Services on the order'**
  String get orderServices;

  /// No description provided for @orderServicesHint.
  ///
  /// In en, this message translates to:
  /// **'Tick what goes on the bill. Service stands here too — take the tick off and it comes off the bill.'**
  String get orderServicesHint;

  /// No description provided for @orderServiceWaiveNote.
  ///
  /// In en, this message translates to:
  /// **'Why a service was taken off'**
  String get orderServiceWaiveNote;

  /// No description provided for @orderServiceWaiveNoteHint.
  ///
  /// In en, this message translates to:
  /// **'A banquet by contract, an apology to the guest…'**
  String get orderServiceWaiveNoteHint;

  /// No description provided for @serviceChargeStaffShare.
  ///
  /// In en, this message translates to:
  /// **'Staff share'**
  String get serviceChargeStaffShare;

  /// No description provided for @serviceChargeStaffShareHint.
  ///
  /// In en, this message translates to:
  /// **'How much of this charge goes to the waiters. Empty means the charge is not their money.'**
  String get serviceChargeStaffShareHint;

  /// No description provided for @serviceChargeStaffShareInvalid.
  ///
  /// In en, this message translates to:
  /// **'The staff share is 0 to 100 percent'**
  String get serviceChargeStaffShareInvalid;

  /// No description provided for @serviceChargeOnBooking.
  ///
  /// In en, this message translates to:
  /// **'Charged for a booking'**
  String get serviceChargeOnBooking;

  /// No description provided for @serviceChargeOnBookingHint.
  ///
  /// In en, this message translates to:
  /// **'Lands on the order of a guest who booked the table — once per booking, not on every order.'**
  String get serviceChargeOnBookingHint;

  /// No description provided for @serviceChargeAuto.
  ///
  /// In en, this message translates to:
  /// **'Applied automatically'**
  String get serviceChargeAuto;

  /// No description provided for @serviceChargeAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Lands on every dine-in order without the cashier. With a hall, only on that hall’s orders.'**
  String get serviceChargeAutoHint;

  /// No description provided for @serviceChargeAutoEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Applied automatically, every table'**
  String get serviceChargeAutoEverywhere;

  /// No description provided for @serviceChargeAutoInHall.
  ///
  /// In en, this message translates to:
  /// **'Applied automatically · {hall}'**
  String serviceChargeAutoInHall(String hall);

  /// No description provided for @serviceChargeTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get serviceChargeTable;

  /// No description provided for @serviceChargeAnyTable.
  ///
  /// In en, this message translates to:
  /// **'Any table'**
  String get serviceChargeAnyTable;

  /// The one button on an order card that leads to the order's own screen, where everything about it can be changed
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editOrder;

  /// No description provided for @editOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit order #{number}'**
  String editOrderTitle(int number);

  /// No description provided for @editOrderHint.
  ///
  /// In en, this message translates to:
  /// **'Take a dish off, fix the address or the phone — then save'**
  String get editOrderHint;

  /// No description provided for @orderLinesTitle.
  ///
  /// In en, this message translates to:
  /// **'On the order'**
  String get orderLinesTitle;

  /// No description provided for @orderKind.
  ///
  /// In en, this message translates to:
  /// **'Kind of order'**
  String get orderKind;

  /// No description provided for @removeFromOrder.
  ///
  /// In en, this message translates to:
  /// **'Take off'**
  String get removeFromOrder;

  /// No description provided for @removeDishQuestion.
  ///
  /// In en, this message translates to:
  /// **'Take «{name}» off the order?'**
  String removeDishQuestion(String name);

  /// No description provided for @kitchenAlreadyHasDish.
  ///
  /// In en, this message translates to:
  /// **'The kitchen already has this dish — a cancellation slip goes out to them.'**
  String get kitchenAlreadyHasDish;

  /// No description provided for @whoPaysForDish.
  ///
  /// In en, this message translates to:
  /// **'Who pays for it?'**
  String get whoPaysForDish;

  /// No description provided for @dishComingOff.
  ///
  /// In en, this message translates to:
  /// **'Coming off'**
  String get dishComingOff;

  /// No description provided for @orderSaved.
  ///
  /// In en, this message translates to:
  /// **'Order saved'**
  String get orderSaved;

  /// No description provided for @orderMustKeepADish.
  ///
  /// In en, this message translates to:
  /// **'An order is never empty — leave at least one dish on it'**
  String get orderMustKeepADish;

  /// Full per-shift order number, shown small in order details next to the short 1-100 number
  ///
  /// In en, this message translates to:
  /// **'ID {number}'**
  String orderFullId(int number);

  /// Heading over the list of products a dish is made of (no quantities)
  ///
  /// In en, this message translates to:
  /// **'Composition'**
  String get dishComposition;

  /// No description provided for @passStationLabel.
  ///
  /// In en, this message translates to:
  /// **'Pass station — gets every dish'**
  String get passStationLabel;

  /// No description provided for @passStationHint.
  ///
  /// In en, this message translates to:
  /// **'Every dish of the order prints here too, whatever station cooks it.'**
  String get passStationHint;

  /// Short tag on a kitchen station that receives every dish of the order (pass / expo station)
  ///
  /// In en, this message translates to:
  /// **'Pass'**
  String get passStationBadge;

  /// No description provided for @barStationLabel.
  ///
  /// In en, this message translates to:
  /// **'Bar — not on the pass'**
  String get barStationLabel;

  /// No description provided for @barStationHint.
  ///
  /// In en, this message translates to:
  /// **'Dishes only this station makes do not print on the pass station.'**
  String get barStationHint;

  /// No description provided for @barStationBadge.
  ///
  /// In en, this message translates to:
  /// **'Bar'**
  String get barStationBadge;

  /// No description provided for @tillPrintersTitle.
  ///
  /// In en, this message translates to:
  /// **'Till printers'**
  String get tillPrintersTitle;

  /// No description provided for @tillPrintersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Each till can have its own receipt printer'**
  String get tillPrintersSubtitle;

  /// Picker label: which receipt printer bills from this particular till print on; stored locally on the device
  ///
  /// In en, this message translates to:
  /// **'This till\'s printer'**
  String get thisTillPrinter;

  /// No description provided for @thisTillPrinterHint.
  ///
  /// In en, this message translates to:
  /// **'Stored on this device: bills from this till print on the chosen printer.'**
  String get thisTillPrinterHint;

  /// No description provided for @branchDefaultPrinter.
  ///
  /// In en, this message translates to:
  /// **'Branch default printer'**
  String get branchDefaultPrinter;

  /// No description provided for @receiptPrinterDefaultTag.
  ///
  /// In en, this message translates to:
  /// **'default'**
  String get receiptPrinterDefaultTag;

  /// No description provided for @addTillPrinter.
  ///
  /// In en, this message translates to:
  /// **'Add till printer'**
  String get addTillPrinter;

  /// No description provided for @tillPrinterNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Till 2'**
  String get tillPrinterNameHint;

  /// No description provided for @courierReceiptSwitch.
  ///
  /// In en, this message translates to:
  /// **'Courier receipt'**
  String get courierReceiptSwitch;

  /// No description provided for @courierReceiptHint.
  ///
  /// In en, this message translates to:
  /// **'The courier\'s receipt for delivery orders prints here. There is only one such printer: marking a new one unmarks the old one.'**
  String get courierReceiptHint;

  /// No description provided for @courierBadge.
  ///
  /// In en, this message translates to:
  /// **'Courier'**
  String get courierBadge;

  /// No description provided for @thisTillBadge.
  ///
  /// In en, this message translates to:
  /// **'This till'**
  String get thisTillBadge;

  /// No description provided for @noTillPrintersYet.
  ///
  /// In en, this message translates to:
  /// **'No till printers yet — bills print on the branch printer.'**
  String get noTillPrintersYet;

  /// No description provided for @printerActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get printerActive;

  /// No description provided for @printerOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get printerOff;

  /// No description provided for @scheduledForLabel.
  ///
  /// In en, this message translates to:
  /// **'Ready by'**
  String get scheduledForLabel;

  /// No description provided for @scheduledForAsap.
  ///
  /// In en, this message translates to:
  /// **'As soon as possible'**
  String get scheduledForAsap;

  /// No description provided for @scheduledForAt.
  ///
  /// In en, this message translates to:
  /// **'for {time}'**
  String scheduledForAt(String time);

  /// No description provided for @splitOrder.
  ///
  /// In en, this message translates to:
  /// **'Split order'**
  String get splitOrder;

  /// No description provided for @splitOrderHint.
  ///
  /// In en, this message translates to:
  /// **'the picked dishes go to a separate bill at the same table'**
  String get splitOrderHint;

  /// No description provided for @splitOrderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move to a new order'**
  String get splitOrderConfirm;

  /// No description provided for @splitOrderNothingPicked.
  ///
  /// In en, this message translates to:
  /// **'Pick the dishes to move'**
  String get splitOrderNothingPicked;

  /// No description provided for @splitOrderKeepOne.
  ///
  /// In en, this message translates to:
  /// **'At least one dish has to stay on this order — to move all of it, move the table instead'**
  String get splitOrderKeepOne;

  /// No description provided for @splitOrderDone.
  ///
  /// In en, this message translates to:
  /// **'Order split — the new bill is at the same table'**
  String get splitOrderDone;

  /// No description provided for @printReceipt.
  ///
  /// In en, this message translates to:
  /// **'Print receipt'**
  String get printReceipt;

  /// No description provided for @receiptSentToPrinter.
  ///
  /// In en, this message translates to:
  /// **'Receipt sent to the printer'**
  String get receiptSentToPrinter;

  /// No description provided for @updateBoxToReprintClosed.
  ///
  /// In en, this message translates to:
  /// **'Update the box to print the receipt of a closed order'**
  String get updateBoxToReprintClosed;

  /// No description provided for @voidPaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Void payment'**
  String get voidPaymentTitle;

  /// No description provided for @voidPaymentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Void the payment of {amount}? The order will be unpaid again.'**
  String voidPaymentConfirm(String amount);

  /// No description provided for @voidPaymentAction.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get voidPaymentAction;

  /// No description provided for @voidPaymentNone.
  ///
  /// In en, this message translates to:
  /// **'No payments on this order'**
  String get voidPaymentNone;

  /// No description provided for @voidPaymentVoided.
  ///
  /// In en, this message translates to:
  /// **'voided'**
  String get voidPaymentVoided;

  /// No description provided for @voidPaymentRefunded.
  ///
  /// In en, this message translates to:
  /// **'refund'**
  String get voidPaymentRefunded;

  /// No description provided for @serviceChargeWhere.
  ///
  /// In en, this message translates to:
  /// **'Where it applies'**
  String get serviceChargeWhere;

  /// No description provided for @serviceChargeAllTables.
  ///
  /// In en, this message translates to:
  /// **'All tables'**
  String get serviceChargeAllTables;

  /// No description provided for @serviceChargeWholeHall.
  ///
  /// In en, this message translates to:
  /// **'Whole hall'**
  String get serviceChargeWholeHall;

  /// No description provided for @serviceChargeWhereHint.
  ///
  /// In en, this message translates to:
  /// **'Mark whole halls or single tables — one service goes on all of them. Nothing marked — every table.'**
  String get serviceChargeWhereHint;

  /// No description provided for @serviceChargeTablesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} table} other{{count} tables}}'**
  String serviceChargeTablesCount(int count);

  /// No description provided for @orderClosedBy.
  ///
  /// In en, this message translates to:
  /// **'closed by {name}, {when}'**
  String orderClosedBy(String name, String when);

  /// Заголовок раунда со временем: «РАУНД 2 · 21:40»
  ///
  /// In en, this message translates to:
  /// **'{round} · {at}'**
  String roundAtLabel(Object round, Object at);

  /// No description provided for @roundAuthorLabel.
  ///
  /// In en, this message translates to:
  /// **'{round} · {name}'**
  String roundAuthorLabel(String round, String name);

  /// No description provided for @chargeGuestAnyway.
  ///
  /// In en, this message translates to:
  /// **'Charge anyway'**
  String get chargeGuestAnyway;

  /// No description provided for @removedByWaiter.
  ///
  /// In en, this message translates to:
  /// **'Removed by the waiter'**
  String get removedByWaiter;

  /// No description provided for @dontCharge.
  ///
  /// In en, this message translates to:
  /// **'Don’t charge'**
  String get dontCharge;

  /// No description provided for @debtsTab.
  ///
  /// In en, this message translates to:
  /// **'Debts'**
  String get debtsTab;

  /// No description provided for @navSubDebts.
  ///
  /// In en, this message translates to:
  /// **'Bills on a tab and paying them back'**
  String get navSubDebts;

  /// No description provided for @putOnTab.
  ///
  /// In en, this message translates to:
  /// **'On tab'**
  String get putOnTab;

  /// No description provided for @debtorCustomers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get debtorCustomers;

  /// No description provided for @debtorStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get debtorStaff;

  /// No description provided for @debtorSearch.
  ///
  /// In en, this message translates to:
  /// **'Name or phone'**
  String get debtorSearch;

  /// No description provided for @debtorNone.
  ///
  /// In en, this message translates to:
  /// **'Nobody found'**
  String get debtorNone;

  /// No description provided for @debtNewCustomer.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get debtNewCustomer;

  /// No description provided for @debtCustomerName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get debtCustomerName;

  /// No description provided for @debtCustomerPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get debtCustomerPhone;

  /// No description provided for @debtNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get debtNote;

  /// No description provided for @debtsOpen.
  ///
  /// In en, this message translates to:
  /// **'Owed'**
  String get debtsOpen;

  /// No description provided for @debtsClosed.
  ///
  /// In en, this message translates to:
  /// **'Repaid'**
  String get debtsClosed;

  /// No description provided for @debtsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get debtsAll;

  /// No description provided for @debtsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No debts'**
  String get debtsEmpty;

  /// No description provided for @debtRepay.
  ///
  /// In en, this message translates to:
  /// **'Repay'**
  String get debtRepay;

  /// No description provided for @debtRepayTitle.
  ///
  /// In en, this message translates to:
  /// **'Debt repayment'**
  String get debtRepayTitle;

  /// No description provided for @costPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'At cost'**
  String get costPriceLabel;

  /// No description provided for @debtConfirm.
  ///
  /// In en, this message translates to:
  /// **'Put {amount} on the tab'**
  String debtConfirm(String amount);

  /// No description provided for @debtsTotalOwed.
  ///
  /// In en, this message translates to:
  /// **'Owed in total: {amount}'**
  String debtsTotalOwed(String amount);

  /// No description provided for @debtRemaining.
  ///
  /// In en, this message translates to:
  /// **'Left: {amount}'**
  String debtRemaining(String amount);

  /// No description provided for @rpTab.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get rpTab;

  /// No description provided for @navSubReports.
  ///
  /// In en, this message translates to:
  /// **'Every cabinet report, offline too'**
  String get navSubReports;

  /// No description provided for @rpSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get rpSales;

  /// No description provided for @rpDishes.
  ///
  /// In en, this message translates to:
  /// **'Dishes'**
  String get rpDishes;

  /// No description provided for @rpCancellationsTab.
  ///
  /// In en, this message translates to:
  /// **'Cancellations'**
  String get rpCancellationsTab;

  /// No description provided for @rpJournal.
  ///
  /// In en, this message translates to:
  /// **'Journal'**
  String get rpJournal;

  /// No description provided for @rpDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get rpDelivery;

  /// No description provided for @rpYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get rpYesterday;

  /// No description provided for @rp7Days.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get rp7Days;

  /// No description provided for @rp30Days.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get rp30Days;

  /// No description provided for @rpCustomPeriod.
  ///
  /// In en, this message translates to:
  /// **'Custom period'**
  String get rpCustomPeriod;

  /// No description provided for @rpNoRights.
  ///
  /// In en, this message translates to:
  /// **'Reports need the reports or stock permission.'**
  String get rpNoRights;

  /// No description provided for @rpBoxTooOldTitle.
  ///
  /// In en, this message translates to:
  /// **'Update the box to 1.1.13'**
  String get rpBoxTooOldTitle;

  /// No description provided for @rpBoxTooOldBody.
  ///
  /// In en, this message translates to:
  /// **'This report is built by the box itself, so it works without the internet. The box in this cafe is older than 1.1.13 and does not have it yet — update the box, and the report appears here.'**
  String get rpBoxTooOldBody;

  /// No description provided for @rpLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t build the report.'**
  String get rpLoadFailed;

  /// No description provided for @rpNoData.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this period'**
  String get rpNoData;

  /// No description provided for @rpTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get rpTotal;

  /// No description provided for @rpVsPrevious.
  ///
  /// In en, this message translates to:
  /// **'vs the previous period'**
  String get rpVsPrevious;

  /// No description provided for @rpOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get rpOrders;

  /// No description provided for @rpGuests.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get rpGuests;

  /// No description provided for @rpPaidAtTill.
  ///
  /// In en, this message translates to:
  /// **'Paid at the till'**
  String get rpPaidAtTill;

  /// No description provided for @rpRefunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get rpRefunds;

  /// No description provided for @rpOnTab.
  ///
  /// In en, this message translates to:
  /// **'On a tab'**
  String get rpOnTab;

  /// No description provided for @rpDebtsRepaid.
  ///
  /// In en, this message translates to:
  /// **'Debts paid back'**
  String get rpDebtsRepaid;

  /// No description provided for @rpMoneyReceived.
  ///
  /// In en, this message translates to:
  /// **'Money received'**
  String get rpMoneyReceived;

  /// No description provided for @rpMoneyReceivedHint.
  ///
  /// In en, this message translates to:
  /// **'Paid + debts paid back − refunds'**
  String get rpMoneyReceivedHint;

  /// No description provided for @rpInclDebtsRepaid.
  ///
  /// In en, this message translates to:
  /// **'incl. debts paid back'**
  String get rpInclDebtsRepaid;

  /// No description provided for @rpCancelledOrders.
  ///
  /// In en, this message translates to:
  /// **'Cancelled orders'**
  String get rpCancelledOrders;

  /// No description provided for @rpOnTheHouse.
  ///
  /// In en, this message translates to:
  /// **'On the house'**
  String get rpOnTheHouse;

  /// No description provided for @rpRevenueByDay.
  ///
  /// In en, this message translates to:
  /// **'Revenue by day'**
  String get rpRevenueByDay;

  /// No description provided for @rpSources.
  ///
  /// In en, this message translates to:
  /// **'Where the money came from'**
  String get rpSources;

  /// No description provided for @rpSourceTableTime.
  ///
  /// In en, this message translates to:
  /// **'Table time'**
  String get rpSourceTableTime;

  /// No description provided for @rpSourceCharges.
  ///
  /// In en, this message translates to:
  /// **'Service percentages'**
  String get rpSourceCharges;

  /// No description provided for @rpSourceNoStation.
  ///
  /// In en, this message translates to:
  /// **'No station'**
  String get rpSourceNoStation;

  /// No description provided for @rpChargesByService.
  ///
  /// In en, this message translates to:
  /// **'Which percentages'**
  String get rpChargesByService;

  /// No description provided for @rpDiscountsByService.
  ///
  /// In en, this message translates to:
  /// **'Which discounts'**
  String get rpDiscountsByService;

  /// No description provided for @rpSourcesHint.
  ///
  /// In en, this message translates to:
  /// **'The same takings, split by where they came from: each station, the time tables were played for, and the percentages on top.'**
  String get rpSourcesHint;

  /// No description provided for @rpByChannel.
  ///
  /// In en, this message translates to:
  /// **'By channel'**
  String get rpByChannel;

  /// No description provided for @rpPaymentsTaken.
  ///
  /// In en, this message translates to:
  /// **'Payments taken'**
  String get rpPaymentsTaken;

  /// No description provided for @rpPaymentsPlanned.
  ///
  /// In en, this message translates to:
  /// **'Payment method (as ordered)'**
  String get rpPaymentsPlanned;

  /// No description provided for @rpDayByDay.
  ///
  /// In en, this message translates to:
  /// **'Day by day'**
  String get rpDayByDay;

  /// No description provided for @rpDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get rpDate;

  /// No description provided for @rpNoSales.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period'**
  String get rpNoSales;

  /// No description provided for @rpChannelDineIn.
  ///
  /// In en, this message translates to:
  /// **'Dine-in'**
  String get rpChannelDineIn;

  /// No description provided for @rpChannelDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get rpChannelDelivery;

  /// No description provided for @rpChannelTakeaway.
  ///
  /// In en, this message translates to:
  /// **'Takeaway'**
  String get rpChannelTakeaway;

  /// No description provided for @rpMethodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get rpMethodCash;

  /// No description provided for @rpMethodCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get rpMethodCard;

  /// No description provided for @rpMethodGiftCard.
  ///
  /// In en, this message translates to:
  /// **'Gift card'**
  String get rpMethodGiftCard;

  /// No description provided for @rpMethodUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not stated'**
  String get rpMethodUnknown;

  /// No description provided for @rpDishRevenue.
  ///
  /// In en, this message translates to:
  /// **'Dish revenue'**
  String get rpDishRevenue;

  /// No description provided for @rpAfterLineDiscounts.
  ///
  /// In en, this message translates to:
  /// **'after line discounts'**
  String get rpAfterLineDiscounts;

  /// No description provided for @rpPortionsSold.
  ///
  /// In en, this message translates to:
  /// **'Portions sold'**
  String get rpPortionsSold;

  /// No description provided for @rpDishesSold.
  ///
  /// In en, this message translates to:
  /// **'Dishes sold'**
  String get rpDishesSold;

  /// No description provided for @rpLineDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Line discounts'**
  String get rpLineDiscounts;

  /// No description provided for @rpByCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get rpByCategory;

  /// No description provided for @rpAbcTitle.
  ///
  /// In en, this message translates to:
  /// **'ABC analysis'**
  String get rpAbcTitle;

  /// No description provided for @rpAbcHint.
  ///
  /// In en, this message translates to:
  /// **'A — the dishes that bring the first 80% of the money, B — the next 15%, C — the last 5%. C dishes are the first to review: rework, reprice or take off the menu.'**
  String get rpAbcHint;

  /// No description provided for @rpCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get rpCategory;

  /// No description provided for @rpAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get rpAllCategories;

  /// No description provided for @rpNoCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get rpNoCategory;

  /// No description provided for @rpDish.
  ///
  /// In en, this message translates to:
  /// **'Dish'**
  String get rpDish;

  /// No description provided for @rpQty.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get rpQty;

  /// No description provided for @rpAvgPrice.
  ///
  /// In en, this message translates to:
  /// **'Avg price'**
  String get rpAvgPrice;

  /// No description provided for @rpShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get rpShare;

  /// No description provided for @rpCombo.
  ///
  /// In en, this message translates to:
  /// **'combo'**
  String get rpCombo;

  /// No description provided for @rpWaitersTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiters — orders served'**
  String get rpWaitersTitle;

  /// No description provided for @rpWaitersHint.
  ///
  /// In en, this message translates to:
  /// **'Waiters do not take money: this is the sum of the orders they served, not cash. An order counts for the waiter who served it, or whoever opened it.'**
  String get rpWaitersHint;

  /// No description provided for @rpCashiersTitle.
  ///
  /// In en, this message translates to:
  /// **'Cashiers — money received'**
  String get rpCashiersTitle;

  /// No description provided for @rpOrdersSum.
  ///
  /// In en, this message translates to:
  /// **'Orders sum'**
  String get rpOrdersSum;

  /// No description provided for @rpCashiersHint.
  ///
  /// In en, this message translates to:
  /// **'Money each cashier took at the till: payments for orders and debts paid back, minus refunds.'**
  String get rpCashiersHint;

  /// No description provided for @rpEmployee.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get rpEmployee;

  /// No description provided for @rpCancellations.
  ///
  /// In en, this message translates to:
  /// **'Cancellations'**
  String get rpCancellations;

  /// No description provided for @rpPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get rpPayments;

  /// No description provided for @rpNobodyRecorded.
  ///
  /// In en, this message translates to:
  /// **'Online / not recorded'**
  String get rpNobodyRecorded;

  /// No description provided for @rpNoOrders.
  ///
  /// In en, this message translates to:
  /// **'No orders in this period'**
  String get rpNoOrders;

  /// No description provided for @rpNoTillPayments.
  ///
  /// In en, this message translates to:
  /// **'The till has not sent any payments for this period.'**
  String get rpNoTillPayments;

  /// No description provided for @rpLinesOff.
  ///
  /// In en, this message translates to:
  /// **'Lines taken off bills'**
  String get rpLinesOff;

  /// No description provided for @rpLostTotal.
  ///
  /// In en, this message translates to:
  /// **'Lost in total'**
  String get rpLostTotal;

  /// No description provided for @rpWhyLinesOff.
  ///
  /// In en, this message translates to:
  /// **'Why lines were taken off'**
  String get rpWhyLinesOff;

  /// No description provided for @rpOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get rpOrder;

  /// No description provided for @rpPlaced.
  ///
  /// In en, this message translates to:
  /// **'Placed'**
  String get rpPlaced;

  /// No description provided for @rpReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get rpReason;

  /// No description provided for @rpCancelledBy.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by'**
  String get rpCancelledBy;

  /// No description provided for @rpAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get rpAmount;

  /// No description provided for @rpWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get rpWhen;

  /// No description provided for @rpBy.
  ///
  /// In en, this message translates to:
  /// **'By'**
  String get rpBy;

  /// No description provided for @rpNotStated.
  ///
  /// In en, this message translates to:
  /// **'Not stated'**
  String get rpNotStated;

  /// No description provided for @rpNoCancelledOrders.
  ///
  /// In en, this message translates to:
  /// **'No cancelled orders in this period'**
  String get rpNoCancelledOrders;

  /// No description provided for @rpNoLinesOff.
  ///
  /// In en, this message translates to:
  /// **'Nothing was taken off a bill in this period'**
  String get rpNoLinesOff;

  /// No description provided for @rpNoWriteOffs.
  ///
  /// In en, this message translates to:
  /// **'No bills were written off in this period'**
  String get rpNoWriteOffs;

  /// No description provided for @rpStaffMember.
  ///
  /// In en, this message translates to:
  /// **'Staff member'**
  String get rpStaffMember;

  /// No description provided for @rpAllStaff.
  ///
  /// In en, this message translates to:
  /// **'All staff'**
  String get rpAllStaff;

  /// No description provided for @rpAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get rpAction;

  /// No description provided for @rpAllActions.
  ///
  /// In en, this message translates to:
  /// **'All actions'**
  String get rpAllActions;

  /// No description provided for @rpOrderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order №'**
  String get rpOrderNumber;

  /// No description provided for @rpJournalTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get rpJournalTitle;

  /// No description provided for @rpTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get rpTime;

  /// No description provided for @rpDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get rpDetails;

  /// No description provided for @rpGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get rpGuest;

  /// No description provided for @rpNothingRecorded.
  ///
  /// In en, this message translates to:
  /// **'Nothing was recorded in this period'**
  String get rpNothingRecorded;

  /// No description provided for @rpJournalTruncated.
  ///
  /// In en, this message translates to:
  /// **'Only the latest entries are shown — narrow the period or add a filter.'**
  String get rpJournalTruncated;

  /// No description provided for @rpOwedToCafe.
  ///
  /// In en, this message translates to:
  /// **'Owed to the cafe'**
  String get rpOwedToCafe;

  /// No description provided for @rpAllOpenDebts.
  ///
  /// In en, this message translates to:
  /// **'all open debts'**
  String get rpAllOpenDebts;

  /// No description provided for @rpOpenDebts.
  ///
  /// In en, this message translates to:
  /// **'Open debts'**
  String get rpOpenDebts;

  /// No description provided for @rpRepaidShown.
  ///
  /// In en, this message translates to:
  /// **'Repaid (shown)'**
  String get rpRepaidShown;

  /// No description provided for @rpDebtsNotRepaid.
  ///
  /// In en, this message translates to:
  /// **'Not repaid'**
  String get rpDebtsNotRepaid;

  /// No description provided for @rpDebtsRepaidFilter.
  ///
  /// In en, this message translates to:
  /// **'Repaid'**
  String get rpDebtsRepaidFilter;

  /// No description provided for @rpDebtsAll.
  ///
  /// In en, this message translates to:
  /// **'All debts'**
  String get rpDebtsAll;

  /// No description provided for @rpNameOrPhone.
  ///
  /// In en, this message translates to:
  /// **'Name or phone'**
  String get rpNameOrPhone;

  /// No description provided for @rpDebtsPeriodNote.
  ///
  /// In en, this message translates to:
  /// **'The period does not apply: a debt stays here until it is repaid.'**
  String get rpDebtsPeriodNote;

  /// No description provided for @rpNoDebts.
  ///
  /// In en, this message translates to:
  /// **'No debts'**
  String get rpNoDebts;

  /// No description provided for @rpDebtor.
  ///
  /// In en, this message translates to:
  /// **'Debtor'**
  String get rpDebtor;

  /// No description provided for @rpTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get rpTaken;

  /// No description provided for @rpRepaid.
  ///
  /// In en, this message translates to:
  /// **'Repaid'**
  String get rpRepaid;

  /// No description provided for @rpLeftToPay.
  ///
  /// In en, this message translates to:
  /// **'Left to pay'**
  String get rpLeftToPay;

  /// No description provided for @rpRepaidOn.
  ///
  /// In en, this message translates to:
  /// **'Repaid on'**
  String get rpRepaidOn;

  /// No description provided for @rpNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get rpNote;

  /// No description provided for @rpLeftInList.
  ///
  /// In en, this message translates to:
  /// **'Left to pay in this list'**
  String get rpLeftInList;

  /// No description provided for @rpDeliveryFees.
  ///
  /// In en, this message translates to:
  /// **'Delivery fees'**
  String get rpDeliveryFees;

  /// No description provided for @rpDeliveries.
  ///
  /// In en, this message translates to:
  /// **'Deliveries'**
  String get rpDeliveries;

  /// No description provided for @rpAvgDeliveryFee.
  ///
  /// In en, this message translates to:
  /// **'Average delivery fee'**
  String get rpAvgDeliveryFee;

  /// No description provided for @rpFreeDeliveries.
  ///
  /// In en, this message translates to:
  /// **'Free deliveries'**
  String get rpFreeDeliveries;

  /// No description provided for @rpCouriersEarned.
  ///
  /// In en, this message translates to:
  /// **'Couriers earned'**
  String get rpCouriersEarned;

  /// No description provided for @rpCourierEarned.
  ///
  /// In en, this message translates to:
  /// **'Courier earned'**
  String get rpCourierEarned;

  /// No description provided for @rpLeftToCafe.
  ///
  /// In en, this message translates to:
  /// **'Left to the cafe'**
  String get rpLeftToCafe;

  /// No description provided for @rpClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get rpClosed;

  /// No description provided for @rpStillOpen.
  ///
  /// In en, this message translates to:
  /// **'Still open'**
  String get rpStillOpen;

  /// No description provided for @rpCancelledDeliveries.
  ///
  /// In en, this message translates to:
  /// **'Cancelled deliveries'**
  String get rpCancelledDeliveries;

  /// No description provided for @rpDeliveryFeesByDay.
  ///
  /// In en, this message translates to:
  /// **'Delivery fees by day'**
  String get rpDeliveryFeesByDay;

  /// No description provided for @rpByCourier.
  ///
  /// In en, this message translates to:
  /// **'By courier'**
  String get rpByCourier;

  /// No description provided for @rpByDay.
  ///
  /// In en, this message translates to:
  /// **'By day'**
  String get rpByDay;

  /// No description provided for @rpByDeliveryPrice.
  ///
  /// In en, this message translates to:
  /// **'By delivery price'**
  String get rpByDeliveryPrice;

  /// No description provided for @rpNoCourier.
  ///
  /// In en, this message translates to:
  /// **'No courier assigned'**
  String get rpNoCourier;

  /// No description provided for @rpCourier.
  ///
  /// In en, this message translates to:
  /// **'Courier'**
  String get rpCourier;

  /// No description provided for @rpCourierMoneyHint.
  ///
  /// In en, this message translates to:
  /// **'Courier money shows once deliveries are given to couriers at the till or in the courier app.'**
  String get rpCourierMoneyHint;

  /// No description provided for @rpNoDeliveries.
  ///
  /// In en, this message translates to:
  /// **'No deliveries in this period'**
  String get rpNoDeliveries;

  /// No description provided for @rpDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get rpDelivered;

  /// No description provided for @rpCashCollected.
  ///
  /// In en, this message translates to:
  /// **'Cash collected'**
  String get rpCashCollected;

  /// No description provided for @rpCashNotHandedOver.
  ///
  /// In en, this message translates to:
  /// **'Cash not handed over'**
  String get rpCashNotHandedOver;

  /// No description provided for @rpPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get rpPrice;

  /// No description provided for @rpFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get rpFree;

  /// No description provided for @rpStockTurnover.
  ///
  /// In en, this message translates to:
  /// **'Turnover sheet'**
  String get rpStockTurnover;

  /// No description provided for @periodPickHelp.
  ///
  /// In en, this message translates to:
  /// **'Period · for one day, tap it twice'**
  String get periodPickHelp;

  /// No description provided for @stockHistoryCustom.
  ///
  /// In en, this message translates to:
  /// **'Own period'**
  String get stockHistoryCustom;

  /// No description provided for @stockHistoryDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get stockHistoryDay;

  /// No description provided for @rpStockReceipts.
  ///
  /// In en, this message translates to:
  /// **'Deliveries'**
  String get rpStockReceipts;

  /// No description provided for @rpStockCounts.
  ///
  /// In en, this message translates to:
  /// **'Stocktakes'**
  String get rpStockCounts;

  /// No description provided for @rpReceiptsCount.
  ///
  /// In en, this message translates to:
  /// **'Deliveries'**
  String get rpReceiptsCount;

  /// No description provided for @rpReceiptLines.
  ///
  /// In en, this message translates to:
  /// **'Lines'**
  String get rpReceiptLines;

  /// No description provided for @rpBySupplier.
  ///
  /// In en, this message translates to:
  /// **'By supplier'**
  String get rpBySupplier;

  /// No description provided for @rpNoSupplier.
  ///
  /// In en, this message translates to:
  /// **'No supplier'**
  String get rpNoSupplier;

  /// No description provided for @rpNoReceipts.
  ///
  /// In en, this message translates to:
  /// **'Nothing came in over this period'**
  String get rpNoReceipts;

  /// No description provided for @rpReceiptNumber.
  ///
  /// In en, this message translates to:
  /// **'No.'**
  String get rpReceiptNumber;

  /// No description provided for @rpReceivedBy.
  ///
  /// In en, this message translates to:
  /// **'Taken in by'**
  String get rpReceivedBy;

  /// No description provided for @rpCountsMade.
  ///
  /// In en, this message translates to:
  /// **'Stocktakes'**
  String get rpCountsMade;

  /// No description provided for @rpCountedLines.
  ///
  /// In en, this message translates to:
  /// **'Lines counted'**
  String get rpCountedLines;

  /// No description provided for @rpCountDiffs.
  ///
  /// In en, this message translates to:
  /// **'Differences'**
  String get rpCountDiffs;

  /// No description provided for @rpCountedBy.
  ///
  /// In en, this message translates to:
  /// **'Counted by'**
  String get rpCountedBy;

  /// No description provided for @rpNoCounts.
  ///
  /// In en, this message translates to:
  /// **'Nothing was counted over this period'**
  String get rpNoCounts;

  /// No description provided for @rpCountOpen.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get rpCountOpen;

  /// No description provided for @rpCountAgreed.
  ///
  /// In en, this message translates to:
  /// **'all agreed'**
  String get rpCountAgreed;

  /// No description provided for @rpCancelledReceipt.
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get rpCancelledReceipt;

  /// No description provided for @rpStockBalances.
  ///
  /// In en, this message translates to:
  /// **'Balances'**
  String get rpStockBalances;

  /// No description provided for @rpStockMovements.
  ///
  /// In en, this message translates to:
  /// **'Movements'**
  String get rpStockMovements;

  /// No description provided for @rpStockWaste.
  ///
  /// In en, this message translates to:
  /// **'Write-offs'**
  String get rpStockWaste;

  /// No description provided for @rpStockAsOf.
  ///
  /// In en, this message translates to:
  /// **'as of {when}'**
  String rpStockAsOf(String when);

  /// No description provided for @rpStockNoBooksYet.
  ///
  /// In en, this message translates to:
  /// **'the books had not started yet'**
  String get rpStockNoBooksYet;

  /// No description provided for @rpStockAtStart.
  ///
  /// In en, this message translates to:
  /// **'Stock at start'**
  String get rpStockAtStart;

  /// No description provided for @rpCameIn.
  ///
  /// In en, this message translates to:
  /// **'Came in'**
  String get rpCameIn;

  /// No description provided for @rpWentOut.
  ///
  /// In en, this message translates to:
  /// **'Went out'**
  String get rpWentOut;

  /// No description provided for @rpStockAtEnd.
  ///
  /// In en, this message translates to:
  /// **'Stock at end'**
  String get rpStockAtEnd;

  /// No description provided for @rpWrittenOff.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get rpWrittenOff;

  /// No description provided for @rpTurnoverByProduct.
  ///
  /// In en, this message translates to:
  /// **'Turnover by product'**
  String get rpTurnoverByProduct;

  /// No description provided for @rpTurnoverHint.
  ///
  /// In en, this message translates to:
  /// **'At start + came in − went out ± moves and stocktake = at end. Money at average purchase cost.'**
  String get rpTurnoverHint;

  /// No description provided for @rpNoStockMovements.
  ///
  /// In en, this message translates to:
  /// **'No stock movements yet. Stock is counted once the cafe receives goods and sells from the warehouse.'**
  String get rpNoStockMovements;

  /// No description provided for @rpProduct.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get rpProduct;

  /// No description provided for @rpAtStart.
  ///
  /// In en, this message translates to:
  /// **'At start'**
  String get rpAtStart;

  /// No description provided for @rpBought.
  ///
  /// In en, this message translates to:
  /// **'Bought'**
  String get rpBought;

  /// No description provided for @rpProduced.
  ///
  /// In en, this message translates to:
  /// **'Produced'**
  String get rpProduced;

  /// No description provided for @rpUsedInSales.
  ///
  /// In en, this message translates to:
  /// **'Used in sales'**
  String get rpUsedInSales;

  /// No description provided for @rpIntoProduction.
  ///
  /// In en, this message translates to:
  /// **'Into production'**
  String get rpIntoProduction;

  /// No description provided for @rpMovesReturns.
  ///
  /// In en, this message translates to:
  /// **'Moves & returns'**
  String get rpMovesReturns;

  /// No description provided for @rpStocktake.
  ///
  /// In en, this message translates to:
  /// **'Stocktake'**
  String get rpStocktake;

  /// No description provided for @rpAtEnd.
  ///
  /// In en, this message translates to:
  /// **'At end'**
  String get rpAtEnd;

  /// No description provided for @rpValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get rpValue;

  /// No description provided for @rpWasteByReason.
  ///
  /// In en, this message translates to:
  /// **'Write-offs by reason'**
  String get rpWasteByReason;

  /// No description provided for @rpMostWrittenOff.
  ///
  /// In en, this message translates to:
  /// **'Most written off'**
  String get rpMostWrittenOff;

  /// No description provided for @rpStockValue.
  ///
  /// In en, this message translates to:
  /// **'Stock value'**
  String get rpStockValue;

  /// No description provided for @rpBelowMinimum.
  ///
  /// In en, this message translates to:
  /// **'Below minimum'**
  String get rpBelowMinimum;

  /// No description provided for @rpBalancesHint.
  ///
  /// In en, this message translates to:
  /// **'What is on the shelf now, by storage place. Money at average purchase cost.'**
  String get rpBalancesHint;

  /// No description provided for @rpStoragePlace.
  ///
  /// In en, this message translates to:
  /// **'Storage place'**
  String get rpStoragePlace;

  /// No description provided for @rpOnHand.
  ///
  /// In en, this message translates to:
  /// **'On hand'**
  String get rpOnHand;

  /// No description provided for @rpMinimum.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get rpMinimum;

  /// No description provided for @rpUnitKg.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get rpUnitKg;

  /// No description provided for @rpUnitL.
  ///
  /// In en, this message translates to:
  /// **'l'**
  String get rpUnitL;

  /// No description provided for @rpOrdersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} order} other{{count} orders}}'**
  String rpOrdersCount(int count);

  /// No description provided for @rpPaymentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} payment} other{{count} payments}}'**
  String rpPaymentsCount(int count);

  /// No description provided for @rpLinesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} line} other{{count} lines}}'**
  String rpLinesCount(int count);

  /// No description provided for @rpBillsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} bill} other{{count} bills}}'**
  String rpBillsCount(int count);

  /// No description provided for @rpDishesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} dish} other{{count} dishes}}'**
  String rpDishesCount(int count);

  /// No description provided for @rpShowAll.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String rpShowAll(int count);

  /// No description provided for @rpShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show {count} more'**
  String rpShowMore(int count);

  /// No description provided for @rpShownOf.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total}'**
  String rpShownOf(int shown, int total);

  /// No description provided for @staffNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get staffNewPassword;

  /// No description provided for @staffNewPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'For the admin sign-in on the till and in the cabinet. Leave empty to keep the current one'**
  String get staffNewPasswordHint;

  /// No description provided for @staffNoPasswordYet.
  ///
  /// In en, this message translates to:
  /// **'No password yet — set one to let them sign in as an admin'**
  String get staffNoPasswordYet;

  /// No description provided for @staffPasswordLength.
  ///
  /// In en, this message translates to:
  /// **'Password: 8 to 72 characters'**
  String get staffPasswordLength;

  /// No description provided for @rpHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get rpHours;

  /// No description provided for @rpHoursAllDay.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get rpHoursAllDay;

  /// No description provided for @rpHoursEveryDay.
  ///
  /// In en, this message translates to:
  /// **'every day'**
  String get rpHoursEveryDay;

  /// No description provided for @rpHoursModeDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get rpHoursModeDaily;

  /// No description provided for @rpHoursModeSpan.
  ///
  /// In en, this message translates to:
  /// **'Start to end'**
  String get rpHoursModeSpan;

  /// No description provided for @rpHoursFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get rpHoursFrom;

  /// No description provided for @rpHoursTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get rpHoursTo;

  /// No description provided for @rpHoursHint.
  ///
  /// In en, this message translates to:
  /// **'«Every day» — these hours on each day of the period; 22:00–03:00 runs past midnight. «Start to end» — from the first day\'s time to the last day\'s.'**
  String get rpHoursHint;

  /// No description provided for @rpHoursBackwards.
  ///
  /// In en, this message translates to:
  /// **'The end is before the start on the same day.'**
  String get rpHoursBackwards;

  /// No description provided for @rpHoursApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get rpHoursApply;

  /// No description provided for @rpHoursNeedBox.
  ///
  /// In en, this message translates to:
  /// **'Hours: update the box to 1.1.16'**
  String get rpHoursNeedBox;

  /// No description provided for @rpHoursBoxTooOldTitle.
  ///
  /// In en, this message translates to:
  /// **'Update the box to 1.1.16'**
  String get rpHoursBoxTooOldTitle;

  /// No description provided for @rpHoursBoxTooOldBody.
  ///
  /// In en, this message translates to:
  /// **'The box builds the hours filter itself. The box in this cafe is older than 1.1.16, so the report shows whole days — update the box to pick hours.'**
  String get rpHoursBoxTooOldBody;

  /// No description provided for @rvTab.
  ///
  /// In en, this message translates to:
  /// **'To review'**
  String get rvTab;

  /// No description provided for @navSubReview.
  ///
  /// In en, this message translates to:
  /// **'Discounts, cancels and unpaid bills to check'**
  String get navSubReview;

  /// No description provided for @rvOpen.
  ///
  /// In en, this message translates to:
  /// **'To check'**
  String get rvOpen;

  /// No description provided for @rvQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get rvQuestions;

  /// No description provided for @rvCheckedList.
  ///
  /// In en, this message translates to:
  /// **'Checked'**
  String get rvCheckedList;

  /// No description provided for @rvAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get rvAll;

  /// No description provided for @rvToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get rvToday;

  /// No description provided for @rvWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get rvWeek;

  /// No description provided for @rvMonth.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get rvMonth;

  /// No description provided for @rvMarkChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked'**
  String get rvMarkChecked;

  /// No description provided for @rvMarkQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get rvMarkQuestion;

  /// No description provided for @rvQuestionTitle.
  ///
  /// In en, this message translates to:
  /// **'What is unclear?'**
  String get rvQuestionTitle;

  /// No description provided for @rvNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note for the staff'**
  String get rvNoteHint;

  /// No description provided for @rvSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get rvSave;

  /// No description provided for @rvEmptyOpen.
  ///
  /// In en, this message translates to:
  /// **'Nothing to check — all clear'**
  String get rvEmptyOpen;

  /// No description provided for @rvEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get rvEmpty;

  /// No description provided for @rvKindDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get rvKindDiscount;

  /// No description provided for @rvKindLineCancel.
  ///
  /// In en, this message translates to:
  /// **'Dish cancelled after the kitchen'**
  String get rvKindLineCancel;

  /// No description provided for @rvKindOrderCancel.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled'**
  String get rvKindOrderCancel;

  /// No description provided for @rvKindWriteOff.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get rvKindWriteOff;

  /// No description provided for @rvKindServiceWaived.
  ///
  /// In en, this message translates to:
  /// **'Service taken off'**
  String get rvKindServiceWaived;

  /// No description provided for @rvKindUnpaidClose.
  ///
  /// In en, this message translates to:
  /// **'Closed without payment'**
  String get rvKindUnpaidClose;

  /// No description provided for @rvKindRefund.
  ///
  /// In en, this message translates to:
  /// **'Money returned'**
  String get rvKindRefund;

  /// No description provided for @rvKindPaymentVoid.
  ///
  /// In en, this message translates to:
  /// **'Payment voided'**
  String get rvKindPaymentVoid;

  /// No description provided for @rvOnTab.
  ///
  /// In en, this message translates to:
  /// **'on tab'**
  String get rvOnTab;

  /// No description provided for @rvNoPayment.
  ///
  /// In en, this message translates to:
  /// **'no payment'**
  String get rvNoPayment;

  /// No description provided for @rvNothingPaid.
  ///
  /// In en, this message translates to:
  /// **'nothing was paid'**
  String get rvNothingPaid;

  /// No description provided for @rvGuestPays.
  ///
  /// In en, this message translates to:
  /// **'guest pays'**
  String get rvGuestPays;

  /// No description provided for @rvUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get rvUnknown;

  /// No description provided for @rvBoxTooOld.
  ///
  /// In en, this message translates to:
  /// **'Update the box to 1.1.15 to see this list.'**
  String get rvBoxTooOld;

  /// No description provided for @rvSummary.
  ///
  /// In en, this message translates to:
  /// **'{open} to check · {total} in the period'**
  String rvSummary(int open, int total);

  /// No description provided for @rvCheckedBy.
  ///
  /// In en, this message translates to:
  /// **'Checked · {who}'**
  String rvCheckedBy(String who);

  /// No description provided for @rvQuestionBy.
  ///
  /// In en, this message translates to:
  /// **'Question · {who}'**
  String rvQuestionBy(String who);

  /// No description provided for @tillCashMenu.
  ///
  /// In en, this message translates to:
  /// **'Till cash'**
  String get tillCashMenu;

  /// No description provided for @cashExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense from the till'**
  String get cashExpense;

  /// No description provided for @cashAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance to staff'**
  String get cashAdvance;

  /// No description provided for @cashAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get cashAmount;

  /// No description provided for @cashComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get cashComment;

  /// No description provided for @cashCommentHint.
  ///
  /// In en, this message translates to:
  /// **'What the money went on — required'**
  String get cashCommentHint;

  /// No description provided for @cashCategory.
  ///
  /// In en, this message translates to:
  /// **'Expense category'**
  String get cashCategory;

  /// No description provided for @cashCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a category (optional)'**
  String get cashCategoryHint;

  /// No description provided for @cashStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff member'**
  String get cashStaff;

  /// No description provided for @cashStaffHint.
  ///
  /// In en, this message translates to:
  /// **'Who gets the advance'**
  String get cashStaffHint;

  /// No description provided for @cashStaffNone.
  ///
  /// In en, this message translates to:
  /// **'No staff found'**
  String get cashStaffNone;

  /// No description provided for @cashTakeOut.
  ///
  /// In en, this message translates to:
  /// **'Take {amount} from the till'**
  String cashTakeOut(String amount);

  /// No description provided for @cashSaved.
  ///
  /// In en, this message translates to:
  /// **'Recorded: {amount} from the till'**
  String cashSaved(String amount);

  /// No description provided for @expectedCash.
  ///
  /// In en, this message translates to:
  /// **'Expected in the till'**
  String get expectedCash;

  /// No description provided for @cashDifference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get cashDifference;

  /// No description provided for @cashMatches.
  ///
  /// In en, this message translates to:
  /// **'Matches'**
  String get cashMatches;

  /// No description provided for @cashShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get cashShort;

  /// No description provided for @cashOver.
  ///
  /// In en, this message translates to:
  /// **'Over'**
  String get cashOver;

  /// No description provided for @drawerOpening.
  ///
  /// In en, this message translates to:
  /// **'At the start of the shift'**
  String get drawerOpening;

  /// No description provided for @drawerCashPayments.
  ///
  /// In en, this message translates to:
  /// **'Cash payments'**
  String get drawerCashPayments;

  /// No description provided for @drawerCashRefunds.
  ///
  /// In en, this message translates to:
  /// **'Cash refunds'**
  String get drawerCashRefunds;

  /// No description provided for @drawerDebtRepaid.
  ///
  /// In en, this message translates to:
  /// **'Debts repaid in cash'**
  String get drawerDebtRepaid;

  /// No description provided for @drawerCashIn.
  ///
  /// In en, this message translates to:
  /// **'Cash put in'**
  String get drawerCashIn;

  /// No description provided for @drawerExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses from the till'**
  String get drawerExpenses;

  /// No description provided for @drawerAdvances.
  ///
  /// In en, this message translates to:
  /// **'Advances'**
  String get drawerAdvances;

  /// No description provided for @drawerCashOut.
  ///
  /// In en, this message translates to:
  /// **'Cash taken out'**
  String get drawerCashOut;

  /// No description provided for @catalogUsage.
  ///
  /// In en, this message translates to:
  /// **'Where it is used'**
  String get catalogUsage;

  /// No description provided for @catalogUsageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{used nowhere} one{in {count} dish} other{in {count} dishes}}'**
  String catalogUsageCount(int count);

  /// No description provided for @catalogUsageDishes.
  ///
  /// In en, this message translates to:
  /// **'Dishes'**
  String get catalogUsageDishes;

  /// No description provided for @catalogUsageExtras.
  ///
  /// In en, this message translates to:
  /// **'Extras'**
  String get catalogUsageExtras;

  /// No description provided for @catalogUsageCombos.
  ///
  /// In en, this message translates to:
  /// **'Combos'**
  String get catalogUsageCombos;

  /// No description provided for @catalogUsageBatches.
  ///
  /// In en, this message translates to:
  /// **'Batches'**
  String get catalogUsageBatches;

  /// No description provided for @catalogUsageEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tech card takes this one yet'**
  String get catalogUsageEmpty;

  /// No description provided for @expectedCard.
  ///
  /// In en, this message translates to:
  /// **'Expected on the card terminal'**
  String get expectedCard;

  /// No description provided for @countedCard.
  ///
  /// In en, this message translates to:
  /// **'Card terminal total'**
  String get countedCard;

  /// No description provided for @countedCardHint.
  ///
  /// In en, this message translates to:
  /// **'The total from the terminal\'s shift report'**
  String get countedCardHint;

  /// No description provided for @cardDifference.
  ///
  /// In en, this message translates to:
  /// **'Card difference'**
  String get cardDifference;

  /// No description provided for @rpShiftCash.
  ///
  /// In en, this message translates to:
  /// **'Cash by shift'**
  String get rpShiftCash;

  /// No description provided for @rpShiftCashRule.
  ///
  /// In en, this message translates to:
  /// **'A difference nobody explained counts as real money at once: profit takes the counted cash, and the gap is its own line «Till shortage / surplus». An admin can explain it later in the cabinet.'**
  String get rpShiftCashRule;

  /// No description provided for @rpShiftCashNeedsBox.
  ///
  /// In en, this message translates to:
  /// **'This report needs box 1.1.20 or newer.'**
  String get rpShiftCashNeedsBox;

  /// No description provided for @rpShiftStillOpen.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get rpShiftStillOpen;

  /// No description provided for @rpShiftLabel.
  ///
  /// In en, this message translates to:
  /// **'Shift {start} – {end}'**
  String rpShiftLabel(String start, String end);

  /// No description provided for @rpShiftCashier.
  ///
  /// In en, this message translates to:
  /// **'cashier {name}'**
  String rpShiftCashier(String name);

  /// No description provided for @rpShiftClosedBy.
  ///
  /// In en, this message translates to:
  /// **'Closed by {name}'**
  String rpShiftClosedBy(String name);

  /// No description provided for @rpShiftsCount.
  ///
  /// In en, this message translates to:
  /// **'Shifts: {count}'**
  String rpShiftsCount(int count);

  /// No description provided for @rpByDays.
  ///
  /// In en, this message translates to:
  /// **'By day'**
  String get rpByDays;

  /// No description provided for @rpByShifts.
  ///
  /// In en, this message translates to:
  /// **'By shift'**
  String get rpByShifts;

  /// No description provided for @rpShiftCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get rpShiftCurrent;

  /// No description provided for @rpShiftPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get rpShiftPrevious;

  /// No description provided for @rpShiftPick.
  ///
  /// In en, this message translates to:
  /// **'Pick…'**
  String get rpShiftPick;

  /// No description provided for @rpPickShifts.
  ///
  /// In en, this message translates to:
  /// **'Which shifts to show'**
  String get rpPickShifts;

  /// No description provided for @rpPickShiftsHint.
  ///
  /// In en, this message translates to:
  /// **'More than one can be ticked'**
  String get rpPickShiftsHint;

  /// No description provided for @rpShiftRunning.
  ///
  /// In en, this message translates to:
  /// **'running'**
  String get rpShiftRunning;

  /// No description provided for @rpShiftEven.
  ///
  /// In en, this message translates to:
  /// **'even'**
  String get rpShiftEven;

  /// No description provided for @rpNoShifts.
  ///
  /// In en, this message translates to:
  /// **'No shifts in these days'**
  String get rpNoShifts;

  /// No description provided for @rpNoShiftsHint.
  ///
  /// In en, this message translates to:
  /// **'Reports by shift appear once a shift has been opened and closed.'**
  String get rpNoShiftsHint;

  /// No description provided for @rpShiftsNeedBox.
  ///
  /// In en, this message translates to:
  /// **'Reports by shift need box 1.1.21 or newer.'**
  String get rpShiftsNeedBox;

  /// No description provided for @rpShiftSoFar.
  ///
  /// In en, this message translates to:
  /// **'the shift is still running — figures so far'**
  String get rpShiftSoFar;

  /// No description provided for @rpOpenReports.
  ///
  /// In en, this message translates to:
  /// **'Reports for this shift'**
  String get rpOpenReports;

  /// No description provided for @rpShiftSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get rpShiftSales;

  /// No description provided for @rpShiftBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get rpShiftBills;

  /// No description provided for @rpShiftAverage.
  ///
  /// In en, this message translates to:
  /// **'Average bill'**
  String get rpShiftAverage;

  /// No description provided for @rpShiftDishes.
  ///
  /// In en, this message translates to:
  /// **'Food and drink'**
  String get rpShiftDishes;

  /// No description provided for @rpShiftTableTime.
  ///
  /// In en, this message translates to:
  /// **'Table time'**
  String get rpShiftTableTime;

  /// No description provided for @rpShiftService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get rpShiftService;

  /// No description provided for @rpShiftBooking.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get rpShiftBooking;

  /// No description provided for @rpShiftTax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get rpShiftTax;

  /// No description provided for @rpShiftDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Discounts'**
  String get rpShiftDiscounts;

  /// No description provided for @rpShiftRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get rpShiftRevenue;

  /// No description provided for @rpShiftOnCredit.
  ///
  /// In en, this message translates to:
  /// **'On credit'**
  String get rpShiftOnCredit;

  /// No description provided for @rpShiftCancels.
  ///
  /// In en, this message translates to:
  /// **'Cancellations'**
  String get rpShiftCancels;

  /// No description provided for @rpShiftCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled orders'**
  String get rpShiftCancelled;

  /// No description provided for @rpShiftVoidedItems.
  ///
  /// In en, this message translates to:
  /// **'Voided items'**
  String get rpShiftVoidedItems;

  /// No description provided for @rpShiftPortions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} portion} other{{count} portions}}'**
  String rpShiftPortions(int count);

  /// No description provided for @menuFolderTooDeep.
  ///
  /// In en, this message translates to:
  /// **'A folder with categories inside cannot go into another folder'**
  String get menuFolderTooDeep;

  /// No description provided for @extraNeedsTechCard.
  ///
  /// In en, this message translates to:
  /// **'A new extra needs a tech card: say what it takes off the shelf'**
  String get extraNeedsTechCard;

  /// No description provided for @rpRevenueByShift.
  ///
  /// In en, this message translates to:
  /// **'Revenue by shift'**
  String get rpRevenueByShift;

  /// No description provided for @rpShiftByShift.
  ///
  /// In en, this message translates to:
  /// **'Shift by shift'**
  String get rpShiftByShift;

  /// No description provided for @rpByShiftColumn.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get rpByShiftColumn;

  /// No description provided for @rpShiftsColumn.
  ///
  /// In en, this message translates to:
  /// **'Shifts'**
  String get rpShiftsColumn;

  /// No description provided for @rpSystemTotal.
  ///
  /// In en, this message translates to:
  /// **'By the system'**
  String get rpSystemTotal;

  /// No description provided for @rpCountedCash.
  ///
  /// In en, this message translates to:
  /// **'Cash counted'**
  String get rpCountedCash;

  /// No description provided for @rpTillShortSurplus.
  ///
  /// In en, this message translates to:
  /// **'Till shortage / surplus'**
  String get rpTillShortSurplus;

  /// No description provided for @rpRealMoney.
  ///
  /// In en, this message translates to:
  /// **'Real money'**
  String get rpRealMoney;

  /// No description provided for @rpOtherMethods.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get rpOtherMethods;

  /// No description provided for @rpTillMoney.
  ///
  /// In en, this message translates to:
  /// **'Till money not for orders'**
  String get rpTillMoney;

  /// No description provided for @rpExpected.
  ///
  /// In en, this message translates to:
  /// **'Expected'**
  String get rpExpected;

  /// No description provided for @rpDrawerCash.
  ///
  /// In en, this message translates to:
  /// **'Cash in the drawer'**
  String get rpDrawerCash;

  /// No description provided for @rpCardTerminal.
  ///
  /// In en, this message translates to:
  /// **'Card terminal'**
  String get rpCardTerminal;

  /// No description provided for @rpCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get rpCounted;

  /// No description provided for @rpNotCounted.
  ///
  /// In en, this message translates to:
  /// **'not entered'**
  String get rpNotCounted;

  /// No description provided for @rpExplained.
  ///
  /// In en, this message translates to:
  /// **'Explained'**
  String get rpExplained;

  /// No description provided for @reconKindLatePayment.
  ///
  /// In en, this message translates to:
  /// **'A payment entered later'**
  String get reconKindLatePayment;

  /// No description provided for @reconKindWrongMethod.
  ///
  /// In en, this message translates to:
  /// **'Wrong payment method'**
  String get reconKindWrongMethod;

  /// No description provided for @reconKindUnrecordedExpense.
  ///
  /// In en, this message translates to:
  /// **'An expense not entered'**
  String get reconKindUnrecordedExpense;

  /// No description provided for @reconKindCountError.
  ///
  /// In en, this message translates to:
  /// **'Counting mistake'**
  String get reconKindCountError;

  /// No description provided for @reconKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reconKindOther;

  /// No description provided for @guestNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Guest name (optional)'**
  String get guestNameLabel;

  /// No description provided for @guestNoName.
  ///
  /// In en, this message translates to:
  /// **'No name'**
  String get guestNoName;

  /// No description provided for @guestNewHere.
  ///
  /// In en, this message translates to:
  /// **'has not ordered here yet'**
  String get guestNewHere;

  /// No description provided for @guestOrdersHere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} order here} other{{count} orders here}}'**
  String guestOrdersHere(int count);

  /// No description provided for @summaryTurnoverHint.
  ///
  /// In en, this message translates to:
  /// **'Charged on closed bills, delivery fee included'**
  String get summaryTurnoverHint;

  /// No description provided for @salesRevenueHint.
  ///
  /// In en, this message translates to:
  /// **'Charged on bills, delivery fee excluded'**
  String get salesRevenueHint;

  /// No description provided for @guestsTab.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get guestsTab;

  /// No description provided for @navSubGuests.
  ///
  /// In en, this message translates to:
  /// **'The branch\'s own book: who comes, and how often'**
  String get navSubGuests;

  /// No description provided for @guestsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name or number'**
  String get guestsSearchHint;

  /// No description provided for @guestsAdd.
  ///
  /// In en, this message translates to:
  /// **'New guest'**
  String get guestsAdd;

  /// No description provided for @guestEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get guestEditTitle;

  /// No description provided for @guestSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name and number are what they are known by next time'**
  String get guestSheetSubtitle;

  /// No description provided for @guestNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get guestNotesLabel;

  /// No description provided for @guestNotesHint.
  ///
  /// In en, this message translates to:
  /// **'What to remember: no onion, table by the window'**
  String get guestNotesHint;

  /// No description provided for @guestsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No guests yet. They arrive on their own, with closed bills'**
  String get guestsEmpty;

  /// No description provided for @guestsNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nobody found'**
  String get guestsNothingFound;

  /// No description provided for @guestsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} guest} other{{count} guests}}'**
  String guestsCount(int count);

  /// No description provided for @guestVisits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} visit} other{{count} visits}}'**
  String guestVisits(int count);

  /// No description provided for @guestFullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get guestFullNameLabel;

  /// No description provided for @guestAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Delivery address'**
  String get guestAddressLabel;

  /// No description provided for @guestAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Saved on its own after a delivery'**
  String get guestAddressHint;

  /// No description provided for @guestBirthdayLabel.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get guestBirthdayLabel;

  /// No description provided for @guestBirthdayBad.
  ///
  /// In en, this message translates to:
  /// **'No such date'**
  String get guestBirthdayBad;

  /// No description provided for @guestBornOn.
  ///
  /// In en, this message translates to:
  /// **'b. {date}'**
  String guestBornOn(String date);

  /// No description provided for @accTab.
  ///
  /// In en, this message translates to:
  /// **'Accounting'**
  String get accTab;

  /// No description provided for @navSubAccounting.
  ///
  /// In en, this message translates to:
  /// **'Expenses, profit and payroll'**
  String get navSubAccounting;

  /// No description provided for @accExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get accExpenses;

  /// No description provided for @accCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get accCategories;

  /// No description provided for @accRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get accRecurring;

  /// No description provided for @accProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get accProfit;

  /// No description provided for @accCash.
  ///
  /// In en, this message translates to:
  /// **'Till'**
  String get accCash;

  /// No description provided for @accPayroll.
  ///
  /// In en, this message translates to:
  /// **'Payroll'**
  String get accPayroll;

  /// No description provided for @accMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get accMonth;

  /// No description provided for @accAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get accAddExpense;

  /// No description provided for @accEditExpense.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get accEditExpense;

  /// No description provided for @accCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get accCategory;

  /// No description provided for @accPickCategory.
  ///
  /// In en, this message translates to:
  /// **'Pick a category'**
  String get accPickCategory;

  /// No description provided for @accAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get accAmount;

  /// No description provided for @accPaidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid on (DD.MM.YYYY)'**
  String get accPaidOn;

  /// No description provided for @accPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'Belongs to month (MM.YYYY)'**
  String get accPeriodMonth;

  /// No description provided for @accPeriodMonthHint.
  ///
  /// In en, this message translates to:
  /// **'Empty — the month it was paid in'**
  String get accPeriodMonthHint;

  /// No description provided for @accComment.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get accComment;

  /// No description provided for @accTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get accTotal;

  /// No description provided for @accShowDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get accShowDeleted;

  /// No description provided for @accDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get accDelete;

  /// No description provided for @accRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get accRestore;

  /// No description provided for @accConfirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this expense? It can be restored later.'**
  String get accConfirmDelete;

  /// No description provided for @accSalaryRow.
  ///
  /// In en, this message translates to:
  /// **'Salary payout — changed in Payroll'**
  String get accSalaryRow;

  /// No description provided for @accFromRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get accFromRecurring;

  /// No description provided for @accNoExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses this month.'**
  String get accNoExpenses;

  /// No description provided for @accCategoriesNote.
  ///
  /// In en, this message translates to:
  /// **'The company\'s expense categories are kept by the owner in the cabinet; the till uses them as they come with sync.'**
  String get accCategoriesNote;

  /// No description provided for @accNoCategories.
  ///
  /// In en, this message translates to:
  /// **'No categories yet: they come from the cabinet with sync.'**
  String get accNoCategories;

  /// No description provided for @accAccrual.
  ///
  /// In en, this message translates to:
  /// **'Spread over the month\'s days'**
  String get accAccrual;

  /// No description provided for @accArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get accArchived;

  /// No description provided for @accAddRecurring.
  ///
  /// In en, this message translates to:
  /// **'Add recurring expense'**
  String get accAddRecurring;

  /// No description provided for @accDayOfMonth.
  ///
  /// In en, this message translates to:
  /// **'Day of month (1–31)'**
  String get accDayOfMonth;

  /// No description provided for @accStartMonth.
  ///
  /// In en, this message translates to:
  /// **'First month (MM.YYYY)'**
  String get accStartMonth;

  /// No description provided for @accEndMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month (MM.YYYY, optional)'**
  String get accEndMonth;

  /// No description provided for @accStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get accStop;

  /// No description provided for @accConfirmStop.
  ///
  /// In en, this message translates to:
  /// **'Stop this recurring expense? The months already made stay.'**
  String get accConfirmStop;

  /// No description provided for @accStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get accStopped;

  /// No description provided for @accEveryMonth.
  ///
  /// In en, this message translates to:
  /// **'day {day} of every month'**
  String accEveryMonth(int day);

  /// No description provided for @accFromTo.
  ///
  /// In en, this message translates to:
  /// **'from {from} to {to}'**
  String accFromTo(String from, String to);

  /// No description provided for @accFromOn.
  ///
  /// In en, this message translates to:
  /// **'from {from}, until stopped'**
  String accFromOn(String from);

  /// No description provided for @accNoTemplates.
  ///
  /// In en, this message translates to:
  /// **'No recurring expenses.'**
  String get accNoTemplates;

  /// No description provided for @accRecurringNote.
  ///
  /// In en, this message translates to:
  /// **'A recurring expense makes its row each month by itself, up to the current month.'**
  String get accRecurringNote;

  /// No description provided for @accByDay.
  ///
  /// In en, this message translates to:
  /// **'By day'**
  String get accByDay;

  /// No description provided for @accByMonth.
  ///
  /// In en, this message translates to:
  /// **'By month'**
  String get accByMonth;

  /// No description provided for @accMoneyIn.
  ///
  /// In en, this message translates to:
  /// **'Money in'**
  String get accMoneyIn;

  /// No description provided for @accCogs.
  ///
  /// In en, this message translates to:
  /// **'Cost of goods'**
  String get accCogs;

  /// No description provided for @accGross.
  ///
  /// In en, this message translates to:
  /// **'Gross profit'**
  String get accGross;

  /// No description provided for @accWaste.
  ///
  /// In en, this message translates to:
  /// **'Write-offs'**
  String get accWaste;

  /// No description provided for @accStocktake.
  ///
  /// In en, this message translates to:
  /// **'Stocktake'**
  String get accStocktake;

  /// No description provided for @accCashDiff.
  ///
  /// In en, this message translates to:
  /// **'Till shortage / surplus'**
  String get accCashDiff;

  /// No description provided for @accNetProfit.
  ///
  /// In en, this message translates to:
  /// **'Profit'**
  String get accNetProfit;

  /// No description provided for @accOfWhichTill.
  ///
  /// In en, this message translates to:
  /// **'of which from the till: {amount}'**
  String accOfWhichTill(String amount);

  /// No description provided for @accOfWhichAdvances.
  ///
  /// In en, this message translates to:
  /// **'of which advances: {amount}'**
  String accOfWhichAdvances(String amount);

  /// No description provided for @accUnpriced.
  ///
  /// In en, this message translates to:
  /// **'{n} products sold have no purchase price: their cost is missing.'**
  String accUnpriced(int n);

  /// No description provided for @accExpensesByCategory.
  ///
  /// In en, this message translates to:
  /// **'Expenses by category'**
  String get accExpensesByCategory;

  /// No description provided for @accDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get accDay;

  /// No description provided for @accCashNote.
  ///
  /// In en, this message translates to:
  /// **'Money taken from the till or put in it, not for an order. Written at the till in the open shift.'**
  String get accCashNote;

  /// No description provided for @accTypeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense from the till'**
  String get accTypeExpense;

  /// No description provided for @accTypeAdvance.
  ///
  /// In en, this message translates to:
  /// **'Salary advance'**
  String get accTypeAdvance;

  /// No description provided for @accTypeCashIn.
  ///
  /// In en, this message translates to:
  /// **'Cash in'**
  String get accTypeCashIn;

  /// No description provided for @accTypeCashOut.
  ///
  /// In en, this message translates to:
  /// **'Cash out'**
  String get accTypeCashOut;

  /// No description provided for @accReversal.
  ///
  /// In en, this message translates to:
  /// **'reversal'**
  String get accReversal;

  /// No description provided for @accNoMovements.
  ///
  /// In en, this message translates to:
  /// **'No till money this month.'**
  String get accNoMovements;

  /// No description provided for @accTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get accTime;

  /// No description provided for @accType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get accType;

  /// No description provided for @accEmployee.
  ///
  /// In en, this message translates to:
  /// **'Employee'**
  String get accEmployee;

  /// No description provided for @accRate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get accRate;

  /// No description provided for @accAccrued.
  ///
  /// In en, this message translates to:
  /// **'Accrued'**
  String get accAccrued;

  /// No description provided for @accBonuses.
  ///
  /// In en, this message translates to:
  /// **'Bonuses'**
  String get accBonuses;

  /// No description provided for @accDeductions.
  ///
  /// In en, this message translates to:
  /// **'Deductions'**
  String get accDeductions;

  /// No description provided for @accAdvances.
  ///
  /// In en, this message translates to:
  /// **'Advances'**
  String get accAdvances;

  /// No description provided for @accPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get accPaid;

  /// No description provided for @accLeft.
  ///
  /// In en, this message translates to:
  /// **'Left to pay'**
  String get accLeft;

  /// No description provided for @accPayout.
  ///
  /// In en, this message translates to:
  /// **'Pay out'**
  String get accPayout;

  /// No description provided for @accBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get accBonus;

  /// No description provided for @accDeduction.
  ///
  /// In en, this message translates to:
  /// **'Deduction'**
  String get accDeduction;

  /// No description provided for @accRatesNote.
  ///
  /// In en, this message translates to:
  /// **'Rates are set in the cabinet; hours come from «Working time». A payout makes a «Payroll» expense of the month.'**
  String get accRatesNote;

  /// No description provided for @accRateMonthly.
  ///
  /// In en, this message translates to:
  /// **'{amount} a month'**
  String accRateMonthly(String amount);

  /// No description provided for @accRateHourly.
  ///
  /// In en, this message translates to:
  /// **'{amount} an hour'**
  String accRateHourly(String amount);

  /// No description provided for @accRateNone.
  ///
  /// In en, this message translates to:
  /// **'no pay'**
  String get accRateNone;

  /// No description provided for @accNoRate.
  ///
  /// In en, this message translates to:
  /// **'No rate'**
  String get accNoRate;

  /// No description provided for @accHours.
  ///
  /// In en, this message translates to:
  /// **'{h} h'**
  String accHours(String h);

  /// No description provided for @accSayWhy.
  ///
  /// In en, this message translates to:
  /// **'Say why'**
  String get accSayWhy;

  /// No description provided for @accDate.
  ///
  /// In en, this message translates to:
  /// **'Date (DD.MM.YYYY)'**
  String get accDate;

  /// No description provided for @accEntryFor.
  ///
  /// In en, this message translates to:
  /// **'{kind}: {name}'**
  String accEntryFor(String kind, String name);

  /// No description provided for @accEntries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get accEntries;

  /// No description provided for @accNoStaff.
  ///
  /// In en, this message translates to:
  /// **'Nobody on the payroll this month.'**
  String get accNoStaff;

  /// No description provided for @accBadDate.
  ///
  /// In en, this message translates to:
  /// **'Not a date'**
  String get accBadDate;

  /// No description provided for @accBadMonth.
  ///
  /// In en, this message translates to:
  /// **'Not a month'**
  String get accBadMonth;

  /// No description provided for @accBadAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount'**
  String get accBadAmount;

  /// No description provided for @accBoxTooOldTitle.
  ///
  /// In en, this message translates to:
  /// **'Update the box to 1.1.26'**
  String get accBoxTooOldTitle;

  /// No description provided for @accBoxTooOldBody.
  ///
  /// In en, this message translates to:
  /// **'Accounting on the till is kept by the box itself, so it works without internet. The box in this cafe is older than 1.1.26 and does not know it yet — update the box and the section appears here.'**
  String get accBoxTooOldBody;

  /// No description provided for @accNoRights.
  ///
  /// In en, this message translates to:
  /// **'Accounting needs the accounting.view right.'**
  String get accNoRights;

  /// No description provided for @accDeletedBadge.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get accDeletedBadge;

  /// No description provided for @debtUnlinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked to anyone'**
  String get debtUnlinked;

  /// No description provided for @debtMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get debtMove;

  /// No description provided for @debtLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get debtLink;

  /// No description provided for @debtUnlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get debtUnlink;

  /// No description provided for @debtMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move the debt'**
  String get debtMoveTitle;

  /// No description provided for @debtLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link the debt to a person'**
  String get debtLinkTitle;

  /// No description provided for @debtUnlinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlink the debt'**
  String get debtUnlinkTitle;

  /// No description provided for @debtMoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move {amount}'**
  String debtMoveConfirm(String amount);

  /// No description provided for @debtMoveHint.
  ///
  /// In en, this message translates to:
  /// **'The person you pick owes what is left. Payments already taken stay in the debt\'s history.'**
  String get debtMoveHint;

  /// No description provided for @debtReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (required)'**
  String get debtReason;

  /// No description provided for @debtUnlinkHint.
  ///
  /// In en, this message translates to:
  /// **'The debt stays on the order, owed by nobody yet. It can be repaid as it is or linked to someone later.'**
  String get debtUnlinkHint;

  /// No description provided for @debtMoveUpdateBox.
  ///
  /// In en, this message translates to:
  /// **'Update the box to {version} to move or unlink debts'**
  String debtMoveUpdateBox(String version);

  /// No description provided for @debtHistoryMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved'**
  String get debtHistoryMoved;

  /// No description provided for @debtHistoryUnlinked.
  ///
  /// In en, this message translates to:
  /// **'Unlinked'**
  String get debtHistoryUnlinked;

  /// No description provided for @debtHistoryLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get debtHistoryLinked;

  /// No description provided for @bookingAddPreorder.
  ///
  /// In en, this message translates to:
  /// **'Pre-order'**
  String get bookingAddPreorder;

  /// No description provided for @bookingEditPreorder.
  ///
  /// In en, this message translates to:
  /// **'Change pre-order'**
  String get bookingEditPreorder;

  /// No description provided for @bookingPreorderTitle.
  ///
  /// In en, this message translates to:
  /// **'Pre-order · {name}'**
  String bookingPreorderTitle(String name);

  /// No description provided for @bookingPreorderHint.
  ///
  /// In en, this message translates to:
  /// **'The kitchen gets it when the guests are seated'**
  String get bookingPreorderHint;

  /// No description provided for @bookingPreorderEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pick dishes from the menu'**
  String get bookingPreorderEmpty;

  /// No description provided for @dishNeedsStockPerson.
  ///
  /// In en, this message translates to:
  /// **'This cafe keeps stock: a new dish is added with its tech card by the chef, storekeeper or owner'**
  String get dishNeedsStockPerson;

  /// No description provided for @orderViewTitle.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get orderViewTitle;

  /// No description provided for @orderViewFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the order'**
  String get orderViewFailed;

  /// No description provided for @orderViewDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get orderViewDelivery;

  /// No description provided for @orderViewPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get orderViewPayments;

  /// No description provided for @debtOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get debtOrder;

  /// No description provided for @accAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance'**
  String get accAdvance;

  /// No description provided for @joinBillMoves.
  ///
  /// In en, this message translates to:
  /// **'its bill moves as a separate bill'**
  String get joinBillMoves;

  /// No description provided for @stockSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get stockSearchHint;

  /// No description provided for @stockFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get stockFilterAll;

  /// No description provided for @stockFilterLow.
  ///
  /// In en, this message translates to:
  /// **'Running low'**
  String get stockFilterLow;

  /// No description provided for @stockFilterOut.
  ///
  /// In en, this message translates to:
  /// **'Out'**
  String get stockFilterOut;

  /// No description provided for @stockSortName.
  ///
  /// In en, this message translates to:
  /// **'A–Z'**
  String get stockSortName;

  /// No description provided for @stockSortQty.
  ///
  /// In en, this message translates to:
  /// **'Least first'**
  String get stockSortQty;

  /// No description provided for @stockSortValue.
  ///
  /// In en, this message translates to:
  /// **'Most money'**
  String get stockSortValue;

  /// No description provided for @stockQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Write off or move'**
  String get stockQuickActions;

  /// No description provided for @stockShownTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} items · {sum}'**
  String stockShownTotal(int count, String sum);

  /// No description provided for @cashDesksMenu.
  ///
  /// In en, this message translates to:
  /// **'Cash desks and transfers'**
  String get cashDesksMenu;

  /// No description provided for @cashFromDesk.
  ///
  /// In en, this message translates to:
  /// **'From which cash desk'**
  String get cashFromDesk;

  /// No description provided for @cashDrawer.
  ///
  /// In en, this message translates to:
  /// **'Shift drawer'**
  String get cashDrawer;

  /// No description provided for @cashDrawerCaption.
  ///
  /// In en, this message translates to:
  /// **'The till of the open shift'**
  String get cashDrawerCaption;

  /// No description provided for @cashDeskNoHolder.
  ///
  /// In en, this message translates to:
  /// **'No holder'**
  String get cashDeskNoHolder;

  /// No description provided for @cashDeskHolder.
  ///
  /// In en, this message translates to:
  /// **'Holder: {name}'**
  String cashDeskHolder(String name);

  /// No description provided for @cashDesksNone.
  ///
  /// In en, this message translates to:
  /// **'No other cash desks yet — they are added in the cabinet, «Accounting → Cash desks».'**
  String get cashDesksNone;

  /// No description provided for @cashTransferSend.
  ///
  /// In en, this message translates to:
  /// **'Hand over money'**
  String get cashTransferSend;

  /// No description provided for @cashTransferSendAmount.
  ///
  /// In en, this message translates to:
  /// **'Hand over {amount}'**
  String cashTransferSendAmount(String amount);

  /// No description provided for @cashTransfersPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a decision'**
  String get cashTransfersPending;

  /// No description provided for @cashTransfersRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent transfers'**
  String get cashTransfersRecent;

  /// No description provided for @cashOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'On the way: {amount} · {count}'**
  String cashOnTheWay(String amount, int count);

  /// No description provided for @cashSendFrom.
  ///
  /// In en, this message translates to:
  /// **'Send from here'**
  String get cashSendFrom;

  /// No description provided for @cashSendTo.
  ///
  /// In en, this message translates to:
  /// **'Send here'**
  String get cashSendTo;

  /// No description provided for @cashTransferAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get cashTransferAccepted;

  /// No description provided for @cashTransferRejected.
  ///
  /// In en, this message translates to:
  /// **'Turned away'**
  String get cashTransferRejected;

  /// No description provided for @cashTransferCancelled.
  ///
  /// In en, this message translates to:
  /// **'Called back'**
  String get cashTransferCancelled;

  /// No description provided for @cashTransferWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be accepted'**
  String get cashTransferWaiting;

  /// No description provided for @cashTransferAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get cashTransferAccept;

  /// No description provided for @cashTransferReject.
  ///
  /// In en, this message translates to:
  /// **'Turn away'**
  String get cashTransferReject;

  /// No description provided for @cashTransferCancel.
  ///
  /// In en, this message translates to:
  /// **'Call back'**
  String get cashTransferCancel;

  /// No description provided for @cashTransferFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get cashTransferFrom;

  /// No description provided for @cashTransferTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get cashTransferTo;

  /// No description provided for @cashTransferTooMuch.
  ///
  /// In en, this message translates to:
  /// **'There is only {amount} in this cash desk'**
  String cashTransferTooMuch(String amount);

  /// No description provided for @cashTransferHint.
  ///
  /// In en, this message translates to:
  /// **'The money leaves at once and arrives when the other cash desk\'s holder accepts it. Turned away — it is back where it was.'**
  String get cashTransferHint;

  /// No description provided for @drawerDeliveryToCouriers.
  ///
  /// In en, this message translates to:
  /// **'Delivery — kept by couriers'**
  String get drawerDeliveryToCouriers;

  /// No description provided for @deliveryFeeGoesTo.
  ///
  /// In en, this message translates to:
  /// **'Who gets the delivery fee'**
  String get deliveryFeeGoesTo;

  /// No description provided for @deliveryFeeGoesToHint.
  ///
  /// In en, this message translates to:
  /// **'Changes «Money received», revenue and what a courier hands in to the till.'**
  String get deliveryFeeGoesToHint;

  /// No description provided for @deliveryFeeToCafe.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee goes to the restaurant'**
  String get deliveryFeeToCafe;

  /// No description provided for @deliveryFeeToCafeOn.
  ///
  /// In en, this message translates to:
  /// **'The restaurant pays couriers a salary. The courier hands in everything; the delivery fee counts as money received.'**
  String get deliveryFeeToCafeOn;

  /// No description provided for @deliveryFeeToCafeOff.
  ///
  /// In en, this message translates to:
  /// **'Couriers keep the delivery fee. The courier hands in the order without delivery.'**
  String get deliveryFeeToCafeOff;

  /// No description provided for @feeToCafeShort.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get feeToCafeShort;

  /// No description provided for @feeToCourierShort.
  ///
  /// In en, this message translates to:
  /// **'Courier'**
  String get feeToCourierShort;

  /// No description provided for @ttTab.
  ///
  /// In en, this message translates to:
  /// **'Table time'**
  String get ttTab;

  /// No description provided for @navSubTableTime.
  ///
  /// In en, this message translates to:
  /// **'Billiards and the clock'**
  String get navSubTableTime;

  /// No description provided for @ttTariffs.
  ///
  /// In en, this message translates to:
  /// **'Prices'**
  String get ttTariffs;

  /// No description provided for @ttTariffsHint.
  ///
  /// In en, this message translates to:
  /// **'The price of an hour by hall, table, weekday and time of day. A table no rule covers does not sell time.'**
  String get ttTariffsHint;

  /// No description provided for @ttReport.
  ///
  /// In en, this message translates to:
  /// **'Tables report'**
  String get ttReport;

  /// No description provided for @ttReportHint.
  ///
  /// In en, this message translates to:
  /// **'Hours played and takings per table. Time and food apart.'**
  String get ttReportHint;

  /// No description provided for @ttStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get ttStart;

  /// No description provided for @ttStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get ttStop;

  /// No description provided for @ttStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop the clock on «{table}»?'**
  String ttStopTitle(String table);

  /// No description provided for @ttStopQuestion.
  ///
  /// In en, this message translates to:
  /// **'The clock stops and the game goes onto the table\'s bill. This cannot be undone.'**
  String get ttStopQuestion;

  /// No description provided for @ttPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get ttPause;

  /// No description provided for @ttPauseHint.
  ///
  /// In en, this message translates to:
  /// **'A pause is for trouble: the lights went out, a cue broke. Every pause is journalled and shows up in Review.'**
  String get ttPauseHint;

  /// No description provided for @ttResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get ttResume;

  /// No description provided for @ttMove.
  ///
  /// In en, this message translates to:
  /// **'Move to another table'**
  String get ttMove;

  /// No description provided for @ttMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Which table'**
  String get ttMoveTo;

  /// No description provided for @ttMoveHint.
  ///
  /// In en, this message translates to:
  /// **'No time is lost: the game carries on at the new table as one line on the bill.'**
  String get ttMoveHint;

  /// No description provided for @ttNoFreeTable.
  ///
  /// In en, this message translates to:
  /// **'No free table with a price'**
  String get ttNoFreeTable;

  /// No description provided for @ttAddTime.
  ///
  /// In en, this message translates to:
  /// **'Add paid time'**
  String get ttAddTime;

  /// No description provided for @ttPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get ttPlaying;

  /// No description provided for @ttPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get ttPaused;

  /// No description provided for @ttFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get ttFree;

  /// No description provided for @ttNoTariff.
  ///
  /// In en, this message translates to:
  /// **'No price'**
  String get ttNoTariff;

  /// No description provided for @ttNoTariffHere.
  ///
  /// In en, this message translates to:
  /// **'This table has no price for time. Set an hourly price and it gets a clock.'**
  String get ttNoTariffHere;

  /// No description provided for @ttNoRight.
  ///
  /// In en, this message translates to:
  /// **'Only staff with the table-time right may open a table.'**
  String get ttNoRight;

  /// No description provided for @ttOnTheClock.
  ///
  /// In en, this message translates to:
  /// **'On the clock'**
  String get ttOnTheClock;

  /// No description provided for @ttDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get ttDue;

  /// No description provided for @ttGuests.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get ttGuests;

  /// No description provided for @ttPrepaid.
  ///
  /// In en, this message translates to:
  /// **'Paid in advance'**
  String get ttPrepaid;

  /// No description provided for @ttElapsed.
  ///
  /// In en, this message translates to:
  /// **'Already running, min'**
  String get ttElapsed;

  /// No description provided for @ttElapsedHint.
  ///
  /// In en, this message translates to:
  /// **'10'**
  String get ttElapsedHint;

  /// No description provided for @ttElapsedTooMuch.
  ///
  /// In en, this message translates to:
  /// **'No more than 12 hours — check the minutes'**
  String get ttElapsedTooMuch;

  /// No description provided for @ttNoPrepaid.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get ttNoPrepaid;

  /// No description provided for @ttNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get ttNote;

  /// No description provided for @ttNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Who is playing, what was agreed'**
  String get ttNoteHint;

  /// No description provided for @ttSeatAnyway.
  ///
  /// In en, this message translates to:
  /// **'Seat them anyway'**
  String get ttSeatAnyway;

  /// No description provided for @ttEmpty.
  ///
  /// In en, this message translates to:
  /// **'No table sells time yet. Set a price and a table gets its clock.'**
  String get ttEmpty;

  /// No description provided for @ttTariffAdd.
  ///
  /// In en, this message translates to:
  /// **'New rule'**
  String get ttTariffAdd;

  /// No description provided for @ttTariffName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get ttTariffName;

  /// No description provided for @ttTariffNameHint.
  ///
  /// In en, this message translates to:
  /// **'Evening, weekend, night'**
  String get ttTariffNameHint;

  /// No description provided for @ttTariffHint.
  ///
  /// In en, this message translates to:
  /// **'The evening costs more than the day — that is two rules, not two fields. A table\'s rule beats a hall\'s, a hall\'s beats the branch\'s.'**
  String get ttTariffHint;

  /// No description provided for @ttTariffBad.
  ///
  /// In en, this message translates to:
  /// **'Check the name, the price and the times: a time looks like 18:00.'**
  String get ttTariffBad;

  /// No description provided for @ttTariffDelete.
  ///
  /// In en, this message translates to:
  /// **'Remove the rule?'**
  String get ttTariffDelete;

  /// No description provided for @ttTariffDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Running sessions finish at their own price, and closed bills do not change.'**
  String get ttTariffDeleteHint;

  /// No description provided for @ttPrice.
  ///
  /// In en, this message translates to:
  /// **'Price an hour'**
  String get ttPrice;

  /// No description provided for @ttFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get ttFrom;

  /// No description provided for @ttTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get ttTo;

  /// No description provided for @ttDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get ttDays;

  /// No description provided for @ttMin.
  ///
  /// In en, this message translates to:
  /// **'Minimum, min'**
  String get ttMin;

  /// No description provided for @ttRounding.
  ///
  /// In en, this message translates to:
  /// **'Rounding step, min'**
  String get ttRounding;

  /// No description provided for @ttSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get ttSave;

  /// No description provided for @ttDelete.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get ttDelete;

  /// No description provided for @ttAllDay.
  ///
  /// In en, this message translates to:
  /// **'all day'**
  String get ttAllDay;

  /// No description provided for @ttEveryDay.
  ///
  /// In en, this message translates to:
  /// **'every day'**
  String get ttEveryDay;

  /// No description provided for @ttMon.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get ttMon;

  /// No description provided for @ttTue.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get ttTue;

  /// No description provided for @ttWed.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get ttWed;

  /// No description provided for @ttThu.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get ttThu;

  /// No description provided for @ttFri.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get ttFri;

  /// No description provided for @ttSat.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get ttSat;

  /// No description provided for @ttSun.
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get ttSun;

  /// No description provided for @ttToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get ttToday;

  /// No description provided for @ttReportByTable.
  ///
  /// In en, this message translates to:
  /// **'Revenue by table'**
  String get ttReportByTable;

  /// No description provided for @ttReportTables.
  ///
  /// In en, this message translates to:
  /// **'Table by table'**
  String get ttReportTables;

  /// No description provided for @ttReportTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get ttReportTable;

  /// No description provided for @ttReportSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get ttReportSessions;

  /// No description provided for @ttReportOccupancy.
  ///
  /// In en, this message translates to:
  /// **'Occupancy'**
  String get ttReportOccupancy;

  /// No description provided for @ttReportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No table was played in this period'**
  String get ttReportEmpty;

  /// No description provided for @ttReportShareOfTime.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of the takings'**
  String ttReportShareOfTime(String percent);

  /// No description provided for @ttReportHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get ttReportHours;

  /// No description provided for @ttReportTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get ttReportTime;

  /// No description provided for @ttReportFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get ttReportFood;

  /// No description provided for @ttReportTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get ttReportTotal;

  /// No description provided for @ttPerHour.
  ///
  /// In en, this message translates to:
  /// **'{price} an hour'**
  String ttPerHour(String price);

  /// No description provided for @ttBill.
  ///
  /// In en, this message translates to:
  /// **'Bill #{number}'**
  String ttBill(int number);

  /// No description provided for @ttOpenBill.
  ///
  /// In en, this message translates to:
  /// **'Open bill #{number}'**
  String ttOpenBill(int number);

  /// No description provided for @ttPlayed.
  ///
  /// In en, this message translates to:
  /// **'played {minutes}'**
  String ttPlayed(String minutes);

  /// No description provided for @ttBilledFor.
  ///
  /// In en, this message translates to:
  /// **'billed for {minutes}'**
  String ttBilledFor(String minutes);

  /// No description provided for @ttGameClosed.
  ///
  /// In en, this message translates to:
  /// **'Game closed · bill #{number} is waiting for payment'**
  String ttGameClosed(int number);

  /// No description provided for @ttScope.
  ///
  /// In en, this message translates to:
  /// **'Applies to'**
  String get ttScope;

  /// No description provided for @ttScopeBranch.
  ///
  /// In en, this message translates to:
  /// **'Whole branch'**
  String get ttScopeBranch;

  /// No description provided for @ttScopeHall.
  ///
  /// In en, this message translates to:
  /// **'Hall'**
  String get ttScopeHall;

  /// No description provided for @ttSessionRange.
  ///
  /// In en, this message translates to:
  /// **'{from} — {to}'**
  String ttSessionRange(String from, String to);

  /// No description provided for @ttSessionNow.
  ///
  /// In en, this message translates to:
  /// **'playing now'**
  String get ttSessionNow;

  /// No description provided for @ttSellsTime.
  ///
  /// In en, this message translates to:
  /// **'This table sells time'**
  String get ttSellsTime;

  /// No description provided for @ttTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get ttTime;

  /// No description provided for @ttOpenOrders.
  ///
  /// In en, this message translates to:
  /// **'The table\'s orders'**
  String get ttOpenOrders;

  /// No description provided for @ttTariffsSection.
  ///
  /// In en, this message translates to:
  /// **'Table time'**
  String get ttTariffsSection;

  /// No description provided for @ttTariffsSectionHint.
  ///
  /// In en, this message translates to:
  /// **'The price of an hour: billiards, a console, karaoke — whatever is sold by the hour.'**
  String get ttTariffsSectionHint;

  /// No description provided for @ttPrepaidUntil.
  ///
  /// In en, this message translates to:
  /// **'paid until {time}'**
  String ttPrepaidUntil(String time);

  /// No description provided for @ttPrepaidOver.
  ///
  /// In en, this message translates to:
  /// **'The paid time is up'**
  String get ttPrepaidOver;

  /// No description provided for @ttPlayingNow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody is playing} one{{count} table playing} other{{count} tables playing}}'**
  String ttPlayingNow(int count);

  /// No description provided for @ttMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String ttMinutesShort(int count);

  /// No description provided for @ttHoursShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} h} other{{count} h}}'**
  String ttHoursShort(int count);

  /// No description provided for @ttPrepaidLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} min paid left'**
  String ttPrepaidLeft(int count);

  /// No description provided for @ttReportSessionsN.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} session} other{{count} sessions}}'**
  String ttReportSessionsN(int count);

  /// No description provided for @ttReportOccupancyN.
  ///
  /// In en, this message translates to:
  /// **'{count}% busy'**
  String ttReportOccupancyN(int count);

  /// No description provided for @ttPausedFor.
  ///
  /// In en, this message translates to:
  /// **'paused {count} min'**
  String ttPausedFor(int count);

  /// No description provided for @ttLastDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String ttLastDays(int count);

  /// No description provided for @ttMinLabel.
  ///
  /// In en, this message translates to:
  /// **'minimum {count} min'**
  String ttMinLabel(int count);

  /// No description provided for @ttRoundingLabel.
  ///
  /// In en, this message translates to:
  /// **'step {count} min'**
  String ttRoundingLabel(int count);

  /// No description provided for @billChoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'This table already has a bill. Where do the dishes go?'**
  String get billChoiceTitle;

  /// No description provided for @billChoiceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to bill №{number}'**
  String billChoiceAdd(int number);

  /// No description provided for @billChoiceNew.
  ///
  /// In en, this message translates to:
  /// **'New bill'**
  String get billChoiceNew;

  /// No description provided for @billChoiceNewHint.
  ///
  /// In en, this message translates to:
  /// **'For other guests at this table'**
  String get billChoiceNewHint;

  /// No description provided for @billAsked.
  ///
  /// In en, this message translates to:
  /// **'Bill requested'**
  String get billAsked;

  /// No description provided for @tableBills.
  ///
  /// In en, this message translates to:
  /// **'Table bills'**
  String get tableBills;

  /// No description provided for @ttToOtherBill.
  ///
  /// In en, this message translates to:
  /// **'To another bill…'**
  String get ttToOtherBill;

  /// No description provided for @ttSeparateBill.
  ///
  /// In en, this message translates to:
  /// **'Separate bill'**
  String get ttSeparateBill;

  /// No description provided for @ttSeparateBillHint.
  ///
  /// In en, this message translates to:
  /// **'The time gets its own bill at this table'**
  String get ttSeparateBillHint;

  /// No description provided for @ttNewCompany.
  ///
  /// In en, this message translates to:
  /// **'New party — new bill'**
  String get ttNewCompany;

  /// No description provided for @ttNewCompanyHint.
  ///
  /// In en, this message translates to:
  /// **'The previous bill stays open and is paid separately.'**
  String get ttNewCompanyHint;

  /// No description provided for @ttBoxTooOld.
  ///
  /// In en, this message translates to:
  /// **'Update the box to 1.1.43 — this one cannot do it yet'**
  String get ttBoxTooOld;

  /// No description provided for @ttGameStopped.
  ///
  /// In en, this message translates to:
  /// **'The game is stopped, the time is on the bill'**
  String get ttGameStopped;

  /// No description provided for @ttSettleGuest.
  ///
  /// In en, this message translates to:
  /// **'Settle who is leaving'**
  String get ttSettleGuest;

  /// No description provided for @ttSettleHint.
  ///
  /// In en, this message translates to:
  /// **'Someone is leaving early. The clock keeps running for the rest.'**
  String get ttSettleHint;

  /// No description provided for @ttSettleParts.
  ///
  /// In en, this message translates to:
  /// **'How many are playing, including the one leaving'**
  String get ttSettleParts;

  /// No description provided for @ttSettleEqual.
  ///
  /// In en, this message translates to:
  /// **'Equally'**
  String get ttSettleEqual;

  /// No description provided for @ttSettleByRounds.
  ///
  /// In en, this message translates to:
  /// **'By games lost'**
  String get ttSettleByRounds;

  /// No description provided for @ttSettleWho.
  ///
  /// In en, this message translates to:
  /// **'Who is leaving'**
  String get ttSettleWho;

  /// No description provided for @ttSettleDishes.
  ///
  /// In en, this message translates to:
  /// **'Their dishes'**
  String get ttSettleDishes;

  /// No description provided for @ttSettleTime.
  ///
  /// In en, this message translates to:
  /// **'Time: {total} ÷ {parts} = {share}'**
  String ttSettleTime(String total, int parts, String share);

  /// No description provided for @ttSettlePayerTime.
  ///
  /// In en, this message translates to:
  /// **'Games · {name}: {share}'**
  String ttSettlePayerTime(String name, String share);

  /// No description provided for @ttSettleAlready.
  ///
  /// In en, this message translates to:
  /// **'{total} on the clock, {settled} already settled'**
  String ttSettleAlready(String total, String settled);

  /// No description provided for @ttSettleFood.
  ///
  /// In en, this message translates to:
  /// **'Dishes: {sum}'**
  String ttSettleFood(String sum);

  /// No description provided for @ttSettleLeaving.
  ///
  /// In en, this message translates to:
  /// **'How many are leaving'**
  String get ttSettleLeaving;

  /// No description provided for @ttSettleBills.
  ///
  /// In en, this message translates to:
  /// **'How many receipts to print'**
  String get ttSettleBills;

  /// No description provided for @ttSettleOneBill.
  ///
  /// In en, this message translates to:
  /// **'One for all'**
  String get ttSettleOneBill;

  /// No description provided for @ttSettleApart.
  ///
  /// In en, this message translates to:
  /// **'{count} apart'**
  String ttSettleApart(int count);

  /// No description provided for @ttSettleTimeMany.
  ///
  /// In en, this message translates to:
  /// **'Time: {total} ÷ {parts} × {leaving} = {share}'**
  String ttSettleTimeMany(String total, int parts, int leaving, String share);

  /// No description provided for @ttSettleEachBill.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{One receipt for {each}} other{{count} receipts, {each} each}}'**
  String ttSettleEachBill(int count, String each);

  /// No description provided for @ttSettleMakeMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{Make the guest\'s bill} other{Make {count} bills}}'**
  String ttSettleMakeMany(int count);

  /// No description provided for @ttSettleMake.
  ///
  /// In en, this message translates to:
  /// **'Make the guest\'s bill'**
  String get ttSettleMake;

  /// No description provided for @ttGuestSettled.
  ///
  /// In en, this message translates to:
  /// **'{name} settled · bill №{number} · −{sum}'**
  String ttGuestSettled(String name, int number, String sum);

  /// No description provided for @ttGuestNotPaid.
  ///
  /// In en, this message translates to:
  /// **'not paid yet'**
  String get ttGuestNotPaid;

  /// No description provided for @ttTimeDue.
  ///
  /// In en, this message translates to:
  /// **'Time still due'**
  String get ttTimeDue;

  /// No description provided for @ttRoundOver.
  ///
  /// In en, this message translates to:
  /// **'Game over — who lost?'**
  String get ttRoundOver;

  /// No description provided for @ttRoundHint.
  ///
  /// In en, this message translates to:
  /// **'The time since the last game goes to them. The clock keeps running.'**
  String get ttRoundHint;

  /// No description provided for @ttRoundNewName.
  ///
  /// In en, this message translates to:
  /// **'Player\'s name'**
  String get ttRoundNewName;

  /// No description provided for @ttRoundAddName.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get ttRoundAddName;

  /// No description provided for @ttRoundSave.
  ///
  /// In en, this message translates to:
  /// **'Record the game'**
  String get ttRoundSave;

  /// No description provided for @ttRoundSaveFor.
  ///
  /// In en, this message translates to:
  /// **'Record the game: {names}'**
  String ttRoundSaveFor(String names);

  /// No description provided for @ttRoundTotal.
  ///
  /// In en, this message translates to:
  /// **'Time in all'**
  String get ttRoundTotal;

  /// No description provided for @ttRounds.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get ttRounds;

  /// No description provided for @ttRoundN.
  ///
  /// In en, this message translates to:
  /// **'Game {number}'**
  String ttRoundN(int number);

  /// No description provided for @ttRoundUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo the last one'**
  String get ttRoundUndo;

  /// No description provided for @ttWhoOwes.
  ///
  /// In en, this message translates to:
  /// **'Who owes what'**
  String get ttWhoOwes;

  /// No description provided for @ttShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get ttShared;

  /// No description provided for @ttStillPlaying.
  ///
  /// In en, this message translates to:
  /// **'The game is still on'**
  String get ttStillPlaying;

  /// No description provided for @ttStopGame.
  ///
  /// In en, this message translates to:
  /// **'Stop the game'**
  String get ttStopGame;

  /// No description provided for @ttWhoPlays.
  ///
  /// In en, this message translates to:
  /// **'Who is playing?'**
  String get ttWhoPlays;

  /// No description provided for @ttWhoPlaysHint.
  ///
  /// In en, this message translates to:
  /// **'The time goes onto the bill you pick.'**
  String get ttWhoPlaysHint;

  /// No description provided for @ttNewGuests.
  ///
  /// In en, this message translates to:
  /// **'New guests — new bill'**
  String get ttNewGuests;

  /// No description provided for @ttMoveBill.
  ///
  /// In en, this message translates to:
  /// **'Which bill gets the time'**
  String get ttMoveBill;

  /// No description provided for @ttMoveBillHint.
  ///
  /// In en, this message translates to:
  /// **'The game goes on — only the bill changes.'**
  String get ttMoveBillHint;

  /// No description provided for @ttSameGuests.
  ///
  /// In en, this message translates to:
  /// **'Same guests — bill №{number}'**
  String ttSameGuests(int number);

  /// No description provided for @ttBilliard.
  ///
  /// In en, this message translates to:
  /// **'Billiards'**
  String get ttBilliard;

  /// No description provided for @ttBilliardHint.
  ///
  /// In en, this message translates to:
  /// **'The time starts with the order'**
  String get ttBilliardHint;

  /// No description provided for @ttGameStarted.
  ///
  /// In en, this message translates to:
  /// **'Billiards: the clock is running'**
  String get ttGameStarted;

  /// No description provided for @ttGameNotStarted.
  ///
  /// In en, this message translates to:
  /// **'The order is sent, but the clock did not start. Start it at the table with “Start”.'**
  String get ttGameNotStarted;

  /// Stocktake history in the stock screen
  ///
  /// In en, this message translates to:
  /// **'Past counts'**
  String get countsHistoryTitle;

  /// Stocktake history in the stock screen
  ///
  /// In en, this message translates to:
  /// **'When the shelf was counted, and what disagreed'**
  String get countsHistorySubtitle;

  /// Stocktake history in the stock screen
  ///
  /// In en, this message translates to:
  /// **'Nobody has counted yet'**
  String get countsHistoryEmpty;

  /// Stocktake history in the stock screen
  ///
  /// In en, this message translates to:
  /// **'Past counts'**
  String get countsHistoryOpen;

  /// Stocktake history in the stock screen
  ///
  /// In en, this message translates to:
  /// **'lines'**
  String get countsHistoryLines;

  /// Stocktake history in the stock screen
  ///
  /// In en, this message translates to:
  /// **'disagreed'**
  String get countsHistoryDiff;

  /// Stocktake history in the stock screen
  ///
  /// In en, this message translates to:
  /// **'all agreed'**
  String get countsHistoryAgreed;

  /// Stocktake history in the stock screen
  ///
  /// In en, this message translates to:
  /// **'counted by'**
  String get countsHistoryWho;

  /// What a tech card costs at current stock prices
  ///
  /// In en, this message translates to:
  /// **'cost'**
  String get catalogCardCost;

  /// Past deliveries in the stock screen
  ///
  /// In en, this message translates to:
  /// **'Past deliveries'**
  String get invoicesHistoryTitle;

  /// Past deliveries in the stock screen
  ///
  /// In en, this message translates to:
  /// **'What came in, how much of it and at what price'**
  String get invoicesHistorySubtitle;

  /// Past deliveries in the stock screen
  ///
  /// In en, this message translates to:
  /// **'Nothing has been taken in yet'**
  String get invoicesHistoryEmpty;

  /// Past deliveries in the stock screen
  ///
  /// In en, this message translates to:
  /// **'Past deliveries'**
  String get invoicesHistoryOpen;

  /// Past deliveries in the stock screen
  ///
  /// In en, this message translates to:
  /// **'no supplier'**
  String get invoicesHistoryNoSupplier;

  /// Past deliveries in the stock screen
  ///
  /// In en, this message translates to:
  /// **'taken in by'**
  String get invoicesHistoryWho;

  /// A delivery or a write-off taken back in the cabinet
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get invoicesHistoryCancelled;

  /// A delivery or a write-off taken back in the cabinet
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get invoicesHistoryCancelledBy;

  /// A delivery or a write-off taken back in the cabinet
  ///
  /// In en, this message translates to:
  /// **'Delivery cancelled'**
  String get moveReasonPurchaseCancelled;

  /// A delivery or a write-off taken back in the cabinet
  ///
  /// In en, this message translates to:
  /// **'Write-off cancelled'**
  String get moveReasonWasteCancelled;

  /// No description provided for @stockHistoryQuarter.
  ///
  /// In en, this message translates to:
  /// **'90 days'**
  String get stockHistoryQuarter;

  /// No description provided for @writeOffsTitle.
  ///
  /// In en, this message translates to:
  /// **'Write-offs'**
  String get writeOffsTitle;

  /// No description provided for @writeOffsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What was thrown away, and why'**
  String get writeOffsSubtitle;

  /// No description provided for @writeOffsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing was written off'**
  String get writeOffsEmpty;

  /// No description provided for @writeOffsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Over this period nothing was thrown away — try a longer one'**
  String get writeOffsEmptyHint;

  /// No description provided for @writeOffsAllPlaces.
  ///
  /// In en, this message translates to:
  /// **'Every place'**
  String get writeOffsAllPlaces;

  /// No description provided for @writeOffsTotal.
  ///
  /// In en, this message translates to:
  /// **'Written off'**
  String get writeOffsTotal;

  /// How many write-off rows are on screen
  ///
  /// In en, this message translates to:
  /// **'{count} rows'**
  String writeOffsCount(int count);

  /// No description provided for @invoicesHistoryAllSuppliers.
  ///
  /// In en, this message translates to:
  /// **'Every supplier'**
  String get invoicesHistoryAllSuppliers;

  /// No description provided for @invoicesHistoryAllPlaces.
  ///
  /// In en, this message translates to:
  /// **'Every place'**
  String get invoicesHistoryAllPlaces;

  /// No description provided for @invoicesHistoryTotal.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get invoicesHistoryTotal;

  /// No description provided for @countsHistoryAllPlaces.
  ///
  /// In en, this message translates to:
  /// **'Every place'**
  String get countsHistoryAllPlaces;

  /// No description provided for @stockWriteOffsOpen.
  ///
  /// In en, this message translates to:
  /// **'Write-offs'**
  String get stockWriteOffsOpen;

  /// No description provided for @stockFiltersBoxTooOld.
  ///
  /// In en, this message translates to:
  /// **'Update the box to 1.1.49 — this one cannot filter the history yet, so the whole list is shown'**
  String get stockFiltersBoxTooOld;

  /// No description provided for @delayCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Running behind? Add time for guests'**
  String get delayCardTitle;

  /// No description provided for @delayCardHint.
  ///
  /// In en, this message translates to:
  /// **'Guests see cooking and delivery times longer by this much — on the tablets and the website. The till and kitchen timers stay as they are.'**
  String get delayCardHint;

  /// No description provided for @delayRunningBehindBy.
  ///
  /// In en, this message translates to:
  /// **'We\'re running behind by'**
  String get delayRunningBehindBy;

  /// No description provided for @delayExample.
  ///
  /// In en, this message translates to:
  /// **'Example: a dish of {minutes} min → guests see {shown} min'**
  String delayExample(int minutes, int shown);

  /// No description provided for @delayRange.
  ///
  /// In en, this message translates to:
  /// **'From 0 to {max}%'**
  String delayRange(int max);

  /// No description provided for @deliveryRegion.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get deliveryRegion;

  /// No description provided for @deliveryRegionHint.
  ///
  /// In en, this message translates to:
  /// **'The city courier service delivers, at its own price'**
  String get deliveryRegionHint;

  /// No description provided for @deliveryRegionNone.
  ///
  /// In en, this message translates to:
  /// **'No district'**
  String get deliveryRegionNone;

  /// No description provided for @deliveryRegionNoneHint.
  ///
  /// In en, this message translates to:
  /// **'Your own courier delivers, at the restaurant’s price'**
  String get deliveryRegionNoneHint;

  /// No description provided for @deliveryRegionSearch.
  ///
  /// In en, this message translates to:
  /// **'Find a district'**
  String get deliveryRegionSearch;

  /// No description provided for @deliveryRegionNotFound.
  ///
  /// In en, this message translates to:
  /// **'No such district'**
  String get deliveryRegionNotFound;

  /// No description provided for @deliveryRegionNeedsPhone.
  ///
  /// In en, this message translates to:
  /// **'The courier service needs the guest’s full phone number'**
  String get deliveryRegionNeedsPhone;

  /// No description provided for @glassLookTitle.
  ///
  /// In en, this message translates to:
  /// **'Look on this device'**
  String get glassLookTitle;

  /// No description provided for @glassBlurSwitch.
  ///
  /// In en, this message translates to:
  /// **'Blur behind glass'**
  String get glassBlurSwitch;

  /// No description provided for @glassBlurHint.
  ///
  /// In en, this message translates to:
  /// **'Softer to look at, but heavy for an old POS computer. If the till has become slow, turn it off — nothing else changes.'**
  String get glassBlurHint;

  /// No description provided for @kbDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get kbDone;

  /// No description provided for @kbSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get kbSpace;

  /// No description provided for @kbClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get kbClearAll;

  /// No description provided for @kbHide.
  ///
  /// In en, this message translates to:
  /// **'Hide the keyboard'**
  String get kbHide;

  /// No description provided for @kbShift.
  ///
  /// In en, this message translates to:
  /// **'Capitals'**
  String get kbShift;

  /// No description provided for @kbBackspace.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get kbBackspace;

  /// No description provided for @kbSwitchLanguage.
  ///
  /// In en, this message translates to:
  /// **'Switch language'**
  String get kbSwitchLanguage;

  /// No description provided for @kbCursorLeft.
  ///
  /// In en, this message translates to:
  /// **'Cursor left'**
  String get kbCursorLeft;

  /// No description provided for @kbCursorRight.
  ///
  /// In en, this message translates to:
  /// **'Cursor right'**
  String get kbCursorRight;

  /// No description provided for @navShortSystem.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navShortSystem;

  /// No description provided for @expandMenu.
  ///
  /// In en, this message translates to:
  /// **'Open the menu'**
  String get expandMenu;

  /// No description provided for @glassMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get glassMore;

  /// No description provided for @ordersGlassAllHalls.
  ///
  /// In en, this message translates to:
  /// **'All halls'**
  String get ordersGlassAllHalls;

  /// No description provided for @ordersGlassHall.
  ///
  /// In en, this message translates to:
  /// **'Hall'**
  String get ordersGlassHall;

  /// No description provided for @ordersGlassTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get ordersGlassTable;

  /// No description provided for @ordersGlassJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get ordersGlassJoin;

  /// No description provided for @ordersGlassJoinHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the table the others are joined to'**
  String get ordersGlassJoinHint;

  /// No description provided for @ordersGlassOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get ordersGlassOpen;

  /// No description provided for @ordersGlassCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get ordersGlassCollapse;

  /// No description provided for @ordersGlassOpenAndAccept.
  ///
  /// In en, this message translates to:
  /// **'Open and accept'**
  String get ordersGlassOpenAndAccept;

  /// No description provided for @ordersGlassNewOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Which order to start?'**
  String get ordersGlassNewOrderTitle;

  /// No description provided for @ordersGlassNewOrderHint.
  ///
  /// In en, this message translates to:
  /// **'For an order at a table, tap the table in the hall.'**
  String get ordersGlassNewOrderHint;

  /// No description provided for @ordersGlassLegendGame.
  ///
  /// In en, this message translates to:
  /// **'Time running'**
  String get ordersGlassLegendGame;

  /// No description provided for @ordersGlassDue.
  ///
  /// In en, this message translates to:
  /// **'due {amount}'**
  String ordersGlassDue(String amount);

  /// No description provided for @ordersGlassWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting to be accepted'**
  String ordersGlassWaiting(int count);

  /// No description provided for @ordersGlassBookingsPending.
  ///
  /// In en, this message translates to:
  /// **'{count} unanswered'**
  String ordersGlassBookingsPending(int count);

  /// No description provided for @ordersGlassBills.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} bill} other{{count} bills}}'**
  String ordersGlassBills(int count);

  /// No description provided for @ordersGlassDishes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} dish} other{{count} dishes}}'**
  String ordersGlassDishes(int count);

  /// No description provided for @ordersGlassToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get ordersGlassToday;

  /// No description provided for @orderGlassSend.
  ///
  /// In en, this message translates to:
  /// **'To kitchen'**
  String get orderGlassSend;

  /// No description provided for @orderGlassDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get orderGlassDetails;

  /// No description provided for @orderGlassClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get orderGlassClear;

  /// No description provided for @orderGlassNewLines.
  ///
  /// In en, this message translates to:
  /// **'New · not saved yet'**
  String get orderGlassNewLines;

  /// No description provided for @orderGlassCartLines.
  ///
  /// In en, this message translates to:
  /// **'New · not sent yet'**
  String get orderGlassCartLines;

  /// No description provided for @orderGlassStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get orderGlassStop;

  /// No description provided for @orderGlassRegionOwnPrice.
  ///
  /// In en, this message translates to:
  /// **'restaurant price'**
  String get orderGlassRegionOwnPrice;

  /// No description provided for @orderGlassBasketEmpty.
  ///
  /// In en, this message translates to:
  /// **'Basket is empty'**
  String get orderGlassBasketEmpty;

  /// No description provided for @orderGlassNoDishesYet.
  ///
  /// In en, this message translates to:
  /// **'no dishes yet'**
  String get orderGlassNoDishesYet;

  /// No description provided for @orderGlassToOrders.
  ///
  /// In en, this message translates to:
  /// **'To orders'**
  String get orderGlassToOrders;

  /// No description provided for @orderGlassPagePrev.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get orderGlassPagePrev;

  /// No description provided for @orderGlassPageNext.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get orderGlassPageNext;

  /// No description provided for @orderGlassDetailsDeliveryHint.
  ///
  /// In en, this message translates to:
  /// **'guest and address first, then dishes'**
  String get orderGlassDetailsDeliveryHint;

  /// No description provided for @orderGlassEnterAddress.
  ///
  /// In en, this message translates to:
  /// **'Add the address'**
  String get orderGlassEnterAddress;

  /// No description provided for @orderGlassEnterPhone.
  ///
  /// In en, this message translates to:
  /// **'Add the phone'**
  String get orderGlassEnterPhone;

  /// No description provided for @orderGlassNoComment.
  ///
  /// In en, this message translates to:
  /// **'No comment'**
  String get orderGlassNoComment;

  /// No description provided for @orderGlassGuestName.
  ///
  /// In en, this message translates to:
  /// **'Guest name'**
  String get orderGlassGuestName;

  /// No description provided for @orderGlassDishes.
  ///
  /// In en, this message translates to:
  /// **'Dishes'**
  String get orderGlassDishes;

  /// No description provided for @orderGlassLineWaiting.
  ///
  /// In en, this message translates to:
  /// **'Not in the kitchen yet'**
  String get orderGlassLineWaiting;

  /// No description provided for @orderGlassLineCancelAsked.
  ///
  /// In en, this message translates to:
  /// **'Awaiting cancel decision'**
  String get orderGlassLineCancelAsked;

  /// No description provided for @orderGlassCookBy.
  ///
  /// In en, this message translates to:
  /// **'Ready by {time}'**
  String orderGlassCookBy(String time);

  /// No description provided for @orderGlassPerUnit.
  ///
  /// In en, this message translates to:
  /// **'{price} per portion'**
  String orderGlassPerUnit(String price);

  /// No description provided for @orderGlassFeeFromBranch.
  ///
  /// In en, this message translates to:
  /// **'The branch delivery price will be added to the bill'**
  String get orderGlassFeeFromBranch;

  /// No description provided for @orderGlassMoreRegions.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String orderGlassMoreRegions(int count);

  /// No description provided for @orderWinGlassToOrder.
  ///
  /// In en, this message translates to:
  /// **'To order'**
  String get orderWinGlassToOrder;

  /// No description provided for @orderWinGlassMoveToTable.
  ///
  /// In en, this message translates to:
  /// **'To a table'**
  String get orderWinGlassMoveToTable;

  /// No description provided for @orderWinGlassMoveWhere.
  ///
  /// In en, this message translates to:
  /// **'Where to'**
  String get orderWinGlassMoveWhere;

  /// No description provided for @orderWinGlassMovePick.
  ///
  /// In en, this message translates to:
  /// **'Pick a table or an order type'**
  String get orderWinGlassMovePick;

  /// No description provided for @orderWinGlassBooked.
  ///
  /// In en, this message translates to:
  /// **'booked'**
  String get orderWinGlassBooked;

  /// No description provided for @orderWinGlassSeats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} seat} other{{count} seats}}'**
  String orderWinGlassSeats(int count);

  /// No description provided for @orderWinGlassOf.
  ///
  /// In en, this message translates to:
  /// **'{picked} of {total}'**
  String orderWinGlassOf(int picked, int total);

  /// No description provided for @orderWinGlassSplitInto.
  ///
  /// In en, this message translates to:
  /// **'To the new bill'**
  String get orderWinGlassSplitInto;

  /// No description provided for @orderWinGlassVoidHint.
  ///
  /// In en, this message translates to:
  /// **'A voided payment comes off the order; the order becomes unpaid again'**
  String get orderWinGlassVoidHint;

  /// No description provided for @orderWinGlassCourierNow.
  ///
  /// In en, this message translates to:
  /// **'On the order now'**
  String get orderWinGlassCourierNow;

  /// No description provided for @orderWinGlassAssignedAt.
  ///
  /// In en, this message translates to:
  /// **'named at {time}'**
  String orderWinGlassAssignedAt(String time);

  /// No description provided for @orderWinGlassCourierPays.
  ///
  /// In en, this message translates to:
  /// **'Courier pays at pickup'**
  String get orderWinGlassCourierPays;

  /// No description provided for @orderWinGlassFromGuest.
  ///
  /// In en, this message translates to:
  /// **'Collects from the guest'**
  String get orderWinGlassFromGuest;

  /// No description provided for @orderWinGlassFeeToCourier.
  ///
  /// In en, this message translates to:
  /// **'Delivery fee the courier takes from the guest'**
  String get orderWinGlassFeeToCourier;

  /// No description provided for @payGlassToOrder.
  ///
  /// In en, this message translates to:
  /// **'To order'**
  String get payGlassToOrder;

  /// No description provided for @payGlassBillCaption.
  ///
  /// In en, this message translates to:
  /// **'Order #{number} · items: {count}'**
  String payGlassBillCaption(int number, int count);

  /// No description provided for @payGlassPin.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get payGlassPin;

  /// No description provided for @payGlassAlreadyPaid.
  ///
  /// In en, this message translates to:
  /// **'Already paid'**
  String get payGlassAlreadyPaid;

  /// No description provided for @payGlassDebtsTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a row to pick the debt'**
  String get payGlassDebtsTapHint;

  /// No description provided for @payGlassDebtPartHint.
  ///
  /// In en, this message translates to:
  /// **'A part can be taken — the rest stays a debt'**
  String get payGlassDebtPartHint;

  /// No description provided for @payGlassDebtPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a debt from the list'**
  String get payGlassDebtPick;

  /// No description provided for @payGlassPromoEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get payGlassPromoEveryDay;

  /// No description provided for @payGlassPromoMinOrder.
  ///
  /// In en, this message translates to:
  /// **'Order from {amount}'**
  String payGlassPromoMinOrder(String amount);

  /// No description provided for @payGlassPromoPrice.
  ///
  /// In en, this message translates to:
  /// **'Price {amount}'**
  String payGlassPromoPrice(String amount);

  /// No description provided for @payGlassDebtTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken: {amount}'**
  String payGlassDebtTaken(String amount);

  /// No description provided for @payGlassGuestUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Changes are not saved. Save them, or close with × to discard.'**
  String get payGlassGuestUnsaved;

  /// No description provided for @payGlassShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get payGlassShowPassword;

  /// No description provided for @payGlassHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get payGlassHidePassword;

  /// No description provided for @ordersGlassAssignCourier.
  ///
  /// In en, this message translates to:
  /// **'Assign courier'**
  String get ordersGlassAssignCourier;

  /// No description provided for @ordersGlassHandToCourier.
  ///
  /// In en, this message translates to:
  /// **'Hand to courier'**
  String get ordersGlassHandToCourier;

  /// No description provided for @ordersGlassCourierMoney.
  ///
  /// In en, this message translates to:
  /// **'Courier paid in'**
  String get ordersGlassCourierMoney;

  /// No description provided for @ordersGlassReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get ordersGlassReceipt;

  /// No description provided for @ordersGlassBill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get ordersGlassBill;

  /// No description provided for @ordersGlassCourierIs.
  ///
  /// In en, this message translates to:
  /// **'Courier: {name}'**
  String ordersGlassCourierIs(String name);

  /// No description provided for @ordersGlassGuestPaysCourier.
  ///
  /// In en, this message translates to:
  /// **'Guest pays the courier'**
  String get ordersGlassGuestPaysCourier;

  /// No description provided for @ordersGlassGuestPaysCard.
  ///
  /// In en, this message translates to:
  /// **'Guest pays by card'**
  String get ordersGlassGuestPaysCard;

  /// No description provided for @ordersGlassRange.
  ///
  /// In en, this message translates to:
  /// **'{first}–{last} of {total}'**
  String ordersGlassRange(int first, int last, int total);

  /// No description provided for @ordersGlassTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get ordersGlassTomorrow;

  /// No description provided for @ordersGlassThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get ordersGlassThisWeek;

  /// No description provided for @ordersGlassPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get ordersGlassPast;

  /// No description provided for @ordersGlassFindBooking.
  ///
  /// In en, this message translates to:
  /// **'Guest name or phone'**
  String get ordersGlassFindBooking;

  /// No description provided for @ordersGlassBookingChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get ordersGlassBookingChange;

  /// No description provided for @ordersGlassNoPreorder.
  ///
  /// In en, this message translates to:
  /// **'No pre-order'**
  String get ordersGlassNoPreorder;

  /// No description provided for @ordersGlassPreorderFor.
  ///
  /// In en, this message translates to:
  /// **'Pre-order for {amount}'**
  String ordersGlassPreorderFor(String amount);

  /// No description provided for @ordersGlassBookingsNone.
  ///
  /// In en, this message translates to:
  /// **'No bookings here'**
  String get ordersGlassBookingsNone;

  /// No description provided for @ordersGlassJoinWhich.
  ///
  /// In en, this message translates to:
  /// **'Join to {table}'**
  String ordersGlassJoinWhich(String table);

  /// No description provided for @ordersGlassJoinPicked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tables picked} one{{count} table picked} other{{count} tables picked}}'**
  String ordersGlassJoinPicked(int count);

  /// No description provided for @ordersGlassOrderNo.
  ///
  /// In en, this message translates to:
  /// **'Order № {number}'**
  String ordersGlassOrderNo(String number);

  /// No description provided for @ordersGlassHandOverTitle.
  ///
  /// In en, this message translates to:
  /// **'Hand over order № {number}?'**
  String ordersGlassHandOverTitle(String number);

  /// No description provided for @ordersGlassHandOverBody.
  ///
  /// In en, this message translates to:
  /// **'The bag goes to the guest. “Handed over” cannot be undone at the till.'**
  String get ordersGlassHandOverBody;

  /// No description provided for @ordersGlassPreorder.
  ///
  /// In en, this message translates to:
  /// **'Preorder'**
  String get ordersGlassPreorder;

  /// No description provided for @ordersGlassCourierPaid.
  ///
  /// In en, this message translates to:
  /// **'Courier paid'**
  String get ordersGlassCourierPaid;

  /// No description provided for @secGlassRailManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get secGlassRailManage;

  /// No description provided for @secGlassRailReview.
  ///
  /// In en, this message translates to:
  /// **'To review'**
  String get secGlassRailReview;

  /// No description provided for @secGlassRailAccounting.
  ///
  /// In en, this message translates to:
  /// **'Accounting'**
  String get secGlassRailAccounting;

  /// No description provided for @secGlassRailPromotions.
  ///
  /// In en, this message translates to:
  /// **'Promos'**
  String get secGlassRailPromotions;

  /// No description provided for @secGlassNavSubMenu.
  ///
  /// In en, this message translates to:
  /// **'Categories, dishes, extras and combos'**
  String get secGlassNavSubMenu;

  /// No description provided for @secGlassMenuShowcase.
  ///
  /// In en, this message translates to:
  /// **'Showcase'**
  String get secGlassMenuShowcase;

  /// No description provided for @secGlassStockCountShort.
  ///
  /// In en, this message translates to:
  /// **'Stocktake'**
  String get secGlassStockCountShort;

  /// No description provided for @secGlassBackToStock.
  ///
  /// In en, this message translates to:
  /// **'To stock'**
  String get secGlassBackToStock;

  /// No description provided for @secGlassBackToReceiving.
  ///
  /// In en, this message translates to:
  /// **'To receiving'**
  String get secGlassBackToReceiving;

  /// No description provided for @secGlassBackToCount.
  ///
  /// In en, this message translates to:
  /// **'To the count'**
  String get secGlassBackToCount;

  /// No description provided for @secGlassBackToMenu.
  ///
  /// In en, this message translates to:
  /// **'To the menu'**
  String get secGlassBackToMenu;

  /// No description provided for @secGlassMenuOnSale.
  ///
  /// In en, this message translates to:
  /// **'{count} on sale'**
  String secGlassMenuOnSale(int count);

  /// No description provided for @secGlassMenuNewDish.
  ///
  /// In en, this message translates to:
  /// **'New dish'**
  String get secGlassMenuNewDish;

  /// No description provided for @secGlassMenuCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get secGlassMenuCategory;

  /// No description provided for @secGlassMenuOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get secGlassMenuOrder;

  /// No description provided for @secGlassMenuOrderDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get secGlassMenuOrderDone;

  /// No description provided for @secGlassMenuNoCategory.
  ///
  /// In en, this message translates to:
  /// **'Pick a category on the left'**
  String get secGlassMenuNoCategory;

  /// No description provided for @secGlassMenuAllExtras.
  ///
  /// In en, this message translates to:
  /// **'All extras'**
  String get secGlassMenuAllExtras;

  /// No description provided for @secGlassMenuAllCombos.
  ///
  /// In en, this message translates to:
  /// **'All combos'**
  String get secGlassMenuAllCombos;

  /// No description provided for @secGlassMenuInDishes.
  ///
  /// In en, this message translates to:
  /// **'In dishes: {count}'**
  String secGlassMenuInDishes(int count);

  /// No description provided for @secGlassPickRow.
  ///
  /// In en, this message translates to:
  /// **'Pick a row on the left'**
  String get secGlassPickRow;

  /// No description provided for @secGlassCountCounted.
  ///
  /// In en, this message translates to:
  /// **'counted {count}'**
  String secGlassCountCounted(int count);

  /// No description provided for @secGlassCountDiff.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get secGlassCountDiff;

  /// No description provided for @secGlassCountReason.
  ///
  /// In en, this message translates to:
  /// **'Reason for the difference'**
  String get secGlassCountReason;

  /// No description provided for @secGlassCountReasonOf.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String secGlassCountReasonOf(String reason);

  /// No description provided for @secGlassCountReasonMissing.
  ///
  /// In en, this message translates to:
  /// **'Pick a reason'**
  String get secGlassCountReasonMissing;

  /// No description provided for @secGlassHallRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get secGlassHallRename;

  /// No description provided for @secGlassHallNoWaiter.
  ///
  /// In en, this message translates to:
  /// **'No waiter assigned'**
  String get secGlassHallNoWaiter;

  /// No description provided for @secGlassHallTables.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} table} other{{count} tables}}'**
  String secGlassHallTables(int count);

  /// No description provided for @secGlassDishMain.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get secGlassDishMain;

  /// No description provided for @secGlassDishPrice.
  ///
  /// In en, this message translates to:
  /// **'Price and portions'**
  String get secGlassDishPrice;

  /// No description provided for @secGlassTillPrinterTile.
  ///
  /// In en, this message translates to:
  /// **'Till printer'**
  String get secGlassTillPrinterTile;

  /// No description provided for @secGlassHandOverTile.
  ///
  /// In en, this message translates to:
  /// **'Hand over till'**
  String get secGlassHandOverTile;

  /// No description provided for @secGlassMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get secGlassMoveUp;

  /// No description provided for @secGlassMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get secGlassMoveDown;

  /// No description provided for @secGlassMenuFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get secGlassMenuFind;

  /// No description provided for @secGlassMenuSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Category or dish'**
  String get secGlassMenuSearchHint;

  /// No description provided for @secGlassMenuFound.
  ///
  /// In en, this message translates to:
  /// **'Found: {count}'**
  String secGlassMenuFound(int count);

  /// No description provided for @secGlassNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get secGlassNothingFound;

  /// No description provided for @secGlassTillPrinterAsk.
  ///
  /// In en, this message translates to:
  /// **'Print this till\'s receipts on \"{name}\"?'**
  String secGlassTillPrinterAsk(String name);

  /// No description provided for @secGlassTillPrinterSet.
  ///
  /// In en, this message translates to:
  /// **'This till now prints receipts on \"{name}\"'**
  String secGlassTillPrinterSet(String name);

  /// No description provided for @orderTilesSplit.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get orderTilesSplit;

  /// No description provided for @orderTilesNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get orderTilesNote;

  /// No description provided for @orderTilesCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get orderTilesCancel;

  /// No description provided for @orderTilesRefuse.
  ///
  /// In en, this message translates to:
  /// **'Refuse'**
  String get orderTilesRefuse;

  /// No description provided for @orderTilesNotTaken.
  ///
  /// In en, this message translates to:
  /// **'Not taken'**
  String get orderTilesNotTaken;

  /// No description provided for @orderTilesCourier.
  ///
  /// In en, this message translates to:
  /// **'Courier'**
  String get orderTilesCourier;

  /// No description provided for @orderTilesCardReceived.
  ///
  /// In en, this message translates to:
  /// **'Card paid'**
  String get orderTilesCardReceived;

  /// No description provided for @orderTilesDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get orderTilesDelivered;

  /// No description provided for @orderTilesNoCourier.
  ///
  /// In en, this message translates to:
  /// **'No courier yet'**
  String get orderTilesNoCourier;

  /// No description provided for @orderTilesPayNeedsBill.
  ///
  /// In en, this message translates to:
  /// **'Print the bill first'**
  String get orderTilesPayNeedsBill;

  /// No description provided for @orderTilesUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the changes first'**
  String get orderTilesUnsavedTitle;

  /// No description provided for @orderTilesUnsavedBody.
  ///
  /// In en, this message translates to:
  /// **'This action works with the order as it is saved. The changes on screen have not been saved yet.'**
  String get orderTilesUnsavedBody;

  /// No description provided for @orderTilesSaveAndGo.
  ///
  /// In en, this message translates to:
  /// **'Save and continue'**
  String get orderTilesSaveAndGo;

  /// No description provided for @orderTilesSearch.
  ///
  /// In en, this message translates to:
  /// **'Find a dish'**
  String get orderTilesSearch;

  /// No description provided for @orderTilesSearchNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get orderTilesSearchNone;

  /// No description provided for @orderTilesSearchClose.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get orderTilesSearchClose;

  /// No description provided for @orderTilesTitle.
  ///
  /// In en, this message translates to:
  /// **'{kind} No. {number}'**
  String orderTilesTitle(String kind, String number);

  /// No description provided for @orderTilesActionGone.
  ///
  /// In en, this message translates to:
  /// **'This action is not available for the order now'**
  String get orderTilesActionGone;

  /// No description provided for @orderTilesOrderClosed.
  ///
  /// In en, this message translates to:
  /// **'The order is already closed'**
  String get orderTilesOrderClosed;

  /// No description provided for @repGlassComplex.
  ///
  /// In en, this message translates to:
  /// **'General report'**
  String get repGlassComplex;

  /// No description provided for @repGlassPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get repGlassPayments;

  /// No description provided for @repGlassOrderTypes.
  ///
  /// In en, this message translates to:
  /// **'Order types'**
  String get repGlassOrderTypes;

  /// No description provided for @repGlassOrdersGuests.
  ///
  /// In en, this message translates to:
  /// **'Orders and guests'**
  String get repGlassOrdersGuests;

  /// No description provided for @repGlassCancelsDebts.
  ///
  /// In en, this message translates to:
  /// **'Cancellations and debts'**
  String get repGlassCancelsDebts;

  /// No description provided for @repGlassTill.
  ///
  /// In en, this message translates to:
  /// **'Till'**
  String get repGlassTill;

  /// No description provided for @repGlassUnitOrders.
  ///
  /// In en, this message translates to:
  /// **'orders'**
  String get repGlassUnitOrders;

  /// No description provided for @repGlassUnitPieces.
  ///
  /// In en, this message translates to:
  /// **'pcs'**
  String get repGlassUnitPieces;

  /// No description provided for @repGlassDeliveryFee.
  ///
  /// In en, this message translates to:
  /// **'Delivery fees'**
  String get repGlassDeliveryFee;

  /// No description provided for @repGlassOpeningCash.
  ///
  /// In en, this message translates to:
  /// **'Cash at opening'**
  String get repGlassOpeningCash;

  /// No description provided for @repGlassExpectedCash.
  ///
  /// In en, this message translates to:
  /// **'Should be in the drawer'**
  String get repGlassExpectedCash;

  /// No description provided for @repGlassAllDishes.
  ///
  /// In en, this message translates to:
  /// **'All dishes'**
  String get repGlassAllDishes;

  /// No description provided for @repGlassAllSections.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get repGlassAllSections;

  /// No description provided for @repGlassBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get repGlassBack;

  /// No description provided for @repGlassAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get repGlassAdd;

  /// No description provided for @repGlassShown.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} · scroll for the rest'**
  String repGlassShown(int shown, int total);

  /// No description provided for @repGlassScrollUp.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get repGlassScrollUp;

  /// No description provided for @repGlassScrollDown.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get repGlassScrollDown;

  /// No description provided for @repGlassShiftCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current shift'**
  String get repGlassShiftCurrent;

  /// No description provided for @repGlassPickShifts.
  ///
  /// In en, this message translates to:
  /// **'Pick shifts'**
  String get repGlassPickShifts;

  /// No description provided for @repGlassMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get repGlassMoney;

  /// No description provided for @repGlassShiftRunning.
  ///
  /// In en, this message translates to:
  /// **'running'**
  String get repGlassShiftRunning;

  /// No description provided for @repGlassCashSection.
  ///
  /// In en, this message translates to:
  /// **'Till and shifts'**
  String get repGlassCashSection;

  /// No description provided for @repGlassTapOpensCategory.
  ///
  /// In en, this message translates to:
  /// **'tap opens the category'**
  String get repGlassTapOpensCategory;

  /// No description provided for @repGlassCategoryIs.
  ///
  /// In en, this message translates to:
  /// **'Category: {name}'**
  String repGlassCategoryIs(String name);

  /// No description provided for @repGlassCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'Category: all'**
  String get repGlassCategoryAll;

  /// No description provided for @repGlassShareInCategory.
  ///
  /// In en, this message translates to:
  /// **'share is counted within the category'**
  String get repGlassShareInCategory;

  /// No description provided for @repGlassCashiers.
  ///
  /// In en, this message translates to:
  /// **'Cashiers'**
  String get repGlassCashiers;

  /// No description provided for @repGlassAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get repGlassAll;

  /// No description provided for @repGlassWhat.
  ///
  /// In en, this message translates to:
  /// **'What'**
  String get repGlassWhat;

  /// No description provided for @repGlassLineOff.
  ///
  /// In en, this message translates to:
  /// **'Line taken off'**
  String get repGlassLineOff;

  /// No description provided for @repGlassCancelledOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancelled order'**
  String get repGlassCancelledOrder;

  /// No description provided for @repGlassOrderNo.
  ///
  /// In en, this message translates to:
  /// **'Order № {number}'**
  String repGlassOrderNo(String number);

  /// No description provided for @repGlassOrderLower.
  ///
  /// In en, this message translates to:
  /// **'order № {number}'**
  String repGlassOrderLower(String number);

  /// No description provided for @repGlassCreated.
  ///
  /// In en, this message translates to:
  /// **'placed'**
  String get repGlassCreated;

  /// No description provided for @repGlassLinesAndSum.
  ///
  /// In en, this message translates to:
  /// **'lines · amount'**
  String get repGlassLinesAndSum;

  /// No description provided for @repGlassFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get repGlassFind;

  /// No description provided for @repGlassTableTimeHint.
  ///
  /// In en, this message translates to:
  /// **'Top earners first; the bar is the table\'s revenue'**
  String get repGlassTableTimeHint;

  /// No description provided for @repGlassToAccounting.
  ///
  /// In en, this message translates to:
  /// **'To accounting'**
  String get repGlassToAccounting;

  /// No description provided for @repGlassCalendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today, calendar day'**
  String get repGlassCalendarToday;

  /// No description provided for @repGlassCalendarYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, calendar day'**
  String get repGlassCalendarYesterday;

  /// No description provided for @repGlassShiftsOfDate.
  ///
  /// In en, this message translates to:
  /// **'shifts of {date}'**
  String repGlassShiftsOfDate(String date);

  /// No description provided for @repGlassCalendarDay.
  ///
  /// In en, this message translates to:
  /// **'{label}, calendar day'**
  String repGlassCalendarDay(String label);

  /// No description provided for @repGlassDebtClosedOn.
  ///
  /// In en, this message translates to:
  /// **'repaid {when}'**
  String repGlassDebtClosedOn(String when);

  /// No description provided for @repGlassDebtPaymentOn.
  ///
  /// In en, this message translates to:
  /// **'payment {when}'**
  String repGlassDebtPaymentOn(String when);

  /// No description provided for @repGlassRevenueByHour.
  ///
  /// In en, this message translates to:
  /// **'Revenue by hour'**
  String get repGlassRevenueByHour;

  /// No description provided for @repGlassRevenueByWeekday.
  ///
  /// In en, this message translates to:
  /// **'Revenue by weekday'**
  String get repGlassRevenueByWeekday;

  /// No description provided for @repGlassCategoriesSub.
  ///
  /// In en, this message translates to:
  /// **'Categories: {count} · spread over the month: {accrual} · archived: {archived}'**
  String repGlassCategoriesSub(int count, int accrual, int archived);

  /// No description provided for @repGlassReadOnly.
  ///
  /// In en, this message translates to:
  /// **'View only'**
  String get repGlassReadOnly;

  /// No description provided for @repGlassAccrualExplain.
  ///
  /// In en, this message translates to:
  /// **'The expense belongs to the whole month: in profit by day its amount is spread over every day of the month.'**
  String get repGlassAccrualExplain;

  /// No description provided for @repGlassArchivedExplain.
  ///
  /// In en, this message translates to:
  /// **'Such a category cannot be picked for a new expense. Earlier expenses keep it.'**
  String get repGlassArchivedExplain;

  /// No description provided for @repGlassAtOpening.
  ///
  /// In en, this message translates to:
  /// **'At opening'**
  String get repGlassAtOpening;

  /// No description provided for @repGlassGuestsCount.
  ///
  /// In en, this message translates to:
  /// **'Guests'**
  String get repGlassGuestsCount;

  /// No description provided for @repGlassAddRecurring.
  ///
  /// In en, this message translates to:
  /// **'Add\nrecurring'**
  String get repGlassAddRecurring;

  /// No description provided for @repGlassProfitNote.
  ///
  /// In en, this message translates to:
  /// **'after cost of goods, write-offs, stocktake and expenses'**
  String get repGlassProfitNote;

  /// No description provided for @repGlassAccrualSpread.
  ///
  /// In en, this message translates to:
  /// **'An expense of a “Spread over the month\'s days” category is spread by day'**
  String get repGlassAccrualSpread;

  /// No description provided for @repGlassPickEmployee.
  ///
  /// In en, this message translates to:
  /// **'Pick an employee in the list'**
  String get repGlassPickEmployee;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru', 'tk', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'tk':
      return AppLocalizationsTk();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
