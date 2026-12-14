// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class LEn extends L {
  LEn([String locale = 'en']) : super(locale);

  @override
  String get languageName => 'English';

  @override
  String get switchLanguage => 'తెలుగు';

  @override
  String get signOut => 'Sign out';

  @override
  String get startShift => 'Start shift';

  @override
  String get endShift => 'End shift';

  @override
  String get noShiftOpen => 'No shift open';

  @override
  String shiftOpenSince(String time, String cash) {
    return 'Shift open since $time\nopening cash $cash';
  }

  @override
  String get disconnectFromPc => 'Disconnect from PC';

  @override
  String get savingBackupBeforeClosing => 'Saving a backup before closing…';

  @override
  String get search => 'Search';

  @override
  String waiting(Object n) {
    return '$n waiting';
  }

  @override
  String get stopUsingThisDeviceWithThe =>
      'Stop using this device with the Phoebix PC? To use it again, pair it from Settings on the PC.';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get pharmacyBillingInventoryRewards =>
      'Pharmacy billing, inventory & rewards';

  @override
  String get loginId => 'Login ID';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get theNewPasswordsDoNotMatch => 'The new passwords do not match.';

  @override
  String get chooseANewPassword => 'Choose a new password';

  @override
  String get thisAccountUsesATemporaryPassword =>
      'This account uses a temporary password. Set your own (8 or more characters) to continue.';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmNewPassword => 'Confirm new password';

  @override
  String get changePassword => 'Change password';

  @override
  String get save => 'Save';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get showPassword => 'Show password';

  @override
  String get cancel => 'Cancel';

  @override
  String get tryAgain => 'Try again';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get refresh => 'Refresh';

  @override
  String get newSale => 'New sale';

  @override
  String get todaySSales => 'Today\'s sales';

  @override
  String get billsToday => 'Bills today';

  @override
  String get customers => 'Customers';

  @override
  String get customersOweYou => 'Customers owe you';

  @override
  String get youOweDistributors => 'You owe distributors';

  @override
  String get dataBackup => 'Data backup';

  @override
  String get drugLicence => 'Drug licence';

  @override
  String get refillReminders => 'Refill reminders';

  @override
  String get toSendOnWhatsappCustomersReminders =>
      'To send on WhatsApp: Customers → Reminders';

  @override
  String get paymentDueToDistributor => 'Payment due to distributor';

  @override
  String get alertsStockExpiryAndPayments =>
      'Alerts — stock, expiry and payments';

  @override
  String get nothingNeedsAttention => 'Nothing needs attention.';

  @override
  String get recentTransactions => 'Recent transactions';

  @override
  String get noBillsYet => 'No bills yet.';

  @override
  String get salesLast7Days => 'Sales — last 7 days';

  @override
  String get anywhere => 'Anywhere';

  @override
  String get newSaleOpensAnotherBillTab =>
      'New sale (opens another bill tab if already on New Sale)';

  @override
  String get newPurchaseBill => 'New purchase bill';

  @override
  String get salesReport => 'Sales report';

  @override
  String get purchaseReport => 'Purchase report';

  @override
  String get globalSearchCalculator => 'Global search · calculator';

  @override
  String get thisListOfShortcuts => 'This list of shortcuts';

  @override
  String get newSaleTitle => 'New Sale';

  @override
  String get saveBill => 'Save bill';

  @override
  String get saveAndPrintBill => 'Save and print bill';

  @override
  String get newBillTab => 'New bill tab';

  @override
  String get closeBillTab => 'Close bill tab';

  @override
  String get nextBillTab => 'Next bill tab';

  @override
  String get substitutesOfSelectedMedicine =>
      'Substitutes of selected medicine';

  @override
  String get medicineInfo => 'Medicine info';

  @override
  String get attachPrescription => 'Attach prescription';

  @override
  String get hideShowBillSummary => 'Hide / show bill summary';

  @override
  String get focusCustomer => 'Focus customer';

  @override
  String get focusDoctor => 'Focus doctor';

  @override
  String get focusSearchScanBox => 'Focus search / scan box';

  @override
  String get purchases => 'Purchases';

  @override
  String get savePurchaseBill => 'Save purchase bill';

  @override
  String get importDistributorBillExcelOrCsv =>
      'Import distributor bill (Excel or CSV)';

  @override
  String get addLine => 'Add line';

  @override
  String get keyboardShortcuts => 'Keyboard shortcuts';

  @override
  String get close => 'Close';

  @override
  String copiedToTheClipboard(Object title) {
    return '$title — copied to the clipboard.';
  }

  @override
  String get menu => 'Menu';

  @override
  String get searchPhoebix => 'Search Phoebix';

  @override
  String get medicinesCompositionsCustomersDoctorsDistributorsManufacturers =>
      'Medicines, compositions, customers, doctors, distributors, manufacturers, bills, menus — or type a sum like 120*3+45';

  @override
  String get countTheCashInTheDrawer =>
      'Count the cash in the drawer before you start billing.';

  @override
  String get cashInDrawerNow => 'Cash in drawer now (₹)';

  @override
  String get start => 'Start';

  @override
  String get shiftStartedBillsYouMakeAre =>
      'Shift started. Bills you make are tracked against it.';

  @override
  String get noSales => 'no sales';

  @override
  String openingCashCashRefundsDuesCollected(
    Object bill,
    Object modes,
    Object openingCash,
    Object cashRefunds,
    Object collected,
    Object paidOut,
    Object expectedCash,
  ) {
    return '$bill ($modes). Opening cash $openingCash, cash refunds $cashRefunds, dues collected in cash $collected, cash paid to distributors $paidOut.\nExpected in drawer: $expectedCash';
  }

  @override
  String get cashCountedInDrawer => 'Cash counted in drawer (₹)';

  @override
  String get note => 'Note';

  @override
  String get cashMatches => 'Cash matches.';

  @override
  String get shiftClosed => 'Shift closed';

  @override
  String expectedCashCounted(
    Object bill,
    Object sales,
    Object expectedCash,
    Object closingCash,
    Object verdict,
  ) {
    return '$bill · $sales\nExpected cash $expectedCash · counted $closingCash\n\n$verdict';
  }

  @override
  String get nameRequired => 'Name *';

  @override
  String get phoneRequired => 'Phone *';

  @override
  String get email => 'Email';

  @override
  String get address => 'Address';

  @override
  String get state => 'State';

  @override
  String get gstin => 'GSTIN';

  @override
  String get drugLicenceNo => 'Drug licence no.';

  @override
  String get refillRemindersOnWhatsappCustomerAgreed =>
      'Refill reminders on WhatsApp (customer agreed)';

  @override
  String get reminderLanguage => 'Reminder language';

  @override
  String get doctorSName => 'Doctor\'s name *';

  @override
  String get specialty => 'Specialty';

  @override
  String get phone => 'Phone';

  @override
  String get registrationNoNeededForScheduleH1 =>
      'Registration no. (needed for Schedule H1/X)';

  @override
  String get clinicAddressNeededForScheduleH1 =>
      'Clinic address (needed for Schedule H1/X)';

  @override
  String get addCustomer => 'Add customer';

  @override
  String get saveCustomer => 'Save customer';

  @override
  String addedToCustomers(Object name) {
    return '$name added to customers.';
  }

  @override
  String get editCustomer => 'Edit customer';

  @override
  String get saveChanges => 'Save changes';

  @override
  String saved(Object name) {
    return '$name saved.';
  }

  @override
  String get addDoctor => 'Add doctor';

  @override
  String get saveDoctor => 'Save doctor';

  @override
  String drAdded(Object name) {
    return 'Dr $name added.';
  }

  @override
  String get editDoctor => 'Edit doctor';

  @override
  String drSaved(Object name) {
    return 'Dr $name saved.';
  }

  @override
  String get couldNotPrint => 'Could not print';

  @override
  String get couldNotShare => 'Could not share';

  @override
  String get barcodeLabels => 'Barcode labels';

  @override
  String get thereIsNothingToPrintA => 'There is nothing to print a label for.';

  @override
  String get scanABarcode => 'Scan a barcode';

  @override
  String get scanWithTheCamera => 'Scan with the camera';

  @override
  String get torch => 'Torch';

  @override
  String get holdTheCodeInsideTheFrame => 'Hold the code inside the frame';

  @override
  String get scanThePcSCode => 'Scan the PC\'s code';

  @override
  String get connectToYourShopPc => 'Connect to your shop PC';

  @override
  String get n1ConnectThisDeviceToThe =>
      '1. Connect this device to the shop Wi-Fi.\n2. On the PC, open Settings → Phones & tablets and tap “Pair a phone or tablet”.\n3. Scan the code it shows.';

  @override
  String get nameForThisDevice => 'Name for this device';

  @override
  String get shownOnThePcEG => 'Shown on the PC, e.g. “Counter phone”';

  @override
  String get noCameraPasteTheTextShown =>
      'No camera? Paste the text shown under the code:';

  @override
  String get pairingTextPhoebixPair => 'Pairing text (phoebix://pair?…)';

  @override
  String get connect => 'Connect';

  @override
  String yourRegistrationWasSentToYour(Object to) {
    return 'Your registration was sent to $to. Your licence key will be emailed to you.';
  }

  @override
  String get yourRegistrationEmailHasNotBeen =>
      'Your registration email has not been sent yet. Phoebix will try again when it next starts.';

  @override
  String get copyDetails => 'Copy details';

  @override
  String get sending => 'Sending…';

  @override
  String get sendAgain => 'Send again';

  @override
  String get activateThisComputer => 'Activate this computer';

  @override
  String get enterYourLicenceKeyToActivate =>
      'Enter your licence key to activate Phoebix on this computer.';

  @override
  String get licenceKey => 'Licence key';

  @override
  String computerIdAnInternetConnectionIs(Object fingerprint) {
    return 'Computer ID: $fingerprint · an internet connection is needed to activate.';
  }

  @override
  String get activating => 'Activating…';

  @override
  String get activate => 'Activate';

  @override
  String get inventory => 'Inventory';

  @override
  String get transfers => 'Transfers';

  @override
  String get rewardsOffers => 'Rewards & Offers';

  @override
  String get reports => 'Reports';

  @override
  String get users => 'Users';

  @override
  String get settings => 'Settings';

  @override
  String cashIsOverBy(Object amount) {
    return 'Cash is over by $amount.';
  }

  @override
  String cashIsShortBy(Object amount) {
    return 'Cash is short by $amount.';
  }

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';
}
