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

  /// No description provided for @newBill.
  ///
  /// In en, this message translates to:
  /// **'New bill'**
  String get newBill;

  /// No description provided for @hideSummary.
  ///
  /// In en, this message translates to:
  /// **'Hide summary'**
  String get hideSummary;

  /// No description provided for @showSummary.
  ///
  /// In en, this message translates to:
  /// **'Show summary'**
  String get showSummary;

  /// No description provided for @batchExp.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch} · exp {expiry}'**
  String batchExp(Object batch, Object expiry);

  /// No description provided for @pricePerStrip.
  ///
  /// In en, this message translates to:
  /// **'{price} / strip'**
  String pricePerStrip(Object price);

  /// No description provided for @itemsInBill.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item in bill} other{{count} items in bill}}'**
  String itemsInBill(int count);

  /// No description provided for @atMostBillsCanBeOpen.
  ///
  /// In en, this message translates to:
  /// **'At most {maxTabs} bills can be open; finish one first.'**
  String atMostBillsCanBeOpen(Object maxTabs);

  /// No description provided for @finishPaymentBeforeNewBill.
  ///
  /// In en, this message translates to:
  /// **'Finish or dismiss the PhonePe payment before opening another bill.'**
  String get finishPaymentBeforeNewBill;

  /// No description provided for @finishPaymentBeforeSwitching.
  ///
  /// In en, this message translates to:
  /// **'Finish or dismiss the PhonePe payment before switching bills.'**
  String get finishPaymentBeforeSwitching;

  /// No description provided for @finishPaymentFirst.
  ///
  /// In en, this message translates to:
  /// **'Finish or dismiss the PhonePe payment first.'**
  String get finishPaymentFirst;

  /// No description provided for @closeBill.
  ///
  /// In en, this message translates to:
  /// **'Close bill'**
  String get closeBill;

  /// No description provided for @billHasItemsDiscardIt.
  ///
  /// In en, this message translates to:
  /// **'Bill {number} has items. Discard it?'**
  String billHasItemsDiscardIt(Object number);

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @noProductHasBarcodeAddIt.
  ///
  /// In en, this message translates to:
  /// **'No product has barcode {text}. Add it in Inventory → Scan barcode.'**
  String noProductHasBarcodeAddIt(Object text);

  /// No description provided for @severalProductsMatchPickOneFrom.
  ///
  /// In en, this message translates to:
  /// **'Several products match — pick one from the list (↓ moves into the list).'**
  String get severalProductsMatchPickOneFrom;

  /// No description provided for @selectAProductFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a product first.'**
  String get selectAProductFirst;

  /// No description provided for @notEnoughStockInWholeStrips.
  ///
  /// In en, this message translates to:
  /// **'Not enough stock in whole strips for that combination; try fewer strips or more loose tablets.'**
  String get notEnoughStockInWholeStrips;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'Added {name}.'**
  String added(Object name);

  /// No description provided for @isSoldOnlyAsAFull.
  ///
  /// In en, this message translates to:
  /// **'{name} is sold only as a full pack.'**
  String isSoldOnlyAsAFull(Object name);

  /// No description provided for @notEnoughUnexpiredStockOf.
  ///
  /// In en, this message translates to:
  /// **'Not enough unexpired stock of {name}.'**
  String notEnoughUnexpiredStockOf(Object name);

  /// No description provided for @noMoreStockOf.
  ///
  /// In en, this message translates to:
  /// **'No more stock of {name}.'**
  String noMoreStockOf(Object name);

  /// No description provided for @noOtherBatchOfHasEnough.
  ///
  /// In en, this message translates to:
  /// **'No other batch of {name} has enough stock for this line.'**
  String noOtherBatchOfHasEnough(Object name);

  /// No description provided for @batchExpFree.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch} · exp {expiry} · {packSize} free'**
  String batchExpFree(Object batch, Object expiry, Object packSize);

  /// No description provided for @nowBilledFromBatchExp.
  ///
  /// In en, this message translates to:
  /// **'{name} now billed from batch {batch} (exp {expiry}).'**
  String nowBilledFromBatchExp(Object name, Object batch, Object expiry);

  /// No description provided for @clearBill.
  ///
  /// In en, this message translates to:
  /// **'Clear bill'**
  String get clearBill;

  /// No description provided for @removeEveryItemFromThisBill.
  ///
  /// In en, this message translates to:
  /// **'Remove every item from this bill?'**
  String get removeEveryItemFromThisBill;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @billItemsLoadedCheckAndSave.
  ///
  /// In en, this message translates to:
  /// **'Bill items loaded — check and save.'**
  String get billItemsLoadedCheckAndSave;

  /// No description provided for @notEnoughStockToRepeat.
  ///
  /// In en, this message translates to:
  /// **'Not enough stock to repeat: {sort}'**
  String notEnoughStockToRepeat(Object sort);

  /// No description provided for @selectAMedicineFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a medicine first.'**
  String get selectAMedicineFirst;

  /// No description provided for @completeThePaymentInYourBrowser.
  ///
  /// In en, this message translates to:
  /// **'Complete the payment in your browser. Phoebix will confirm it automatically.'**
  String get completeThePaymentInYourBrowser;

  /// No description provided for @prescriptionMedicine.
  ///
  /// In en, this message translates to:
  /// **'Prescription medicine'**
  String get prescriptionMedicine;

  /// No description provided for @billItAnyway.
  ///
  /// In en, this message translates to:
  /// **'{n}\n\nBill it anyway?'**
  String billItAnyway(Object n);

  /// No description provided for @billIt.
  ///
  /// In en, this message translates to:
  /// **'Bill it'**
  String get billIt;

  /// No description provided for @savedBilledBy.
  ///
  /// In en, this message translates to:
  /// **'{id} saved · {total} · billed by {username}'**
  String savedBilledBy(Object id, Object total, Object username);

  /// No description provided for @couldNotOpenThePhonepePage.
  ///
  /// In en, this message translates to:
  /// **'Could not open the PhonePe page. Open it from another device: {url}'**
  String couldNotOpenThePhonepePage(Object url);

  /// No description provided for @willKeepRetrying.
  ///
  /// In en, this message translates to:
  /// **'{message}\nWill keep retrying…'**
  String willKeepRetrying(Object message);

  /// No description provided for @thePhonepePaymentNoSaleWas.
  ///
  /// In en, this message translates to:
  /// **'The PhonePe payment {status}. No sale was recorded.'**
  String thePhonepePaymentNoSaleWas(Object status);

  /// No description provided for @reconcileThisPayment.
  ///
  /// In en, this message translates to:
  /// **'Reconcile this payment.'**
  String get reconcileThisPayment;

  /// No description provided for @waitingForThePaymentToBe.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the payment to be completed…'**
  String get waitingForThePaymentToBe;

  /// No description provided for @scanOrPickProductsApplyRewards.
  ///
  /// In en, this message translates to:
  /// **'Scan or pick products, apply rewards and bill · Ctrl+L lists the shortcuts'**
  String get scanOrPickProductsApplyRewards;

  /// No description provided for @products.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get products;

  /// No description provided for @billSegment.
  ///
  /// In en, this message translates to:
  /// **'Bill · {total}'**
  String billSegment(Object total);

  /// No description provided for @billTab.
  ///
  /// In en, this message translates to:
  /// **'Bill {number}{cart}'**
  String billTab(Object number, Object cart);

  /// No description provided for @searchOrScan.
  ///
  /// In en, this message translates to:
  /// **'Search or scan'**
  String get searchOrScan;

  /// No description provided for @substitutes.
  ///
  /// In en, this message translates to:
  /// **'Substitutes'**
  String get substitutes;

  /// No description provided for @scanABarcodeOrSearchBy.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode, or search by name, salt or maker. Double-click or Enter adds it. Ctrl+I medicine info · Alt+S substitutes.'**
  String get scanABarcodeOrSearchBy;

  /// No description provided for @noProductsYetAddThemIn.
  ///
  /// In en, this message translates to:
  /// **'No products yet — add them in Inventory or Purchases.'**
  String get noProductsYetAddThemIn;

  /// No description provided for @noProductMatches.
  ///
  /// In en, this message translates to:
  /// **'No product matches.'**
  String get noProductMatches;

  /// No description provided for @addToBill.
  ///
  /// In en, this message translates to:
  /// **'Add to bill'**
  String get addToBill;

  /// No description provided for @patientCustomer.
  ///
  /// In en, this message translates to:
  /// **'Patient / customer'**
  String get patientCustomer;

  /// No description provided for @walkInCustomer.
  ///
  /// In en, this message translates to:
  /// **'Walk-in customer'**
  String get walkInCustomer;

  /// No description provided for @newCustomer.
  ///
  /// In en, this message translates to:
  /// **'New customer'**
  String get newCustomer;

  /// No description provided for @doctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get doctor;

  /// No description provided for @noDoctor.
  ///
  /// In en, this message translates to:
  /// **'No doctor'**
  String get noDoctor;

  /// No description provided for @dr.
  ///
  /// In en, this message translates to:
  /// **'Dr {name}{specialty}'**
  String dr(Object name, Object specialty);

  /// No description provided for @newDoctor.
  ///
  /// In en, this message translates to:
  /// **'New doctor'**
  String get newDoctor;

  /// No description provided for @billDate.
  ///
  /// In en, this message translates to:
  /// **'Bill date'**
  String get billDate;

  /// No description provided for @rx.
  ///
  /// In en, this message translates to:
  /// **'Rx: {prescription}'**
  String rx(Object prescription);

  /// No description provided for @prescription.
  ///
  /// In en, this message translates to:
  /// **'Prescription'**
  String get prescription;

  /// No description provided for @noItemsYetDoubleClickA.
  ///
  /// In en, this message translates to:
  /// **'No items yet — double-click a product on the left.'**
  String get noItemsYetDoubleClickA;

  /// No description provided for @noItemsYetAddProducts.
  ///
  /// In en, this message translates to:
  /// **'No items yet — add products.'**
  String get noItemsYetAddProducts;

  /// No description provided for @offer.
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get offer;

  /// No description provided for @noOffer.
  ///
  /// In en, this message translates to:
  /// **'No offer'**
  String get noOffer;

  /// No description provided for @offerWithDiscount.
  ///
  /// In en, this message translates to:
  /// **'{name} ({discount} off)'**
  String offerWithDiscount(Object name, Object discount);

  /// No description provided for @billDiscount.
  ///
  /// In en, this message translates to:
  /// **'Bill discount'**
  String get billDiscount;

  /// No description provided for @redeemPoints.
  ///
  /// In en, this message translates to:
  /// **'Redeem points'**
  String get redeemPoints;

  /// No description provided for @selectACustomer.
  ///
  /// In en, this message translates to:
  /// **'select a customer'**
  String get selectACustomer;

  /// No description provided for @maxOf.
  ///
  /// In en, this message translates to:
  /// **'max {maxRedeem} of {points}'**
  String maxOf(Object maxRedeem, Object points);

  /// No description provided for @itemDiscounts.
  ///
  /// In en, this message translates to:
  /// **'Item discounts  −{lineDiscount}'**
  String itemDiscounts(Object lineDiscount);

  /// No description provided for @subtotalLine.
  ///
  /// In en, this message translates to:
  /// **'Subtotal  {subtotal}'**
  String subtotalLine(Object subtotal);

  /// No description provided for @billDiscountLine.
  ///
  /// In en, this message translates to:
  /// **'Bill discount  −{discount}'**
  String billDiscountLine(Object discount);

  /// No description provided for @gstLine.
  ///
  /// In en, this message translates to:
  /// **'GST  {tax}'**
  String gstLine(Object tax);

  /// No description provided for @pointsLine.
  ///
  /// In en, this message translates to:
  /// **'Points  −{redeem}'**
  String pointsLine(Object redeem);

  /// No description provided for @billIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Bill is empty'**
  String get billIsEmpty;

  /// No description provided for @payWithPhonepe.
  ///
  /// In en, this message translates to:
  /// **'Pay with PhonePe'**
  String get payWithPhonepe;

  /// No description provided for @checkout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkout;

  /// No description provided for @checkPaymentStatus.
  ///
  /// In en, this message translates to:
  /// **'Check payment status'**
  String get checkPaymentStatus;

  /// No description provided for @reopenPhonepe.
  ///
  /// In en, this message translates to:
  /// **'Reopen PhonePe'**
  String get reopenPhonepe;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @changeBatch.
  ///
  /// In en, this message translates to:
  /// **'Change batch'**
  String get changeBatch;

  /// No description provided for @oneLess.
  ///
  /// In en, this message translates to:
  /// **'One less'**
  String get oneLess;

  /// No description provided for @oneMore.
  ///
  /// In en, this message translates to:
  /// **'One more'**
  String get oneMore;

  /// No description provided for @disc.
  ///
  /// In en, this message translates to:
  /// **'Disc'**
  String get disc;

  /// No description provided for @discountOn.
  ///
  /// In en, this message translates to:
  /// **'Discount on {name}'**
  String discountOn(Object name);

  /// No description provided for @overLimit.
  ///
  /// In en, this message translates to:
  /// **'Over limit'**
  String get overLimit;

  /// No description provided for @removeItem.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removeItem(Object name);

  /// No description provided for @enterWholeNumbers0OrMore.
  ///
  /// In en, this message translates to:
  /// **'Enter whole numbers (0 or more).'**
  String get enterWholeNumbers0OrMore;

  /// No description provided for @enterAtLeastOneStripOr.
  ///
  /// In en, this message translates to:
  /// **'Enter at least one strip or tablet.'**
  String get enterAtLeastOneStripOr;

  /// No description provided for @onlyAvailable.
  ///
  /// In en, this message translates to:
  /// **'Only {packSize} available.'**
  String onlyAvailable(Object packSize);

  /// No description provided for @n1Strip.
  ///
  /// In en, this message translates to:
  /// **'1 strip'**
  String get n1Strip;

  /// No description provided for @n2Strips.
  ///
  /// In en, this message translates to:
  /// **'2 strips'**
  String get n2Strips;

  /// No description provided for @n1Tablet.
  ///
  /// In en, this message translates to:
  /// **'1 tablet'**
  String get n1Tablet;

  /// No description provided for @tablets.
  ///
  /// In en, this message translates to:
  /// **'{packSize} tablets'**
  String tablets(Object packSize);

  /// No description provided for @addName.
  ///
  /// In en, this message translates to:
  /// **'Add {name}'**
  String addName(Object name);

  /// No description provided for @tabletsPerStripAvailable.
  ///
  /// In en, this message translates to:
  /// **'{packSize} tablets per strip · available {packSize2}'**
  String tabletsPerStripAvailable(Object packSize, Object packSize2);

  /// No description provided for @strips.
  ///
  /// In en, this message translates to:
  /// **'Strips'**
  String get strips;

  /// No description provided for @timesPerStrip.
  ///
  /// In en, this message translates to:
  /// **'× {strip} per strip'**
  String timesPerStrip(Object strip);

  /// No description provided for @looseTablets.
  ///
  /// In en, this message translates to:
  /// **'Loose tablets'**
  String get looseTablets;

  /// No description provided for @perTablet.
  ///
  /// In en, this message translates to:
  /// **'× {tab} per tablet'**
  String perTablet(Object tab);

  /// No description provided for @batch.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get batch;

  /// No description provided for @earliestExpiryAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Earliest expiry (automatic)'**
  String get earliestExpiryAutomatic;

  /// No description provided for @batchExpStock.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch} · exp {expiry} · {packSize}'**
  String batchExpStock(Object batch, Object expiry, Object packSize);

  /// No description provided for @quick.
  ///
  /// In en, this message translates to:
  /// **'Quick:'**
  String get quick;

  /// No description provided for @enterWholeNumbers.
  ///
  /// In en, this message translates to:
  /// **'Enter whole numbers'**
  String get enterWholeNumbers;

  /// No description provided for @selectACustomerFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a customer first.'**
  String get selectACustomerFirst;

  /// No description provided for @adjustPoints.
  ///
  /// In en, this message translates to:
  /// **'Adjust points'**
  String get adjustPoints;

  /// No description provided for @administratorsOnlyUseANegativeNumber.
  ///
  /// In en, this message translates to:
  /// **'Administrators only. Use a negative number to deduct.'**
  String get administratorsOnlyUseANegativeNumber;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @nameWithPoints.
  ///
  /// In en, this message translates to:
  /// **'{name} ({points} pts)'**
  String nameWithPoints(Object name, Object points);

  /// No description provided for @pointsToAddDeduct.
  ///
  /// In en, this message translates to:
  /// **'Points to add / deduct'**
  String get pointsToAddDeduct;

  /// No description provided for @enterAWholeNumberOfPoints.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number of points (negative to deduct).'**
  String get enterAWholeNumberOfPoints;

  /// No description provided for @pointsUpdatedFor.
  ///
  /// In en, this message translates to:
  /// **'Points updated for {name}.'**
  String pointsUpdatedFor(Object name);

  /// No description provided for @patientsCreditDuesAndDoctors.
  ///
  /// In en, this message translates to:
  /// **'Patients, credit dues and doctors'**
  String get patientsCreditDuesAndDoctors;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @creditDues.
  ///
  /// In en, this message translates to:
  /// **'Credit dues'**
  String get creditDues;

  /// No description provided for @dues.
  ///
  /// In en, this message translates to:
  /// **'Dues'**
  String get dues;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminders;

  /// No description provided for @doctors.
  ///
  /// In en, this message translates to:
  /// **'Doctors'**
  String get doctors;

  /// No description provided for @tier.
  ///
  /// In en, this message translates to:
  /// **'Tier'**
  String get tier;

  /// No description provided for @points.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get points;

  /// No description provided for @totalSpent.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get totalSpent;

  /// No description provided for @visits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get visits;

  /// No description provided for @joined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get joined;

  /// No description provided for @searchCustomers.
  ///
  /// In en, this message translates to:
  /// **'Search customers'**
  String get searchCustomers;

  /// No description provided for @namePhoneOrEmail.
  ///
  /// In en, this message translates to:
  /// **'Name, phone or email'**
  String get namePhoneOrEmail;

  /// No description provided for @noCustomersYetAddOneHere.
  ///
  /// In en, this message translates to:
  /// **'No customers yet — add one here or while billing.'**
  String get noCustomersYetAddOneHere;

  /// No description provided for @nobodyMatches.
  ///
  /// In en, this message translates to:
  /// **'Nobody matches.'**
  String get nobodyMatches;

  /// No description provided for @customerTile.
  ///
  /// In en, this message translates to:
  /// **'{cells} · {cells2} · {cells3} pts'**
  String customerTile(Object cells, Object cells2, Object cells3);

  /// No description provided for @doubleClickACustomerToSee.
  ///
  /// In en, this message translates to:
  /// **'Double-click a customer to see their bills and bill them again.'**
  String get doubleClickACustomerToSee;

  /// No description provided for @pointsSpentOverVisitsSince.
  ///
  /// In en, this message translates to:
  /// **'{tier} · {points} points · spent {spent} over {visits} visits · since {joined}'**
  String pointsSpentOverVisitsSince(
    Object tier,
    Object points,
    Object spent,
    Object visits,
    Object joined,
  );

  /// No description provided for @bills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get bills;

  /// No description provided for @billTheseItemsAgain.
  ///
  /// In en, this message translates to:
  /// **'Bill these items again'**
  String get billTheseItemsAgain;

  /// No description provided for @editDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get editDetails;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get due;

  /// No description provided for @medicine.
  ///
  /// In en, this message translates to:
  /// **'Medicine'**
  String get medicine;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @selectAReminderFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a reminder first.'**
  String get selectAReminderFirst;

  /// No description provided for @couldNotOpenWhatsappIsIt.
  ///
  /// In en, this message translates to:
  /// **'Could not open WhatsApp. Is it installed on this device?'**
  String get couldNotOpenWhatsappIsIt;

  /// No description provided for @skipThisReminder.
  ///
  /// In en, this message translates to:
  /// **'Skip this reminder?'**
  String get skipThisReminder;

  /// No description provided for @willNotBeRemindedAbout.
  ///
  /// In en, this message translates to:
  /// **'{customerName} will not be reminded about {productName}.'**
  String willNotBeRemindedAbout(Object customerName, Object productName);

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @reminderMessages.
  ///
  /// In en, this message translates to:
  /// **'Reminder messages'**
  String get reminderMessages;

  /// No description provided for @theseWordsAreFilledIn.
  ///
  /// In en, this message translates to:
  /// **'These words are filled in: {f}'**
  String theseWordsAreFilledIn(Object f);

  /// No description provided for @messageIn.
  ///
  /// In en, this message translates to:
  /// **'Message in {name}'**
  String messageIn(Object name);

  /// No description provided for @reminderMessagesSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminder messages saved.'**
  String get reminderMessagesSaved;

  /// No description provided for @customersWhoAgreedToWhatsappReminders.
  ///
  /// In en, this message translates to:
  /// **'Customers who agreed to WhatsApp reminders and are due a refill. Send opens WhatsApp with the message ready; press Send there.'**
  String get customersWhoAgreedToWhatsappReminders;

  /// No description provided for @noRefillRemindersAreDue.
  ///
  /// In en, this message translates to:
  /// **'No refill reminders are due.'**
  String get noRefillRemindersAreDue;

  /// No description provided for @reminderTile.
  ///
  /// In en, this message translates to:
  /// **'{cells} · due {cells2}'**
  String reminderTile(Object cells, Object cells2);

  /// No description provided for @sendOnWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Send on WhatsApp'**
  String get sendOnWhatsapp;

  /// No description provided for @editMessages.
  ///
  /// In en, this message translates to:
  /// **'Edit messages'**
  String get editMessages;

  /// No description provided for @creditBills.
  ///
  /// In en, this message translates to:
  /// **'Credit bills'**
  String get creditBills;

  /// No description provided for @oldestBill.
  ///
  /// In en, this message translates to:
  /// **'Oldest bill'**
  String get oldestBill;

  /// No description provided for @owes.
  ///
  /// In en, this message translates to:
  /// **'Owes'**
  String get owes;

  /// No description provided for @selectACustomerWithDuesFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a customer with dues first.'**
  String get selectACustomerWithDuesFirst;

  /// No description provided for @receiveFrom.
  ///
  /// In en, this message translates to:
  /// **'Receive from {name}'**
  String receiveFrom(Object name);

  /// No description provided for @owesAmount.
  ///
  /// In en, this message translates to:
  /// **'Owes {owes}'**
  String owesAmount(Object owes);

  /// No description provided for @amountReceivedRequired.
  ///
  /// In en, this message translates to:
  /// **'Amount received (₹) *'**
  String get amountReceivedRequired;

  /// No description provided for @paidBy.
  ///
  /// In en, this message translates to:
  /// **'Paid by'**
  String get paidBy;

  /// No description provided for @paymentFromRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment from {name} recorded.'**
  String paymentFromRecorded(Object name);

  /// No description provided for @customersOweInTotalCreditBills.
  ///
  /// In en, this message translates to:
  /// **'Customers owe {total} in total. Credit bills are made by choosing \'Credit\' at checkout.'**
  String customersOweInTotalCreditBills(Object total);

  /// No description provided for @nobodyOwesAnything.
  ///
  /// In en, this message translates to:
  /// **'Nobody owes anything.'**
  String get nobodyOwesAnything;

  /// No description provided for @creditBillsOldest.
  ///
  /// In en, this message translates to:
  /// **'{cells} credit bills · oldest {cells2}'**
  String creditBillsOldest(Object cells, Object cells2);

  /// No description provided for @receivePayment.
  ///
  /// In en, this message translates to:
  /// **'Receive payment'**
  String get receivePayment;

  /// No description provided for @paymentsReceived.
  ///
  /// In en, this message translates to:
  /// **'Payments received'**
  String get paymentsReceived;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @mode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get mode;

  /// No description provided for @by.
  ///
  /// In en, this message translates to:
  /// **'By'**
  String get by;

  /// No description provided for @noPaymentsReceivedYet.
  ///
  /// In en, this message translates to:
  /// **'No payments received yet.'**
  String get noPaymentsReceivedYet;

  /// No description provided for @registration.
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get registration;

  /// No description provided for @value.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get value;

  /// No description provided for @noDoctorsYet.
  ///
  /// In en, this message translates to:
  /// **'No doctors yet.'**
  String get noDoctorsYet;

  /// No description provided for @doctorTile.
  ///
  /// In en, this message translates to:
  /// **'Dr {cells}'**
  String doctorTile(Object cells);

  /// No description provided for @limitsSavedFor.
  ///
  /// In en, this message translates to:
  /// **'Limits saved for {name}.'**
  String limitsSavedFor(Object name);

  /// No description provided for @composition.
  ///
  /// In en, this message translates to:
  /// **'Composition'**
  String get composition;

  /// No description provided for @addItWithInventoryEditProduct.
  ///
  /// In en, this message translates to:
  /// **'— (add it with Inventory → Edit product)'**
  String get addItWithInventoryEditProduct;

  /// No description provided for @manufacturer.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer'**
  String get manufacturer;

  /// No description provided for @brandPack.
  ///
  /// In en, this message translates to:
  /// **'Brand · pack'**
  String get brandPack;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @hsnGst.
  ///
  /// In en, this message translates to:
  /// **'HSN · GST'**
  String get hsnGst;

  /// No description provided for @priceMrp.
  ///
  /// In en, this message translates to:
  /// **'Price · MRP'**
  String get priceMrp;

  /// No description provided for @perPack.
  ///
  /// In en, this message translates to:
  /// **'{price} · {mrp} per pack'**
  String perPack(Object price, Object mrp);

  /// No description provided for @stock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get stock;

  /// No description provided for @marginOnLastPurchase.
  ///
  /// In en, this message translates to:
  /// **'Margin on last purchase'**
  String get marginOnLastPurchase;

  /// No description provided for @barcode.
  ///
  /// In en, this message translates to:
  /// **'Barcode'**
  String get barcode;

  /// No description provided for @batches.
  ///
  /// In en, this message translates to:
  /// **'Batches'**
  String get batches;

  /// No description provided for @expiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry'**
  String get expiry;

  /// No description provided for @costPack.
  ///
  /// In en, this message translates to:
  /// **'Cost/pack'**
  String get costPack;

  /// No description provided for @boughtFrom.
  ///
  /// In en, this message translates to:
  /// **'Bought from'**
  String get boughtFrom;

  /// No description provided for @purchaseHistory.
  ///
  /// In en, this message translates to:
  /// **'Purchase history'**
  String get purchaseHistory;

  /// No description provided for @notBoughtThroughPurchasesYet.
  ///
  /// In en, this message translates to:
  /// **'Not bought through Purchases yet.'**
  String get notBoughtThroughPurchasesYet;

  /// No description provided for @distributor.
  ///
  /// In en, this message translates to:
  /// **'Distributor'**
  String get distributor;

  /// No description provided for @invoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invoice;

  /// No description provided for @qtyFree.
  ///
  /// In en, this message translates to:
  /// **'Qty+free'**
  String get qtyFree;

  /// No description provided for @rate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rate;

  /// No description provided for @netPack.
  ///
  /// In en, this message translates to:
  /// **'Net/pack'**
  String get netPack;

  /// No description provided for @reorderPacks.
  ///
  /// In en, this message translates to:
  /// **'Reorder (packs)'**
  String get reorderPacks;

  /// No description provided for @minStockPacks.
  ///
  /// In en, this message translates to:
  /// **'Min stock (packs)'**
  String get minStockPacks;

  /// No description provided for @maxStockPacks.
  ///
  /// In en, this message translates to:
  /// **'Max stock (packs)'**
  String get maxStockPacks;

  /// No description provided for @maxDisc.
  ///
  /// In en, this message translates to:
  /// **'Max disc %'**
  String get maxDisc;

  /// No description provided for @saveLimits.
  ///
  /// In en, this message translates to:
  /// **'Save limits'**
  String get saveLimits;

  /// No description provided for @substitutesFor.
  ///
  /// In en, this message translates to:
  /// **'Substitutes for {name}'**
  String substitutesFor(Object name);

  /// No description provided for @noOtherMedicineInStockHas.
  ///
  /// In en, this message translates to:
  /// **'No other medicine in stock has this composition.'**
  String get noOtherMedicineInStockHas;

  /// No description provided for @pricePerUnit.
  ///
  /// In en, this message translates to:
  /// **'{unitsPerPack} / unit'**
  String pricePerUnit(Object unitsPerPack);

  /// No description provided for @tapAMedicineToAddIt.
  ///
  /// In en, this message translates to:
  /// **'Tap a medicine to add it to the bill.'**
  String get tapAMedicineToAddIt;

  /// No description provided for @invoiceCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer: {customerName}'**
  String invoiceCustomer(Object customerName);

  /// No description provided for @doctorDr.
  ///
  /// In en, this message translates to:
  /// **'Doctor: Dr {doctorName}'**
  String doctorDr(Object doctorName);

  /// No description provided for @billedBy.
  ///
  /// In en, this message translates to:
  /// **'Billed by: {name}'**
  String billedBy(Object name);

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

  /// No description provided for @cgst.
  ///
  /// In en, this message translates to:
  /// **'CGST'**
  String get cgst;

  /// No description provided for @sgst.
  ///
  /// In en, this message translates to:
  /// **'SGST'**
  String get sgst;

  /// No description provided for @igst.
  ///
  /// In en, this message translates to:
  /// **'IGST'**
  String get igst;

  /// No description provided for @pointsRedeemed.
  ///
  /// In en, this message translates to:
  /// **'Points redeemed'**
  String get pointsRedeemed;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @pointsEarned.
  ///
  /// In en, this message translates to:
  /// **'Points earned: {earned}'**
  String pointsEarned(Object earned);

  /// No description provided for @returnedOn.
  ///
  /// In en, this message translates to:
  /// **'Returned {total} on {date} ({refundMode})'**
  String returnedOn(Object total, Object date, Object refundMode);

  /// No description provided for @payTo.
  ///
  /// In en, this message translates to:
  /// **'Pay to'**
  String get payTo;

  /// No description provided for @aCIfsc.
  ///
  /// In en, this message translates to:
  /// **'A/c {accountNumber} · IFSC {ifsc}'**
  String aCIfsc(Object accountNumber, Object ifsc);

  /// No description provided for @upi.
  ///
  /// In en, this message translates to:
  /// **'UPI {upiId}'**
  String upi(Object upiId);

  /// No description provided for @invoicePrescription.
  ///
  /// In en, this message translates to:
  /// **'Prescription: {filename}'**
  String invoicePrescription(Object filename);

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @saveCopy.
  ///
  /// In en, this message translates to:
  /// **'Save copy'**
  String get saveCopy;

  /// No description provided for @savePdf.
  ///
  /// In en, this message translates to:
  /// **'Save PDF'**
  String get savePdf;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @receipt80Mm.
  ///
  /// In en, this message translates to:
  /// **'Receipt (80 mm)'**
  String get receipt80Mm;

  /// No description provided for @printA4.
  ///
  /// In en, this message translates to:
  /// **'Print A4'**
  String get printA4;

  /// No description provided for @couldNotOpenThePrescription.
  ///
  /// In en, this message translates to:
  /// **'Could not open the prescription'**
  String get couldNotOpenThePrescription;

  /// No description provided for @useSaveCopyInstead.
  ///
  /// In en, this message translates to:
  /// **'{problem} Use Save copy instead.'**
  String useSaveCopyInstead(Object problem);

  /// No description provided for @refund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get refund;

  /// No description provided for @adjustedAgainstDues.
  ///
  /// In en, this message translates to:
  /// **'Adjusted against dues:'**
  String get adjustedAgainstDues;

  /// No description provided for @returnSaved.
  ///
  /// In en, this message translates to:
  /// **'{id} saved · {verb} {total}'**
  String returnSaved(Object id, Object verb, Object total);

  /// No description provided for @enterWholeNumbersSentence.
  ///
  /// In en, this message translates to:
  /// **'Enter whole numbers.'**
  String get enterWholeNumbersSentence;

  /// No description provided for @returnItemsFrom.
  ///
  /// In en, this message translates to:
  /// **'Return items from {saleId}'**
  String returnItemsFrom(Object saleId);

  /// No description provided for @batchSoldCanReturn.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch} · sold {i} · can return {left}'**
  String batchSoldCanReturn(Object batch, Object i, Object left);

  /// No description provided for @returnWord.
  ///
  /// In en, this message translates to:
  /// **'Return'**
  String get returnWord;

  /// No description provided for @returnQuantityOf.
  ///
  /// In en, this message translates to:
  /// **'Return quantity of {name}'**
  String returnQuantityOf(Object name);

  /// No description provided for @saveReturn.
  ///
  /// In en, this message translates to:
  /// **'Save return'**
  String get saveReturn;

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

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @lowStock.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStock;

  /// No description provided for @nearExpiry.
  ///
  /// In en, this message translates to:
  /// **'Near expiry'**
  String get nearExpiry;

  /// No description provided for @expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expired;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @disabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get disabled;

  /// No description provided for @earningRule.
  ///
  /// In en, this message translates to:
  /// **'Each ₹{earnPer} spent earns {points, plural, =1{1 point} other{{points} points}}; points can pay up to {percent}% of a bill. 1 point = ₹1 when redeemed.'**
  String earningRule(Object earnPer, int points, Object percent);

  /// No description provided for @stockSummary.
  ///
  /// In en, this message translates to:
  /// **'{products, plural, =1{1 product} other{{products} products}} · {low} low stock · {batches, plural, =1{1 batch} other{{batches} batches}} near expiry'**
  String stockSummary(int products, Object low, int batches);

  /// No description provided for @productNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Product name *'**
  String get productNameRequired;

  /// No description provided for @compositionSaltStrength.
  ///
  /// In en, this message translates to:
  /// **'Composition (salt + strength)'**
  String get compositionSaltStrength;

  /// No description provided for @hsnCode.
  ///
  /// In en, this message translates to:
  /// **'HSN code'**
  String get hsnCode;

  /// No description provided for @scheduleDrugsRules.
  ///
  /// In en, this message translates to:
  /// **'Schedule (Drugs Rules)'**
  String get scheduleDrugsRules;

  /// No description provided for @tabletsPerStrip1IfNot.
  ///
  /// In en, this message translates to:
  /// **'Tablets per strip (1 if not sold loose)'**
  String get tabletsPerStrip1IfNot;

  /// No description provided for @allowLooseTabletSale.
  ///
  /// In en, this message translates to:
  /// **'Allow loose tablet sale'**
  String get allowLooseTabletSale;

  /// No description provided for @ownPriceAtThisBranch.
  ///
  /// In en, this message translates to:
  /// **'Own price at this branch'**
  String get ownPriceAtThisBranch;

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

  /// No description provided for @reorderLevelPacks.
  ///
  /// In en, this message translates to:
  /// **'Reorder level (packs)'**
  String get reorderLevelPacks;

  /// No description provided for @refillReminderAfterDaysPerPack.
  ///
  /// In en, this message translates to:
  /// **'Refill reminder after (days per pack, 0 for none)'**
  String get refillReminderAfterDaysPerPack;

  /// No description provided for @selectAProductRowFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a product row first.'**
  String get selectAProductRowFirst;

  /// No description provided for @found.
  ///
  /// In en, this message translates to:
  /// **'Found {name}.'**
  String found(Object name);

  /// No description provided for @barcodeLinkedTo.
  ///
  /// In en, this message translates to:
  /// **'Barcode {code} linked to {name}.'**
  String barcodeLinkedTo(Object code, Object name);

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get addProduct;

  /// No description provided for @newBarcodeEnterTheProductDetails.
  ///
  /// In en, this message translates to:
  /// **'New barcode — enter the product details. Batch and expiry were read from the barcode where available; change anything that is not right.'**
  String get newBarcodeEnterTheProductDetails;

  /// No description provided for @openingStockStrips.
  ///
  /// In en, this message translates to:
  /// **'Opening stock (strips)'**
  String get openingStockStrips;

  /// No description provided for @batchNoIfStock.
  ///
  /// In en, this message translates to:
  /// **'Batch no. (if stock)'**
  String get batchNoIfStock;

  /// No description provided for @expiryDateIfStock.
  ///
  /// In en, this message translates to:
  /// **'Expiry date (if stock)'**
  String get expiryDateIfStock;

  /// No description provided for @productAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added.'**
  String productAdded(Object name);

  /// No description provided for @onlyAnAdministratorCanEditProducts.
  ///
  /// In en, this message translates to:
  /// **'Only an administrator can edit products.'**
  String get onlyAnAdministratorCanEditProducts;

  /// No description provided for @editName.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String editName(Object name);

  /// No description provided for @changingTabletsPerStripConvertsThe.
  ///
  /// In en, this message translates to:
  /// **'Changing tablets per strip converts the stock on hand (e.g. 5 strips → 50 tablets). Administrators only.{centralId}'**
  String changingTabletsPerStripConvertsThe(Object centralId);

  /// No description provided for @updated.
  ///
  /// In en, this message translates to:
  /// **'{name} updated.'**
  String updated(Object name);

  /// No description provided for @batchAndExpiryWereReadFrom.
  ///
  /// In en, this message translates to:
  /// **'Batch and expiry were read from the barcode — check them against the pack and change if needed.'**
  String get batchAndExpiryWereReadFrom;

  /// No description provided for @thisBarcodeHasNoBatchExpiry.
  ///
  /// In en, this message translates to:
  /// **'This barcode has no batch/expiry; enter them from the pack.'**
  String get thisBarcodeHasNoBatchExpiry;

  /// No description provided for @updatePriceMrpIfThisStock.
  ///
  /// In en, this message translates to:
  /// **'{note}Update price/MRP if this stock is priced differently.'**
  String updatePriceMrpIfThisStock(Object note);

  /// No description provided for @receiveStock.
  ///
  /// In en, this message translates to:
  /// **'Receive stock'**
  String get receiveStock;

  /// No description provided for @receive.
  ///
  /// In en, this message translates to:
  /// **'Receive'**
  String get receive;

  /// No description provided for @product.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get product;

  /// No description provided for @batchNoRequired.
  ///
  /// In en, this message translates to:
  /// **'Batch no. *'**
  String get batchNoRequired;

  /// No description provided for @expiryDateRequired.
  ///
  /// In en, this message translates to:
  /// **'Expiry date *'**
  String get expiryDateRequired;

  /// No description provided for @quantityStripsOfRequired.
  ///
  /// In en, this message translates to:
  /// **'Quantity (strips of {perPack}) *'**
  String quantityStripsOfRequired(Object perPack);

  /// No description provided for @quantityRequired.
  ///
  /// In en, this message translates to:
  /// **'Quantity *'**
  String get quantityRequired;

  /// No description provided for @extraLooseTablets.
  ///
  /// In en, this message translates to:
  /// **'Extra loose tablets'**
  String get extraLooseTablets;

  /// No description provided for @sellingPricePerStripPack.
  ///
  /// In en, this message translates to:
  /// **'Selling price per strip/pack (₹)'**
  String get sellingPricePerStripPack;

  /// No description provided for @mrpPerStripPack.
  ///
  /// In en, this message translates to:
  /// **'MRP per strip/pack (₹)'**
  String get mrpPerStripPack;

  /// No description provided for @stockReceivedFor.
  ///
  /// In en, this message translates to:
  /// **'Stock received for {name}.'**
  String stockReceivedFor(Object name);

  /// No description provided for @labelsFor.
  ///
  /// In en, this message translates to:
  /// **'Labels for {name}'**
  String labelsFor(Object name);

  /// No description provided for @thisProductHasNoBarcodeYet.
  ///
  /// In en, this message translates to:
  /// **'This product has no barcode yet: an in-store one is given to it.'**
  String get thisProductHasNoBarcodeYet;

  /// No description provided for @print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get print;

  /// No description provided for @labelsToPrint.
  ///
  /// In en, this message translates to:
  /// **'Labels to print'**
  String get labelsToPrint;

  /// No description provided for @enterHowManyLabelsToPrint.
  ///
  /// In en, this message translates to:
  /// **'Enter how many labels to print (1 to 500).'**
  String get enterHowManyLabelsToPrint;

  /// No description provided for @printLabels.
  ///
  /// In en, this message translates to:
  /// **'Print labels'**
  String get printLabels;

  /// No description provided for @editProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get editProduct;

  /// No description provided for @batchesExpiryAndReorderLevels.
  ///
  /// In en, this message translates to:
  /// **'Batches, expiry and reorder levels'**
  String get batchesExpiryAndReorderLevels;

  /// No description provided for @scanBarcode.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get scanBarcode;

  /// No description provided for @tapTheCameraToScanA.
  ///
  /// In en, this message translates to:
  /// **'Tap the camera to scan a pack, or type its code'**
  String get tapTheCameraToScanA;

  /// No description provided for @scanAPackOrTypeIts.
  ///
  /// In en, this message translates to:
  /// **'Scan a pack, or type its code + Enter'**
  String get scanAPackOrTypeIts;

  /// No description provided for @find.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get find;

  /// No description provided for @searchProducts.
  ///
  /// In en, this message translates to:
  /// **'Search products'**
  String get searchProducts;

  /// No description provided for @nameSaltMakerHsnBarcode.
  ///
  /// In en, this message translates to:
  /// **'Name, salt, maker, HSN, barcode'**
  String get nameSaltMakerHsnBarcode;

  /// No description provided for @noProductsYetAddOneOr.
  ///
  /// In en, this message translates to:
  /// **'No products yet — add one, or receive a purchase bill.'**
  String get noProductsYetAddOneOr;

  /// No description provided for @nothingMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches.'**
  String get nothingMatches;

  /// No description provided for @eachBatchIsListedOnIts.
  ///
  /// In en, this message translates to:
  /// **'Each batch is listed on its own row; the earliest-expiry batch is billed first. Double-click a row for medicine info.'**
  String get eachBatchIsListedOnIts;

  /// No description provided for @hsn.
  ///
  /// In en, this message translates to:
  /// **'HSN'**
  String get hsn;

  /// No description provided for @gst.
  ///
  /// In en, this message translates to:
  /// **'GST'**
  String get gst;

  /// No description provided for @perStrip.
  ///
  /// In en, this message translates to:
  /// **'Per strip'**
  String get perStrip;

  /// No description provided for @reorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get reorder;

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

  /// No description provided for @noStock.
  ///
  /// In en, this message translates to:
  /// **'No stock · {price}'**
  String noStock(Object price);

  /// No description provided for @batchExpPrice.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch} · exp {expiry} · {price}'**
  String batchExpPrice(Object batch, Object expiry, Object price);

  /// No description provided for @code.
  ///
  /// In en, this message translates to:
  /// **'Code {code}'**
  String code(Object code);

  /// No description provided for @batchLower.
  ///
  /// In en, this message translates to:
  /// **'batch {batch}'**
  String batchLower(Object batch);

  /// No description provided for @expiryLower.
  ///
  /// In en, this message translates to:
  /// **'expiry {expiry}'**
  String expiryLower(Object expiry);

  /// No description provided for @barcodeNotFound.
  ///
  /// In en, this message translates to:
  /// **'Barcode not found'**
  String get barcodeNotFound;

  /// No description provided for @addAsANewProduct.
  ///
  /// In en, this message translates to:
  /// **'Add as a new product…'**
  String get addAsANewProduct;

  /// No description provided for @orThisPackIsAProduct.
  ///
  /// In en, this message translates to:
  /// **'…or this pack is a product already in the list:'**
  String get orThisPackIsAProduct;

  /// No description provided for @linkBarcode.
  ///
  /// In en, this message translates to:
  /// **'Link barcode'**
  String get linkBarcode;

  /// No description provided for @rewardRulesSaved.
  ///
  /// In en, this message translates to:
  /// **'Reward rules saved.'**
  String get rewardRulesSaved;

  /// No description provided for @newOffer.
  ///
  /// In en, this message translates to:
  /// **'New offer'**
  String get newOffer;

  /// No description provided for @createOffer.
  ///
  /// In en, this message translates to:
  /// **'Create offer'**
  String get createOffer;

  /// No description provided for @aPercentageOrARupeeAmount.
  ///
  /// In en, this message translates to:
  /// **'A percentage or a rupee amount off the whole bill, chosen at checkout until the date it ends.'**
  String get aPercentageOrARupeeAmount;

  /// No description provided for @offerNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Offer name *'**
  String get offerNameRequired;

  /// No description provided for @discountRequired.
  ///
  /// In en, this message translates to:
  /// **'Discount *'**
  String get discountRequired;

  /// No description provided for @typeWord.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get typeWord;

  /// No description provided for @percentageOff.
  ///
  /// In en, this message translates to:
  /// **'Percentage off'**
  String get percentageOff;

  /// No description provided for @fixedAmountOff.
  ///
  /// In en, this message translates to:
  /// **'Fixed amount off (₹)'**
  String get fixedAmountOff;

  /// No description provided for @validUntilRequired.
  ///
  /// In en, this message translates to:
  /// **'Valid until *'**
  String get validUntilRequired;

  /// No description provided for @offerCreated.
  ///
  /// In en, this message translates to:
  /// **'Offer {name} created.'**
  String offerCreated(Object name);

  /// No description provided for @deleteOffer.
  ///
  /// In en, this message translates to:
  /// **'Delete offer'**
  String get deleteOffer;

  /// No description provided for @deleteBillsAlreadyMadeKeepTheir.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? Bills already made keep their discount.'**
  String deleteBillsAlreadyMadeKeepTheir(Object name);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @pointsRedemptionLimitsAndDiscountOffers.
  ///
  /// In en, this message translates to:
  /// **'Points, redemption limits and discount offers'**
  String get pointsRedemptionLimitsAndDiscountOffers;

  /// No description provided for @pointsEarnedThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Points earned this month'**
  String get pointsEarnedThisMonth;

  /// No description provided for @pointsRedeemedThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Points redeemed this month'**
  String get pointsRedeemedThisMonth;

  /// No description provided for @customersWithAPurchase.
  ///
  /// In en, this message translates to:
  /// **'Customers with a purchase'**
  String get customersWithAPurchase;

  /// No description provided for @earningRedemption.
  ///
  /// In en, this message translates to:
  /// **'Earning & redemption'**
  String get earningRedemption;

  /// No description provided for @spendPerStep.
  ///
  /// In en, this message translates to:
  /// **'Spend (₹) per step'**
  String get spendPerStep;

  /// No description provided for @pointsEarnedPerStep.
  ///
  /// In en, this message translates to:
  /// **'Points earned per step'**
  String get pointsEarnedPerStep;

  /// No description provided for @maxOfBillPayableWithPoints.
  ///
  /// In en, this message translates to:
  /// **'Max % of bill payable with points'**
  String get maxOfBillPayableWithPoints;

  /// No description provided for @saveRules.
  ///
  /// In en, this message translates to:
  /// **'Save rules'**
  String get saveRules;

  /// No description provided for @birthdayBonusPoints.
  ///
  /// In en, this message translates to:
  /// **'Birthday bonus points'**
  String get birthdayBonusPoints;

  /// No description provided for @wellnessProgrammePoints.
  ///
  /// In en, this message translates to:
  /// **'Wellness programme points'**
  String get wellnessProgrammePoints;

  /// No description provided for @refillReminderBonus.
  ///
  /// In en, this message translates to:
  /// **'Refill reminder bonus'**
  String get refillReminderBonus;

  /// No description provided for @extraPointsWhenACustomerBuys.
  ///
  /// In en, this message translates to:
  /// **'{refillBonusPoints} extra points when a customer buys again after a WhatsApp reminder.'**
  String extraPointsWhenACustomerBuys(Object refillBonusPoints);

  /// No description provided for @offers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get offers;

  /// No description provided for @validUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get validUntil;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @noOffersYet.
  ///
  /// In en, this message translates to:
  /// **'No offers yet.'**
  String get noOffersYet;

  /// No description provided for @until.
  ///
  /// In en, this message translates to:
  /// **'until {cells} · {cells2}'**
  String until(Object cells, Object cells2);

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @staff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staff;

  /// No description provided for @administrator.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get administrator;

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

  /// No description provided for @newUser.
  ///
  /// In en, this message translates to:
  /// **'New user'**
  String get newUser;

  /// No description provided for @createUser.
  ///
  /// In en, this message translates to:
  /// **'Create user'**
  String get createUser;

  /// No description provided for @theUserMustChooseTheirOwn.
  ///
  /// In en, this message translates to:
  /// **'The user must choose their own password at first sign-in.'**
  String get theUserMustChooseTheirOwn;

  /// No description provided for @loginIdRequired.
  ///
  /// In en, this message translates to:
  /// **'Login ID *'**
  String get loginIdRequired;

  /// No description provided for @lettersDigitsDotDashOrUnderscore.
  ///
  /// In en, this message translates to:
  /// **'letters, digits, dot, dash or underscore'**
  String get lettersDigitsDotDashOrUnderscore;

  /// No description provided for @fullNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Full name *'**
  String get fullNameRequired;

  /// No description provided for @temporaryPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Temporary password *'**
  String get temporaryPasswordRequired;

  /// No description provided for @canNowSignInWithThe.
  ///
  /// In en, this message translates to:
  /// **'{username} can now sign in with the temporary password.'**
  String canNowSignInWithThe(Object username);

  /// No description provided for @selectAUserFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a user first.'**
  String get selectAUserFirst;

  /// No description provided for @editUser.
  ///
  /// In en, this message translates to:
  /// **'Edit {username}'**
  String editUser(Object username);

  /// No description provided for @aResetPasswordIsTemporaryThe.
  ///
  /// In en, this message translates to:
  /// **'A reset password is temporary: the user chooses their own at the next sign-in.'**
  String get aResetPasswordIsTemporaryThe;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get fullName;

  /// No description provided for @resetPasswordOptional.
  ///
  /// In en, this message translates to:
  /// **'Reset password (optional)'**
  String get resetPasswordOptional;

  /// No description provided for @userSaved.
  ///
  /// In en, this message translates to:
  /// **'{username} saved.'**
  String userSaved(Object username);

  /// No description provided for @mustChangeAtNextSignIn.
  ///
  /// In en, this message translates to:
  /// **'Must change at next sign-in'**
  String get mustChangeAtNextSignIn;

  /// No description provided for @setWord.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get setWord;

  /// No description provided for @loginIdsForStaffEverySale.
  ///
  /// In en, this message translates to:
  /// **'Login IDs for staff — every sale is stamped with the signed-in user'**
  String get loginIdsForStaffEverySale;

  /// No description provided for @editResetPassword.
  ///
  /// In en, this message translates to:
  /// **'Edit / reset password'**
  String get editResetPassword;

  /// No description provided for @userTile.
  ///
  /// In en, this message translates to:
  /// **'{cells} · {cells2} · password {toLowerCase}'**
  String userTile(Object cells, Object cells2, Object toLowerCase);

  /// No description provided for @toDispatch.
  ///
  /// In en, this message translates to:
  /// **'To dispatch'**
  String get toDispatch;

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

  /// No description provided for @toReceive.
  ///
  /// In en, this message translates to:
  /// **'To receive'**
  String get toReceive;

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

  /// No description provided for @dispatchedTo.
  ///
  /// In en, this message translates to:
  /// **'{id} dispatched to {toName}.'**
  String dispatchedTo(Object id, Object toName);

  /// No description provided for @receivedIntoStock.
  ///
  /// In en, this message translates to:
  /// **'{id} received into stock.'**
  String receivedIntoStock(Object id);

  /// No description provided for @stockMovedBetweenBranchesAsThe.
  ///
  /// In en, this message translates to:
  /// **'Stock moved between branches, as the owner asked'**
  String get stockMovedBetweenBranchesAsThe;

  /// No description provided for @incoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get incoming;

  /// No description provided for @outgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get outgoing;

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

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @noStockHasBeenSentTo.
  ///
  /// In en, this message translates to:
  /// **'No stock has been sent to this branch.'**
  String get noStockHasBeenSentTo;

  /// No description provided for @theOwnerHasNotAskedThis.
  ///
  /// In en, this message translates to:
  /// **'The owner has not asked this branch to send stock.'**
  String get theOwnerHasNotAskedThis;

  /// No description provided for @transferTile.
  ///
  /// In en, this message translates to:
  /// **'{cells} items{cells2}'**
  String transferTile(Object cells, Object cells2);

  /// No description provided for @quantitiesMustBeWholeNumbers.
  ///
  /// In en, this message translates to:
  /// **'Quantities must be whole numbers.'**
  String get quantitiesMustBeWholeNumbers;

  /// No description provided for @receivedQty.
  ///
  /// In en, this message translates to:
  /// **'received {text}'**
  String receivedQty(Object text);

  /// No description provided for @toBranch.
  ///
  /// In en, this message translates to:
  /// **'To {toName}'**
  String toBranch(Object toName);

  /// No description provided for @fromBranch.
  ///
  /// In en, this message translates to:
  /// **'From {fromName}'**
  String fromBranch(Object fromName);

  /// No description provided for @dispatch.
  ///
  /// In en, this message translates to:
  /// **'Dispatch'**
  String get dispatch;

  /// No description provided for @enterWhatYouArePackingThe.
  ///
  /// In en, this message translates to:
  /// **'Enter what you are packing. The stock leaves this branch, soonest expiry first.'**
  String get enterWhatYouArePackingThe;

  /// No description provided for @enterWhatArrivedItIsAdded.
  ///
  /// In en, this message translates to:
  /// **'Enter what arrived. It is added to this branch\'s stock as the same batches.'**
  String get enterWhatArrivedItIsAdded;

  /// No description provided for @batchExpLower.
  ///
  /// In en, this message translates to:
  /// **'batch {batch} · exp {expiry}'**
  String batchExpLower(Object batch, Object expiry);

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

  /// No description provided for @countBills.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 bill} other{{n} bills}}'**
  String countBills(int n);

  /// No description provided for @countItems.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 item} other{{n} items}}'**
  String countItems(int n);

  /// No description provided for @countLines.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 line} other{{n} lines}}'**
  String countLines(int n);

  /// No description provided for @countDistributors.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 distributor} other{{n} distributors}}'**
  String countDistributors(int n);

  /// No description provided for @countEarlierBills.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 earlier bill} other{{n} earlier bills}}'**
  String countEarlierBills(int n);

  /// No description provided for @countRows.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 row} other{{n} rows}}'**
  String countRows(int n);

  /// No description provided for @addDistributor.
  ///
  /// In en, this message translates to:
  /// **'Add distributor'**
  String get addDistributor;

  /// No description provided for @saveDistributor.
  ///
  /// In en, this message translates to:
  /// **'Save distributor'**
  String get saveDistributor;

  /// No description provided for @distributorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Distributor name *'**
  String get distributorNameRequired;

  /// No description provided for @drugLicenceValidUpTo.
  ///
  /// In en, this message translates to:
  /// **'Drug licence valid up to'**
  String get drugLicenceValidUpTo;

  /// No description provided for @openingBalanceOwed.
  ///
  /// In en, this message translates to:
  /// **'Opening balance owed (₹)'**
  String get openingBalanceOwed;

  /// No description provided for @distributorBillsReturnsAndDuesF2.
  ///
  /// In en, this message translates to:
  /// **'Distributor bills, returns and dues · F2 new bill · Ctrl+F2 bill list'**
  String get distributorBillsReturnsAndDuesF2;

  /// No description provided for @purchaseBills.
  ///
  /// In en, this message translates to:
  /// **'Purchase bills'**
  String get purchaseBills;

  /// No description provided for @returnsToDistributor.
  ///
  /// In en, this message translates to:
  /// **'Returns to distributor'**
  String get returnsToDistributor;

  /// No description provided for @distributorsDues.
  ///
  /// In en, this message translates to:
  /// **'Distributors & dues'**
  String get distributorsDues;

  /// No description provided for @returns.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get returns;

  /// No description provided for @distributors.
  ///
  /// In en, this message translates to:
  /// **'Distributors'**
  String get distributors;

  /// No description provided for @bill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get bill;

  /// No description provided for @invoiceNo.
  ///
  /// In en, this message translates to:
  /// **'Invoice no.'**
  String get invoiceNo;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @enteredBy.
  ///
  /// In en, this message translates to:
  /// **'Entered by'**
  String get enteredBy;

  /// No description provided for @selectAPurchaseBillFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a purchase bill first.'**
  String get selectAPurchaseBillFirst;

  /// No description provided for @cancelPurchase.
  ///
  /// In en, this message translates to:
  /// **'Cancel purchase'**
  String get cancelPurchase;

  /// No description provided for @cancelItsStockIsTakenBack.
  ///
  /// In en, this message translates to:
  /// **'Cancel {id}? Its stock is taken back out of inventory.'**
  String cancelItsStockIsTakenBack(Object id);

  /// No description provided for @cancelBill.
  ///
  /// In en, this message translates to:
  /// **'Cancel bill'**
  String get cancelBill;

  /// No description provided for @purchaseCancelled.
  ///
  /// In en, this message translates to:
  /// **'{id} cancelled.'**
  String purchaseCancelled(Object id);

  /// No description provided for @purchasesSummary.
  ///
  /// In en, this message translates to:
  /// **'{bill} · {total} · GST {tax}'**
  String purchasesSummary(Object bill, Object total, Object tax);

  /// No description provided for @noPurchaseBillsInThisPeriod.
  ///
  /// In en, this message translates to:
  /// **'No purchase bills in this period.'**
  String get noPurchaseBillsInThisPeriod;

  /// No description provided for @viewBill.
  ///
  /// In en, this message translates to:
  /// **'View bill'**
  String get viewBill;

  /// No description provided for @distributorInvoice.
  ///
  /// In en, this message translates to:
  /// **'{distributorName} · invoice {invoiceNo}'**
  String distributorInvoice(Object distributorName, Object invoiceNo);

  /// No description provided for @purchaseDetails.
  ///
  /// In en, this message translates to:
  /// **'{id} · {date} · {payment} · {status} · entered by {createdBy}'**
  String purchaseDetails(
    Object id,
    Object date,
    Object payment,
    Object status,
    Object createdBy,
  );

  /// No description provided for @taxable.
  ///
  /// In en, this message translates to:
  /// **'Taxable'**
  String get taxable;

  /// No description provided for @purchaseLineTile.
  ///
  /// In en, this message translates to:
  /// **'Batch {cells} · exp {cells2} · {cells3} × {cells4}'**
  String purchaseLineTile(
    Object cells,
    Object cells2,
    Object cells3,
    Object cells4,
  );

  /// No description provided for @grossLineDiscountCashDiscountTaxable.
  ///
  /// In en, this message translates to:
  /// **'Gross {gross} · line discount −{lineDiscount} · cash discount {cashDiscountPct}% −{cashDiscount} · taxable {taxable} · GST {tax}\nExtra discount −{extraDiscount} · credit note −{creditNote}'**
  String grossLineDiscountCashDiscountTaxable(
    Object gross,
    Object lineDiscount,
    Object cashDiscountPct,
    Object cashDiscount,
    Object taxable,
    Object tax,
    Object extraDiscount,
    Object creditNote,
  );

  /// No description provided for @totalAmount.
  ///
  /// In en, this message translates to:
  /// **'Total {total}'**
  String totalAmount(Object total);

  /// No description provided for @purchased.
  ///
  /// In en, this message translates to:
  /// **'Purchased'**
  String get purchased;

  /// No description provided for @outstanding.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get outstanding;

  /// No description provided for @creditNotes.
  ///
  /// In en, this message translates to:
  /// **'Credit notes'**
  String get creditNotes;

  /// No description provided for @lastBill.
  ///
  /// In en, this message translates to:
  /// **'Last bill'**
  String get lastBill;

  /// No description provided for @lastPaid.
  ///
  /// In en, this message translates to:
  /// **'Last paid'**
  String get lastPaid;

  /// No description provided for @selectADistributorFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a distributor first.'**
  String get selectADistributorFirst;

  /// No description provided for @onlyAnAdministratorCanRecordPayments.
  ///
  /// In en, this message translates to:
  /// **'Only an administrator can record payments to distributors.'**
  String get onlyAnAdministratorCanRecordPayments;

  /// No description provided for @payName.
  ///
  /// In en, this message translates to:
  /// **'Pay {name}'**
  String payName(Object name);

  /// No description provided for @outstandingAmount.
  ///
  /// In en, this message translates to:
  /// **'Outstanding {balance}'**
  String outstandingAmount(Object balance);

  /// No description provided for @amountPaidRequired.
  ///
  /// In en, this message translates to:
  /// **'Amount paid (₹) *'**
  String get amountPaidRequired;

  /// No description provided for @paymentToRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment to {name} recorded.'**
  String paymentToRecorded(Object name);

  /// No description provided for @noDistributorsYet.
  ///
  /// In en, this message translates to:
  /// **'No distributors yet.'**
  String get noDistributorsYet;

  /// No description provided for @recordPaymentMade.
  ///
  /// In en, this message translates to:
  /// **'Record payment made'**
  String get recordPaymentMade;

  /// No description provided for @paymentsMade.
  ///
  /// In en, this message translates to:
  /// **'Payments made'**
  String get paymentsMade;

  /// No description provided for @noPaymentsRecordedYet.
  ///
  /// In en, this message translates to:
  /// **'No payments recorded yet.'**
  String get noPaymentsRecordedYet;

  /// No description provided for @batchRequired.
  ///
  /// In en, this message translates to:
  /// **'Batch *'**
  String get batchRequired;

  /// No description provided for @expiryRequired.
  ///
  /// In en, this message translates to:
  /// **'Expiry *'**
  String get expiryRequired;

  /// No description provided for @qtyPacksRequired.
  ///
  /// In en, this message translates to:
  /// **'Qty (packs) *'**
  String get qtyPacksRequired;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @ratePackRequired.
  ///
  /// In en, this message translates to:
  /// **'Rate/pack ₹ *'**
  String get ratePackRequired;

  /// No description provided for @discPercent.
  ///
  /// In en, this message translates to:
  /// **'Disc %'**
  String get discPercent;

  /// No description provided for @gstPercent.
  ///
  /// In en, this message translates to:
  /// **'GST %'**
  String get gstPercent;

  /// No description provided for @mrpRupees.
  ///
  /// In en, this message translates to:
  /// **'MRP ₹'**
  String get mrpRupees;

  /// No description provided for @salePrice.
  ///
  /// In en, this message translates to:
  /// **'Sale price ₹'**
  String get salePrice;

  /// No description provided for @notMatched.
  ///
  /// In en, this message translates to:
  /// **'not matched: {name}'**
  String notMatched(Object name);

  /// No description provided for @chooseTheProductFromTheList.
  ///
  /// In en, this message translates to:
  /// **'Choose the product from the list (add new products in Inventory first).'**
  String get chooseTheProductFromTheList;

  /// No description provided for @isNotOneOfTheShop.
  ///
  /// In en, this message translates to:
  /// **'\'{name}\' is not one of the shop\'s products: pick the matching product above (or add it in Inventory), then Update line.'**
  String isNotOneOfTheShop(Object name);

  /// No description provided for @clearPurchase.
  ///
  /// In en, this message translates to:
  /// **'Clear purchase'**
  String get clearPurchase;

  /// No description provided for @removeAllLines.
  ///
  /// In en, this message translates to:
  /// **'Remove all lines?'**
  String get removeAllLines;

  /// No description provided for @fixTheLinesMarkedFirstTap.
  ///
  /// In en, this message translates to:
  /// **'Fix the lines marked ⚠ first (tap a line to change it).'**
  String get fixTheLinesMarkedFirstTap;

  /// No description provided for @savedStockUpdated.
  ///
  /// In en, this message translates to:
  /// **'{id} saved · {invoiceNo} · {total} · stock updated'**
  String savedStockUpdated(Object id, Object invoiceNo, Object total);

  /// No description provided for @distributorBillCsv.
  ///
  /// In en, this message translates to:
  /// **'Distributor bill (CSV)'**
  String get distributorBillCsv;

  /// No description provided for @distributorRequired.
  ///
  /// In en, this message translates to:
  /// **'Distributor *'**
  String get distributorRequired;

  /// No description provided for @newDistributor.
  ///
  /// In en, this message translates to:
  /// **'New distributor'**
  String get newDistributor;

  /// No description provided for @invoiceNoRequired.
  ///
  /// In en, this message translates to:
  /// **'Invoice no. *'**
  String get invoiceNoRequired;

  /// No description provided for @chooseADistributorToSeePast.
  ///
  /// In en, this message translates to:
  /// **'Choose a distributor to see past purchases and dues.'**
  String get chooseADistributorToSeePast;

  /// No description provided for @productRequired.
  ///
  /// In en, this message translates to:
  /// **'Product *'**
  String get productRequired;

  /// No description provided for @updateLine.
  ///
  /// In en, this message translates to:
  /// **'Update line'**
  String get updateLine;

  /// No description provided for @rateIsPerPackBeforeGst.
  ///
  /// In en, this message translates to:
  /// **'Rate is per pack before GST. Tap a line below to change it.'**
  String get rateIsPerPackBeforeGst;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @noLinesYetAddThemAbove.
  ///
  /// In en, this message translates to:
  /// **'No lines yet — add them above, or import the bill.'**
  String get noLinesYetAddThemAbove;

  /// No description provided for @cashDiscount.
  ///
  /// In en, this message translates to:
  /// **'Cash discount %'**
  String get cashDiscount;

  /// No description provided for @extraDiscount.
  ///
  /// In en, this message translates to:
  /// **'Extra discount ₹'**
  String get extraDiscount;

  /// No description provided for @creditNoteRupees.
  ///
  /// In en, this message translates to:
  /// **'Credit note ₹'**
  String get creditNoteRupees;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'available {creditNotes}'**
  String available(Object creditNotes);

  /// No description provided for @billTotal.
  ///
  /// In en, this message translates to:
  /// **'Bill total {total}'**
  String billTotal(Object total);

  /// No description provided for @batchExpDiscGst.
  ///
  /// In en, this message translates to:
  /// **'Batch {batch} · exp {expiry} · {qty}+{free} × ₹{rate} · disc {disc}% · GST {gst}%'**
  String batchExpDiscGst(
    Object batch,
    Object expiry,
    Object qty,
    Object free,
    Object rate,
    Object disc,
    Object gst,
  );

  /// No description provided for @removeLine.
  ///
  /// In en, this message translates to:
  /// **'Remove line'**
  String get removeLine;

  /// No description provided for @column.
  ///
  /// In en, this message translates to:
  /// **'Column {i}'**
  String column(Object i);

  /// No description provided for @matchTheBillSColumns.
  ///
  /// In en, this message translates to:
  /// **'Match the bill\'s columns'**
  String get matchTheBillSColumns;

  /// No description provided for @foundPhoebixGuessedTheColumnsFrom.
  ///
  /// In en, this message translates to:
  /// **'{row} found. Phoebix guessed the columns from their headings; change any that are wrong.'**
  String foundPhoebixGuessedTheColumnsFrom(Object row);

  /// No description provided for @notInFile.
  ///
  /// In en, this message translates to:
  /// **'(not in file)'**
  String get notInFile;

  /// No description provided for @importLines.
  ///
  /// In en, this message translates to:
  /// **'Import lines'**
  String get importLines;

  /// No description provided for @chooseAProductAndBatch.
  ///
  /// In en, this message translates to:
  /// **'Choose a product and batch.'**
  String get chooseAProductAndBatch;

  /// No description provided for @enterHowManyToReturn.
  ///
  /// In en, this message translates to:
  /// **'Enter how many to return.'**
  String get enterHowManyToReturn;

  /// No description provided for @chooseTheDistributorTheGoodsGo.
  ///
  /// In en, this message translates to:
  /// **'Choose the distributor the goods go back to.'**
  String get chooseTheDistributorTheGoodsGo;

  /// No description provided for @savedCreditNoteFromUseIt.
  ///
  /// In en, this message translates to:
  /// **'{id} saved · credit note {total} from {distributorName} — use it on their next bill.'**
  String savedCreditNoteFromUseIt(
    Object id,
    Object total,
    Object distributorName,
  );

  /// No description provided for @expiredAndExpiringWithin90Days.
  ///
  /// In en, this message translates to:
  /// **'Expired and expiring within 90 days'**
  String get expiredAndExpiringWithin90Days;

  /// No description provided for @nothingIsExpiredOrCloseTo.
  ///
  /// In en, this message translates to:
  /// **'Nothing is expired or close to expiry.'**
  String get nothingIsExpiredOrCloseTo;

  /// No description provided for @addToTheReturn.
  ///
  /// In en, this message translates to:
  /// **'Add {name} to the return'**
  String addToTheReturn(Object name);

  /// No description provided for @returnToDistributor.
  ///
  /// In en, this message translates to:
  /// **'Return to distributor'**
  String get returnToDistributor;

  /// No description provided for @reason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reason;

  /// No description provided for @anyBatch.
  ///
  /// In en, this message translates to:
  /// **'Any batch:'**
  String get anyBatch;

  /// No description provided for @exp.
  ///
  /// In en, this message translates to:
  /// **'{batch} · exp {expiry} · {stock}'**
  String exp(Object batch, Object expiry, Object stock);

  /// No description provided for @looseUnits.
  ///
  /// In en, this message translates to:
  /// **'+ loose units'**
  String get looseUnits;

  /// No description provided for @blankTheCost.
  ///
  /// In en, this message translates to:
  /// **'Blank: the cost'**
  String get blankTheCost;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @nothingInThisReturnYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this return yet.'**
  String get nothingInThisReturnYet;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @saveReturnCreditNote.
  ///
  /// In en, this message translates to:
  /// **'Save return / credit note'**
  String get saveReturnCreditNote;

  /// No description provided for @creditNote.
  ///
  /// In en, this message translates to:
  /// **'Credit note'**
  String get creditNote;

  /// No description provided for @pastReturns.
  ///
  /// In en, this message translates to:
  /// **'Past returns'**
  String get pastReturns;

  /// No description provided for @noReturnsYet.
  ///
  /// In en, this message translates to:
  /// **'No returns yet.'**
  String get noReturnsYet;

  /// No description provided for @distributorsSummary.
  ///
  /// In en, this message translates to:
  /// **'{bills} · you owe {owed} · credit notes {credit}'**
  String distributorsSummary(Object bills, Object owed, Object credit);

  /// No description provided for @lastOn.
  ///
  /// In en, this message translates to:
  /// **'last {date}'**
  String lastOn(Object date);

  /// No description provided for @creditAmount.
  ///
  /// In en, this message translates to:
  /// **'credit {amount}'**
  String creditAmount(Object amount);

  /// No description provided for @imported.
  ///
  /// In en, this message translates to:
  /// **'Imported {lines}'**
  String imported(Object lines);

  /// No description provided for @needAProductChosen.
  ///
  /// In en, this message translates to:
  /// **'{n} need a product chosen'**
  String needAProductChosen(Object n);

  /// No description provided for @distributorSummary.
  ///
  /// In en, this message translates to:
  /// **'{bills} ({amount}){last} · outstanding {balance} · credit notes {credit}{gstin}'**
  String distributorSummary(
    Object bills,
    Object amount,
    Object last,
    Object balance,
    Object credit,
    Object gstin,
  );

  /// No description provided for @purchaseTotals.
  ///
  /// In en, this message translates to:
  /// **'{lines}{toFix} · Gross {gross} · Discounts −{discounts} · Taxable {taxable} · GST {tax}\nExtra −{extra} · Credit note −{creditNote}'**
  String purchaseTotals(
    Object lines,
    Object toFix,
    Object gross,
    Object discounts,
    Object taxable,
    Object tax,
    Object extra,
    Object creditNote,
  );

  /// No description provided for @toFix.
  ///
  /// In en, this message translates to:
  /// **' (+{n} to fix)'**
  String toFix(Object n);

  /// No description provided for @savePurchase.
  ///
  /// In en, this message translates to:
  /// **'Save purchase'**
  String get savePurchase;

  /// No description provided for @ratePack.
  ///
  /// In en, this message translates to:
  /// **'Rate/pack ₹'**
  String get ratePack;

  /// No description provided for @atCost.
  ///
  /// In en, this message translates to:
  /// **'at cost'**
  String get atCost;

  /// No description provided for @ratePerPack.
  ///
  /// In en, this message translates to:
  /// **'₹{rate} per pack'**
  String ratePerPack(Object rate);

  /// No description provided for @damaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get damaged;

  /// No description provided for @wrongItem.
  ///
  /// In en, this message translates to:
  /// **'Wrong item'**
  String get wrongItem;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @salesBills.
  ///
  /// In en, this message translates to:
  /// **'Sales bills'**
  String get salesBills;

  /// No description provided for @paymentsDues.
  ///
  /// In en, this message translates to:
  /// **'Payments & dues'**
  String get paymentsDues;

  /// No description provided for @shifts.
  ///
  /// In en, this message translates to:
  /// **'Shifts'**
  String get shifts;

  /// No description provided for @h1XRegisters.
  ///
  /// In en, this message translates to:
  /// **'H1 / X registers'**
  String get h1XRegisters;

  /// No description provided for @salesReturnsStockGstPaymentsAnd.
  ///
  /// In en, this message translates to:
  /// **'Sales, returns, stock, GST, payments and shifts · Ctrl+F1 sales report'**
  String get salesReturnsStockGstPaymentsAnd;

  /// No description provided for @exportSalesCsv.
  ///
  /// In en, this message translates to:
  /// **'Export sales CSV'**
  String get exportSalesCsv;

  /// No description provided for @paymentMix.
  ///
  /// In en, this message translates to:
  /// **'Payment mix'**
  String get paymentMix;

  /// No description provided for @method.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get method;

  /// No description provided for @inventoryValueByCategory.
  ///
  /// In en, this message translates to:
  /// **'Inventory value by category'**
  String get inventoryValueByCategory;

  /// No description provided for @noStockYet.
  ///
  /// In en, this message translates to:
  /// **'No stock yet.'**
  String get noStockYet;

  /// No description provided for @netSalesAfterReturns.
  ///
  /// In en, this message translates to:
  /// **'Net sales (after returns)'**
  String get netSalesAfterReturns;

  /// No description provided for @invoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoices;

  /// No description provided for @averageBasket.
  ///
  /// In en, this message translates to:
  /// **'Average basket'**
  String get averageBasket;

  /// No description provided for @inventoryValueSalePrice.
  ///
  /// In en, this message translates to:
  /// **'Inventory value (sale price)'**
  String get inventoryValueSalePrice;

  /// No description provided for @grossProfitKnownCost.
  ///
  /// In en, this message translates to:
  /// **'Gross profit (known cost)'**
  String get grossProfitKnownCost;

  /// No description provided for @margin.
  ///
  /// In en, this message translates to:
  /// **'Margin'**
  String get margin;

  /// No description provided for @profitCountsOnlyItemsWhoseBatch.
  ///
  /// In en, this message translates to:
  /// **'Profit counts only items whose batch has a purchase rate (entered through Purchases); {unknownCostSales} of sales had no known cost.'**
  String profitCountsOnlyItemsWhoseBatch(Object unknownCostSales);

  /// No description provided for @pay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get pay;

  /// No description provided for @returned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get returned;

  /// No description provided for @soldBy.
  ///
  /// In en, this message translates to:
  /// **'Sold by'**
  String get soldBy;

  /// No description provided for @selectABillFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a bill first.'**
  String get selectABillFirst;

  /// No description provided for @noPrescriptionWasAttachedToThis.
  ///
  /// In en, this message translates to:
  /// **'No prescription was attached to this bill.'**
  String get noPrescriptionWasAttachedToThis;

  /// No description provided for @cancelTheStockGoesBackTo.
  ///
  /// In en, this message translates to:
  /// **'Cancel {id}? The stock goes back to inventory and the customer\'s points are reversed.'**
  String cancelTheStockGoesBackTo(Object id);

  /// No description provided for @saleCancelledWithNote.
  ///
  /// In en, this message translates to:
  /// **'{id} cancelled.\n\n{note}'**
  String saleCancelledWithNote(Object id, Object note);

  /// No description provided for @salesSummary.
  ///
  /// In en, this message translates to:
  /// **'{bill} · {total} · returned {returned}'**
  String salesSummary(Object bill, Object total, Object returned);

  /// No description provided for @noBillsInThisPeriod.
  ///
  /// In en, this message translates to:
  /// **'No bills in this period.'**
  String get noBillsInThisPeriod;

  /// No description provided for @returnItems.
  ///
  /// In en, this message translates to:
  /// **'Return items'**
  String get returnItems;

  /// No description provided for @repeatBill.
  ///
  /// In en, this message translates to:
  /// **'Repeat bill'**
  String get repeatBill;

  /// No description provided for @toEditABillCancelIt.
  ///
  /// In en, this message translates to:
  /// **'To edit a bill: cancel it, then Repeat bill and change it.'**
  String get toEditABillCancelIt;

  /// No description provided for @openInvoice.
  ///
  /// In en, this message translates to:
  /// **'Open invoice'**
  String get openInvoice;

  /// No description provided for @savePrescription.
  ///
  /// In en, this message translates to:
  /// **'Save prescription'**
  String get savePrescription;

  /// No description provided for @number.
  ///
  /// In en, this message translates to:
  /// **'No.'**
  String get number;

  /// No description provided for @customerDistributor.
  ///
  /// In en, this message translates to:
  /// **'Customer / distributor'**
  String get customerDistributor;

  /// No description provided for @refundReason.
  ///
  /// In en, this message translates to:
  /// **'Refund / reason'**
  String get refundReason;

  /// No description provided for @fromCustomersToDistributors.
  ///
  /// In en, this message translates to:
  /// **'From customers {toCustomers} · to distributors {toDistributors}'**
  String fromCustomersToDistributors(Object toCustomers, Object toDistributors);

  /// No description provided for @noReturnsInThisPeriod.
  ///
  /// In en, this message translates to:
  /// **'No returns in this period.'**
  String get noReturnsInThisPeriod;

  /// No description provided for @valueAtCost.
  ///
  /// In en, this message translates to:
  /// **'Value at cost'**
  String get valueAtCost;

  /// No description provided for @atPrice.
  ///
  /// In en, this message translates to:
  /// **'At price'**
  String get atPrice;

  /// No description provided for @atMrp.
  ///
  /// In en, this message translates to:
  /// **'At MRP'**
  String get atMrp;

  /// No description provided for @stockAtCost.
  ///
  /// In en, this message translates to:
  /// **'Stock at cost'**
  String get stockAtCost;

  /// No description provided for @atSellingPrice.
  ///
  /// In en, this message translates to:
  /// **'At selling price'**
  String get atSellingPrice;

  /// No description provided for @noProductsYet.
  ///
  /// In en, this message translates to:
  /// **'No products yet.'**
  String get noProductsYet;

  /// No description provided for @someBatchesHaveNoPurchaseRate.
  ///
  /// In en, this message translates to:
  /// **'* some batches have no purchase rate yet, so their cost is not counted.'**
  String get someBatchesHaveNoPurchaseRate;

  /// No description provided for @gstRate.
  ///
  /// In en, this message translates to:
  /// **'GST rate'**
  String get gstRate;

  /// No description provided for @salesTaxable.
  ///
  /// In en, this message translates to:
  /// **'Sales taxable'**
  String get salesTaxable;

  /// No description provided for @outputGst.
  ///
  /// In en, this message translates to:
  /// **'Output GST'**
  String get outputGst;

  /// No description provided for @purchasesTaxable.
  ///
  /// In en, this message translates to:
  /// **'Purchases taxable'**
  String get purchasesTaxable;

  /// No description provided for @inputGst.
  ///
  /// In en, this message translates to:
  /// **'Input GST'**
  String get inputGst;

  /// No description provided for @net.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get net;

  /// No description provided for @gstOnSalesOutput.
  ///
  /// In en, this message translates to:
  /// **'GST on sales (output)'**
  String get gstOnSalesOutput;

  /// No description provided for @gstOnPurchasesInput.
  ///
  /// In en, this message translates to:
  /// **'GST on purchases (input)'**
  String get gstOnPurchasesInput;

  /// No description provided for @netGstPayable.
  ///
  /// In en, this message translates to:
  /// **'Net GST payable'**
  String get netGstPayable;

  /// No description provided for @noTaxableSalesOrPurchasesIn.
  ///
  /// In en, this message translates to:
  /// **'No taxable sales or purchases in this period.'**
  String get noTaxableSalesOrPurchasesIn;

  /// No description provided for @gstRateTile.
  ///
  /// In en, this message translates to:
  /// **'GST {cells}'**
  String gstRateTile(Object cells);

  /// No description provided for @outputInput.
  ///
  /// In en, this message translates to:
  /// **'Output {cells} · input {cells2}'**
  String outputInput(Object cells, Object cells2);

  /// No description provided for @salesAreNetOfCustomerReturns.
  ///
  /// In en, this message translates to:
  /// **'Sales are net of customer returns; purchases net of returns to distributors. Use this as a summary for your GST return — your accountant files GSTR-1 / GSTR-3B.'**
  String get salesAreNetOfCustomerReturns;

  /// No description provided for @salesByPaymentMode.
  ///
  /// In en, this message translates to:
  /// **'Sales by payment mode'**
  String get salesByPaymentMode;

  /// No description provided for @noSalesInThisPeriod.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period.'**
  String get noSalesInThisPeriod;

  /// No description provided for @moneyReceivedAndPaid.
  ///
  /// In en, this message translates to:
  /// **'Money received and paid'**
  String get moneyReceivedAndPaid;

  /// No description provided for @fromTo.
  ///
  /// In en, this message translates to:
  /// **'From / to'**
  String get fromTo;

  /// No description provided for @noMoneyReceivedOrPaidIn.
  ///
  /// In en, this message translates to:
  /// **'No money received or paid in this period.'**
  String get noMoneyReceivedOrPaidIn;

  /// No description provided for @paidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid out'**
  String get paidOut;

  /// No description provided for @receivedFromCustomers.
  ///
  /// In en, this message translates to:
  /// **'Received from customers'**
  String get receivedFromCustomers;

  /// No description provided for @paidToDistributors.
  ///
  /// In en, this message translates to:
  /// **'Paid to distributors'**
  String get paidToDistributors;

  /// No description provided for @pharmacist.
  ///
  /// In en, this message translates to:
  /// **'Pharmacist'**
  String get pharmacist;

  /// No description provided for @opened.
  ///
  /// In en, this message translates to:
  /// **'Opened'**
  String get opened;

  /// No description provided for @closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closed;

  /// No description provided for @sales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get sales;

  /// No description provided for @cashSales.
  ///
  /// In en, this message translates to:
  /// **'Cash sales'**
  String get cashSales;

  /// No description provided for @expectedCash.
  ///
  /// In en, this message translates to:
  /// **'Expected cash'**
  String get expectedCash;

  /// No description provided for @counted.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get counted;

  /// No description provided for @difference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get difference;

  /// No description provided for @eachPharmacistOpensAShiftWith.
  ///
  /// In en, this message translates to:
  /// **'Each pharmacist opens a shift with the cash in the drawer and closes it with a count (menu → Start shift). Administrators see every shift.'**
  String get eachPharmacistOpensAShiftWith;

  /// No description provided for @noShiftsYet.
  ///
  /// In en, this message translates to:
  /// **'No shifts yet.'**
  String get noShiftsYet;

  /// No description provided for @expectedCounted.
  ///
  /// In en, this message translates to:
  /// **'{bill} · expected {cells} · counted {cells2}'**
  String expectedCounted(Object bill, Object cells, Object cells2);

  /// No description provided for @patient.
  ///
  /// In en, this message translates to:
  /// **'Patient'**
  String get patient;

  /// No description provided for @patientAddress.
  ///
  /// In en, this message translates to:
  /// **'Patient address'**
  String get patientAddress;

  /// No description provided for @prescriber.
  ///
  /// In en, this message translates to:
  /// **'Prescriber'**
  String get prescriber;

  /// No description provided for @regNo.
  ///
  /// In en, this message translates to:
  /// **'Reg. no.'**
  String get regNo;

  /// No description provided for @prescriberAddress.
  ///
  /// In en, this message translates to:
  /// **'Prescriber address'**
  String get prescriberAddress;

  /// No description provided for @qty.
  ///
  /// In en, this message translates to:
  /// **'Qty'**
  String get qty;

  /// No description provided for @invoiceCancelled.
  ///
  /// In en, this message translates to:
  /// **'{invoice} (cancelled)'**
  String invoiceCancelled(Object invoice);

  /// No description provided for @scheduleH1.
  ///
  /// In en, this message translates to:
  /// **'Schedule H1'**
  String get scheduleH1;

  /// No description provided for @scheduleX.
  ///
  /// In en, this message translates to:
  /// **'Schedule X'**
  String get scheduleX;

  /// No description provided for @eachSaleOfAScheduleH1.
  ///
  /// In en, this message translates to:
  /// **'Each sale of a Schedule H1 or X medicine, with the patient and prescriber as the bill recorded them. Keep the register for three years from the last entry.'**
  String get eachSaleOfAScheduleH1;

  /// No description provided for @registerTile.
  ///
  /// In en, this message translates to:
  /// **'{cells} · {cells2} · {cells3} · Dr {cells4}'**
  String registerTile(
    Object cells,
    Object cells2,
    Object cells3,
    Object cells4,
  );

  /// No description provided for @low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get low;

  /// No description provided for @outOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get outOfStock;

  /// No description provided for @noScheduleMedicinesSoldInThis.
  ///
  /// In en, this message translates to:
  /// **'No Schedule {schedule} medicines sold in this period.'**
  String noScheduleMedicinesSoldInThis(Object schedule);

  /// No description provided for @storeName.
  ///
  /// In en, this message translates to:
  /// **'Store name'**
  String get storeName;

  /// No description provided for @branch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get branch;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @pinCode.
  ///
  /// In en, this message translates to:
  /// **'PIN code'**
  String get pinCode;

  /// No description provided for @invoicePrefix.
  ///
  /// In en, this message translates to:
  /// **'Invoice prefix'**
  String get invoicePrefix;

  /// No description provided for @registeredPharmacist.
  ///
  /// In en, this message translates to:
  /// **'Registered pharmacist'**
  String get registeredPharmacist;

  /// No description provided for @pharmacyCouncilRegNo.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy Council reg. no.'**
  String get pharmacyCouncilRegNo;

  /// No description provided for @accountHolder.
  ///
  /// In en, this message translates to:
  /// **'Account holder'**
  String get accountHolder;

  /// No description provided for @bankName.
  ///
  /// In en, this message translates to:
  /// **'Bank name'**
  String get bankName;

  /// No description provided for @accountNumber.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get accountNumber;

  /// No description provided for @ifsc.
  ///
  /// In en, this message translates to:
  /// **'IFSC'**
  String get ifsc;

  /// No description provided for @upiId.
  ///
  /// In en, this message translates to:
  /// **'UPI ID'**
  String get upiId;

  /// No description provided for @businessNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Business name *'**
  String get businessNameRequired;

  /// No description provided for @asRegisteredForExampleSriLakshmi.
  ///
  /// In en, this message translates to:
  /// **'As registered, for example Sri Lakshmi Medicals'**
  String get asRegisteredForExampleSriLakshmi;

  /// No description provided for @ownerNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Owner name *'**
  String get ownerNameRequired;

  /// No description provided for @mobileRequired.
  ///
  /// In en, this message translates to:
  /// **'Mobile *'**
  String get mobileRequired;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email *'**
  String get emailRequired;

  /// No description provided for @yourLicenceKeyIsSentHere.
  ///
  /// In en, this message translates to:
  /// **'Your licence key is sent here'**
  String get yourLicenceKeyIsSentHere;

  /// No description provided for @pan.
  ///
  /// In en, this message translates to:
  /// **'PAN'**
  String get pan;

  /// No description provided for @storeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Store name *'**
  String get storeNameRequired;

  /// No description provided for @printedOnBills.
  ///
  /// In en, this message translates to:
  /// **'Printed on bills'**
  String get printedOnBills;

  /// No description provided for @addressRequired.
  ///
  /// In en, this message translates to:
  /// **'Address *'**
  String get addressRequired;

  /// No description provided for @cityRequired.
  ///
  /// In en, this message translates to:
  /// **'City *'**
  String get cityRequired;

  /// No description provided for @stateRequired.
  ///
  /// In en, this message translates to:
  /// **'State *'**
  String get stateRequired;

  /// No description provided for @pinCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'PIN code *'**
  String get pinCodeRequired;

  /// No description provided for @storePhone.
  ///
  /// In en, this message translates to:
  /// **'Store phone'**
  String get storePhone;

  /// No description provided for @drugLicenceNoForm20Required.
  ///
  /// In en, this message translates to:
  /// **'Drug licence no. (Form 20) *'**
  String get drugLicenceNoForm20Required;

  /// No description provided for @yyyyMmDdAsOnThe.
  ///
  /// In en, this message translates to:
  /// **'YYYY-MM-DD, as on the licence'**
  String get yyyyMmDdAsOnThe;

  /// No description provided for @forCustomersToPayByUpi.
  ///
  /// In en, this message translates to:
  /// **'For customers to pay by UPI, for example store@okbank'**
  String get forCustomersToPayByUpi;

  /// No description provided for @business.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get business;

  /// No description provided for @store.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get store;

  /// No description provided for @bankAccount.
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get bankAccount;

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get removed;

  /// No description provided for @licencesAndPharmacistSaved.
  ///
  /// In en, this message translates to:
  /// **'Licences and pharmacist saved.'**
  String get licencesAndPharmacistSaved;

  /// No description provided for @storeProfileSaved.
  ///
  /// In en, this message translates to:
  /// **'Store profile saved.'**
  String get storeProfileSaved;

  /// No description provided for @bankDetailsSaved.
  ///
  /// In en, this message translates to:
  /// **'Bank details saved.'**
  String get bankDetailsSaved;

  /// No description provided for @phonesAndTabletsCanConnectNow.
  ///
  /// In en, this message translates to:
  /// **'Phones and tablets can connect now.'**
  String get phonesAndTabletsCanConnectNow;

  /// No description provided for @phonesTabletsSettingSaved.
  ///
  /// In en, this message translates to:
  /// **'Phones & tablets setting saved.'**
  String get phonesTabletsSettingSaved;

  /// No description provided for @isPairedSignInOnIt.
  ///
  /// In en, this message translates to:
  /// **'{paired} is paired. Sign in on it to start billing.'**
  String isPairedSignInOnIt(Object paired);

  /// No description provided for @readyForPhonesAtIfWindows.
  ///
  /// In en, this message translates to:
  /// **'Ready for phones at {address}:{port}. If Windows asks, allow Phoebix on private networks.'**
  String readyForPhonesAtIfWindows(Object address, Object port);

  /// No description provided for @offPhonesAndTabletsCannotConnect.
  ///
  /// In en, this message translates to:
  /// **'Off. Phones and tablets cannot connect.'**
  String get offPhonesAndTabletsCannotConnect;

  /// No description provided for @removeDevice.
  ///
  /// In en, this message translates to:
  /// **'Remove device'**
  String get removeDevice;

  /// No description provided for @removeThisDeviceItStopsWorking.
  ///
  /// In en, this message translates to:
  /// **'Remove this device? It stops working at once and must be paired again to use Phoebix.'**
  String get removeThisDeviceItStopsWorking;

  /// No description provided for @deviceRemoved.
  ///
  /// In en, this message translates to:
  /// **'Device removed.'**
  String get deviceRemoved;

  /// No description provided for @storeProfileAndBankAccountFor.
  ///
  /// In en, this message translates to:
  /// **'Store profile and bank account for payments · administrators only'**
  String get storeProfileAndBankAccountFor;

  /// No description provided for @storeBankBackupsLicenceOnlinePayments.
  ///
  /// In en, this message translates to:
  /// **'Store, bank, backups, licence, online payments and phones & tablets · administrators only'**
  String get storeBankBackupsLicenceOnlinePayments;

  /// No description provided for @storeProfile.
  ///
  /// In en, this message translates to:
  /// **'Store profile'**
  String get storeProfile;

  /// No description provided for @printedAtTheTopOfEvery.
  ///
  /// In en, this message translates to:
  /// **'Printed at the top of every invoice. Bills are a TAX INVOICE once the GSTIN is set.'**
  String get printedAtTheTopOfEvery;

  /// No description provided for @saveStoreProfile.
  ///
  /// In en, this message translates to:
  /// **'Save store profile'**
  String get saveStoreProfile;

  /// No description provided for @drugLicencesPharmacist.
  ///
  /// In en, this message translates to:
  /// **'Drug licences & pharmacist'**
  String get drugLicencesPharmacist;

  /// No description provided for @theLicencesTheStateDrugsControl.
  ///
  /// In en, this message translates to:
  /// **'The licences the State Drugs Control Administration issued to this shop, printed on every invoice. Fill in only the forms you hold. Phoebix warns 60 days before one lapses.'**
  String get theLicencesTheStateDrugsControl;

  /// No description provided for @licenceForm.
  ///
  /// In en, this message translates to:
  /// **'Form {form} · {form2}'**
  String licenceForm(Object form, Object form2);

  /// No description provided for @formLicenceNo.
  ///
  /// In en, this message translates to:
  /// **'Form {form} licence no.'**
  String formLicenceNo(Object form);

  /// No description provided for @validUpTo.
  ///
  /// In en, this message translates to:
  /// **'Valid up to'**
  String get validUpTo;

  /// No description provided for @refuseScheduleHWithoutADoctor.
  ///
  /// In en, this message translates to:
  /// **'Refuse Schedule H without a doctor or prescription'**
  String get refuseScheduleHWithoutADoctor;

  /// No description provided for @offTheCounterIsWarnedAnd.
  ///
  /// In en, this message translates to:
  /// **'Off: the counter is warned and can still bill. Schedule H1 and X are always checked.'**
  String get offTheCounterIsWarnedAnd;

  /// No description provided for @saveLicences.
  ///
  /// In en, this message translates to:
  /// **'Save licences'**
  String get saveLicences;

  /// No description provided for @bankDetailsForPayments.
  ///
  /// In en, this message translates to:
  /// **'Bank details for payments'**
  String get bankDetailsForPayments;

  /// No description provided for @shownOnInvoicesAsPayTo.
  ///
  /// In en, this message translates to:
  /// **'Shown on invoices as \'Pay to\'. Leave all blank to show none.'**
  String get shownOnInvoicesAsPayTo;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get accountType;

  /// No description provided for @saveBankDetails.
  ///
  /// In en, this message translates to:
  /// **'Save bank details'**
  String get saveBankDetails;

  /// No description provided for @phonesTablets.
  ///
  /// In en, this message translates to:
  /// **'Phones & tablets'**
  String get phonesTablets;

  /// No description provided for @letThePhoebixAndroidAppWork.
  ///
  /// In en, this message translates to:
  /// **'Let the Phoebix Android app work on this shop\'s data over the shop Wi-Fi. This PC stays the master copy: bills made on a phone appear here at once. Keep Phoebix open on this PC while phones are in use.'**
  String get letThePhoebixAndroidAppWork;

  /// No description provided for @allowPhonesAndTablets.
  ///
  /// In en, this message translates to:
  /// **'Allow phones and tablets'**
  String get allowPhonesAndTablets;

  /// No description provided for @port.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get port;

  /// No description provided for @device.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get device;

  /// No description provided for @paired.
  ///
  /// In en, this message translates to:
  /// **'Paired'**
  String get paired;

  /// No description provided for @lastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used'**
  String get lastUsed;

  /// No description provided for @noPhonesOrTabletsPairedYet.
  ///
  /// In en, this message translates to:
  /// **'No phones or tablets paired yet.'**
  String get noPhonesOrTabletsPairedYet;

  /// No description provided for @pairedLastUsed.
  ///
  /// In en, this message translates to:
  /// **'paired {cells} · last used {cells2}'**
  String pairedLastUsed(Object cells, Object cells2);

  /// No description provided for @turnOnAllowPhonesAndTablets.
  ///
  /// In en, this message translates to:
  /// **'Turn on \'Allow phones and tablets\' and Save first.'**
  String get turnOnAllowPhonesAndTablets;

  /// No description provided for @pairAPhoneOrTablet.
  ///
  /// In en, this message translates to:
  /// **'Pair a phone or tablet…'**
  String get pairAPhoneOrTablet;

  /// No description provided for @pairAPhoneOrTabletTitle.
  ///
  /// In en, this message translates to:
  /// **'Pair a phone or tablet'**
  String get pairAPhoneOrTabletTitle;

  /// No description provided for @n1ConnectThePhoneToThis.
  ///
  /// In en, this message translates to:
  /// **'1. Connect the phone to this shop\'s Wi-Fi.\n2. Open the Phoebix app and tap \'Scan the PC\'s code\'.\n3. Point the camera at this code.'**
  String get n1ConnectThePhoneToThis;

  /// No description provided for @noCameraCopyThisTextInto.
  ///
  /// In en, this message translates to:
  /// **'No camera? Copy this text into the app instead:'**
  String get noCameraCopyThisTextInto;

  /// No description provided for @theCodeWorksOnceUntil.
  ///
  /// In en, this message translates to:
  /// **'The code works once, until {expires}.'**
  String theCodeWorksOnceUntil(Object expires);

  /// No description provided for @registerYourPharmacy.
  ///
  /// In en, this message translates to:
  /// **'Register your pharmacy'**
  String get registerYourPharmacy;

  /// No description provided for @registrationStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {stepCount}: {step2}'**
  String registrationStep(Object step, Object stepCount, Object step2);

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @sendAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Send and continue'**
  String get sendAndContinue;

  /// No description provided for @tellUsWhoOwnsThePharmacy.
  ///
  /// In en, this message translates to:
  /// **'Tell us who owns the pharmacy. We use these details to issue your licence key.'**
  String get tellUsWhoOwnsThePharmacy;

  /// No description provided for @businessType.
  ///
  /// In en, this message translates to:
  /// **'Business type'**
  String get businessType;

  /// No description provided for @optionalTheAccountPrintedOnBills.
  ///
  /// In en, this message translates to:
  /// **'Optional. The account printed on bills as \"Pay to\". You can add or change it later in Settings.'**
  String get optionalTheAccountPrintedOnBills;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @editSection.
  ///
  /// In en, this message translates to:
  /// **'Edit {title}'**
  String editSection(Object title);

  /// No description provided for @notGiven.
  ///
  /// In en, this message translates to:
  /// **'Not given'**
  String get notGiven;

  /// No description provided for @sendAndContinueEmailsTheseDetails.
  ///
  /// In en, this message translates to:
  /// **'\"Send and continue\" emails these details to {to} to request your licence key, then opens licence activation. Bank details stay on this computer and are not emailed.'**
  String sendAndContinueEmailsTheseDetails(Object to);

  /// No description provided for @registrationSavedEmailNotSent.
  ///
  /// In en, this message translates to:
  /// **'Registration saved, email not sent'**
  String get registrationSavedEmailNotSent;

  /// No description provided for @theRegistrationEmailCouldNotBe.
  ///
  /// In en, this message translates to:
  /// **'The registration email could not be sent.'**
  String get theRegistrationEmailCouldNotBe;

  /// No description provided for @yourDetailsAreSavedOnThis.
  ///
  /// In en, this message translates to:
  /// **'Your details are saved on this computer. You can also copy them and email them to {to} yourself.'**
  String yourDetailsAreSavedOnThis(Object to);

  /// No description provided for @continueToActivation.
  ///
  /// In en, this message translates to:
  /// **'Continue to activation'**
  String get continueToActivation;

  /// No description provided for @registrationDetailsCopiedPasteThemInto.
  ///
  /// In en, this message translates to:
  /// **'Registration details copied. Paste them into an email.'**
  String get registrationDetailsCopiedPasteThemInto;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved.'**
  String get backupSaved;

  /// No description provided for @backupSavedAndCopiedToThe.
  ///
  /// In en, this message translates to:
  /// **'Backup saved (and copied to the cloud folder).'**
  String get backupSavedAndCopiedToThe;

  /// No description provided for @licensed.
  ///
  /// In en, this message translates to:
  /// **'Licensed'**
  String get licensed;

  /// No description provided for @licenceValidUntilWorksOfflineUntil.
  ///
  /// In en, this message translates to:
  /// **'Licence valid until {until} · works offline until {offline} · last online check {checked}'**
  String licenceValidUntilWorksOfflineUntil(
    Object until,
    Object offline,
    Object checked,
  );

  /// No description provided for @noExpiry.
  ///
  /// In en, this message translates to:
  /// **'no expiry'**
  String get noExpiry;

  /// No description provided for @lastSentSummary.
  ///
  /// In en, this message translates to:
  /// **'Last sent {when} · {waiting} · {server}'**
  String lastSentSummary(Object when, Object waiting, Object server);

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'never'**
  String get never;

  /// No description provided for @nothingWaiting.
  ///
  /// In en, this message translates to:
  /// **'nothing waiting'**
  String get nothingWaiting;

  /// No description provided for @changesWaiting.
  ///
  /// In en, this message translates to:
  /// **'{n} changes waiting'**
  String changesWaiting(Object n);

  /// No description provided for @onTheNewSalePageOffers.
  ///
  /// In en, this message translates to:
  /// **'On: the New Sale page offers UPI and card payments through PhonePe ({mode}).'**
  String onTheNewSalePageOffers(Object mode);

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'live'**
  String get live;

  /// No description provided for @testMode.
  ///
  /// In en, this message translates to:
  /// **'test mode'**
  String get testMode;

  /// No description provided for @backupSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup settings saved.'**
  String get backupSettingsSaved;

  /// No description provided for @backupSavedOnThisPcOnly.
  ///
  /// In en, this message translates to:
  /// **'Backup saved on this PC only'**
  String get backupSavedOnThisPcOnly;

  /// No description provided for @savedTheCopyToTheCloud.
  ///
  /// In en, this message translates to:
  /// **'Saved: {file}\n\nThe copy to the cloud folder failed: {cloudError}'**
  String savedTheCopyToTheCloud(Object file, Object cloudError);

  /// No description provided for @noBackupsHaveBeenSavedYet.
  ///
  /// In en, this message translates to:
  /// **'No backups have been saved yet.'**
  String get noBackupsHaveBeenSavedYet;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restoreBackup;

  /// No description provided for @replaceAllCurrentDataWithThis.
  ///
  /// In en, this message translates to:
  /// **'Replace ALL current data with this backup?\n\n{r}\n\nA safety backup of the current data is taken first. Everyone, phones included, signs in again afterwards.'**
  String replaceAllCurrentDataWithThis(Object r);

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupRestored;

  /// No description provided for @theDataIsNowAsIt.
  ///
  /// In en, this message translates to:
  /// **'The data is now as it was in the backup. Sign in again to continue.\n\nSafety backup of the data before the restore:\n{safetyBackup}'**
  String theDataIsNowAsIt(Object safetyBackup);

  /// No description provided for @noBackupHasBeenTakenYet.
  ///
  /// In en, this message translates to:
  /// **'No backup has been taken yet.'**
  String get noBackupHasBeenTakenYet;

  /// No description provided for @lastBackup.
  ///
  /// In en, this message translates to:
  /// **'Last backup {lastOk} · {lastStatus}'**
  String lastBackup(Object lastOk, Object lastStatus);

  /// No description provided for @browse.
  ///
  /// In en, this message translates to:
  /// **'Browse…'**
  String get browse;

  /// No description provided for @backups.
  ///
  /// In en, this message translates to:
  /// **'Backups'**
  String get backups;

  /// No description provided for @phoebixSavesACopyOfAll.
  ///
  /// In en, this message translates to:
  /// **'Phoebix saves a copy of all data every day and when it closes. A cloud folder (Google Drive or OneDrive for desktop) keeps a copy away from this PC too.'**
  String get phoebixSavesACopyOfAll;

  /// No description provided for @backupFolder.
  ///
  /// In en, this message translates to:
  /// **'Backup folder'**
  String get backupFolder;

  /// No description provided for @chooseTheBackupFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose the backup folder'**
  String get chooseTheBackupFolder;

  /// No description provided for @cloudFolderOptional.
  ///
  /// In en, this message translates to:
  /// **'Cloud folder (optional)'**
  String get cloudFolderOptional;

  /// No description provided for @eGAFolderInsideGoogle.
  ///
  /// In en, this message translates to:
  /// **'e.g. a folder inside Google Drive or OneDrive'**
  String get eGAFolderInsideGoogle;

  /// No description provided for @chooseACloudSyncedFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose a cloud-synced folder'**
  String get chooseACloudSyncedFolder;

  /// No description provided for @use.
  ///
  /// In en, this message translates to:
  /// **'Use {s}'**
  String use(Object s);

  /// No description provided for @backupsToKeep.
  ///
  /// In en, this message translates to:
  /// **'Backups to keep'**
  String get backupsToKeep;

  /// No description provided for @backUpAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Back up automatically'**
  String get backUpAutomatically;

  /// No description provided for @onceADayAndWhenPhoebix.
  ///
  /// In en, this message translates to:
  /// **'Once a day, and when Phoebix closes'**
  String get onceADayAndWhenPhoebix;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @restoreABackup.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup…'**
  String get restoreABackup;

  /// No description provided for @openBackupFolder.
  ///
  /// In en, this message translates to:
  /// **'Open backup folder'**
  String get openBackupFolder;

  /// No description provided for @saveBackupSettings.
  ///
  /// In en, this message translates to:
  /// **'Save backup settings'**
  String get saveBackupSettings;

  /// No description provided for @working.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get working;

  /// No description provided for @backUpNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backUpNow;

  /// No description provided for @chooseAPhoebixBackup.
  ///
  /// In en, this message translates to:
  /// **'Choose a Phoebix backup'**
  String get chooseAPhoebixBackup;

  /// No description provided for @restoreABackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get restoreABackupTitle;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @where.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get where;

  /// No description provided for @savedAt.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get savedAt;

  /// No description provided for @size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get size;

  /// No description provided for @noBackupsFoundInTheBackup.
  ///
  /// In en, this message translates to:
  /// **'No backups found in the backup folders.'**
  String get noBackupsFoundInTheBackup;

  /// No description provided for @chooseAnotherFile.
  ///
  /// In en, this message translates to:
  /// **'Choose another file…'**
  String get chooseAnotherFile;

  /// No description provided for @licenceCheckedOnline.
  ///
  /// In en, this message translates to:
  /// **'Licence checked online.'**
  String get licenceCheckedOnline;

  /// No description provided for @couldNotReachTheLicenceServer.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the licence server; using the saved licence.'**
  String get couldNotReachTheLicenceServer;

  /// No description provided for @deactivateThisComputer.
  ///
  /// In en, this message translates to:
  /// **'Deactivate this computer'**
  String get deactivateThisComputer;

  /// No description provided for @releaseThisComputerSLicenceSo.
  ///
  /// In en, this message translates to:
  /// **'Release this computer\'s licence so it can be activated on another computer?\n\nPhoebix will ask for the licence key the next time it is used here. Needs internet.'**
  String get releaseThisComputerSLicenceSo;

  /// No description provided for @deactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get deactivate;

  /// No description provided for @licenceKeyComputerId.
  ///
  /// In en, this message translates to:
  /// **'Licence key {keyHint} · computer ID {fingerprint}'**
  String licenceKeyComputerId(Object keyHint, Object fingerprint);

  /// No description provided for @licence.
  ///
  /// In en, this message translates to:
  /// **'Licence'**
  String get licence;

  /// No description provided for @deactivateThisComputerButton.
  ///
  /// In en, this message translates to:
  /// **'Deactivate this computer…'**
  String get deactivateThisComputerButton;

  /// No description provided for @checking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checking;

  /// No description provided for @checkLicenceNow.
  ///
  /// In en, this message translates to:
  /// **'Check licence now'**
  String get checkLicenceNow;

  /// No description provided for @disconnectFromTheHeadOffice.
  ///
  /// In en, this message translates to:
  /// **'Disconnect from the head office'**
  String get disconnectFromTheHeadOffice;

  /// No description provided for @stopSendingThisBranchSBills.
  ///
  /// In en, this message translates to:
  /// **'Stop sending this branch\'s bills, stock and accounts to the head office?\n\nNothing is deleted here. To connect again you need a new enrolment code.'**
  String get stopSendingThisBranchSBills;

  /// No description provided for @disconnectedFromTheHeadOffice.
  ///
  /// In en, this message translates to:
  /// **'Disconnected from the head office.'**
  String get disconnectedFromTheHeadOffice;

  /// No description provided for @forAPharmacyWithSeveralBranches.
  ///
  /// In en, this message translates to:
  /// **'For a pharmacy with several branches: this computer sends its bills, stock and accounts to the head office, where the owner sees every branch together. Billing never waits for it, and works offline as before.'**
  String get forAPharmacyWithSeveralBranches;

  /// No description provided for @headOfficeAddress.
  ///
  /// In en, this message translates to:
  /// **'Head-office address'**
  String get headOfficeAddress;

  /// No description provided for @enrolmentCode.
  ///
  /// In en, this message translates to:
  /// **'Enrolment code'**
  String get enrolmentCode;

  /// No description provided for @connectedToTheHeadOffice.
  ///
  /// In en, this message translates to:
  /// **'Connected to the head office.'**
  String get connectedToTheHeadOffice;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connecting;

  /// No description provided for @connectedToAs.
  ///
  /// In en, this message translates to:
  /// **'✔ Connected to {orgName} as {branchName}'**
  String connectedToAs(Object orgName, Object branchName);

  /// No description provided for @disconnectButton.
  ///
  /// In en, this message translates to:
  /// **'Disconnect…'**
  String get disconnectButton;

  /// No description provided for @sentToTheHeadOffice.
  ///
  /// In en, this message translates to:
  /// **'Sent to the head office.'**
  String get sentToTheHeadOffice;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @headOffice.
  ///
  /// In en, this message translates to:
  /// **'Head office'**
  String get headOffice;

  /// No description provided for @phonepeSettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'PhonePe settings saved.'**
  String get phonepeSettingsSaved;

  /// No description provided for @onlinePaymentsPhonepe.
  ///
  /// In en, this message translates to:
  /// **'Online payments (PhonePe)'**
  String get onlinePaymentsPhonepe;

  /// No description provided for @upiAndCardPaymentsAtThe.
  ///
  /// In en, this message translates to:
  /// **'UPI and card payments at the counter through PhonePe. Enter the keys from the PhonePe business dashboard (Developer settings). Use Test until a payment has gone through.'**
  String get upiAndCardPaymentsAtThe;

  /// No description provided for @testSandbox.
  ///
  /// In en, this message translates to:
  /// **'Test (sandbox)'**
  String get testSandbox;

  /// No description provided for @liveProduction.
  ///
  /// In en, this message translates to:
  /// **'Live (production)'**
  String get liveProduction;

  /// No description provided for @clientId.
  ///
  /// In en, this message translates to:
  /// **'Client ID'**
  String get clientId;

  /// No description provided for @clientVersion.
  ///
  /// In en, this message translates to:
  /// **'Client version'**
  String get clientVersion;

  /// No description provided for @clientSecret.
  ///
  /// In en, this message translates to:
  /// **'Client secret'**
  String get clientSecret;

  /// No description provided for @savedTypeToReplace.
  ///
  /// In en, this message translates to:
  /// **'Saved · type to replace'**
  String get savedTypeToReplace;

  /// No description provided for @offEnterAllThreeKeysTo.
  ///
  /// In en, this message translates to:
  /// **'Off: enter all three keys to take UPI and card payments through PhonePe.'**
  String get offEnterAllThreeKeysTo;

  /// No description provided for @savePhonepeSettings.
  ///
  /// In en, this message translates to:
  /// **'Save PhonePe settings'**
  String get savePhonepeSettings;

  /// No description provided for @batchLine.
  ///
  /// In en, this message translates to:
  /// **'{qty} × {price} · batch {batch} · exp {expiry} · GST {gst}%'**
  String batchLine(
    Object qty,
    Object price,
    Object batch,
    Object expiry,
    Object gst,
  );

  /// No description provided for @discSuffix.
  ///
  /// In en, this message translates to:
  /// **' · disc {disc}'**
  String discSuffix(Object disc);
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
