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

  /// No description provided for @finishOrDismissThePhonepePayment.
  ///
  /// In en, this message translates to:
  /// **'Finish or dismiss the PhonePe payment before opening another bill.'**
  String get finishOrDismissThePhonepePayment;

  /// No description provided for @finishOrDismissThePhonepePayment2.
  ///
  /// In en, this message translates to:
  /// **'Finish or dismiss the PhonePe payment before switching bills.'**
  String get finishOrDismissThePhonepePayment2;

  /// No description provided for @finishOrDismissThePhonepePayment3.
  ///
  /// In en, this message translates to:
  /// **'Finish or dismiss the PhonePe payment first.'**
  String get finishOrDismissThePhonepePayment3;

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

  /// No description provided for @bill.
  ///
  /// In en, this message translates to:
  /// **'Bill · {total}'**
  String bill(Object total);

  /// No description provided for @bill2.
  ///
  /// In en, this message translates to:
  /// **'Bill {number}{cart}'**
  String bill2(Object number, Object cart);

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

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal  {subtotal}'**
  String subtotal(Object subtotal);

  /// No description provided for @billDiscount2.
  ///
  /// In en, this message translates to:
  /// **'Bill discount  −{discount}'**
  String billDiscount2(Object discount);

  /// No description provided for @gst.
  ///
  /// In en, this message translates to:
  /// **'GST  {tax}'**
  String gst(Object tax);

  /// No description provided for @points.
  ///
  /// In en, this message translates to:
  /// **'Points  −{redeem}'**
  String points(Object redeem);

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

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add {name}'**
  String add(Object name);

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

  /// No description provided for @perStrip.
  ///
  /// In en, this message translates to:
  /// **'× {strip} per strip'**
  String perStrip(Object strip);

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
