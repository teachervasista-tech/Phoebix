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

  @override
  String get newBill => 'New bill';

  @override
  String get hideSummary => 'Hide summary';

  @override
  String get showSummary => 'Show summary';

  @override
  String batchExp(Object batch, Object expiry) {
    return 'Batch $batch · exp $expiry';
  }

  @override
  String pricePerStrip(Object price) {
    return '$price / strip';
  }

  @override
  String itemsInBill(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items in bill',
      one: '1 item in bill',
    );
    return '$_temp0';
  }

  @override
  String atMostBillsCanBeOpen(Object maxTabs) {
    return 'At most $maxTabs bills can be open; finish one first.';
  }

  @override
  String get finishOrDismissThePhonepePayment =>
      'Finish or dismiss the PhonePe payment before opening another bill.';

  @override
  String get finishOrDismissThePhonepePayment2 =>
      'Finish or dismiss the PhonePe payment before switching bills.';

  @override
  String get finishOrDismissThePhonepePayment3 =>
      'Finish or dismiss the PhonePe payment first.';

  @override
  String get closeBill => 'Close bill';

  @override
  String billHasItemsDiscardIt(Object number) {
    return 'Bill $number has items. Discard it?';
  }

  @override
  String get discard => 'Discard';

  @override
  String noProductHasBarcodeAddIt(Object text) {
    return 'No product has barcode $text. Add it in Inventory → Scan barcode.';
  }

  @override
  String get severalProductsMatchPickOneFrom =>
      'Several products match — pick one from the list (↓ moves into the list).';

  @override
  String get selectAProductFirst => 'Select a product first.';

  @override
  String get notEnoughStockInWholeStrips =>
      'Not enough stock in whole strips for that combination; try fewer strips or more loose tablets.';

  @override
  String added(Object name) {
    return 'Added $name.';
  }

  @override
  String isSoldOnlyAsAFull(Object name) {
    return '$name is sold only as a full pack.';
  }

  @override
  String notEnoughUnexpiredStockOf(Object name) {
    return 'Not enough unexpired stock of $name.';
  }

  @override
  String noMoreStockOf(Object name) {
    return 'No more stock of $name.';
  }

  @override
  String noOtherBatchOfHasEnough(Object name) {
    return 'No other batch of $name has enough stock for this line.';
  }

  @override
  String batchExpFree(Object batch, Object expiry, Object packSize) {
    return 'Batch $batch · exp $expiry · $packSize free';
  }

  @override
  String nowBilledFromBatchExp(Object name, Object batch, Object expiry) {
    return '$name now billed from batch $batch (exp $expiry).';
  }

  @override
  String get clearBill => 'Clear bill';

  @override
  String get removeEveryItemFromThisBill => 'Remove every item from this bill?';

  @override
  String get clear => 'Clear';

  @override
  String get billItemsLoadedCheckAndSave =>
      'Bill items loaded — check and save.';

  @override
  String notEnoughStockToRepeat(Object sort) {
    return 'Not enough stock to repeat: $sort';
  }

  @override
  String get selectAMedicineFirst => 'Select a medicine first.';

  @override
  String get completeThePaymentInYourBrowser =>
      'Complete the payment in your browser. Phoebix will confirm it automatically.';

  @override
  String get prescriptionMedicine => 'Prescription medicine';

  @override
  String billItAnyway(Object n) {
    return '$n\n\nBill it anyway?';
  }

  @override
  String get billIt => 'Bill it';

  @override
  String savedBilledBy(Object id, Object total, Object username) {
    return '$id saved · $total · billed by $username';
  }

  @override
  String couldNotOpenThePhonepePage(Object url) {
    return 'Could not open the PhonePe page. Open it from another device: $url';
  }

  @override
  String willKeepRetrying(Object message) {
    return '$message\nWill keep retrying…';
  }

  @override
  String thePhonepePaymentNoSaleWas(Object status) {
    return 'The PhonePe payment $status. No sale was recorded.';
  }

  @override
  String get reconcileThisPayment => 'Reconcile this payment.';

  @override
  String get waitingForThePaymentToBe =>
      'Waiting for the payment to be completed…';

  @override
  String get scanOrPickProductsApplyRewards =>
      'Scan or pick products, apply rewards and bill · Ctrl+L lists the shortcuts';

  @override
  String get products => 'Products';

  @override
  String bill(Object total) {
    return 'Bill · $total';
  }

  @override
  String bill2(Object number, Object cart) {
    return 'Bill $number$cart';
  }

  @override
  String get searchOrScan => 'Search or scan';

  @override
  String get substitutes => 'Substitutes';

  @override
  String get scanABarcodeOrSearchBy =>
      'Scan a barcode, or search by name, salt or maker. Double-click or Enter adds it. Ctrl+I medicine info · Alt+S substitutes.';

  @override
  String get noProductsYetAddThemIn =>
      'No products yet — add them in Inventory or Purchases.';

  @override
  String get noProductMatches => 'No product matches.';

  @override
  String get addToBill => 'Add to bill';

  @override
  String get patientCustomer => 'Patient / customer';

  @override
  String get walkInCustomer => 'Walk-in customer';

  @override
  String get newCustomer => 'New customer';

  @override
  String get doctor => 'Doctor';

  @override
  String get noDoctor => 'No doctor';

  @override
  String dr(Object name, Object specialty) {
    return 'Dr $name$specialty';
  }

  @override
  String get newDoctor => 'New doctor';

  @override
  String get billDate => 'Bill date';

  @override
  String rx(Object prescription) {
    return 'Rx: $prescription';
  }

  @override
  String get prescription => 'Prescription';

  @override
  String get noItemsYetDoubleClickA =>
      'No items yet — double-click a product on the left.';

  @override
  String get noItemsYetAddProducts => 'No items yet — add products.';

  @override
  String get offer => 'Offer';

  @override
  String get noOffer => 'No offer';

  @override
  String offerWithDiscount(Object name, Object discount) {
    return '$name ($discount off)';
  }

  @override
  String get billDiscount => 'Bill discount';

  @override
  String get redeemPoints => 'Redeem points';

  @override
  String get selectACustomer => 'select a customer';

  @override
  String maxOf(Object maxRedeem, Object points) {
    return 'max $maxRedeem of $points';
  }

  @override
  String itemDiscounts(Object lineDiscount) {
    return 'Item discounts  −$lineDiscount';
  }

  @override
  String subtotal(Object subtotal) {
    return 'Subtotal  $subtotal';
  }

  @override
  String billDiscount2(Object discount) {
    return 'Bill discount  −$discount';
  }

  @override
  String gst(Object tax) {
    return 'GST  $tax';
  }

  @override
  String points(Object redeem) {
    return 'Points  −$redeem';
  }

  @override
  String get billIsEmpty => 'Bill is empty';

  @override
  String get payWithPhonepe => 'Pay with PhonePe';

  @override
  String get checkout => 'Checkout';

  @override
  String get checkPaymentStatus => 'Check payment status';

  @override
  String get reopenPhonepe => 'Reopen PhonePe';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get changeBatch => 'Change batch';

  @override
  String get oneLess => 'One less';

  @override
  String get oneMore => 'One more';

  @override
  String get disc => 'Disc';

  @override
  String discountOn(Object name) {
    return 'Discount on $name';
  }

  @override
  String get overLimit => 'Over limit';

  @override
  String removeItem(Object name) {
    return 'Remove $name';
  }

  @override
  String get enterWholeNumbers0OrMore => 'Enter whole numbers (0 or more).';

  @override
  String get enterAtLeastOneStripOr => 'Enter at least one strip or tablet.';

  @override
  String onlyAvailable(Object packSize) {
    return 'Only $packSize available.';
  }

  @override
  String get n1Strip => '1 strip';

  @override
  String get n2Strips => '2 strips';

  @override
  String get n1Tablet => '1 tablet';

  @override
  String tablets(Object packSize) {
    return '$packSize tablets';
  }

  @override
  String add(Object name) {
    return 'Add $name';
  }

  @override
  String tabletsPerStripAvailable(Object packSize, Object packSize2) {
    return '$packSize tablets per strip · available $packSize2';
  }

  @override
  String get strips => 'Strips';

  @override
  String perStrip(Object strip) {
    return '× $strip per strip';
  }

  @override
  String get looseTablets => 'Loose tablets';

  @override
  String perTablet(Object tab) {
    return '× $tab per tablet';
  }

  @override
  String get batch => 'Batch';

  @override
  String get earliestExpiryAutomatic => 'Earliest expiry (automatic)';

  @override
  String batchExpStock(Object batch, Object expiry, Object packSize) {
    return 'Batch $batch · exp $expiry · $packSize';
  }

  @override
  String get quick => 'Quick:';

  @override
  String get enterWholeNumbers => 'Enter whole numbers';
}
