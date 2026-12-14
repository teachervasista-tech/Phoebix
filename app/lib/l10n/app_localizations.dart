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

  /// This language's own name, shown in the language switch.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageName;

  /// The button that switches to the other language, in that language.
  ///
  /// In en, this message translates to:
  /// **'తెలుగు'**
  String get switchLanguage;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @startShift.
  ///
  /// In en, this message translates to:
  /// **'Start shift'**
  String get startShift;

  /// No description provided for @endShift.
  ///
  /// In en, this message translates to:
  /// **'End shift'**
  String get endShift;

  /// No description provided for @noShiftOpen.
  ///
  /// In en, this message translates to:
  /// **'No shift open'**
  String get noShiftOpen;

  /// No description provided for @shiftOpenSince.
  ///
  /// In en, this message translates to:
  /// **'Shift open since {time}\nopening cash {cash}'**
  String shiftOpenSince(String time, String cash);

  /// No description provided for @disconnectFromPc.
  ///
  /// In en, this message translates to:
  /// **'Disconnect from PC'**
  String get disconnectFromPc;

  /// No description provided for @savingBackupBeforeClosing.
  ///
  /// In en, this message translates to:
  /// **'Saving a backup before closing…'**
  String get savingBackupBeforeClosing;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @waiting.
  ///
  /// In en, this message translates to:
  /// **'{n} waiting'**
  String waiting(Object n);

  /// No description provided for @stopUsingThisDeviceWithThe.
  ///
  /// In en, this message translates to:
  /// **'Stop using this device with the Phoebix PC? To use it again, pair it from Settings on the PC.'**
  String get stopUsingThisDeviceWithThe;

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// No description provided for @pharmacyBillingInventoryRewards.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy billing, inventory & rewards'**
  String get pharmacyBillingInventoryRewards;

  /// No description provided for @loginId.
  ///
  /// In en, this message translates to:
  /// **'Login ID'**
  String get loginId;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @theNewPasswordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The new passwords do not match.'**
  String get theNewPasswordsDoNotMatch;

  /// No description provided for @chooseANewPassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get chooseANewPassword;

  /// No description provided for @thisAccountUsesATemporaryPassword.
  ///
  /// In en, this message translates to:
  /// **'This account uses a temporary password. Set your own (8 or more characters) to continue.'**
  String get thisAccountUsesATemporaryPassword;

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

  /// No description provided for @confirmNewPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get confirmNewPassword;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @newSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get newSale;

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

  /// No description provided for @customersOweYou.
  ///
  /// In en, this message translates to:
  /// **'Customers owe you'**
  String get customersOweYou;

  /// No description provided for @youOweDistributors.
  ///
  /// In en, this message translates to:
  /// **'You owe distributors'**
  String get youOweDistributors;

  /// No description provided for @dataBackup.
  ///
  /// In en, this message translates to:
  /// **'Data backup'**
  String get dataBackup;

  /// No description provided for @drugLicence.
  ///
  /// In en, this message translates to:
  /// **'Drug licence'**
  String get drugLicence;

  /// No description provided for @refillReminders.
  ///
  /// In en, this message translates to:
  /// **'Refill reminders'**
  String get refillReminders;

  /// No description provided for @toSendOnWhatsappCustomersReminders.
  ///
  /// In en, this message translates to:
  /// **'To send on WhatsApp: Customers → Reminders'**
  String get toSendOnWhatsappCustomersReminders;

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

  /// No description provided for @recentTransactions.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get recentTransactions;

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

  /// No description provided for @anywhere.
  ///
  /// In en, this message translates to:
  /// **'Anywhere'**
  String get anywhere;

  /// No description provided for @newSaleOpensAnotherBillTab.
  ///
  /// In en, this message translates to:
  /// **'New sale (opens another bill tab if already on New Sale)'**
  String get newSaleOpensAnotherBillTab;

  /// No description provided for @newPurchaseBill.
  ///
  /// In en, this message translates to:
  /// **'New purchase bill'**
  String get newPurchaseBill;

  /// No description provided for @salesReport.
  ///
  /// In en, this message translates to:
  /// **'Sales report'**
  String get salesReport;

  /// No description provided for @purchaseReport.
  ///
  /// In en, this message translates to:
  /// **'Purchase report'**
  String get purchaseReport;

  /// No description provided for @globalSearchCalculator.
  ///
  /// In en, this message translates to:
  /// **'Global search · calculator'**
  String get globalSearchCalculator;

  /// No description provided for @thisListOfShortcuts.
  ///
  /// In en, this message translates to:
  /// **'This list of shortcuts'**
  String get thisListOfShortcuts;

  /// No description provided for @newSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'New Sale'**
  String get newSaleTitle;

  /// No description provided for @saveBill.
  ///
  /// In en, this message translates to:
  /// **'Save bill'**
  String get saveBill;

  /// No description provided for @saveAndPrintBill.
  ///
  /// In en, this message translates to:
  /// **'Save and print bill'**
  String get saveAndPrintBill;

  /// No description provided for @newBillTab.
  ///
  /// In en, this message translates to:
  /// **'New bill tab'**
  String get newBillTab;

  /// No description provided for @closeBillTab.
  ///
  /// In en, this message translates to:
  /// **'Close bill tab'**
  String get closeBillTab;

  /// No description provided for @nextBillTab.
  ///
  /// In en, this message translates to:
  /// **'Next bill tab'**
  String get nextBillTab;

  /// No description provided for @substitutesOfSelectedMedicine.
  ///
  /// In en, this message translates to:
  /// **'Substitutes of selected medicine'**
  String get substitutesOfSelectedMedicine;

  /// No description provided for @medicineInfo.
  ///
  /// In en, this message translates to:
  /// **'Medicine info'**
  String get medicineInfo;

  /// No description provided for @attachPrescription.
  ///
  /// In en, this message translates to:
  /// **'Attach prescription'**
  String get attachPrescription;

  /// No description provided for @hideShowBillSummary.
  ///
  /// In en, this message translates to:
  /// **'Hide / show bill summary'**
  String get hideShowBillSummary;

  /// No description provided for @focusCustomer.
  ///
  /// In en, this message translates to:
  /// **'Focus customer'**
  String get focusCustomer;

  /// No description provided for @focusDoctor.
  ///
  /// In en, this message translates to:
  /// **'Focus doctor'**
  String get focusDoctor;

  /// No description provided for @focusSearchScanBox.
  ///
  /// In en, this message translates to:
  /// **'Focus search / scan box'**
  String get focusSearchScanBox;

  /// No description provided for @purchases.
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get purchases;

  /// No description provided for @savePurchaseBill.
  ///
  /// In en, this message translates to:
  /// **'Save purchase bill'**
  String get savePurchaseBill;

  /// No description provided for @importDistributorBillExcelOrCsv.
  ///
  /// In en, this message translates to:
  /// **'Import distributor bill (Excel or CSV)'**
  String get importDistributorBillExcelOrCsv;

  /// No description provided for @addLine.
  ///
  /// In en, this message translates to:
  /// **'Add line'**
  String get addLine;

  /// No description provided for @keyboardShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get keyboardShortcuts;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @copiedToTheClipboard.
  ///
  /// In en, this message translates to:
  /// **'{title} — copied to the clipboard.'**
  String copiedToTheClipboard(Object title);

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @searchPhoebix.
  ///
  /// In en, this message translates to:
  /// **'Search Phoebix'**
  String get searchPhoebix;

  /// No description provided for @medicinesCompositionsCustomersDoctorsDistributorsManufacturers.
  ///
  /// In en, this message translates to:
  /// **'Medicines, compositions, customers, doctors, distributors, manufacturers, bills, menus — or type a sum like 120*3+45'**
  String get medicinesCompositionsCustomersDoctorsDistributorsManufacturers;

  /// No description provided for @countTheCashInTheDrawer.
  ///
  /// In en, this message translates to:
  /// **'Count the cash in the drawer before you start billing.'**
  String get countTheCashInTheDrawer;

  /// No description provided for @cashInDrawerNow.
  ///
  /// In en, this message translates to:
  /// **'Cash in drawer now (₹)'**
  String get cashInDrawerNow;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @shiftStartedBillsYouMakeAre.
  ///
  /// In en, this message translates to:
  /// **'Shift started. Bills you make are tracked against it.'**
  String get shiftStartedBillsYouMakeAre;

  /// No description provided for @noSales.
  ///
  /// In en, this message translates to:
  /// **'no sales'**
  String get noSales;

  /// No description provided for @openingCashCashRefundsDuesCollected.
  ///
  /// In en, this message translates to:
  /// **'{bill} ({modes}). Opening cash {openingCash}, cash refunds {cashRefunds}, dues collected in cash {collected}, cash paid to distributors {paidOut}.\nExpected in drawer: {expectedCash}'**
  String openingCashCashRefundsDuesCollected(
    Object bill,
    Object modes,
    Object openingCash,
    Object cashRefunds,
    Object collected,
    Object paidOut,
    Object expectedCash,
  );

  /// No description provided for @cashCountedInDrawer.
  ///
  /// In en, this message translates to:
  /// **'Cash counted in drawer (₹)'**
  String get cashCountedInDrawer;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @cashMatches.
  ///
  /// In en, this message translates to:
  /// **'Cash matches.'**
  String get cashMatches;

  /// No description provided for @shiftClosed.
  ///
  /// In en, this message translates to:
  /// **'Shift closed'**
  String get shiftClosed;

  /// No description provided for @expectedCashCounted.
  ///
  /// In en, this message translates to:
  /// **'{bill} · {sales}\nExpected cash {expectedCash} · counted {closingCash}\n\n{verdict}'**
  String expectedCashCounted(
    Object bill,
    Object sales,
    Object expectedCash,
    Object closingCash,
    Object verdict,
  );

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name *'**
  String get nameRequired;

  /// No description provided for @phoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Phone *'**
  String get phoneRequired;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @state.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// No description provided for @gstin.
  ///
  /// In en, this message translates to:
  /// **'GSTIN'**
  String get gstin;

  /// No description provided for @drugLicenceNo.
  ///
  /// In en, this message translates to:
  /// **'Drug licence no.'**
  String get drugLicenceNo;

  /// No description provided for @refillRemindersOnWhatsappCustomerAgreed.
  ///
  /// In en, this message translates to:
  /// **'Refill reminders on WhatsApp (customer agreed)'**
  String get refillRemindersOnWhatsappCustomerAgreed;

  /// No description provided for @reminderLanguage.
  ///
  /// In en, this message translates to:
  /// **'Reminder language'**
  String get reminderLanguage;

  /// No description provided for @doctorSName.
  ///
  /// In en, this message translates to:
  /// **'Doctor\'s name *'**
  String get doctorSName;

  /// No description provided for @specialty.
  ///
  /// In en, this message translates to:
  /// **'Specialty'**
  String get specialty;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @registrationNoNeededForScheduleH1.
  ///
  /// In en, this message translates to:
  /// **'Registration no. (needed for Schedule H1/X)'**
  String get registrationNoNeededForScheduleH1;

  /// No description provided for @clinicAddressNeededForScheduleH1.
  ///
  /// In en, this message translates to:
  /// **'Clinic address (needed for Schedule H1/X)'**
  String get clinicAddressNeededForScheduleH1;

  /// No description provided for @addCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get addCustomer;

  /// No description provided for @saveCustomer.
  ///
  /// In en, this message translates to:
  /// **'Save customer'**
  String get saveCustomer;

  /// No description provided for @addedToCustomers.
  ///
  /// In en, this message translates to:
  /// **'{name} added to customers.'**
  String addedToCustomers(Object name);

  /// No description provided for @editCustomer.
  ///
  /// In en, this message translates to:
  /// **'Edit customer'**
  String get editCustomer;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'{name} saved.'**
  String saved(Object name);

  /// No description provided for @addDoctor.
  ///
  /// In en, this message translates to:
  /// **'Add doctor'**
  String get addDoctor;

  /// No description provided for @saveDoctor.
  ///
  /// In en, this message translates to:
  /// **'Save doctor'**
  String get saveDoctor;

  /// No description provided for @drAdded.
  ///
  /// In en, this message translates to:
  /// **'Dr {name} added.'**
  String drAdded(Object name);

  /// No description provided for @editDoctor.
  ///
  /// In en, this message translates to:
  /// **'Edit doctor'**
  String get editDoctor;

  /// No description provided for @drSaved.
  ///
  /// In en, this message translates to:
  /// **'Dr {name} saved.'**
  String drSaved(Object name);

  /// No description provided for @couldNotPrint.
  ///
  /// In en, this message translates to:
  /// **'Could not print'**
  String get couldNotPrint;

  /// No description provided for @couldNotShare.
  ///
  /// In en, this message translates to:
  /// **'Could not share'**
  String get couldNotShare;

  /// No description provided for @barcodeLabels.
  ///
  /// In en, this message translates to:
  /// **'Barcode labels'**
  String get barcodeLabels;

  /// No description provided for @thereIsNothingToPrintA.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to print a label for.'**
  String get thereIsNothingToPrintA;

  /// No description provided for @scanABarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode'**
  String get scanABarcode;

  /// No description provided for @scanWithTheCamera.
  ///
  /// In en, this message translates to:
  /// **'Scan with the camera'**
  String get scanWithTheCamera;

  /// No description provided for @torch.
  ///
  /// In en, this message translates to:
  /// **'Torch'**
  String get torch;

  /// No description provided for @holdTheCodeInsideTheFrame.
  ///
  /// In en, this message translates to:
  /// **'Hold the code inside the frame'**
  String get holdTheCodeInsideTheFrame;

  /// No description provided for @scanThePcSCode.
  ///
  /// In en, this message translates to:
  /// **'Scan the PC\'s code'**
  String get scanThePcSCode;

  /// No description provided for @connectToYourShopPc.
  ///
  /// In en, this message translates to:
  /// **'Connect to your shop PC'**
  String get connectToYourShopPc;

  /// No description provided for @n1ConnectThisDeviceToThe.
  ///
  /// In en, this message translates to:
  /// **'1. Connect this device to the shop Wi-Fi.\n2. On the PC, open Settings → Phones & tablets and tap “Pair a phone or tablet”.\n3. Scan the code it shows.'**
  String get n1ConnectThisDeviceToThe;

  /// No description provided for @nameForThisDevice.
  ///
  /// In en, this message translates to:
  /// **'Name for this device'**
  String get nameForThisDevice;

  /// No description provided for @shownOnThePcEG.
  ///
  /// In en, this message translates to:
  /// **'Shown on the PC, e.g. “Counter phone”'**
  String get shownOnThePcEG;

  /// No description provided for @noCameraPasteTheTextShown.
  ///
  /// In en, this message translates to:
  /// **'No camera? Paste the text shown under the code:'**
  String get noCameraPasteTheTextShown;

  /// No description provided for @pairingTextPhoebixPair.
  ///
  /// In en, this message translates to:
  /// **'Pairing text (phoebix://pair?…)'**
  String get pairingTextPhoebixPair;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @yourRegistrationWasSentToYour.
  ///
  /// In en, this message translates to:
  /// **'Your registration was sent to {to}. Your licence key will be emailed to you.'**
  String yourRegistrationWasSentToYour(Object to);

  /// No description provided for @yourRegistrationEmailHasNotBeen.
  ///
  /// In en, this message translates to:
  /// **'Your registration email has not been sent yet. Phoebix will try again when it next starts.'**
  String get yourRegistrationEmailHasNotBeen;

  /// No description provided for @copyDetails.
  ///
  /// In en, this message translates to:
  /// **'Copy details'**
  String get copyDetails;

  /// No description provided for @sending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get sending;

  /// No description provided for @sendAgain.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get sendAgain;

  /// No description provided for @activateThisComputer.
  ///
  /// In en, this message translates to:
  /// **'Activate this computer'**
  String get activateThisComputer;

  /// No description provided for @enterYourLicenceKeyToActivate.
  ///
  /// In en, this message translates to:
  /// **'Enter your licence key to activate Phoebix on this computer.'**
  String get enterYourLicenceKeyToActivate;

  /// No description provided for @licenceKey.
  ///
  /// In en, this message translates to:
  /// **'Licence key'**
  String get licenceKey;

  /// No description provided for @computerIdAnInternetConnectionIs.
  ///
  /// In en, this message translates to:
  /// **'Computer ID: {fingerprint} · an internet connection is needed to activate.'**
  String computerIdAnInternetConnectionIs(Object fingerprint);

  /// No description provided for @activating.
  ///
  /// In en, this message translates to:
  /// **'Activating…'**
  String get activating;

  /// No description provided for @activate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get activate;

  /// No description provided for @inventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventory;

  /// No description provided for @transfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get transfers;

  /// No description provided for @rewardsOffers.
  ///
  /// In en, this message translates to:
  /// **'Rewards & Offers'**
  String get rewardsOffers;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get users;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @cashIsOverBy.
  ///
  /// In en, this message translates to:
  /// **'Cash is over by {amount}.'**
  String cashIsOverBy(Object amount);

  /// No description provided for @cashIsShortBy.
  ///
  /// In en, this message translates to:
  /// **'Cash is short by {amount}.'**
  String cashIsShortBy(Object amount);

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;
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
