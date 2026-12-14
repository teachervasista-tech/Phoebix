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
  String get finishPaymentBeforeNewBill =>
      'Finish or dismiss the PhonePe payment before opening another bill.';

  @override
  String get finishPaymentBeforeSwitching =>
      'Finish or dismiss the PhonePe payment before switching bills.';

  @override
  String get finishPaymentFirst =>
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
  String billSegment(Object total) {
    return 'Bill · $total';
  }

  @override
  String billTab(Object number, Object cart) {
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
  String subtotalLine(Object subtotal) {
    return 'Subtotal  $subtotal';
  }

  @override
  String billDiscountLine(Object discount) {
    return 'Bill discount  −$discount';
  }

  @override
  String gstLine(Object tax) {
    return 'GST  $tax';
  }

  @override
  String pointsLine(Object redeem) {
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
  String addName(Object name) {
    return 'Add $name';
  }

  @override
  String tabletsPerStripAvailable(Object packSize, Object packSize2) {
    return '$packSize tablets per strip · available $packSize2';
  }

  @override
  String get strips => 'Strips';

  @override
  String timesPerStrip(Object strip) {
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

  @override
  String get selectACustomerFirst => 'Select a customer first.';

  @override
  String get adjustPoints => 'Adjust points';

  @override
  String get administratorsOnlyUseANegativeNumber =>
      'Administrators only. Use a negative number to deduct.';

  @override
  String get customer => 'Customer';

  @override
  String nameWithPoints(Object name, Object points) {
    return '$name ($points pts)';
  }

  @override
  String get pointsToAddDeduct => 'Points to add / deduct';

  @override
  String get enterAWholeNumberOfPoints =>
      'Enter a whole number of points (negative to deduct).';

  @override
  String pointsUpdatedFor(Object name) {
    return 'Points updated for $name.';
  }

  @override
  String get patientsCreditDuesAndDoctors =>
      'Patients, credit dues and doctors';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get creditDues => 'Credit dues';

  @override
  String get dues => 'Dues';

  @override
  String get reminders => 'Reminders';

  @override
  String get doctors => 'Doctors';

  @override
  String get tier => 'Tier';

  @override
  String get points => 'Points';

  @override
  String get totalSpent => 'Total spent';

  @override
  String get visits => 'Visits';

  @override
  String get joined => 'Joined';

  @override
  String get searchCustomers => 'Search customers';

  @override
  String get namePhoneOrEmail => 'Name, phone or email';

  @override
  String get noCustomersYetAddOneHere =>
      'No customers yet — add one here or while billing.';

  @override
  String get nobodyMatches => 'Nobody matches.';

  @override
  String customerTile(Object cells, Object cells2, Object cells3) {
    return '$cells · $cells2 · $cells3 pts';
  }

  @override
  String get doubleClickACustomerToSee =>
      'Double-click a customer to see their bills and bill them again.';

  @override
  String pointsSpentOverVisitsSince(
    Object tier,
    Object points,
    Object spent,
    Object visits,
    Object joined,
  ) {
    return '$tier · $points points · spent $spent over $visits visits · since $joined';
  }

  @override
  String get bills => 'Bills';

  @override
  String get billTheseItemsAgain => 'Bill these items again';

  @override
  String get editDetails => 'Edit details';

  @override
  String get due => 'Due';

  @override
  String get medicine => 'Medicine';

  @override
  String get language => 'Language';

  @override
  String get selectAReminderFirst => 'Select a reminder first.';

  @override
  String get couldNotOpenWhatsappIsIt =>
      'Could not open WhatsApp. Is it installed on this device?';

  @override
  String get skipThisReminder => 'Skip this reminder?';

  @override
  String willNotBeRemindedAbout(Object customerName, Object productName) {
    return '$customerName will not be reminded about $productName.';
  }

  @override
  String get skip => 'Skip';

  @override
  String get reminderMessages => 'Reminder messages';

  @override
  String theseWordsAreFilledIn(Object f) {
    return 'These words are filled in: $f';
  }

  @override
  String messageIn(Object name) {
    return 'Message in $name';
  }

  @override
  String get reminderMessagesSaved => 'Reminder messages saved.';

  @override
  String get customersWhoAgreedToWhatsappReminders =>
      'Customers who agreed to WhatsApp reminders and are due a refill. Send opens WhatsApp with the message ready; press Send there.';

  @override
  String get noRefillRemindersAreDue => 'No refill reminders are due.';

  @override
  String reminderTile(Object cells, Object cells2) {
    return '$cells · due $cells2';
  }

  @override
  String get sendOnWhatsapp => 'Send on WhatsApp';

  @override
  String get editMessages => 'Edit messages';

  @override
  String get creditBills => 'Credit bills';

  @override
  String get oldestBill => 'Oldest bill';

  @override
  String get owes => 'Owes';

  @override
  String get selectACustomerWithDuesFirst =>
      'Select a customer with dues first.';

  @override
  String receiveFrom(Object name) {
    return 'Receive from $name';
  }

  @override
  String owesAmount(Object owes) {
    return 'Owes $owes';
  }

  @override
  String get amountReceivedRequired => 'Amount received (₹) *';

  @override
  String get paidBy => 'Paid by';

  @override
  String paymentFromRecorded(Object name) {
    return 'Payment from $name recorded.';
  }

  @override
  String customersOweInTotalCreditBills(Object total) {
    return 'Customers owe $total in total. Credit bills are made by choosing \'Credit\' at checkout.';
  }

  @override
  String get nobodyOwesAnything => 'Nobody owes anything.';

  @override
  String creditBillsOldest(Object cells, Object cells2) {
    return '$cells credit bills · oldest $cells2';
  }

  @override
  String get receivePayment => 'Receive payment';

  @override
  String get paymentsReceived => 'Payments received';

  @override
  String get date => 'Date';

  @override
  String get amount => 'Amount';

  @override
  String get mode => 'Mode';

  @override
  String get by => 'By';

  @override
  String get noPaymentsReceivedYet => 'No payments received yet.';

  @override
  String get registration => 'Registration';

  @override
  String get value => 'Value';

  @override
  String get noDoctorsYet => 'No doctors yet.';

  @override
  String doctorTile(Object cells) {
    return 'Dr $cells';
  }

  @override
  String limitsSavedFor(Object name) {
    return 'Limits saved for $name.';
  }

  @override
  String get composition => 'Composition';

  @override
  String get addItWithInventoryEditProduct =>
      '— (add it with Inventory → Edit product)';

  @override
  String get manufacturer => 'Manufacturer';

  @override
  String get brandPack => 'Brand · pack';

  @override
  String get category => 'Category';

  @override
  String get schedule => 'Schedule';

  @override
  String get hsnGst => 'HSN · GST';

  @override
  String get priceMrp => 'Price · MRP';

  @override
  String perPack(Object price, Object mrp) {
    return '$price · $mrp per pack';
  }

  @override
  String get stock => 'Stock';

  @override
  String get marginOnLastPurchase => 'Margin on last purchase';

  @override
  String get barcode => 'Barcode';

  @override
  String get batches => 'Batches';

  @override
  String get expiry => 'Expiry';

  @override
  String get costPack => 'Cost/pack';

  @override
  String get boughtFrom => 'Bought from';

  @override
  String get purchaseHistory => 'Purchase history';

  @override
  String get notBoughtThroughPurchasesYet =>
      'Not bought through Purchases yet.';

  @override
  String get distributor => 'Distributor';

  @override
  String get invoice => 'Invoice';

  @override
  String get qtyFree => 'Qty+free';

  @override
  String get rate => 'Rate';

  @override
  String get netPack => 'Net/pack';

  @override
  String get reorderPacks => 'Reorder (packs)';

  @override
  String get minStockPacks => 'Min stock (packs)';

  @override
  String get maxStockPacks => 'Max stock (packs)';

  @override
  String get maxDisc => 'Max disc %';

  @override
  String get saveLimits => 'Save limits';

  @override
  String substitutesFor(Object name) {
    return 'Substitutes for $name';
  }

  @override
  String get noOtherMedicineInStockHas =>
      'No other medicine in stock has this composition.';

  @override
  String pricePerUnit(Object unitsPerPack) {
    return '$unitsPerPack / unit';
  }

  @override
  String get tapAMedicineToAddIt => 'Tap a medicine to add it to the bill.';

  @override
  String invoiceCustomer(Object customerName) {
    return 'Customer: $customerName';
  }

  @override
  String doctorDr(Object doctorName) {
    return 'Doctor: Dr $doctorName';
  }

  @override
  String billedBy(Object name) {
    return 'Billed by: $name';
  }

  @override
  String get subtotal => 'Subtotal';

  @override
  String get discount => 'Discount';

  @override
  String get cgst => 'CGST';

  @override
  String get sgst => 'SGST';

  @override
  String get igst => 'IGST';

  @override
  String get pointsRedeemed => 'Points redeemed';

  @override
  String get total => 'Total';

  @override
  String pointsEarned(Object earned) {
    return 'Points earned: $earned';
  }

  @override
  String returnedOn(Object total, Object date, Object refundMode) {
    return 'Returned $total on $date ($refundMode)';
  }

  @override
  String get payTo => 'Pay to';

  @override
  String aCIfsc(Object accountNumber, Object ifsc) {
    return 'A/c $accountNumber · IFSC $ifsc';
  }

  @override
  String upi(Object upiId) {
    return 'UPI $upiId';
  }

  @override
  String invoicePrescription(Object filename) {
    return 'Prescription: $filename';
  }

  @override
  String get open => 'Open';

  @override
  String get saveCopy => 'Save copy';

  @override
  String get savePdf => 'Save PDF';

  @override
  String get share => 'Share';

  @override
  String get receipt80Mm => 'Receipt (80 mm)';

  @override
  String get printA4 => 'Print A4';

  @override
  String get couldNotOpenThePrescription => 'Could not open the prescription';

  @override
  String useSaveCopyInstead(Object problem) {
    return '$problem Use Save copy instead.';
  }

  @override
  String get refund => 'Refund';

  @override
  String get adjustedAgainstDues => 'Adjusted against dues:';

  @override
  String returnSaved(Object id, Object verb, Object total) {
    return '$id saved · $verb $total';
  }

  @override
  String get enterWholeNumbersSentence => 'Enter whole numbers.';

  @override
  String returnItemsFrom(Object saleId) {
    return 'Return items from $saleId';
  }

  @override
  String batchSoldCanReturn(Object batch, Object i, Object left) {
    return 'Batch $batch · sold $i · can return $left';
  }

  @override
  String get returnWord => 'Return';

  @override
  String returnQuantityOf(Object name) {
    return 'Return quantity of $name';
  }

  @override
  String get saveReturn => 'Save return';

  @override
  String get tabletsCategory => 'Tablets';

  @override
  String get capsules => 'Capsules';

  @override
  String get syrups => 'Syrups';

  @override
  String get injections => 'Injections';

  @override
  String get ointments => 'Ointments';

  @override
  String get devices => 'Devices';

  @override
  String get personalCare => 'Personal care';

  @override
  String get wellness => 'Wellness';

  @override
  String get others => 'Others';

  @override
  String get all => 'All';

  @override
  String get lowStock => 'Low stock';

  @override
  String get nearExpiry => 'Near expiry';

  @override
  String get expired => 'Expired';

  @override
  String get off => 'Off';

  @override
  String get active => 'Active';

  @override
  String get disabled => 'Disabled';

  @override
  String earningRule(Object earnPer, int points, Object percent) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points points',
      one: '1 point',
    );
    return 'Each ₹$earnPer spent earns $_temp0; points can pay up to $percent% of a bill. 1 point = ₹1 when redeemed.';
  }

  @override
  String stockSummary(int products, Object low, int batches) {
    String _temp0 = intl.Intl.pluralLogic(
      products,
      locale: localeName,
      other: '$products products',
      one: '1 product',
    );
    String _temp1 = intl.Intl.pluralLogic(
      batches,
      locale: localeName,
      other: '$batches batches',
      one: '1 batch',
    );
    return '$_temp0 · $low low stock · $_temp1 near expiry';
  }

  @override
  String get productNameRequired => 'Product name *';

  @override
  String get compositionSaltStrength => 'Composition (salt + strength)';

  @override
  String get hsnCode => 'HSN code';

  @override
  String get scheduleDrugsRules => 'Schedule (Drugs Rules)';

  @override
  String get tabletsPerStrip1IfNot => 'Tablets per strip (1 if not sold loose)';

  @override
  String get allowLooseTabletSale => 'Allow loose tablet sale';

  @override
  String get ownPriceAtThisBranch => 'Own price at this branch';

  @override
  String get sellingPricePerStripPackRequired =>
      'Selling price per strip/pack (₹) *';

  @override
  String get mrpPerStripPackRequired => 'MRP per strip/pack (₹) *';

  @override
  String get gstRequired => 'GST % *';

  @override
  String get reorderLevelPacks => 'Reorder level (packs)';

  @override
  String get refillReminderAfterDaysPerPack =>
      'Refill reminder after (days per pack, 0 for none)';

  @override
  String get selectAProductRowFirst => 'Select a product row first.';

  @override
  String found(Object name) {
    return 'Found $name.';
  }

  @override
  String barcodeLinkedTo(Object code, Object name) {
    return 'Barcode $code linked to $name.';
  }

  @override
  String get addProduct => 'Add product';

  @override
  String get newBarcodeEnterTheProductDetails =>
      'New barcode — enter the product details. Batch and expiry were read from the barcode where available; change anything that is not right.';

  @override
  String get openingStockStrips => 'Opening stock (strips)';

  @override
  String get batchNoIfStock => 'Batch no. (if stock)';

  @override
  String get expiryDateIfStock => 'Expiry date (if stock)';

  @override
  String productAdded(Object name) {
    return '$name added.';
  }

  @override
  String get onlyAnAdministratorCanEditProducts =>
      'Only an administrator can edit products.';

  @override
  String editName(Object name) {
    return 'Edit $name';
  }

  @override
  String changingTabletsPerStripConvertsThe(Object centralId) {
    return 'Changing tablets per strip converts the stock on hand (e.g. 5 strips → 50 tablets). Administrators only.$centralId';
  }

  @override
  String updated(Object name) {
    return '$name updated.';
  }

  @override
  String get batchAndExpiryWereReadFrom =>
      'Batch and expiry were read from the barcode — check them against the pack and change if needed.';

  @override
  String get thisBarcodeHasNoBatchExpiry =>
      'This barcode has no batch/expiry; enter them from the pack.';

  @override
  String updatePriceMrpIfThisStock(Object note) {
    return '${note}Update price/MRP if this stock is priced differently.';
  }

  @override
  String get receiveStock => 'Receive stock';

  @override
  String get receive => 'Receive';

  @override
  String get product => 'Product';

  @override
  String get batchNoRequired => 'Batch no. *';

  @override
  String get expiryDateRequired => 'Expiry date *';

  @override
  String quantityStripsOfRequired(Object perPack) {
    return 'Quantity (strips of $perPack) *';
  }

  @override
  String get quantityRequired => 'Quantity *';

  @override
  String get extraLooseTablets => 'Extra loose tablets';

  @override
  String get sellingPricePerStripPack => 'Selling price per strip/pack (₹)';

  @override
  String get mrpPerStripPack => 'MRP per strip/pack (₹)';

  @override
  String stockReceivedFor(Object name) {
    return 'Stock received for $name.';
  }

  @override
  String labelsFor(Object name) {
    return 'Labels for $name';
  }

  @override
  String get thisProductHasNoBarcodeYet =>
      'This product has no barcode yet: an in-store one is given to it.';

  @override
  String get print => 'Print';

  @override
  String get labelsToPrint => 'Labels to print';

  @override
  String get enterHowManyLabelsToPrint =>
      'Enter how many labels to print (1 to 500).';

  @override
  String get printLabels => 'Print labels';

  @override
  String get editProduct => 'Edit product';

  @override
  String get batchesExpiryAndReorderLevels =>
      'Batches, expiry and reorder levels';

  @override
  String get scanBarcode => 'Scan barcode';

  @override
  String get tapTheCameraToScanA =>
      'Tap the camera to scan a pack, or type its code';

  @override
  String get scanAPackOrTypeIts => 'Scan a pack, or type its code + Enter';

  @override
  String get find => 'Find';

  @override
  String get searchProducts => 'Search products';

  @override
  String get nameSaltMakerHsnBarcode => 'Name, salt, maker, HSN, barcode';

  @override
  String get noProductsYetAddOneOr =>
      'No products yet — add one, or receive a purchase bill.';

  @override
  String get nothingMatches => 'Nothing matches.';

  @override
  String get eachBatchIsListedOnIts =>
      'Each batch is listed on its own row; the earliest-expiry batch is billed first. Double-click a row for medicine info.';

  @override
  String get hsn => 'HSN';

  @override
  String get gst => 'GST';

  @override
  String get perStrip => 'Per strip';

  @override
  String get reorder => 'Reorder';

  @override
  String get price => 'Price';

  @override
  String get mrp => 'MRP';

  @override
  String noStock(Object price) {
    return 'No stock · $price';
  }

  @override
  String batchExpPrice(Object batch, Object expiry, Object price) {
    return 'Batch $batch · exp $expiry · $price';
  }

  @override
  String code(Object code) {
    return 'Code $code';
  }

  @override
  String batchLower(Object batch) {
    return 'batch $batch';
  }

  @override
  String expiryLower(Object expiry) {
    return 'expiry $expiry';
  }

  @override
  String get barcodeNotFound => 'Barcode not found';

  @override
  String get addAsANewProduct => 'Add as a new product…';

  @override
  String get orThisPackIsAProduct =>
      '…or this pack is a product already in the list:';

  @override
  String get linkBarcode => 'Link barcode';

  @override
  String get rewardRulesSaved => 'Reward rules saved.';

  @override
  String get newOffer => 'New offer';

  @override
  String get createOffer => 'Create offer';

  @override
  String get aPercentageOrARupeeAmount =>
      'A percentage or a rupee amount off the whole bill, chosen at checkout until the date it ends.';

  @override
  String get offerNameRequired => 'Offer name *';

  @override
  String get discountRequired => 'Discount *';

  @override
  String get typeWord => 'Type';

  @override
  String get percentageOff => 'Percentage off';

  @override
  String get fixedAmountOff => 'Fixed amount off (₹)';

  @override
  String get validUntilRequired => 'Valid until *';

  @override
  String offerCreated(Object name) {
    return 'Offer $name created.';
  }

  @override
  String get deleteOffer => 'Delete offer';

  @override
  String deleteBillsAlreadyMadeKeepTheir(Object name) {
    return 'Delete \"$name\"? Bills already made keep their discount.';
  }

  @override
  String get delete => 'Delete';

  @override
  String get pointsRedemptionLimitsAndDiscountOffers =>
      'Points, redemption limits and discount offers';

  @override
  String get pointsEarnedThisMonth => 'Points earned this month';

  @override
  String get pointsRedeemedThisMonth => 'Points redeemed this month';

  @override
  String get customersWithAPurchase => 'Customers with a purchase';

  @override
  String get earningRedemption => 'Earning & redemption';

  @override
  String get spendPerStep => 'Spend (₹) per step';

  @override
  String get pointsEarnedPerStep => 'Points earned per step';

  @override
  String get maxOfBillPayableWithPoints => 'Max % of bill payable with points';

  @override
  String get saveRules => 'Save rules';

  @override
  String get birthdayBonusPoints => 'Birthday bonus points';

  @override
  String get wellnessProgrammePoints => 'Wellness programme points';

  @override
  String get refillReminderBonus => 'Refill reminder bonus';

  @override
  String extraPointsWhenACustomerBuys(Object refillBonusPoints) {
    return '$refillBonusPoints extra points when a customer buys again after a WhatsApp reminder.';
  }

  @override
  String get offers => 'Offers';

  @override
  String get validUntil => 'Valid until';

  @override
  String get status => 'Status';

  @override
  String get noOffersYet => 'No offers yet.';

  @override
  String until(Object cells, Object cells2) {
    return 'until $cells · $cells2';
  }

  @override
  String get turnOff => 'Turn off';

  @override
  String get turnOn => 'Turn on';

  @override
  String get staff => 'Staff';

  @override
  String get administrator => 'Administrator';

  @override
  String get name => 'Name';

  @override
  String get role => 'Role';

  @override
  String get newUser => 'New user';

  @override
  String get createUser => 'Create user';

  @override
  String get theUserMustChooseTheirOwn =>
      'The user must choose their own password at first sign-in.';

  @override
  String get loginIdRequired => 'Login ID *';

  @override
  String get lettersDigitsDotDashOrUnderscore =>
      'letters, digits, dot, dash or underscore';

  @override
  String get fullNameRequired => 'Full name *';

  @override
  String get temporaryPasswordRequired => 'Temporary password *';

  @override
  String canNowSignInWithThe(Object username) {
    return '$username can now sign in with the temporary password.';
  }

  @override
  String get selectAUserFirst => 'Select a user first.';

  @override
  String editUser(Object username) {
    return 'Edit $username';
  }

  @override
  String get aResetPasswordIsTemporaryThe =>
      'A reset password is temporary: the user chooses their own at the next sign-in.';

  @override
  String get fullName => 'Full name';

  @override
  String get resetPasswordOptional => 'Reset password (optional)';

  @override
  String userSaved(Object username) {
    return '$username saved.';
  }

  @override
  String get mustChangeAtNextSignIn => 'Must change at next sign-in';

  @override
  String get setWord => 'Set';

  @override
  String get loginIdsForStaffEverySale =>
      'Login IDs for staff — every sale is stamped with the signed-in user';

  @override
  String get editResetPassword => 'Edit / reset password';

  @override
  String userTile(Object cells, Object cells2, Object toLowerCase) {
    return '$cells · $cells2 · password $toLowerCase';
  }

  @override
  String get toDispatch => 'To dispatch';

  @override
  String get requested => 'Requested';

  @override
  String get inTransit => 'In transit';

  @override
  String get toReceive => 'To receive';

  @override
  String get received => 'Received';

  @override
  String get cancelled => 'Cancelled';

  @override
  String dispatchedTo(Object id, Object toName) {
    return '$id dispatched to $toName.';
  }

  @override
  String receivedIntoStock(Object id) {
    return '$id received into stock.';
  }

  @override
  String get stockMovedBetweenBranchesAsThe =>
      'Stock moved between branches, as the owner asked';

  @override
  String get incoming => 'Incoming';

  @override
  String get outgoing => 'Outgoing';

  @override
  String get transfer => 'Transfer';

  @override
  String get from => 'From';

  @override
  String get to => 'To';

  @override
  String get items => 'Items';

  @override
  String get noStockHasBeenSentTo => 'No stock has been sent to this branch.';

  @override
  String get theOwnerHasNotAskedThis =>
      'The owner has not asked this branch to send stock.';

  @override
  String transferTile(Object cells, Object cells2) {
    return '$cells items$cells2';
  }

  @override
  String get quantitiesMustBeWholeNumbers =>
      'Quantities must be whole numbers.';

  @override
  String receivedQty(Object text) {
    return 'received $text';
  }

  @override
  String toBranch(Object toName) {
    return 'To $toName';
  }

  @override
  String fromBranch(Object fromName) {
    return 'From $fromName';
  }

  @override
  String get dispatch => 'Dispatch';

  @override
  String get enterWhatYouArePackingThe =>
      'Enter what you are packing. The stock leaves this branch, soonest expiry first.';

  @override
  String get enterWhatArrivedItIsAdded =>
      'Enter what arrived. It is added to this branch\'s stock as the same batches.';

  @override
  String batchExpLower(Object batch, Object expiry) {
    return 'batch $batch · exp $expiry';
  }

  @override
  String get packs => 'Packs';

  @override
  String get loose => 'Loose';

  @override
  String countBills(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n bills',
      one: '1 bill',
    );
    return '$_temp0';
  }

  @override
  String countItems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String countLines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n lines',
      one: '1 line',
    );
    return '$_temp0';
  }

  @override
  String countDistributors(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n distributors',
      one: '1 distributor',
    );
    return '$_temp0';
  }

  @override
  String countEarlierBills(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n earlier bills',
      one: '1 earlier bill',
    );
    return '$_temp0';
  }

  @override
  String countRows(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n rows',
      one: '1 row',
    );
    return '$_temp0';
  }

  @override
  String get addDistributor => 'Add distributor';

  @override
  String get saveDistributor => 'Save distributor';

  @override
  String get distributorNameRequired => 'Distributor name *';

  @override
  String get drugLicenceValidUpTo => 'Drug licence valid up to';

  @override
  String get openingBalanceOwed => 'Opening balance owed (₹)';

  @override
  String get distributorBillsReturnsAndDuesF2 =>
      'Distributor bills, returns and dues · F2 new bill · Ctrl+F2 bill list';

  @override
  String get purchaseBills => 'Purchase bills';

  @override
  String get returnsToDistributor => 'Returns to distributor';

  @override
  String get distributorsDues => 'Distributors & dues';

  @override
  String get returns => 'Returns';

  @override
  String get distributors => 'Distributors';

  @override
  String get bill => 'Bill';

  @override
  String get invoiceNo => 'Invoice no.';

  @override
  String get payment => 'Payment';

  @override
  String get enteredBy => 'Entered by';

  @override
  String get selectAPurchaseBillFirst => 'Select a purchase bill first.';

  @override
  String get cancelPurchase => 'Cancel purchase';

  @override
  String cancelItsStockIsTakenBack(Object id) {
    return 'Cancel $id? Its stock is taken back out of inventory.';
  }

  @override
  String get cancelBill => 'Cancel bill';

  @override
  String purchaseCancelled(Object id) {
    return '$id cancelled.';
  }

  @override
  String purchasesSummary(Object bill, Object total, Object tax) {
    return '$bill · $total · GST $tax';
  }

  @override
  String get noPurchaseBillsInThisPeriod => 'No purchase bills in this period.';

  @override
  String get viewBill => 'View bill';

  @override
  String distributorInvoice(Object distributorName, Object invoiceNo) {
    return '$distributorName · invoice $invoiceNo';
  }

  @override
  String purchaseDetails(
    Object id,
    Object date,
    Object payment,
    Object status,
    Object createdBy,
  ) {
    return '$id · $date · $payment · $status · entered by $createdBy';
  }

  @override
  String get taxable => 'Taxable';

  @override
  String purchaseLineTile(
    Object cells,
    Object cells2,
    Object cells3,
    Object cells4,
  ) {
    return 'Batch $cells · exp $cells2 · $cells3 × $cells4';
  }

  @override
  String grossLineDiscountCashDiscountTaxable(
    Object gross,
    Object lineDiscount,
    Object cashDiscountPct,
    Object cashDiscount,
    Object taxable,
    Object tax,
    Object extraDiscount,
    Object creditNote,
  ) {
    return 'Gross $gross · line discount −$lineDiscount · cash discount $cashDiscountPct% −$cashDiscount · taxable $taxable · GST $tax\nExtra discount −$extraDiscount · credit note −$creditNote';
  }

  @override
  String totalAmount(Object total) {
    return 'Total $total';
  }

  @override
  String get purchased => 'Purchased';

  @override
  String get outstanding => 'Outstanding';

  @override
  String get creditNotes => 'Credit notes';

  @override
  String get lastBill => 'Last bill';

  @override
  String get lastPaid => 'Last paid';

  @override
  String get selectADistributorFirst => 'Select a distributor first.';

  @override
  String get onlyAnAdministratorCanRecordPayments =>
      'Only an administrator can record payments to distributors.';

  @override
  String payName(Object name) {
    return 'Pay $name';
  }

  @override
  String outstandingAmount(Object balance) {
    return 'Outstanding $balance';
  }

  @override
  String get amountPaidRequired => 'Amount paid (₹) *';

  @override
  String paymentToRecorded(Object name) {
    return 'Payment to $name recorded.';
  }

  @override
  String get noDistributorsYet => 'No distributors yet.';

  @override
  String get recordPaymentMade => 'Record payment made';

  @override
  String get paymentsMade => 'Payments made';

  @override
  String get noPaymentsRecordedYet => 'No payments recorded yet.';

  @override
  String get batchRequired => 'Batch *';

  @override
  String get expiryRequired => 'Expiry *';

  @override
  String get qtyPacksRequired => 'Qty (packs) *';

  @override
  String get free => 'Free';

  @override
  String get ratePackRequired => 'Rate/pack ₹ *';

  @override
  String get discPercent => 'Disc %';

  @override
  String get gstPercent => 'GST %';

  @override
  String get mrpRupees => 'MRP ₹';

  @override
  String get salePrice => 'Sale price ₹';

  @override
  String notMatched(Object name) {
    return 'not matched: $name';
  }

  @override
  String get chooseTheProductFromTheList =>
      'Choose the product from the list (add new products in Inventory first).';

  @override
  String isNotOneOfTheShop(Object name) {
    return '\'$name\' is not one of the shop\'s products: pick the matching product above (or add it in Inventory), then Update line.';
  }

  @override
  String get clearPurchase => 'Clear purchase';

  @override
  String get removeAllLines => 'Remove all lines?';

  @override
  String get fixTheLinesMarkedFirstTap =>
      'Fix the lines marked ⚠ first (tap a line to change it).';

  @override
  String savedStockUpdated(Object id, Object invoiceNo, Object total) {
    return '$id saved · $invoiceNo · $total · stock updated';
  }

  @override
  String get distributorBillCsv => 'Distributor bill (CSV)';

  @override
  String get distributorRequired => 'Distributor *';

  @override
  String get newDistributor => 'New distributor';

  @override
  String get invoiceNoRequired => 'Invoice no. *';

  @override
  String get chooseADistributorToSeePast =>
      'Choose a distributor to see past purchases and dues.';

  @override
  String get productRequired => 'Product *';

  @override
  String get updateLine => 'Update line';

  @override
  String get rateIsPerPackBeforeGst =>
      'Rate is per pack before GST. Tap a line below to change it.';

  @override
  String get clearAll => 'Clear all';

  @override
  String get noLinesYetAddThemAbove =>
      'No lines yet — add them above, or import the bill.';

  @override
  String get cashDiscount => 'Cash discount %';

  @override
  String get extraDiscount => 'Extra discount ₹';

  @override
  String get creditNoteRupees => 'Credit note ₹';

  @override
  String available(Object creditNotes) {
    return 'available $creditNotes';
  }

  @override
  String billTotal(Object total) {
    return 'Bill total $total';
  }

  @override
  String batchExpDiscGst(
    Object batch,
    Object expiry,
    Object qty,
    Object free,
    Object rate,
    Object disc,
    Object gst,
  ) {
    return 'Batch $batch · exp $expiry · $qty+$free × ₹$rate · disc $disc% · GST $gst%';
  }

  @override
  String get removeLine => 'Remove line';

  @override
  String column(Object i) {
    return 'Column $i';
  }

  @override
  String get matchTheBillSColumns => 'Match the bill\'s columns';

  @override
  String foundPhoebixGuessedTheColumnsFrom(Object row) {
    return '$row found. Phoebix guessed the columns from their headings; change any that are wrong.';
  }

  @override
  String get notInFile => '(not in file)';

  @override
  String get importLines => 'Import lines';

  @override
  String get chooseAProductAndBatch => 'Choose a product and batch.';

  @override
  String get enterHowManyToReturn => 'Enter how many to return.';

  @override
  String get chooseTheDistributorTheGoodsGo =>
      'Choose the distributor the goods go back to.';

  @override
  String savedCreditNoteFromUseIt(
    Object id,
    Object total,
    Object distributorName,
  ) {
    return '$id saved · credit note $total from $distributorName — use it on their next bill.';
  }

  @override
  String get expiredAndExpiringWithin90Days =>
      'Expired and expiring within 90 days';

  @override
  String get nothingIsExpiredOrCloseTo =>
      'Nothing is expired or close to expiry.';

  @override
  String addToTheReturn(Object name) {
    return 'Add $name to the return';
  }

  @override
  String get returnToDistributor => 'Return to distributor';

  @override
  String get reason => 'Reason';

  @override
  String get anyBatch => 'Any batch:';

  @override
  String exp(Object batch, Object expiry, Object stock) {
    return '$batch · exp $expiry · $stock';
  }

  @override
  String get looseUnits => '+ loose units';

  @override
  String get blankTheCost => 'Blank: the cost';

  @override
  String get add => 'Add';

  @override
  String get nothingInThisReturnYet => 'Nothing in this return yet.';

  @override
  String get remove => 'Remove';

  @override
  String get saveReturnCreditNote => 'Save return / credit note';

  @override
  String get creditNote => 'Credit note';

  @override
  String get pastReturns => 'Past returns';

  @override
  String get noReturnsYet => 'No returns yet.';

  @override
  String distributorsSummary(Object bills, Object owed, Object credit) {
    return '$bills · you owe $owed · credit notes $credit';
  }

  @override
  String lastOn(Object date) {
    return 'last $date';
  }

  @override
  String creditAmount(Object amount) {
    return 'credit $amount';
  }

  @override
  String imported(Object lines) {
    return 'Imported $lines';
  }

  @override
  String needAProductChosen(Object n) {
    return '$n need a product chosen';
  }

  @override
  String distributorSummary(
    Object bills,
    Object amount,
    Object last,
    Object balance,
    Object credit,
    Object gstin,
  ) {
    return '$bills ($amount)$last · outstanding $balance · credit notes $credit$gstin';
  }

  @override
  String purchaseTotals(
    Object lines,
    Object toFix,
    Object gross,
    Object discounts,
    Object taxable,
    Object tax,
    Object extra,
    Object creditNote,
  ) {
    return '$lines$toFix · Gross $gross · Discounts −$discounts · Taxable $taxable · GST $tax\nExtra −$extra · Credit note −$creditNote';
  }

  @override
  String toFix(Object n) {
    return ' (+$n to fix)';
  }

  @override
  String get savePurchase => 'Save purchase';

  @override
  String get ratePack => 'Rate/pack ₹';

  @override
  String get atCost => 'at cost';

  @override
  String ratePerPack(Object rate) {
    return '₹$rate per pack';
  }

  @override
  String get damaged => 'Damaged';

  @override
  String get wrongItem => 'Wrong item';

  @override
  String get other => 'Other';

  @override
  String get overview => 'Overview';

  @override
  String get salesBills => 'Sales bills';

  @override
  String get paymentsDues => 'Payments & dues';

  @override
  String get shifts => 'Shifts';

  @override
  String get h1XRegisters => 'H1 / X registers';

  @override
  String get salesReturnsStockGstPaymentsAnd =>
      'Sales, returns, stock, GST, payments and shifts · Ctrl+F1 sales report';

  @override
  String get exportSalesCsv => 'Export sales CSV';

  @override
  String get paymentMix => 'Payment mix';

  @override
  String get method => 'Method';

  @override
  String get inventoryValueByCategory => 'Inventory value by category';

  @override
  String get noStockYet => 'No stock yet.';

  @override
  String get netSalesAfterReturns => 'Net sales (after returns)';

  @override
  String get invoices => 'Invoices';

  @override
  String get averageBasket => 'Average basket';

  @override
  String get inventoryValueSalePrice => 'Inventory value (sale price)';

  @override
  String get grossProfitKnownCost => 'Gross profit (known cost)';

  @override
  String get margin => 'Margin';

  @override
  String profitCountsOnlyItemsWhoseBatch(Object unknownCostSales) {
    return 'Profit counts only items whose batch has a purchase rate (entered through Purchases); $unknownCostSales of sales had no known cost.';
  }

  @override
  String get pay => 'Pay';

  @override
  String get returned => 'Returned';

  @override
  String get soldBy => 'Sold by';

  @override
  String get selectABillFirst => 'Select a bill first.';

  @override
  String get noPrescriptionWasAttachedToThis =>
      'No prescription was attached to this bill.';

  @override
  String cancelTheStockGoesBackTo(Object id) {
    return 'Cancel $id? The stock goes back to inventory and the customer\'s points are reversed.';
  }

  @override
  String saleCancelledWithNote(Object id, Object note) {
    return '$id cancelled.\n\n$note';
  }

  @override
  String salesSummary(Object bill, Object total, Object returned) {
    return '$bill · $total · returned $returned';
  }

  @override
  String get noBillsInThisPeriod => 'No bills in this period.';

  @override
  String get returnItems => 'Return items';

  @override
  String get repeatBill => 'Repeat bill';

  @override
  String get toEditABillCancelIt =>
      'To edit a bill: cancel it, then Repeat bill and change it.';

  @override
  String get openInvoice => 'Open invoice';

  @override
  String get savePrescription => 'Save prescription';

  @override
  String get number => 'No.';

  @override
  String get customerDistributor => 'Customer / distributor';

  @override
  String get refundReason => 'Refund / reason';

  @override
  String fromCustomersToDistributors(
    Object toCustomers,
    Object toDistributors,
  ) {
    return 'From customers $toCustomers · to distributors $toDistributors';
  }

  @override
  String get noReturnsInThisPeriod => 'No returns in this period.';

  @override
  String get valueAtCost => 'Value at cost';

  @override
  String get atPrice => 'At price';

  @override
  String get atMrp => 'At MRP';

  @override
  String get stockAtCost => 'Stock at cost';

  @override
  String get atSellingPrice => 'At selling price';

  @override
  String get noProductsYet => 'No products yet.';

  @override
  String get someBatchesHaveNoPurchaseRate =>
      '* some batches have no purchase rate yet, so their cost is not counted.';

  @override
  String get gstRate => 'GST rate';

  @override
  String get salesTaxable => 'Sales taxable';

  @override
  String get outputGst => 'Output GST';

  @override
  String get purchasesTaxable => 'Purchases taxable';

  @override
  String get inputGst => 'Input GST';

  @override
  String get net => 'Net';

  @override
  String get gstOnSalesOutput => 'GST on sales (output)';

  @override
  String get gstOnPurchasesInput => 'GST on purchases (input)';

  @override
  String get netGstPayable => 'Net GST payable';

  @override
  String get noTaxableSalesOrPurchasesIn =>
      'No taxable sales or purchases in this period.';

  @override
  String gstRateTile(Object cells) {
    return 'GST $cells';
  }

  @override
  String outputInput(Object cells, Object cells2) {
    return 'Output $cells · input $cells2';
  }

  @override
  String get salesAreNetOfCustomerReturns =>
      'Sales are net of customer returns; purchases net of returns to distributors. Use this as a summary for your GST return — your accountant files GSTR-1 / GSTR-3B.';

  @override
  String get salesByPaymentMode => 'Sales by payment mode';

  @override
  String get noSalesInThisPeriod => 'No sales in this period.';

  @override
  String get moneyReceivedAndPaid => 'Money received and paid';

  @override
  String get fromTo => 'From / to';

  @override
  String get noMoneyReceivedOrPaidIn =>
      'No money received or paid in this period.';

  @override
  String get paidOut => 'Paid out';

  @override
  String get receivedFromCustomers => 'Received from customers';

  @override
  String get paidToDistributors => 'Paid to distributors';

  @override
  String get pharmacist => 'Pharmacist';

  @override
  String get opened => 'Opened';

  @override
  String get closed => 'Closed';

  @override
  String get sales => 'Sales';

  @override
  String get cashSales => 'Cash sales';

  @override
  String get expectedCash => 'Expected cash';

  @override
  String get counted => 'Counted';

  @override
  String get difference => 'Difference';

  @override
  String get eachPharmacistOpensAShiftWith =>
      'Each pharmacist opens a shift with the cash in the drawer and closes it with a count (menu → Start shift). Administrators see every shift.';

  @override
  String get noShiftsYet => 'No shifts yet.';

  @override
  String expectedCounted(Object bill, Object cells, Object cells2) {
    return '$bill · expected $cells · counted $cells2';
  }

  @override
  String get patient => 'Patient';

  @override
  String get patientAddress => 'Patient address';

  @override
  String get prescriber => 'Prescriber';

  @override
  String get regNo => 'Reg. no.';

  @override
  String get prescriberAddress => 'Prescriber address';

  @override
  String get qty => 'Qty';

  @override
  String invoiceCancelled(Object invoice) {
    return '$invoice (cancelled)';
  }

  @override
  String get scheduleH1 => 'Schedule H1';

  @override
  String get scheduleX => 'Schedule X';

  @override
  String get eachSaleOfAScheduleH1 =>
      'Each sale of a Schedule H1 or X medicine, with the patient and prescriber as the bill recorded them. Keep the register for three years from the last entry.';

  @override
  String registerTile(
    Object cells,
    Object cells2,
    Object cells3,
    Object cells4,
  ) {
    return '$cells · $cells2 · $cells3 · Dr $cells4';
  }

  @override
  String get low => 'Low';

  @override
  String get outOfStock => 'Out of stock';

  @override
  String noScheduleMedicinesSoldInThis(Object schedule) {
    return 'No Schedule $schedule medicines sold in this period.';
  }

  @override
  String get storeName => 'Store name';

  @override
  String get branch => 'Branch';

  @override
  String get city => 'City';

  @override
  String get pinCode => 'PIN code';

  @override
  String get invoicePrefix => 'Invoice prefix';

  @override
  String get registeredPharmacist => 'Registered pharmacist';

  @override
  String get pharmacyCouncilRegNo => 'Pharmacy Council reg. no.';

  @override
  String get accountHolder => 'Account holder';

  @override
  String get bankName => 'Bank name';

  @override
  String get accountNumber => 'Account number';

  @override
  String get ifsc => 'IFSC';

  @override
  String get upiId => 'UPI ID';

  @override
  String get businessNameRequired => 'Business name *';

  @override
  String get asRegisteredForExampleSriLakshmi =>
      'As registered, for example Sri Lakshmi Medicals';

  @override
  String get ownerNameRequired => 'Owner name *';

  @override
  String get mobileRequired => 'Mobile *';

  @override
  String get emailRequired => 'Email *';

  @override
  String get yourLicenceKeyIsSentHere => 'Your licence key is sent here';

  @override
  String get pan => 'PAN';

  @override
  String get storeNameRequired => 'Store name *';

  @override
  String get printedOnBills => 'Printed on bills';

  @override
  String get addressRequired => 'Address *';

  @override
  String get cityRequired => 'City *';

  @override
  String get stateRequired => 'State *';

  @override
  String get pinCodeRequired => 'PIN code *';

  @override
  String get storePhone => 'Store phone';

  @override
  String get drugLicenceNoForm20Required => 'Drug licence no. (Form 20) *';

  @override
  String get yyyyMmDdAsOnThe => 'YYYY-MM-DD, as on the licence';

  @override
  String get forCustomersToPayByUpi =>
      'For customers to pay by UPI, for example store@okbank';

  @override
  String get business => 'Business';

  @override
  String get store => 'Store';

  @override
  String get bankAccount => 'Bank account';

  @override
  String get review => 'Review';

  @override
  String get removed => 'Removed';

  @override
  String get licencesAndPharmacistSaved => 'Licences and pharmacist saved.';

  @override
  String get storeProfileSaved => 'Store profile saved.';

  @override
  String get bankDetailsSaved => 'Bank details saved.';

  @override
  String get phonesAndTabletsCanConnectNow =>
      'Phones and tablets can connect now.';

  @override
  String get phonesTabletsSettingSaved => 'Phones & tablets setting saved.';

  @override
  String isPairedSignInOnIt(Object paired) {
    return '$paired is paired. Sign in on it to start billing.';
  }

  @override
  String readyForPhonesAtIfWindows(Object address, Object port) {
    return 'Ready for phones at $address:$port. If Windows asks, allow Phoebix on private networks.';
  }

  @override
  String get offPhonesAndTabletsCannotConnect =>
      'Off. Phones and tablets cannot connect.';

  @override
  String get removeDevice => 'Remove device';

  @override
  String get removeThisDeviceItStopsWorking =>
      'Remove this device? It stops working at once and must be paired again to use Phoebix.';

  @override
  String get deviceRemoved => 'Device removed.';

  @override
  String get storeProfileAndBankAccountFor =>
      'Store profile and bank account for payments · administrators only';

  @override
  String get storeBankBackupsLicenceOnlinePayments =>
      'Store, bank, backups, licence, online payments and phones & tablets · administrators only';

  @override
  String get storeProfile => 'Store profile';

  @override
  String get printedAtTheTopOfEvery =>
      'Printed at the top of every invoice. Bills are a TAX INVOICE once the GSTIN is set.';

  @override
  String get saveStoreProfile => 'Save store profile';

  @override
  String get drugLicencesPharmacist => 'Drug licences & pharmacist';

  @override
  String get theLicencesTheStateDrugsControl =>
      'The licences the State Drugs Control Administration issued to this shop, printed on every invoice. Fill in only the forms you hold. Phoebix warns 60 days before one lapses.';

  @override
  String licenceForm(Object form, Object form2) {
    return 'Form $form · $form2';
  }

  @override
  String formLicenceNo(Object form) {
    return 'Form $form licence no.';
  }

  @override
  String get validUpTo => 'Valid up to';

  @override
  String get refuseScheduleHWithoutADoctor =>
      'Refuse Schedule H without a doctor or prescription';

  @override
  String get offTheCounterIsWarnedAnd =>
      'Off: the counter is warned and can still bill. Schedule H1 and X are always checked.';

  @override
  String get saveLicences => 'Save licences';

  @override
  String get bankDetailsForPayments => 'Bank details for payments';

  @override
  String get shownOnInvoicesAsPayTo =>
      'Shown on invoices as \'Pay to\'. Leave all blank to show none.';

  @override
  String get accountType => 'Account type';

  @override
  String get saveBankDetails => 'Save bank details';

  @override
  String get phonesTablets => 'Phones & tablets';

  @override
  String get letThePhoebixAndroidAppWork =>
      'Let the Phoebix Android app work on this shop\'s data over the shop Wi-Fi. This PC stays the master copy: bills made on a phone appear here at once. Keep Phoebix open on this PC while phones are in use.';

  @override
  String get allowPhonesAndTablets => 'Allow phones and tablets';

  @override
  String get port => 'Port';

  @override
  String get device => 'Device';

  @override
  String get paired => 'Paired';

  @override
  String get lastUsed => 'Last used';

  @override
  String get noPhonesOrTabletsPairedYet => 'No phones or tablets paired yet.';

  @override
  String pairedLastUsed(Object cells, Object cells2) {
    return 'paired $cells · last used $cells2';
  }

  @override
  String get turnOnAllowPhonesAndTablets =>
      'Turn on \'Allow phones and tablets\' and Save first.';

  @override
  String get pairAPhoneOrTablet => 'Pair a phone or tablet…';

  @override
  String get pairAPhoneOrTabletTitle => 'Pair a phone or tablet';

  @override
  String get n1ConnectThePhoneToThis =>
      '1. Connect the phone to this shop\'s Wi-Fi.\n2. Open the Phoebix app and tap \'Scan the PC\'s code\'.\n3. Point the camera at this code.';

  @override
  String get noCameraCopyThisTextInto =>
      'No camera? Copy this text into the app instead:';

  @override
  String theCodeWorksOnceUntil(Object expires) {
    return 'The code works once, until $expires.';
  }

  @override
  String get registerYourPharmacy => 'Register your pharmacy';

  @override
  String registrationStep(Object step, Object stepCount, Object step2) {
    return 'Step $step of $stepCount: $step2';
  }

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get sendAndContinue => 'Send and continue';

  @override
  String get tellUsWhoOwnsThePharmacy =>
      'Tell us who owns the pharmacy. We use these details to issue your licence key.';

  @override
  String get businessType => 'Business type';

  @override
  String get optionalTheAccountPrintedOnBills =>
      'Optional. The account printed on bills as \"Pay to\". You can add or change it later in Settings.';

  @override
  String get edit => 'Edit';

  @override
  String editSection(Object title) {
    return 'Edit $title';
  }

  @override
  String get notGiven => 'Not given';

  @override
  String sendAndContinueEmailsTheseDetails(Object to) {
    return '\"Send and continue\" emails these details to $to to request your licence key, then opens licence activation. Bank details stay on this computer and are not emailed.';
  }

  @override
  String get registrationSavedEmailNotSent =>
      'Registration saved, email not sent';

  @override
  String get theRegistrationEmailCouldNotBe =>
      'The registration email could not be sent.';

  @override
  String yourDetailsAreSavedOnThis(Object to) {
    return 'Your details are saved on this computer. You can also copy them and email them to $to yourself.';
  }

  @override
  String get continueToActivation => 'Continue to activation';

  @override
  String get registrationDetailsCopiedPasteThemInto =>
      'Registration details copied. Paste them into an email.';

  @override
  String get backupSaved => 'Backup saved.';

  @override
  String get backupSavedAndCopiedToThe =>
      'Backup saved (and copied to the cloud folder).';

  @override
  String get licensed => 'Licensed';

  @override
  String licenceValidUntilWorksOfflineUntil(
    Object until,
    Object offline,
    Object checked,
  ) {
    return 'Licence valid until $until · works offline until $offline · last online check $checked';
  }

  @override
  String get noExpiry => 'no expiry';

  @override
  String lastSentSummary(Object when, Object waiting, Object server) {
    return 'Last sent $when · $waiting · $server';
  }

  @override
  String get never => 'never';

  @override
  String get nothingWaiting => 'nothing waiting';

  @override
  String changesWaiting(Object n) {
    return '$n changes waiting';
  }

  @override
  String onTheNewSalePageOffers(Object mode) {
    return 'On: the New Sale page offers UPI and card payments through PhonePe ($mode).';
  }

  @override
  String get live => 'live';

  @override
  String get testMode => 'test mode';

  @override
  String get backupSettingsSaved => 'Backup settings saved.';

  @override
  String get backupSavedOnThisPcOnly => 'Backup saved on this PC only';

  @override
  String savedTheCopyToTheCloud(Object file, Object cloudError) {
    return 'Saved: $file\n\nThe copy to the cloud folder failed: $cloudError';
  }

  @override
  String get noBackupsHaveBeenSavedYet => 'No backups have been saved yet.';

  @override
  String get restoreBackup => 'Restore backup';

  @override
  String replaceAllCurrentDataWithThis(Object r) {
    return 'Replace ALL current data with this backup?\n\n$r\n\nA safety backup of the current data is taken first. Everyone, phones included, signs in again afterwards.';
  }

  @override
  String get restore => 'Restore';

  @override
  String get backupRestored => 'Backup restored';

  @override
  String theDataIsNowAsIt(Object safetyBackup) {
    return 'The data is now as it was in the backup. Sign in again to continue.\n\nSafety backup of the data before the restore:\n$safetyBackup';
  }

  @override
  String get noBackupHasBeenTakenYet => 'No backup has been taken yet.';

  @override
  String lastBackup(Object lastOk, Object lastStatus) {
    return 'Last backup $lastOk · $lastStatus';
  }

  @override
  String get browse => 'Browse…';

  @override
  String get backups => 'Backups';

  @override
  String get phoebixSavesACopyOfAll =>
      'Phoebix saves a copy of all data every day and when it closes. A cloud folder (Google Drive or OneDrive for desktop) keeps a copy away from this PC too.';

  @override
  String get backupFolder => 'Backup folder';

  @override
  String get chooseTheBackupFolder => 'Choose the backup folder';

  @override
  String get cloudFolderOptional => 'Cloud folder (optional)';

  @override
  String get eGAFolderInsideGoogle =>
      'e.g. a folder inside Google Drive or OneDrive';

  @override
  String get chooseACloudSyncedFolder => 'Choose a cloud-synced folder';

  @override
  String use(Object s) {
    return 'Use $s';
  }

  @override
  String get backupsToKeep => 'Backups to keep';

  @override
  String get backUpAutomatically => 'Back up automatically';

  @override
  String get onceADayAndWhenPhoebix => 'Once a day, and when Phoebix closes';

  @override
  String get ok => 'OK';

  @override
  String get restoreABackup => 'Restore a backup…';

  @override
  String get openBackupFolder => 'Open backup folder';

  @override
  String get saveBackupSettings => 'Save backup settings';

  @override
  String get working => 'Working…';

  @override
  String get backUpNow => 'Back up now';

  @override
  String get chooseAPhoebixBackup => 'Choose a Phoebix backup';

  @override
  String get restoreABackupTitle => 'Restore a backup';

  @override
  String get backup => 'Backup';

  @override
  String get where => 'Where';

  @override
  String get savedAt => 'Saved';

  @override
  String get size => 'Size';

  @override
  String get noBackupsFoundInTheBackup =>
      'No backups found in the backup folders.';

  @override
  String get chooseAnotherFile => 'Choose another file…';

  @override
  String get licenceCheckedOnline => 'Licence checked online.';

  @override
  String get couldNotReachTheLicenceServer =>
      'Could not reach the licence server; using the saved licence.';

  @override
  String get deactivateThisComputer => 'Deactivate this computer';

  @override
  String get releaseThisComputerSLicenceSo =>
      'Release this computer\'s licence so it can be activated on another computer?\n\nPhoebix will ask for the licence key the next time it is used here. Needs internet.';

  @override
  String get deactivate => 'Deactivate';

  @override
  String licenceKeyComputerId(Object keyHint, Object fingerprint) {
    return 'Licence key $keyHint · computer ID $fingerprint';
  }

  @override
  String get licence => 'Licence';

  @override
  String get deactivateThisComputerButton => 'Deactivate this computer…';

  @override
  String get checking => 'Checking…';

  @override
  String get checkLicenceNow => 'Check licence now';

  @override
  String get disconnectFromTheHeadOffice => 'Disconnect from the head office';

  @override
  String get stopSendingThisBranchSBills =>
      'Stop sending this branch\'s bills, stock and accounts to the head office?\n\nNothing is deleted here. To connect again you need a new enrolment code.';

  @override
  String get disconnectedFromTheHeadOffice =>
      'Disconnected from the head office.';

  @override
  String get forAPharmacyWithSeveralBranches =>
      'For a pharmacy with several branches: this computer sends its bills, stock and accounts to the head office, where the owner sees every branch together. Billing never waits for it, and works offline as before.';

  @override
  String get headOfficeAddress => 'Head-office address';

  @override
  String get enrolmentCode => 'Enrolment code';

  @override
  String get connectedToTheHeadOffice => 'Connected to the head office.';

  @override
  String get connecting => 'Connecting…';

  @override
  String connectedToAs(Object orgName, Object branchName) {
    return '✔ Connected to $orgName as $branchName';
  }

  @override
  String get disconnectButton => 'Disconnect…';

  @override
  String get sentToTheHeadOffice => 'Sent to the head office.';

  @override
  String get syncNow => 'Sync now';

  @override
  String get headOffice => 'Head office';

  @override
  String get phonepeSettingsSaved => 'PhonePe settings saved.';

  @override
  String get onlinePaymentsPhonepe => 'Online payments (PhonePe)';

  @override
  String get upiAndCardPaymentsAtThe =>
      'UPI and card payments at the counter through PhonePe. Enter the keys from the PhonePe business dashboard (Developer settings). Use Test until a payment has gone through.';

  @override
  String get testSandbox => 'Test (sandbox)';

  @override
  String get liveProduction => 'Live (production)';

  @override
  String get clientId => 'Client ID';

  @override
  String get clientVersion => 'Client version';

  @override
  String get clientSecret => 'Client secret';

  @override
  String get savedTypeToReplace => 'Saved · type to replace';

  @override
  String get offEnterAllThreeKeysTo =>
      'Off: enter all three keys to take UPI and card payments through PhonePe.';

  @override
  String get savePhonepeSettings => 'Save PhonePe settings';

  @override
  String batchLine(
    Object qty,
    Object price,
    Object batch,
    Object expiry,
    Object gst,
  ) {
    return '$qty × $price · batch $batch · exp $expiry · GST $gst%';
  }

  @override
  String discSuffix(Object disc) {
    return ' · disc $disc';
  }
}
