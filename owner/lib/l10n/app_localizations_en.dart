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
  String get changePassword => 'Change password';

  @override
  String get signOut => 'Sign out';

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
  String get never => 'never';

  @override
  String get justNow => 'just now';

  @override
  String minutesAgo(int n) {
    return '$n min ago';
  }

  @override
  String hoursAgo(int n) {
    return '$n h ago';
  }

  @override
  String daysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String get alertSettingsSaved => 'Alert settings saved.';

  @override
  String get alerts => 'Alerts';

  @override
  String get whatNeedsALookAtThe => 'What needs a look at the branches';

  @override
  String get refresh => 'Refresh';

  @override
  String get settings => 'Settings';

  @override
  String get all => 'All';

  @override
  String get openNow => 'Open now';

  @override
  String get nothingOpenEveryBranchIsSyncing =>
      'Nothing open: every branch is syncing and its stock is fine.';

  @override
  String get noAlertsInTheLast30 => 'No alerts in the last 30 days.';

  @override
  String get openAlertsStayUntilTheyClear =>
      'Open alerts stay until they clear; the rest are kept for 30 days.';

  @override
  String cleared(Object cleared) {
    return 'cleared $cleared';
  }

  @override
  String get newWord => 'New';

  @override
  String get notifications => 'Notifications';

  @override
  String get notifyThisBrowser => 'Notify this browser';

  @override
  String get alertSettings => 'Alert settings';

  @override
  String get raiseRefundsOfOrMore => 'Raise refunds of (₹) or more';

  @override
  String get leaveItEmptyToStopRefund =>
      'Leave it empty to stop refund alerts. Cancelled bills, low and expiring stock, and branches that stop syncing are always raised.';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get signIn => 'Sign in';

  @override
  String get headOfficeAddress => 'Head-office address';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get signingIn => 'Signing in…';

  @override
  String get vasistaTechGivesYouYourUsername =>
      'Vasista Tech gives you your username and a temporary password.';

  @override
  String get passwordChanged => 'Password changed.';

  @override
  String get current => 'Current';

  @override
  String get chooseYourPassword => 'Choose your password';

  @override
  String get youSignedInWithATemporary =>
      'You signed in with a temporary password. Choose your own before you go on: 8 characters or more.';

  @override
  String get currentTemporaryPassword => 'Current (temporary) password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get newPasswordAgain => 'New password again';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get stock => 'Stock';

  @override
  String get sales => 'Sales';

  @override
  String get transfers => 'Transfers';

  @override
  String get products => 'Products';

  @override
  String get staff => 'Staff';

  @override
  String get account => 'Account';

  @override
  String alertsNew(Object unread) {
    return 'Alerts: $unread new';
  }

  @override
  String sent(Object lastPushAt, Object address) {
    return 'Sent $lastPushAt$address';
  }

  @override
  String get paymentDueToDistributor => 'Payment due to distributor';

  @override
  String get alertsStockExpiryAndPayments =>
      'Alerts — stock, expiry and payments';

  @override
  String get nothingNeedsAttention => 'Nothing needs attention.';

  @override
  String get recentBills => 'Recent bills';

  @override
  String get noBillsYet => 'No bills yet.';

  @override
  String get salesLast7Days => 'Sales — last 7 days';

  @override
  String get todaySSales => 'Today\'s sales';

  @override
  String get billsToday => 'Bills today';

  @override
  String get customers => 'Customers';

  @override
  String get customersOwe => 'Customers owe';

  @override
  String get owedToDistributors => 'Owed to distributors';

  @override
  String get tryAgain => 'Try again';

  @override
  String showingTheLastFigures(Object message) {
    return 'Showing the last figures: $message';
  }

  @override
  String asEachBranchLastSentIt(Object orgName, Object day) {
    return '$orgName · $day · as each branch last sent it';
  }

  @override
  String get branches => 'Branches';

  @override
  String get noBranchHasConnectedYetConnect =>
      'No branch has connected yet. Connect one under Settings → Head office on its PC.';

  @override
  String get branch => 'Branch';

  @override
  String get today => 'Today';

  @override
  String get bills => 'Bills';

  @override
  String get lastSent => 'Last sent';

  @override
  String billsAlertsSent(Object cells, Object cells2, Object cells3) {
    return '$cells bills · $cells2 alerts · sent $cells3';
  }

  @override
  String get salesLast7DaysAllBranches => 'Sales — last 7 days, all branches';

  @override
  String get stockAlerts => 'Stock alerts';

  @override
  String andMoreOpenABranchTo(Object alerts) {
    return 'and $alerts more: open a branch to see all.';
  }

  @override
  String get n1Branch => '1 branch';

  @override
  String branches2(Object linked) {
    return '$linked branches';
  }

  @override
  String ownPrice(Object ownPrice) {
    return '$ownPrice own price';
  }

  @override
  String countNotUpdatedYet(Object behind) {
    return '$behind not updated yet';
  }

  @override
  String get onItsWay => 'On its way';

  @override
  String get notLinkedYet => 'Not linked yet';

  @override
  String get keepsItsOwnPrice => 'Keeps its own price';

  @override
  String get headOfficePrice => 'Head office price';

  @override
  String get importProductsFrom => 'Import products from';

  @override
  String importFrom(Object name) {
    return 'Import from $name';
  }

  @override
  String addSProductsToTheCentral(Object name) {
    return 'Add $name\'s products to the central list? Products already in it stay as they are. Every branch is sent the new ones at its next sync.';
  }

  @override
  String get importWord => 'Import';

  @override
  String addedProductsFrom(Object added, Object name) {
    return 'Added $added products from $name.';
  }

  @override
  String addedProductsFromWereAlreadyIn(
    Object added,
    Object name,
    Object skipped,
  ) {
    return 'Added $added products from $name ($skipped were already in the list).';
  }

  @override
  String get oneListForEveryBranchThey =>
      'One list for every branch: they take these details, and these prices unless they keep their own';

  @override
  String get importFromABranch => 'Import from a branch';

  @override
  String get newProduct => 'New product';

  @override
  String get searchNameBrandBarcode => 'Search name, brand, barcode';

  @override
  String get theListIsEmptyStartIt =>
      'The list is empty. Start it with Import from a branch, or add a product with New product.';

  @override
  String get theListIsEmptyAnOwner =>
      'The list is empty. An owner can start it.';

  @override
  String get product => 'Product';

  @override
  String get price => 'Price';

  @override
  String get mrp => 'MRP';

  @override
  String get noProductsMatch => 'No products match.';

  @override
  String get coralABranchHasNotTaken =>
      'Coral: a branch has not taken the latest price yet.';

  @override
  String onlyTheFirstAreShownSearch(Object productCount) {
    return 'Only the first $productCount are shown: search to find others.';
  }

  @override
  String get edit => 'Edit';

  @override
  String get details => 'Details';

  @override
  String priceMrpGst(Object price, Object mrp, Object gst) {
    return 'Price $price · MRP $mrp · GST $gst%';
  }

  @override
  String get soldByTheUnit => 'Sold by the unit';

  @override
  String toAPackSoldLooseToo(Object pack) {
    return '$pack to a pack, sold loose too';
  }

  @override
  String toAPack(Object pack) {
    return '$pack to a pack';
  }

  @override
  String get noBarcode => 'No barcode';

  @override
  String barcode(Object barcode) {
    return 'Barcode $barcode';
  }

  @override
  String get atEachBranch => 'At each branch';

  @override
  String get aBranchTakesAChangeAt =>
      'A branch takes a change at its next sync. One that keeps its own price sets it in the branch app (the product\'s Own price at this branch).';

  @override
  String savedEveryBranchTakesItAt(Object name) {
    return '$name saved: every branch takes it at its next sync.';
  }

  @override
  String edit2(Object name) {
    return 'Edit $name';
  }

  @override
  String get everyBranchTakesItAtIts =>
      'Every branch takes it at its next sync, and the price unless it keeps its own';

  @override
  String get productNameRequired => 'Product name *';

  @override
  String get brandPack => 'Brand · pack';

  @override
  String get manufacturer => 'Manufacturer';

  @override
  String get compositionSaltStrength => 'Composition (salt + strength)';

  @override
  String get barcode2 => 'Barcode';

  @override
  String get category => 'Category';

  @override
  String get hsnCode => 'HSN code';

  @override
  String get tabletsPerStrip1IfNot => 'Tablets per strip (1 if not sold loose)';

  @override
  String get sellingPricePerStripPackRequired =>
      'Selling price per strip/pack (₹) *';

  @override
  String get mrpPerStripPackRequired => 'MRP per strip/pack (₹) *';

  @override
  String get gstRequired => 'GST % *';

  @override
  String get allowLooseTabletSale => 'Allow loose tablet sale';

  @override
  String get saveProduct => 'Save product';

  @override
  String get salesByBranch => 'Sales by branch';

  @override
  String toCancelledBillsLeftOut(Object start, Object end) {
    return '$start to $end · cancelled bills left out';
  }

  @override
  String get items => 'Items';

  @override
  String get refunds => 'Refunds';

  @override
  String get howCustomersPaid => 'How customers paid';

  @override
  String get noBranchesToShow => 'No branches to show.';

  @override
  String billsItemsRefunds(
    Object cells,
    Object cells2,
    Object cells3,
    Object cells4,
  ) {
    return '$cells bills · $cells2 items · refunds $cells3\n$cells4';
  }

  @override
  String get administrator => 'Administrator';

  @override
  String get cashier => 'Cashier';

  @override
  String newAccount(Object username, Object name, Object role) {
    return 'New account $username ($name, $role)';
  }

  @override
  String switchOn(Object username) {
    return 'Switch $username on';
  }

  @override
  String switchOff(Object username) {
    return 'Switch $username off';
  }

  @override
  String newPasswordFor(Object username) {
    return 'New password for $username';
  }

  @override
  String aChangeTo(Object username) {
    return 'A change to $username';
  }

  @override
  String get temporaryPassword => 'Temporary password';

  @override
  String giveThisTemporaryPassword(Object username) {
    return 'Give $username this temporary password:';
  }

  @override
  String itWorksAtOnceTheBranch(Object branch, Object username) {
    return 'It works at $branch once the branch has synced (within a minute while it is online). $username chooses their own password at the first sign-in. It is not shown again.';
  }

  @override
  String get done => 'Done';

  @override
  String at(Object username, Object branchName) {
    return '$username at $branchName';
  }

  @override
  String get switchOff2 => 'Switch off';

  @override
  String get switchOn2 => 'Switch on';

  @override
  String switchOff3(Object username) {
    return 'Switch off $username';
  }

  @override
  String cannotSignInAtOnceIt(Object username, Object branchName) {
    return '$username cannot sign in at $branchName once it has synced. Bills they made are kept.';
  }

  @override
  String isSwitchedOffAtSNext(Object username, Object branchName) {
    return '$username is switched off at $branchName\'s next sync.';
  }

  @override
  String isSwitchedOnAtSNext(Object username, Object branchName) {
    return '$username is switched on at $branchName\'s next sync.';
  }

  @override
  String giveANewTemporaryPasswordTheir(Object username, Object branchName) {
    return 'Give $username a new temporary password? Their current password stops working once $branchName has synced.';
  }

  @override
  String get branchStaff => 'Branch staff';

  @override
  String get theAccountsAtEachBranchAs =>
      'The accounts at each branch, as it last sent them. A change reaches a branch at its next sync';

  @override
  String get addStaff => 'Add staff';

  @override
  String get noBranchesYouLookAfterYet => 'No branches you look after yet.';

  @override
  String lastSent2(Object name, Object lastPushAt) {
    return '$name · last sent $lastPushAt';
  }

  @override
  String get name => 'Name';

  @override
  String get role => 'Role';

  @override
  String get switchedOff => 'Switched off';

  @override
  String get mustChooseAPassword => 'Must choose a password';

  @override
  String get active => 'Active';

  @override
  String hasNotSentItsAccountsYet(Object name) {
    return '$name has not sent its accounts yet.';
  }

  @override
  String onItsWay2(Object w) {
    return 'On its way: $w';
  }

  @override
  String get chooseTheBranch => 'Choose the branch.';

  @override
  String get aNewAccountAtABranch =>
      'A new account at a branch, with a temporary password to hand over';

  @override
  String get fullName => 'Full name';

  @override
  String get lettersDigits => 'Letters, digits, . - _';

  @override
  String get addAccount => 'Add account';

  @override
  String get lowStock => 'Low stock';

  @override
  String get expiringSoon => 'Expiring soon';

  @override
  String get stockAcrossBranches => 'Stock across branches';

  @override
  String get asEachBranchLastSentIt2 => 'As each branch last sent it';

  @override
  String get total => 'Total';

  @override
  String get lowStockExpiringSoon => '↓ low stock   ⌛ expiring soon';

  @override
  String get requested => 'Requested';

  @override
  String get inTransit => 'In transit';

  @override
  String get received => 'Received';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get stockMovedBetweenBranchesTheSending =>
      'Stock moved between branches: the sending branch dispatches it, the receiving branch receives it';

  @override
  String get newTransfer => 'New transfer';

  @override
  String get transfer => 'Transfer';

  @override
  String get from => 'From';

  @override
  String get to => 'To';

  @override
  String get status => 'Status';

  @override
  String get note => 'Note';

  @override
  String get noTransfersYetStartOneWith =>
      'No transfers yet. Start one with New transfer.';

  @override
  String itemCount(Object cells) {
    return '$cells items';
  }

  @override
  String get coralLessArrivedThanWasSent =>
      'Coral: less arrived than was sent.';

  @override
  String askedBy(Object createdBy, Object T) {
    return 'Asked by $createdBy · $T';
  }

  @override
  String dispatchedBy(Object dispatchedBy, Object T) {
    return 'Dispatched by $dispatchedBy · $T';
  }

  @override
  String receivedBy(Object receivedBy, Object T) {
    return 'Received by $receivedBy · $T';
  }

  @override
  String cancelledBy(Object cancelledBy, Object T) {
    return 'Cancelled by $cancelledBy · $T';
  }

  @override
  String get cancelTransfer => 'Cancel transfer';

  @override
  String cancel2(Object id) {
    return 'Cancel $id';
  }

  @override
  String tellNotToSendThisStock(Object name) {
    return 'Tell $name not to send this stock?';
  }

  @override
  String get progress => 'Progress';

  @override
  String waitingForToDispatchIt(Object name) {
    return 'Waiting for $name to dispatch it.';
  }

  @override
  String waitingForToReceiveIt(Object name) {
    return 'Waiting for $name to receive it.';
  }

  @override
  String get asked => 'Asked';

  @override
  String get sent2 => 'Sent';

  @override
  String askedSentReceived(Object cells, Object cells2, Object cells3) {
    return 'asked $cells · sent $cells2 · received $cells3';
  }

  @override
  String get enterAQuantityForEachProduct =>
      'Enter a quantity for each product, in whole packs and loose units.';

  @override
  String sentToItDispatchesItNext(Object id, Object from) {
    return '$id sent to $from: it dispatches it next.';
  }

  @override
  String get transfersNeedTwoConnectedBranchesThat =>
      'Transfers need two connected branches that you can see.';

  @override
  String get theSendingBranchDispatchesItThen =>
      'The sending branch dispatches it, then the receiving branch receives it';

  @override
  String get addProductsFromTheSendingBranch =>
      'Add products from the sending branch\'s stock below.';

  @override
  String at2(Object name, Object from, Object stock) {
    return '$name\nat $from: $stock';
  }

  @override
  String get packs => 'Packs';

  @override
  String get loose => 'Loose';

  @override
  String remove(Object name) {
    return 'Remove $name';
  }

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get sendTransfer => 'Send transfer';

  @override
  String stockAt(Object from) {
    return 'Stock at $from';
  }

  @override
  String get nothingInStockMatches => 'Nothing in stock matches.';

  @override
  String get add => 'Add';

  @override
  String get searchToFindMore => 'Search to find more.';

  @override
  String get notUpdatedYet => 'Not updated yet';
}
