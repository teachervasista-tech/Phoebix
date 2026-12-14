import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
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
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L of(BuildContext context) {
    return Localizations.of<L>(context, L)!;
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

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
    Locale('te'),
  ];

  /// This language's own name.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageName;

  /// The menu item that switches to the other language, in that language.
  ///
  /// In en, this message translates to:
  /// **'తెలుగు'**
  String get switchLanguage;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @tabletsCategory.
  ///
  /// In en, this message translates to:
  /// **'Tablets'**
  String get tabletsCategory;

  /// No description provided for @capsules.
  ///
  /// In en, this message translates to:
  /// **'Capsules'**
  String get capsules;

  /// No description provided for @syrups.
  ///
  /// In en, this message translates to:
  /// **'Syrups'**
  String get syrups;

  /// No description provided for @injections.
  ///
  /// In en, this message translates to:
  /// **'Injections'**
  String get injections;

  /// No description provided for @ointments.
  ///
  /// In en, this message translates to:
  /// **'Ointments'**
  String get ointments;

  /// No description provided for @devices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get devices;

  /// No description provided for @personalCare.
  ///
  /// In en, this message translates to:
  /// **'Personal care'**
  String get personalCare;

  /// No description provided for @wellness.
  ///
  /// In en, this message translates to:
  /// **'Wellness'**
  String get wellness;

  /// No description provided for @others.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get others;

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'never'**
  String get never;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} min ago'**
  String minutesAgo(int n);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{n} h ago'**
  String hoursAgo(int n);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day ago} other{{n} days ago}}'**
  String daysAgo(int n);

  /// No description provided for @alertSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Alert settings saved.'**
  String get alertSettingsSaved;

  /// No description provided for @alerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alerts;

  /// No description provided for @whatNeedsALookAtThe.
  ///
  /// In en, this message translates to:
  /// **'What needs a look at the branches'**
  String get whatNeedsALookAtThe;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @openNow.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get openNow;

  /// No description provided for @nothingOpenEveryBranchIsSyncing.
  ///
  /// In en, this message translates to:
  /// **'Nothing open: every branch is syncing and its stock is fine.'**
  String get nothingOpenEveryBranchIsSyncing;

  /// No description provided for @noAlertsInTheLast30.
  ///
  /// In en, this message translates to:
  /// **'No alerts in the last 30 days.'**
  String get noAlertsInTheLast30;

  /// No description provided for @openAlertsStayUntilTheyClear.
  ///
  /// In en, this message translates to:
  /// **'Open alerts stay until they clear; the rest are kept for 30 days.'**
  String get openAlertsStayUntilTheyClear;

  /// No description provided for @cleared.
  ///
  /// In en, this message translates to:
  /// **'cleared {cleared}'**
  String cleared(Object cleared);

  /// No description provided for @newWord.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newWord;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @notifyThisBrowser.
  ///
  /// In en, this message translates to:
  /// **'Notify this browser'**
  String get notifyThisBrowser;

  /// No description provided for @alertSettings.
  ///
  /// In en, this message translates to:
  /// **'Alert settings'**
  String get alertSettings;

  /// No description provided for @raiseRefundsOfOrMore.
  ///
  /// In en, this message translates to:
  /// **'Raise refunds of (₹) or more'**
  String get raiseRefundsOfOrMore;

  /// No description provided for @leaveItEmptyToStopRefund.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty to stop refund alerts. Cancelled bills, low and expiring stock, and branches that stop syncing are always raised.'**
  String get leaveItEmptyToStopRefund;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @headOfficeAddress.
  ///
  /// In en, this message translates to:
  /// **'Head-office address'**
  String get headOfficeAddress;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signingIn.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signingIn;

  /// No description provided for @vasistaTechGivesYouYourUsername.
  ///
  /// In en, this message translates to:
  /// **'Vasista Tech gives you your username and a temporary password.'**
  String get vasistaTechGivesYouYourUsername;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed.'**
  String get passwordChanged;

  /// No description provided for @current.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get current;

  /// No description provided for @chooseYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose your password'**
  String get chooseYourPassword;

  /// No description provided for @youSignedInWithATemporary.
  ///
  /// In en, this message translates to:
  /// **'You signed in with a temporary password. Choose your own before you go on: 8 characters or more.'**
  String get youSignedInWithATemporary;

  /// No description provided for @currentTemporaryPassword.
  ///
  /// In en, this message translates to:
  /// **'Current (temporary) password'**
  String get currentTemporaryPassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @newPasswordAgain.
  ///
  /// In en, this message translates to:
  /// **'New password again'**
  String get newPasswordAgain;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @stock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stock;

  /// No description provided for @sales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get sales;

  /// No description provided for @transfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get transfers;

  /// No description provided for @products.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get products;

  /// No description provided for @staff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staff;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @alertsNew.
  ///
  /// In en, this message translates to:
  /// **'Alerts: {unread} new'**
  String alertsNew(Object unread);

  /// No description provided for @sent.
  ///
  /// In en, this message translates to:
  /// **'Sent {lastPushAt}{address}'**
  String sent(Object lastPushAt, Object address);

  /// No description provided for @paymentDueToDistributor.
  ///
  /// In en, this message translates to:
  /// **'Payment due to distributor'**
  String get paymentDueToDistributor;

  /// No description provided for @alertsStockExpiryAndPayments.
  ///
  /// In en, this message translates to:
  /// **'Alerts — stock, expiry and payments'**
  String get alertsStockExpiryAndPayments;

  /// No description provided for @nothingNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs attention.'**
  String get nothingNeedsAttention;

  /// No description provided for @recentBills.
  ///
  /// In en, this message translates to:
  /// **'Recent bills'**
  String get recentBills;

  /// No description provided for @noBillsYet.
  ///
  /// In en, this message translates to:
  /// **'No bills yet.'**
  String get noBillsYet;

  /// No description provided for @salesLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Sales — last 7 days'**
  String get salesLast7Days;

  /// No description provided for @todaySSales.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get todaySSales;

  /// No description provided for @billsToday.
  ///
  /// In en, this message translates to:
  /// **'Bills today'**
  String get billsToday;

  /// No description provided for @customers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customers;

  /// No description provided for @customersOwe.
  ///
  /// In en, this message translates to:
  /// **'Customers owe'**
  String get customersOwe;

  /// No description provided for @owedToDistributors.
  ///
  /// In en, this message translates to:
  /// **'Owed to distributors'**
  String get owedToDistributors;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @showingTheLastFigures.
  ///
  /// In en, this message translates to:
  /// **'Showing the last figures: {message}'**
  String showingTheLastFigures(Object message);

  /// No description provided for @asEachBranchLastSentIt.
  ///
  /// In en, this message translates to:
  /// **'{orgName} · {day} · as each branch last sent it'**
  String asEachBranchLastSentIt(Object orgName, Object day);

  /// No description provided for @branches.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get branches;

  /// No description provided for @noBranchHasConnectedYetConnect.
  ///
  /// In en, this message translates to:
  /// **'No branch has connected yet. Connect one under Settings → Head office on its PC.'**
  String get noBranchHasConnectedYetConnect;

  /// No description provided for @branch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get branch;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @bills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get bills;

  /// No description provided for @lastSent.
  ///
  /// In en, this message translates to:
  /// **'Last sent'**
  String get lastSent;

  /// No description provided for @billsAlertsSent.
  ///
  /// In en, this message translates to:
  /// **'{cells} bills · {cells2} alerts · sent {cells3}'**
  String billsAlertsSent(Object cells, Object cells2, Object cells3);

  /// No description provided for @salesLast7DaysAllBranches.
  ///
  /// In en, this message translates to:
  /// **'Sales — last 7 days, all branches'**
  String get salesLast7DaysAllBranches;

  /// No description provided for @stockAlerts.
  ///
  /// In en, this message translates to:
  /// **'Stock alerts'**
  String get stockAlerts;

  /// No description provided for @andMoreOpenABranchTo.
  ///
  /// In en, this message translates to:
  /// **'and {alerts} more: open a branch to see all.'**
  String andMoreOpenABranchTo(Object alerts);

  /// No description provided for @n1Branch.
  ///
  /// In en, this message translates to:
  /// **'1 branch'**
  String get n1Branch;

  /// No description provided for @branches2.
  ///
  /// In en, this message translates to:
  /// **'{linked} branches'**
  String branches2(Object linked);

  /// No description provided for @ownPrice.
  ///
  /// In en, this message translates to:
  /// **'{ownPrice} own price'**
  String ownPrice(Object ownPrice);

  /// No description provided for @countNotUpdatedYet.
  ///
  /// In en, this message translates to:
  /// **'{behind} not updated yet'**
  String countNotUpdatedYet(Object behind);

  /// No description provided for @onItsWay.
  ///
  /// In en, this message translates to:
  /// **'On its way'**
  String get onItsWay;

  /// No description provided for @notLinkedYet.
  ///
  /// In en, this message translates to:
  /// **'Not linked yet'**
  String get notLinkedYet;

  /// No description provided for @keepsItsOwnPrice.
  ///
  /// In en, this message translates to:
  /// **'Keeps its own price'**
  String get keepsItsOwnPrice;

  /// No description provided for @headOfficePrice.
  ///
  /// In en, this message translates to:
  /// **'Head office price'**
  String get headOfficePrice;

  /// No description provided for @importProductsFrom.
  ///
  /// In en, this message translates to:
  /// **'Import products from'**
  String get importProductsFrom;

  /// No description provided for @importFrom.
  ///
  /// In en, this message translates to:
  /// **'Import from {name}'**
  String importFrom(Object name);

  /// No description provided for @addSProductsToTheCentral.
  ///
  /// In en, this message translates to:
  /// **'Add {name}\'s products to the central list? Products already in it stay as they are. Every branch is sent the new ones at its next sync.'**
  String addSProductsToTheCentral(Object name);

  /// No description provided for @importWord.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importWord;

  /// No description provided for @addedProductsFrom.
  ///
  /// In en, this message translates to:
  /// **'Added {added} products from {name}.'**
  String addedProductsFrom(Object added, Object name);

  /// No description provided for @addedProductsFromWereAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'Added {added} products from {name} ({skipped} were already in the list).'**
  String addedProductsFromWereAlreadyIn(
    Object added,
    Object name,
    Object skipped,
  );

  /// No description provided for @oneListForEveryBranchThey.
  ///
  /// In en, this message translates to:
  /// **'One list for every branch: they take these details, and these prices unless they keep their own'**
  String get oneListForEveryBranchThey;

  /// No description provided for @importFromABranch.
  ///
  /// In en, this message translates to:
  /// **'Import from a branch'**
  String get importFromABranch;

  /// No description provided for @newProduct.
  ///
  /// In en, this message translates to:
  /// **'New product'**
  String get newProduct;

  /// No description provided for @searchNameBrandBarcode.
  ///
  /// In en, this message translates to:
  /// **'Search name, brand, barcode'**
  String get searchNameBrandBarcode;

  /// No description provided for @theListIsEmptyStartIt.
  ///
  /// In en, this message translates to:
  /// **'The list is empty. Start it with Import from a branch, or add a product with New product.'**
  String get theListIsEmptyStartIt;

  /// No description provided for @theListIsEmptyAnOwner.
  ///
  /// In en, this message translates to:
  /// **'The list is empty. An owner can start it.'**
  String get theListIsEmptyAnOwner;

  /// No description provided for @product.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @mrp.
  ///
  /// In en, this message translates to:
  /// **'MRP'**
  String get mrp;

  /// No description provided for @noProductsMatch.
  ///
  /// In en, this message translates to:
  /// **'No products match.'**
  String get noProductsMatch;

  /// No description provided for @coralABranchHasNotTaken.
  ///
  /// In en, this message translates to:
  /// **'Coral: a branch has not taken the latest price yet.'**
  String get coralABranchHasNotTaken;

  /// No description provided for @onlyTheFirstAreShownSearch.
  ///
  /// In en, this message translates to:
  /// **'Only the first {productCount} are shown: search to find others.'**
  String onlyTheFirstAreShownSearch(Object productCount);

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @priceMrpGst.
  ///
  /// In en, this message translates to:
  /// **'Price {price} · MRP {mrp} · GST {gst}%'**
  String priceMrpGst(Object price, Object mrp, Object gst);

  /// No description provided for @soldByTheUnit.
  ///
  /// In en, this message translates to:
  /// **'Sold by the unit'**
  String get soldByTheUnit;

  /// No description provided for @toAPackSoldLooseToo.
  ///
  /// In en, this message translates to:
  /// **'{pack} to a pack, sold loose too'**
  String toAPackSoldLooseToo(Object pack);

  /// No description provided for @toAPack.
  ///
  /// In en, this message translates to:
  /// **'{pack} to a pack'**
  String toAPack(Object pack);

  /// No description provided for @noBarcode.
  ///
  /// In en, this message translates to:
  /// **'No barcode'**
  String get noBarcode;

  /// No description provided for @barcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode {barcode}'**
  String barcode(Object barcode);

  /// No description provided for @atEachBranch.
  ///
  /// In en, this message translates to:
  /// **'At each branch'**
  String get atEachBranch;

  /// No description provided for @aBranchTakesAChangeAt.
  ///
  /// In en, this message translates to:
  /// **'A branch takes a change at its next sync. One that keeps its own price sets it in the branch app (the product\'s Own price at this branch).'**
  String get aBranchTakesAChangeAt;

  /// No description provided for @savedEveryBranchTakesItAt.
  ///
  /// In en, this message translates to:
  /// **'{name} saved: every branch takes it at its next sync.'**
  String savedEveryBranchTakesItAt(Object name);

  /// No description provided for @edit2.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String edit2(Object name);

  /// No description provided for @everyBranchTakesItAtIts.
  ///
  /// In en, this message translates to:
  /// **'Every branch takes it at its next sync, and the price unless it keeps its own'**
  String get everyBranchTakesItAtIts;

  /// No description provided for @productNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Product name *'**
  String get productNameRequired;

  /// No description provided for @brandPack.
  ///
  /// In en, this message translates to:
  /// **'Brand · pack'**
  String get brandPack;

  /// No description provided for @manufacturer.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer'**
  String get manufacturer;

  /// No description provided for @compositionSaltStrength.
  ///
  /// In en, this message translates to:
  /// **'Composition (salt + strength)'**
  String get compositionSaltStrength;

  /// No description provided for @barcode2.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcode2;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @hsnCode.
  ///
  /// In en, this message translates to:
  /// **'HSN code'**
  String get hsnCode;

  /// No description provided for @tabletsPerStrip1IfNot.
  ///
  /// In en, this message translates to:
  /// **'Tablets per strip (1 if not sold loose)'**
  String get tabletsPerStrip1IfNot;

  /// No description provided for @sellingPricePerStripPackRequired.
  ///
  /// In en, this message translates to:
  /// **'Selling price per strip/pack (₹) *'**
  String get sellingPricePerStripPackRequired;

  /// No description provided for @mrpPerStripPackRequired.
  ///
  /// In en, this message translates to:
  /// **'MRP per strip/pack (₹) *'**
  String get mrpPerStripPackRequired;

  /// No description provided for @gstRequired.
  ///
  /// In en, this message translates to:
  /// **'GST % *'**
  String get gstRequired;

  /// No description provided for @allowLooseTabletSale.
  ///
  /// In en, this message translates to:
  /// **'Allow loose tablet sale'**
  String get allowLooseTabletSale;

  /// No description provided for @saveProduct.
  ///
  /// In en, this message translates to:
  /// **'Save product'**
  String get saveProduct;

  /// No description provided for @salesByBranch.
  ///
  /// In en, this message translates to:
  /// **'Sales by branch'**
  String get salesByBranch;

  /// No description provided for @toCancelledBillsLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end} · cancelled bills left out'**
  String toCancelledBillsLeftOut(Object start, Object end);

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @refunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get refunds;

  /// No description provided for @howCustomersPaid.
  ///
  /// In en, this message translates to:
  /// **'How customers paid'**
  String get howCustomersPaid;

  /// No description provided for @noBranchesToShow.
  ///
  /// In en, this message translates to:
  /// **'No branches to show.'**
  String get noBranchesToShow;

  /// No description provided for @billsItemsRefunds.
  ///
  /// In en, this message translates to:
  /// **'{cells} bills · {cells2} items · refunds {cells3}\n{cells4}'**
  String billsItemsRefunds(
    Object cells,
    Object cells2,
    Object cells3,
    Object cells4,
  );

  /// No description provided for @administrator.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get administrator;

  /// No description provided for @cashier.
  ///
  /// In en, this message translates to:
  /// **'Cashier'**
  String get cashier;

  /// No description provided for @newAccount.
  ///
  /// In en, this message translates to:
  /// **'New account {username} ({name}, {role})'**
  String newAccount(Object username, Object name, Object role);

  /// No description provided for @switchOn.
  ///
  /// In en, this message translates to:
  /// **'Switch {username} on'**
  String switchOn(Object username);

  /// No description provided for @switchOff.
  ///
  /// In en, this message translates to:
  /// **'Switch {username} off'**
  String switchOff(Object username);

  /// No description provided for @newPasswordFor.
  ///
  /// In en, this message translates to:
  /// **'New password for {username}'**
  String newPasswordFor(Object username);

  /// No description provided for @aChangeTo.
  ///
  /// In en, this message translates to:
  /// **'A change to {username}'**
  String aChangeTo(Object username);

  /// No description provided for @temporaryPassword.
  ///
  /// In en, this message translates to:
  /// **'Temporary password'**
  String get temporaryPassword;

  /// No description provided for @giveThisTemporaryPassword.
  ///
  /// In en, this message translates to:
  /// **'Give {username} this temporary password:'**
  String giveThisTemporaryPassword(Object username);

  /// No description provided for @itWorksAtOnceTheBranch.
  ///
  /// In en, this message translates to:
  /// **'It works at {branch} once the branch has synced (within a minute while it is online). {username} chooses their own password at the first sign-in. It is not shown again.'**
  String itWorksAtOnceTheBranch(Object branch, Object username);

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @at.
  ///
  /// In en, this message translates to:
  /// **'{username} at {branchName}'**
  String at(Object username, Object branchName);

  /// No description provided for @switchOff2.
  ///
  /// In en, this message translates to:
  /// **'Switch off'**
  String get switchOff2;

  /// No description provided for @switchOn2.
  ///
  /// In en, this message translates to:
  /// **'Switch on'**
  String get switchOn2;

  /// No description provided for @switchOff3.
  ///
  /// In en, this message translates to:
  /// **'Switch off {username}'**
  String switchOff3(Object username);

  /// No description provided for @cannotSignInAtOnceIt.
  ///
  /// In en, this message translates to:
  /// **'{username} cannot sign in at {branchName} once it has synced. Bills they made are kept.'**
  String cannotSignInAtOnceIt(Object username, Object branchName);

  /// No description provided for @isSwitchedOffAtSNext.
  ///
  /// In en, this message translates to:
  /// **'{username} is switched off at {branchName}\'s next sync.'**
  String isSwitchedOffAtSNext(Object username, Object branchName);

  /// No description provided for @isSwitchedOnAtSNext.
  ///
  /// In en, this message translates to:
  /// **'{username} is switched on at {branchName}\'s next sync.'**
  String isSwitchedOnAtSNext(Object username, Object branchName);

  /// No description provided for @giveANewTemporaryPasswordTheir.
  ///
  /// In en, this message translates to:
  /// **'Give {username} a new temporary password? Their current password stops working once {branchName} has synced.'**
  String giveANewTemporaryPasswordTheir(Object username, Object branchName);

  /// No description provided for @branchStaff.
  ///
  /// In en, this message translates to:
  /// **'Branch staff'**
  String get branchStaff;

  /// No description provided for @theAccountsAtEachBranchAs.
  ///
  /// In en, this message translates to:
  /// **'The accounts at each branch, as it last sent them. A change reaches a branch at its next sync'**
  String get theAccountsAtEachBranchAs;

  /// No description provided for @addStaff.
  ///
  /// In en, this message translates to:
  /// **'Add staff'**
  String get addStaff;

  /// No description provided for @noBranchesYouLookAfterYet.
  ///
  /// In en, this message translates to:
  /// **'No branches you look after yet.'**
  String get noBranchesYouLookAfterYet;

  /// No description provided for @lastSent2.
  ///
  /// In en, this message translates to:
  /// **'{name} · last sent {lastPushAt}'**
  String lastSent2(Object name, Object lastPushAt);

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get role;

  /// No description provided for @switchedOff.
  ///
  /// In en, this message translates to:
  /// **'Switched off'**
  String get switchedOff;

  /// No description provided for @mustChooseAPassword.
  ///
  /// In en, this message translates to:
  /// **'Must choose a password'**
  String get mustChooseAPassword;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @hasNotSentItsAccountsYet.
  ///
  /// In en, this message translates to:
  /// **'{name} has not sent its accounts yet.'**
  String hasNotSentItsAccountsYet(Object name);

  /// No description provided for @onItsWay2.
  ///
  /// In en, this message translates to:
  /// **'On its way: {w}'**
  String onItsWay2(Object w);

  /// No description provided for @chooseTheBranch.
  ///
  /// In en, this message translates to:
  /// **'Choose the branch.'**
  String get chooseTheBranch;

  /// No description provided for @aNewAccountAtABranch.
  ///
  /// In en, this message translates to:
  /// **'A new account at a branch, with a temporary password to hand over'**
  String get aNewAccountAtABranch;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @lettersDigits.
  ///
  /// In en, this message translates to:
  /// **'Letters, digits, . - _'**
  String get lettersDigits;

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get addAccount;

  /// No description provided for @lowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStock;

  /// No description provided for @expiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get expiringSoon;

  /// No description provided for @stockAcrossBranches.
  ///
  /// In en, this message translates to:
  /// **'Stock across branches'**
  String get stockAcrossBranches;

  /// No description provided for @asEachBranchLastSentIt2.
  ///
  /// In en, this message translates to:
  /// **'As each branch last sent it'**
  String get asEachBranchLastSentIt2;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @lowStockExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'↓ low stock   ⌛ expiring soon'**
  String get lowStockExpiringSoon;

  /// No description provided for @requested.
  ///
  /// In en, this message translates to:
  /// **'Requested'**
  String get requested;

  /// No description provided for @inTransit.
  ///
  /// In en, this message translates to:
  /// **'In transit'**
  String get inTransit;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get received;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @stockMovedBetweenBranchesTheSending.
  ///
  /// In en, this message translates to:
  /// **'Stock moved between branches: the sending branch dispatches it, the receiving branch receives it'**
  String get stockMovedBetweenBranchesTheSending;

  /// No description provided for @newTransfer.
  ///
  /// In en, this message translates to:
  /// **'New transfer'**
  String get newTransfer;

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @from.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get from;

  /// No description provided for @to.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get to;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @noTransfersYetStartOneWith.
  ///
  /// In en, this message translates to:
  /// **'No transfers yet. Start one with New transfer.'**
  String get noTransfersYetStartOneWith;

  /// No description provided for @itemCount.
  ///
  /// In en, this message translates to:
  /// **'{cells} items'**
  String itemCount(Object cells);

  /// No description provided for @coralLessArrivedThanWasSent.
  ///
  /// In en, this message translates to:
  /// **'Coral: less arrived than was sent.'**
  String get coralLessArrivedThanWasSent;

  /// No description provided for @askedBy.
  ///
  /// In en, this message translates to:
  /// **'Asked by {createdBy} · {T}'**
  String askedBy(Object createdBy, Object T);

  /// No description provided for @dispatchedBy.
  ///
  /// In en, this message translates to:
  /// **'Dispatched by {dispatchedBy} · {T}'**
  String dispatchedBy(Object dispatchedBy, Object T);

  /// No description provided for @receivedBy.
  ///
  /// In en, this message translates to:
  /// **'Received by {receivedBy} · {T}'**
  String receivedBy(Object receivedBy, Object T);

  /// No description provided for @cancelledBy.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by {cancelledBy} · {T}'**
  String cancelledBy(Object cancelledBy, Object T);

  /// No description provided for @cancelTransfer.
  ///
  /// In en, this message translates to:
  /// **'Cancel transfer'**
  String get cancelTransfer;

  /// No description provided for @cancel2.
  ///
  /// In en, this message translates to:
  /// **'Cancel {id}'**
  String cancel2(Object id);

  /// No description provided for @tellNotToSendThisStock.
  ///
  /// In en, this message translates to:
  /// **'Tell {name} not to send this stock?'**
  String tellNotToSendThisStock(Object name);

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @waitingForToDispatchIt.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to dispatch it.'**
  String waitingForToDispatchIt(Object name);

  /// No description provided for @waitingForToReceiveIt.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to receive it.'**
  String waitingForToReceiveIt(Object name);

  /// No description provided for @asked.
  ///
  /// In en, this message translates to:
  /// **'Asked'**
  String get asked;

  /// No description provided for @sent2.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get sent2;

  /// No description provided for @askedSentReceived.
  ///
  /// In en, this message translates to:
  /// **'asked {cells} · sent {cells2} · received {cells3}'**
  String askedSentReceived(Object cells, Object cells2, Object cells3);

  /// No description provided for @enterAQuantityForEachProduct.
  ///
  /// In en, this message translates to:
  /// **'Enter a quantity for each product, in whole packs and loose units.'**
  String get enterAQuantityForEachProduct;

  /// No description provided for @sentToItDispatchesItNext.
  ///
  /// In en, this message translates to:
  /// **'{id} sent to {from}: it dispatches it next.'**
  String sentToItDispatchesItNext(Object id, Object from);

  /// No description provided for @transfersNeedTwoConnectedBranchesThat.
  ///
  /// In en, this message translates to:
  /// **'Transfers need two connected branches that you can see.'**
  String get transfersNeedTwoConnectedBranchesThat;

  /// No description provided for @theSendingBranchDispatchesItThen.
  ///
  /// In en, this message translates to:
  /// **'The sending branch dispatches it, then the receiving branch receives it'**
  String get theSendingBranchDispatchesItThen;

  /// No description provided for @addProductsFromTheSendingBranch.
  ///
  /// In en, this message translates to:
  /// **'Add products from the sending branch\'s stock below.'**
  String get addProductsFromTheSendingBranch;

  /// No description provided for @at2.
  ///
  /// In en, this message translates to:
  /// **'{name}\nat {from}: {stock}'**
  String at2(Object name, Object from, Object stock);

  /// No description provided for @packs.
  ///
  /// In en, this message translates to:
  /// **'Packs'**
  String get packs;

  /// No description provided for @loose.
  ///
  /// In en, this message translates to:
  /// **'Loose'**
  String get loose;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String remove(Object name);

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @sendTransfer.
  ///
  /// In en, this message translates to:
  /// **'Send transfer'**
  String get sendTransfer;

  /// No description provided for @stockAt.
  ///
  /// In en, this message translates to:
  /// **'Stock at {from}'**
  String stockAt(Object from);

  /// No description provided for @nothingInStockMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing in stock matches.'**
  String get nothingInStockMatches;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @searchToFindMore.
  ///
  /// In en, this message translates to:
  /// **'Search to find more.'**
  String get searchToFindMore;

  /// No description provided for @notUpdatedYet.
  ///
  /// In en, this message translates to:
  /// **'Not updated yet'**
  String get notUpdatedYet;
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'te'].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return LEn();
    case 'te':
      return LTe();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
