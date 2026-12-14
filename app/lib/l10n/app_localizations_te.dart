// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class LTe extends L {
  LTe([String locale = 'te']) : super(locale);

  @override
  String get languageName => 'తెలుగు';

  @override
  String get switchLanguage => 'English';

  @override
  String get signOut => 'సైన్ అవుట్';

  @override
  String get startShift => 'షిఫ్ట్ ప్రారంభించండి';

  @override
  String get endShift => 'షిఫ్ట్ ముగించండి';

  @override
  String get noShiftOpen => 'షిఫ్ట్ తెరవలేదు';

  @override
  String shiftOpenSince(String time, String cash) {
    return '$time నుండి షిఫ్ట్ తెరిచి ఉంది\nప్రారంభ నగదు $cash';
  }

  @override
  String get disconnectFromPc => 'PC నుండి డిస్‌కనెక్ట్ చేయండి';

  @override
  String get savingBackupBeforeClosing => 'మూసే ముందు బ్యాకప్ సేవ్ అవుతోంది…';

  @override
  String get search => 'వెతకండి';

  @override
  String waiting(Object n) {
    return '$n వేచి ఉన్నాయి';
  }

  @override
  String get stopUsingThisDeviceWithThe =>
      'ఈ పరికరాన్ని Phoebix PC తో వాడటం ఆపాలా? మళ్ళీ వాడాలంటే, PC లోని సెట్టింగ్‌ల నుండి జత చేయండి.';

  @override
  String get disconnect => 'డిస్‌కనెక్ట్ చేయండి';

  @override
  String get pharmacyBillingInventoryRewards =>
      'ఫార్మసీ బిల్లింగ్, ఇన్వెంటరీ & రివార్డ్‌లు';

  @override
  String get loginId => 'లాగిన్ ID';

  @override
  String get password => 'పాస్‌వర్డ్';

  @override
  String get signIn => 'సైన్ ఇన్';

  @override
  String get theNewPasswordsDoNotMatch => 'కొత్త పాస్‌వర్డ్‌లు సరిపోలడం లేదు.';

  @override
  String get chooseANewPassword => 'కొత్త పాస్‌వర్డ్ ఎంచుకోండి';

  @override
  String get thisAccountUsesATemporaryPassword =>
      'ఈ ఖాతా తాత్కాలిక పాస్‌వర్డ్ వాడుతోంది. కొనసాగడానికి మీ సొంత పాస్‌వర్డ్ (8 లేదా అంతకంటే ఎక్కువ అక్షరాలు) పెట్టుకోండి.';

  @override
  String get currentPassword => 'ప్రస్తుత పాస్‌వర్డ్';

  @override
  String get newPassword => 'కొత్త పాస్‌వర్డ్';

  @override
  String get confirmNewPassword => 'కొత్త పాస్‌వర్డ్ మళ్ళీ నమోదు చేయండి';

  @override
  String get changePassword => 'పాస్‌వర్డ్ మార్చండి';

  @override
  String get save => 'సేవ్ చేయండి';

  @override
  String get hidePassword => 'పాస్‌వర్డ్ దాచండి';

  @override
  String get showPassword => 'పాస్‌వర్డ్ చూపించండి';

  @override
  String get cancel => 'రద్దు చేయండి';

  @override
  String get tryAgain => 'మళ్ళీ ప్రయత్నించండి';

  @override
  String get dashboard => 'డాష్‌బోర్డ్';

  @override
  String get refresh => 'రిఫ్రెష్ చేయండి';

  @override
  String get newSale => 'కొత్త అమ్మకం';

  @override
  String get todaySSales => 'ఈరోజు అమ్మకాలు';

  @override
  String get billsToday => 'ఈరోజు బిల్లులు';

  @override
  String get customers => 'కస్టమర్లు';

  @override
  String get customersOweYou => 'కస్టమర్ల బాకీ';

  @override
  String get youOweDistributors => 'డిస్ట్రిబ్యూటర్లకు మీ బాకీ';

  @override
  String get dataBackup => 'డేటా బ్యాకప్';

  @override
  String get drugLicence => 'డ్రగ్ లైసెన్స్';

  @override
  String get refillReminders => 'రీఫిల్ రిమైండర్లు';

  @override
  String get toSendOnWhatsappCustomersReminders =>
      'WhatsApp లో పంపాలి: కస్టమర్లు → రిమైండర్లు';

  @override
  String get paymentDueToDistributor =>
      'డిస్ట్రిబ్యూటర్‌కు చెల్లించాల్సిన మొత్తం';

  @override
  String get alertsStockExpiryAndPayments =>
      'హెచ్చరికలు — స్టాక్, ఎక్స్‌పైరీ, చెల్లింపులు';

  @override
  String get nothingNeedsAttention => 'పట్టించుకోవాల్సినది ఏమీ లేదు.';

  @override
  String get recentTransactions => 'ఇటీవలి లావాదేవీలు';

  @override
  String get noBillsYet => 'ఇంకా బిల్లులు లేవు.';

  @override
  String get salesLast7Days => 'అమ్మకాలు — గత 7 రోజులు';

  @override
  String get anywhere => 'ఎక్కడైనా';

  @override
  String get newSaleOpensAnotherBillTab =>
      'కొత్త అమ్మకం (ఇప్పటికే కొత్త అమ్మకంలో ఉంటే మరో బిల్ ట్యాబ్ తెరుస్తుంది)';

  @override
  String get newPurchaseBill => 'కొత్త కొనుగోలు బిల్';

  @override
  String get salesReport => 'అమ్మకాల రిపోర్ట్';

  @override
  String get purchaseReport => 'కొనుగోళ్ల రిపోర్ట్';

  @override
  String get globalSearchCalculator => 'అంతటా వెతకడం · కాలిక్యులేటర్';

  @override
  String get thisListOfShortcuts => 'ఈ షార్ట్‌కట్‌ల జాబితా';

  @override
  String get newSaleTitle => 'కొత్త అమ్మకం';

  @override
  String get saveBill => 'బిల్ సేవ్ చేయండి';

  @override
  String get saveAndPrintBill => 'బిల్ సేవ్ చేసి ప్రింట్ చేయండి';

  @override
  String get newBillTab => 'కొత్త బిల్ ట్యాబ్';

  @override
  String get closeBillTab => 'బిల్ ట్యాబ్ మూసివేయండి';

  @override
  String get nextBillTab => 'తదుపరి బిల్ ట్యాబ్';

  @override
  String get substitutesOfSelectedMedicine =>
      'ఎంచుకున్న మందుకు ప్రత్యామ్నాయాలు';

  @override
  String get medicineInfo => 'మందు వివరాలు';

  @override
  String get attachPrescription => 'ప్రిస్క్రిప్షన్ జత చేయండి';

  @override
  String get hideShowBillSummary => 'బిల్ సారాంశం దాచు / చూపించు';

  @override
  String get focusCustomer => 'కస్టమర్ ఫీల్డ్‌కు వెళ్ళండి';

  @override
  String get focusDoctor => 'డాక్టర్ ఫీల్డ్‌కు వెళ్ళండి';

  @override
  String get focusSearchScanBox => 'వెతుకు / స్కాన్ బాక్స్‌కు వెళ్ళండి';

  @override
  String get purchases => 'కొనుగోళ్లు';

  @override
  String get savePurchaseBill => 'కొనుగోలు బిల్ సేవ్ చేయండి';

  @override
  String get importDistributorBillExcelOrCsv =>
      'డిస్ట్రిబ్యూటర్ బిల్ దిగుమతి (Excel లేదా CSV)';

  @override
  String get addLine => 'లైన్ జోడించండి';

  @override
  String get keyboardShortcuts => 'కీబోర్డ్ షార్ట్‌కట్‌లు';

  @override
  String get close => 'మూసివేయండి';

  @override
  String copiedToTheClipboard(Object title) {
    return '$title — క్లిప్‌బోర్డ్‌కు కాపీ అయింది.';
  }

  @override
  String get menu => 'మెనూ';

  @override
  String get searchPhoebix => 'Phoebix లో వెతకండి';

  @override
  String get medicinesCompositionsCustomersDoctorsDistributorsManufacturers =>
      'మందులు, కాంపోజిషన్లు, కస్టమర్లు, డాక్టర్లు, డిస్ట్రిబ్యూటర్లు, తయారీదారులు, బిల్లులు, మెనూలు — లేదా 120*3+45 లాంటి లెక్క టైప్ చేయండి';

  @override
  String get countTheCashInTheDrawer =>
      'బిల్లింగ్ మొదలుపెట్టే ముందు డ్రాయర్‌లోని నగదు లెక్కించండి.';

  @override
  String get cashInDrawerNow => 'ఇప్పుడు డ్రాయర్‌లో నగదు (₹)';

  @override
  String get start => 'ప్రారంభించండి';

  @override
  String get shiftStartedBillsYouMakeAre =>
      'షిఫ్ట్ ప్రారంభమైంది. మీరు చేసే బిల్లులు దీని కింద లెక్కించబడతాయి.';

  @override
  String get noSales => 'అమ్మకాలు లేవు';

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
    return '$bill ($modes). ప్రారంభ నగదు $openingCash, నగదు రీఫండ్‌లు $cashRefunds, నగదుగా వసూలైన బాకీలు $collected, డిస్ట్రిబ్యూటర్లకు చెల్లించిన నగదు $paidOut.\nడ్రాయర్‌లో ఉండాల్సింది: $expectedCash';
  }

  @override
  String get cashCountedInDrawer => 'డ్రాయర్‌లో లెక్కించిన నగదు (₹)';

  @override
  String get note => 'నోట్';

  @override
  String get cashMatches => 'నగదు సరిపోయింది.';

  @override
  String get shiftClosed => 'షిఫ్ట్ ముగిసింది';

  @override
  String expectedCashCounted(
    Object bill,
    Object sales,
    Object expectedCash,
    Object closingCash,
    Object verdict,
  ) {
    return '$bill · $sales\nఉండాల్సిన నగదు $expectedCash · లెక్కించినది $closingCash\n\n$verdict';
  }

  @override
  String get nameRequired => 'పేరు *';

  @override
  String get phoneRequired => 'ఫోన్ *';

  @override
  String get email => 'ఈమెయిల్';

  @override
  String get address => 'చిరునామా';

  @override
  String get state => 'రాష్ట్రం';

  @override
  String get gstin => 'GSTIN';

  @override
  String get drugLicenceNo => 'డ్రగ్ లైసెన్స్ నం.';

  @override
  String get refillRemindersOnWhatsappCustomerAgreed =>
      'WhatsApp లో రీఫిల్ రిమైండర్లు (కస్టమర్ అంగీకరించారు)';

  @override
  String get reminderLanguage => 'రిమైండర్ భాష';

  @override
  String get doctorSName => 'డాక్టర్ పేరు *';

  @override
  String get specialty => 'స్పెషాలిటీ';

  @override
  String get phone => 'ఫోన్';

  @override
  String get registrationNoNeededForScheduleH1 =>
      'రిజిస్ట్రేషన్ నం. (షెడ్యూల్ H1/X కు అవసరం)';

  @override
  String get clinicAddressNeededForScheduleH1 =>
      'క్లినిక్ చిరునామా (షెడ్యూల్ H1/X కు అవసరం)';

  @override
  String get addCustomer => 'కస్టమర్‌ను జోడించండి';

  @override
  String get saveCustomer => 'కస్టమర్‌ను సేవ్ చేయండి';

  @override
  String addedToCustomers(Object name) {
    return '$name కస్టమర్లలో చేరారు.';
  }

  @override
  String get editCustomer => 'కస్టమర్ వివరాలు మార్చండి';

  @override
  String get saveChanges => 'మార్పులు సేవ్ చేయండి';

  @override
  String saved(Object name) {
    return '$name సేవ్ అయింది.';
  }

  @override
  String get addDoctor => 'డాక్టర్‌ను జోడించండి';

  @override
  String get saveDoctor => 'డాక్టర్‌ను సేవ్ చేయండి';

  @override
  String drAdded(Object name) {
    return 'డా. $name జోడించబడ్డారు.';
  }

  @override
  String get editDoctor => 'డాక్టర్ వివరాలు మార్చండి';

  @override
  String drSaved(Object name) {
    return 'డా. $name వివరాలు సేవ్ అయ్యాయి.';
  }

  @override
  String get couldNotPrint => 'ప్రింట్ చేయలేకపోయాం';

  @override
  String get couldNotShare => 'షేర్ చేయలేకపోయాం';

  @override
  String get barcodeLabels => 'బార్‌కోడ్ లేబుల్స్';

  @override
  String get thereIsNothingToPrintA => 'లేబుల్ ప్రింట్ చేయడానికి ఏమీ లేదు.';

  @override
  String get scanABarcode => 'బార్‌కోడ్ స్కాన్ చేయండి';

  @override
  String get scanWithTheCamera => 'కెమెరాతో స్కాన్ చేయండి';

  @override
  String get torch => 'టార్చ్';

  @override
  String get holdTheCodeInsideTheFrame => 'కోడ్‌ను ఫ్రేమ్ లోపల ఉంచండి';

  @override
  String get scanThePcSCode => 'PC కోడ్‌ను స్కాన్ చేయండి';

  @override
  String get connectToYourShopPc => 'మీ షాప్ PC కి కనెక్ట్ అవ్వండి';

  @override
  String get n1ConnectThisDeviceToThe =>
      '1. ఈ పరికరాన్ని షాప్ Wi-Fi కి కనెక్ట్ చేయండి.\n2. PC లో సెట్టింగ్‌లు → ఫోన్లు & టాబ్లెట్లు తెరిచి “ఫోన్ లేదా టాబ్లెట్ జత చేయండి” నొక్కండి.\n3. అది చూపించే కోడ్‌ను స్కాన్ చేయండి.';

  @override
  String get nameForThisDevice => 'ఈ పరికరం పేరు';

  @override
  String get shownOnThePcEG => 'PC లో చూపిస్తుంది, ఉదా. “కౌంటర్ ఫోన్”';

  @override
  String get noCameraPasteTheTextShown =>
      'కెమెరా లేదా? కోడ్ కింద చూపించే టెక్స్ట్‌ను ఇక్కడ పేస్ట్ చేయండి:';

  @override
  String get pairingTextPhoebixPair => 'జత చేసే టెక్స్ట్ (phoebix://pair?…)';

  @override
  String get connect => 'కనెక్ట్ చేయండి';

  @override
  String yourRegistrationWasSentToYour(Object to) {
    return 'మీ రిజిస్ట్రేషన్ $to కు పంపబడింది. మీ లైసెన్స్ కీ మీకు ఈమెయిల్‌లో వస్తుంది.';
  }

  @override
  String get yourRegistrationEmailHasNotBeen =>
      'మీ రిజిస్ట్రేషన్ ఈమెయిల్ ఇంకా పంపబడలేదు. Phoebix తదుపరి సారి ప్రారంభమైనప్పుడు మళ్ళీ ప్రయత్నిస్తుంది.';

  @override
  String get copyDetails => 'వివరాలు కాపీ చేయండి';

  @override
  String get sending => 'పంపుతోంది…';

  @override
  String get sendAgain => 'మళ్ళీ పంపండి';

  @override
  String get activateThisComputer => 'ఈ కంప్యూటర్‌ను యాక్టివేట్ చేయండి';

  @override
  String get enterYourLicenceKeyToActivate =>
      'ఈ కంప్యూటర్‌లో Phoebix ను యాక్టివేట్ చేయడానికి మీ లైసెన్స్ కీ నమోదు చేయండి.';

  @override
  String get licenceKey => 'లైసెన్స్ కీ';

  @override
  String computerIdAnInternetConnectionIs(Object fingerprint) {
    return 'కంప్యూటర్ ID: $fingerprint · యాక్టివేట్ చేయడానికి ఇంటర్నెట్ కనెక్షన్ అవసరం.';
  }

  @override
  String get activating => 'యాక్టివేట్ అవుతోంది…';

  @override
  String get activate => 'యాక్టివేట్ చేయండి';

  @override
  String get inventory => 'ఇన్వెంటరీ';

  @override
  String get transfers => 'బదిలీలు';

  @override
  String get rewardsOffers => 'రివార్డ్‌లు & ఆఫర్లు';

  @override
  String get reports => 'రిపోర్టులు';

  @override
  String get users => 'యూజర్లు';

  @override
  String get settings => 'సెట్టింగ్‌లు';

  @override
  String cashIsOverBy(Object amount) {
    return 'నగదు $amount ఎక్కువ ఉంది.';
  }

  @override
  String cashIsShortBy(Object amount) {
    return 'నగదు $amount తక్కువ ఉంది.';
  }

  @override
  String get yes => 'అవును';

  @override
  String get no => 'కాదు';

  @override
  String get newBill => 'కొత్త బిల్';

  @override
  String get hideSummary => 'సారాంశం దాచండి';

  @override
  String get showSummary => 'సారాంశం చూపించండి';

  @override
  String batchExp(Object batch, Object expiry) {
    return 'బ్యాచ్ $batch · గడువు $expiry';
  }

  @override
  String pricePerStrip(Object price) {
    return 'స్ట్రిప్ $price';
  }

  @override
  String itemsInBill(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'బిల్‌లో $count ఐటమ్‌లు',
      one: 'బిల్‌లో 1 ఐటమ్',
    );
    return '$_temp0';
  }

  @override
  String atMostBillsCanBeOpen(Object maxTabs) {
    return 'ఒకేసారి గరిష్ఠంగా $maxTabs బిల్లులు తెరవవచ్చు; ముందు ఒకటి పూర్తి చేయండి.';
  }

  @override
  String get finishPaymentBeforeNewBill =>
      'మరో బిల్ తెరిచే ముందు PhonePe చెల్లింపును పూర్తి చేయండి లేదా వదిలేయండి.';

  @override
  String get finishPaymentBeforeSwitching =>
      'బిల్లులు మార్చే ముందు PhonePe చెల్లింపును పూర్తి చేయండి లేదా వదిలేయండి.';

  @override
  String get finishPaymentFirst =>
      'ముందుగా PhonePe చెల్లింపును పూర్తి చేయండి లేదా వదిలేయండి.';

  @override
  String get closeBill => 'బిల్ మూసివేయండి';

  @override
  String billHasItemsDiscardIt(Object number) {
    return 'బిల్ $number లో ఐటమ్‌లు ఉన్నాయి. దాన్ని తీసివేయాలా?';
  }

  @override
  String get discard => 'తీసివేయండి';

  @override
  String noProductHasBarcodeAddIt(Object text) {
    return 'బార్‌కోడ్ $text ఉన్న ప్రోడక్ట్ లేదు. ఇన్వెంటరీ → బార్‌కోడ్ స్కాన్ లో జోడించండి.';
  }

  @override
  String get severalProductsMatchPickOneFrom =>
      'చాలా ప్రోడక్ట్‌లు సరిపోతున్నాయి — జాబితా నుండి ఒకటి ఎంచుకోండి (↓ జాబితాలోకి వెళ్తుంది).';

  @override
  String get selectAProductFirst => 'ముందుగా ఒక ప్రోడక్ట్ ఎంచుకోండి.';

  @override
  String get notEnoughStockInWholeStrips =>
      'పూర్తి స్ట్రిప్‌లలో అంత స్టాక్ లేదు; తక్కువ స్ట్రిప్‌లు లేదా ఎక్కువ విడి టాబ్లెట్లు ప్రయత్నించండి.';

  @override
  String added(Object name) {
    return '$name జోడించబడింది.';
  }

  @override
  String isSoldOnlyAsAFull(Object name) {
    return '$name పూర్తి ప్యాక్‌గా మాత్రమే అమ్ముతారు.';
  }

  @override
  String notEnoughUnexpiredStockOf(Object name) {
    return '$name యొక్క గడువు తీరని స్టాక్ సరిపడా లేదు.';
  }

  @override
  String noMoreStockOf(Object name) {
    return '$name స్టాక్ ఇక లేదు.';
  }

  @override
  String noOtherBatchOfHasEnough(Object name) {
    return 'ఈ లైన్‌కు సరిపడా స్టాక్ ఉన్న $name యొక్క వేరే బ్యాచ్ లేదు.';
  }

  @override
  String batchExpFree(Object batch, Object expiry, Object packSize) {
    return 'బ్యాచ్ $batch · గడువు $expiry · $packSize అందుబాటులో';
  }

  @override
  String nowBilledFromBatchExp(Object name, Object batch, Object expiry) {
    return '$name ఇప్పుడు బ్యాచ్ $batch (గడువు $expiry) నుండి బిల్ అవుతోంది.';
  }

  @override
  String get clearBill => 'బిల్ ఖాళీ చేయండి';

  @override
  String get removeEveryItemFromThisBill =>
      'ఈ బిల్ నుండి అన్ని ఐటమ్‌లు తీసివేయాలా?';

  @override
  String get clear => 'ఖాళీ చేయండి';

  @override
  String get billItemsLoadedCheckAndSave =>
      'బిల్ ఐటమ్‌లు లోడ్ అయ్యాయి — సరిచూసి సేవ్ చేయండి.';

  @override
  String notEnoughStockToRepeat(Object sort) {
    return 'మళ్ళీ బిల్ చేయడానికి స్టాక్ లేదు: $sort';
  }

  @override
  String get selectAMedicineFirst => 'ముందుగా ఒక మందు ఎంచుకోండి.';

  @override
  String get completeThePaymentInYourBrowser =>
      'మీ బ్రౌజర్‌లో చెల్లింపు పూర్తి చేయండి. Phoebix దాన్ని ఆటోమేటిక్‌గా నిర్ధారిస్తుంది.';

  @override
  String get prescriptionMedicine => 'ప్రిస్క్రిప్షన్ మందు';

  @override
  String billItAnyway(Object n) {
    return '$n\n\nఅయినా బిల్ చేయాలా?';
  }

  @override
  String get billIt => 'బిల్ చేయండి';

  @override
  String savedBilledBy(Object id, Object total, Object username) {
    return '$id సేవ్ అయింది · $total · బిల్ చేసినవారు $username';
  }

  @override
  String couldNotOpenThePhonepePage(Object url) {
    return 'PhonePe పేజీ తెరవలేకపోయాం. వేరే పరికరంలో తెరవండి: $url';
  }

  @override
  String willKeepRetrying(Object message) {
    return '$message\nమళ్ళీ ప్రయత్నిస్తూనే ఉంటుంది…';
  }

  @override
  String thePhonepePaymentNoSaleWas(Object status) {
    return 'PhonePe చెల్లింపు స్థితి: $status. అమ్మకం నమోదు కాలేదు.';
  }

  @override
  String get reconcileThisPayment => 'ఈ చెల్లింపును సరిచూడండి.';

  @override
  String get waitingForThePaymentToBe =>
      'చెల్లింపు పూర్తి కావడానికి వేచి ఉంది…';

  @override
  String get scanOrPickProductsApplyRewards =>
      'ప్రోడక్ట్‌లు స్కాన్ చేయండి లేదా ఎంచుకోండి, రివార్డ్‌లు వర్తింపజేసి బిల్ చేయండి · Ctrl+L షార్ట్‌కట్‌లు చూపిస్తుంది';

  @override
  String get products => 'ప్రోడక్ట్‌లు';

  @override
  String billSegment(Object total) {
    return 'బిల్ · $total';
  }

  @override
  String billTab(Object number, Object cart) {
    return 'బిల్ $number$cart';
  }

  @override
  String get searchOrScan => 'వెతకండి లేదా స్కాన్ చేయండి';

  @override
  String get substitutes => 'ప్రత్యామ్నాయాలు';

  @override
  String get scanABarcodeOrSearchBy =>
      'బార్‌కోడ్ స్కాన్ చేయండి, లేదా పేరు, సాల్ట్ లేదా తయారీదారుతో వెతకండి. డబుల్-క్లిక్ లేదా Enter తో జోడించండి. Ctrl+I మందు వివరాలు · Alt+S ప్రత్యామ్నాయాలు.';

  @override
  String get noProductsYetAddThemIn =>
      'ఇంకా ప్రోడక్ట్‌లు లేవు — ఇన్వెంటరీ లేదా కొనుగోళ్లలో జోడించండి.';

  @override
  String get noProductMatches => 'ఏ ప్రోడక్ట్ సరిపోలలేదు.';

  @override
  String get addToBill => 'బిల్‌కు జోడించండి';

  @override
  String get patientCustomer => 'పేషెంట్ / కస్టమర్';

  @override
  String get walkInCustomer => 'వాక్-ఇన్ కస్టమర్';

  @override
  String get newCustomer => 'కొత్త కస్టమర్';

  @override
  String get doctor => 'డాక్టర్';

  @override
  String get noDoctor => 'డాక్టర్ లేరు';

  @override
  String dr(Object name, Object specialty) {
    return 'డా. $name$specialty';
  }

  @override
  String get newDoctor => 'కొత్త డాక్టర్';

  @override
  String get billDate => 'బిల్ తేదీ';

  @override
  String rx(Object prescription) {
    return 'Rx: $prescription';
  }

  @override
  String get prescription => 'ప్రిస్క్రిప్షన్';

  @override
  String get noItemsYetDoubleClickA =>
      'ఇంకా ఐటమ్‌లు లేవు — ఎడమ వైపు ఉన్న ప్రోడక్ట్‌ను డబుల్-క్లిక్ చేయండి.';

  @override
  String get noItemsYetAddProducts =>
      'ఇంకా ఐటమ్‌లు లేవు — ప్రోడక్ట్‌లు జోడించండి.';

  @override
  String get offer => 'ఆఫర్';

  @override
  String get noOffer => 'ఆఫర్ లేదు';

  @override
  String offerWithDiscount(Object name, Object discount) {
    return '$name ($discount తగ్గింపు)';
  }

  @override
  String get billDiscount => 'బిల్ డిస్కౌంట్';

  @override
  String get redeemPoints => 'పాయింట్లు వాడండి';

  @override
  String get selectACustomer => 'కస్టమర్‌ను ఎంచుకోండి';

  @override
  String maxOf(Object maxRedeem, Object points) {
    return '$points లో గరిష్ఠం $maxRedeem';
  }

  @override
  String itemDiscounts(Object lineDiscount) {
    return 'ఐటమ్ డిస్కౌంట్లు  −$lineDiscount';
  }

  @override
  String subtotalLine(Object subtotal) {
    return 'ఉప మొత్తం  $subtotal';
  }

  @override
  String billDiscountLine(Object discount) {
    return 'బిల్ డిస్కౌంట్  −$discount';
  }

  @override
  String gstLine(Object tax) {
    return 'GST  $tax';
  }

  @override
  String pointsLine(Object redeem) {
    return 'పాయింట్లు  −$redeem';
  }

  @override
  String get billIsEmpty => 'బిల్ ఖాళీగా ఉంది';

  @override
  String get payWithPhonepe => 'PhonePe తో చెల్లించండి';

  @override
  String get checkout => 'చెక్అవుట్';

  @override
  String get checkPaymentStatus => 'చెల్లింపు స్థితి చూడండి';

  @override
  String get reopenPhonepe => 'PhonePe మళ్ళీ తెరవండి';

  @override
  String get dismiss => 'వదిలేయండి';

  @override
  String get changeBatch => 'బ్యాచ్ మార్చండి';

  @override
  String get oneLess => 'ఒకటి తగ్గించండి';

  @override
  String get oneMore => 'ఒకటి పెంచండి';

  @override
  String get disc => 'తగ్గింపు';

  @override
  String discountOn(Object name) {
    return '$name పై డిస్కౌంట్';
  }

  @override
  String get overLimit => 'పరిమితి మించింది';

  @override
  String removeItem(Object name) {
    return '$name తీసివేయండి';
  }

  @override
  String get enterWholeNumbers0OrMore =>
      'పూర్ణ సంఖ్యలు నమోదు చేయండి (0 లేదా ఎక్కువ).';

  @override
  String get enterAtLeastOneStripOr =>
      'కనీసం ఒక స్ట్రిప్ లేదా టాబ్లెట్ నమోదు చేయండి.';

  @override
  String onlyAvailable(Object packSize) {
    return '$packSize మాత్రమే అందుబాటులో ఉంది.';
  }

  @override
  String get n1Strip => '1 స్ట్రిప్';

  @override
  String get n2Strips => '2 స్ట్రిప్‌లు';

  @override
  String get n1Tablet => '1 టాబ్లెట్';

  @override
  String tablets(Object packSize) {
    return '$packSize టాబ్లెట్లు';
  }

  @override
  String addName(Object name) {
    return '$name జోడించండి';
  }

  @override
  String tabletsPerStripAvailable(Object packSize, Object packSize2) {
    return 'స్ట్రిప్‌కు $packSize టాబ్లెట్లు · అందుబాటులో $packSize2';
  }

  @override
  String get strips => 'స్ట్రిప్‌లు';

  @override
  String timesPerStrip(Object strip) {
    return '× స్ట్రిప్‌కు $strip';
  }

  @override
  String get looseTablets => 'విడి టాబ్లెట్లు';

  @override
  String perTablet(Object tab) {
    return '× టాబ్లెట్‌కు $tab';
  }

  @override
  String get batch => 'బ్యాచ్';

  @override
  String get earliestExpiryAutomatic => 'ముందుగా గడువు తీరేది (ఆటోమేటిక్)';

  @override
  String batchExpStock(Object batch, Object expiry, Object packSize) {
    return 'బ్యాచ్ $batch · గడువు $expiry · $packSize';
  }

  @override
  String get quick => 'త్వరగా:';

  @override
  String get enterWholeNumbers => 'పూర్ణ సంఖ్యలు నమోదు చేయండి';

  @override
  String get selectACustomerFirst => 'ముందుగా ఒక కస్టమర్‌ను ఎంచుకోండి.';

  @override
  String get adjustPoints => 'పాయింట్లు సర్దుబాటు చేయండి';

  @override
  String get administratorsOnlyUseANegativeNumber =>
      'అడ్మినిస్ట్రేటర్లకు మాత్రమే. తగ్గించడానికి నెగటివ్ సంఖ్య వాడండి.';

  @override
  String get customer => 'కస్టమర్';

  @override
  String nameWithPoints(Object name, Object points) {
    return '$name ($points పాయింట్లు)';
  }

  @override
  String get pointsToAddDeduct => 'జోడించాల్సిన / తగ్గించాల్సిన పాయింట్లు';

  @override
  String get enterAWholeNumberOfPoints =>
      'పాయింట్లను పూర్ణ సంఖ్యగా నమోదు చేయండి (తగ్గించడానికి నెగటివ్).';

  @override
  String pointsUpdatedFor(Object name) {
    return '$name పాయింట్లు నవీకరించబడ్డాయి.';
  }

  @override
  String get patientsCreditDuesAndDoctors =>
      'పేషెంట్లు, క్రెడిట్ బాకీలు, డాక్టర్లు';

  @override
  String get exportCsv => 'CSV ఎగుమతి';

  @override
  String get creditDues => 'క్రెడిట్ బాకీలు';

  @override
  String get dues => 'బాకీలు';

  @override
  String get reminders => 'రిమైండర్లు';

  @override
  String get doctors => 'డాక్టర్లు';

  @override
  String get tier => 'టియర్';

  @override
  String get points => 'పాయింట్లు';

  @override
  String get totalSpent => 'మొత్తం ఖర్చు';

  @override
  String get visits => 'సందర్శనలు';

  @override
  String get joined => 'చేరిన తేదీ';

  @override
  String get searchCustomers => 'కస్టమర్లను వెతకండి';

  @override
  String get namePhoneOrEmail => 'పేరు, ఫోన్ లేదా ఈమెయిల్';

  @override
  String get noCustomersYetAddOneHere =>
      'ఇంకా కస్టమర్లు లేరు — ఇక్కడ లేదా బిల్ చేసేటప్పుడు జోడించండి.';

  @override
  String get nobodyMatches => 'ఎవరూ సరిపోలలేదు.';

  @override
  String customerTile(Object cells, Object cells2, Object cells3) {
    return '$cells · $cells2 · $cells3 పాయింట్లు';
  }

  @override
  String get doubleClickACustomerToSee =>
      'కస్టమర్ బిల్లులు చూసి మళ్ళీ బిల్ చేయడానికి వారిపై డబుల్-క్లిక్ చేయండి.';

  @override
  String pointsSpentOverVisitsSince(
    Object tier,
    Object points,
    Object spent,
    Object visits,
    Object joined,
  ) {
    return '$tier · $points పాయింట్లు · $visits సందర్శనల్లో $spent ఖర్చు · $joined నుండి';
  }

  @override
  String get bills => 'బిల్లులు';

  @override
  String get billTheseItemsAgain => 'ఈ ఐటమ్‌లను మళ్ళీ బిల్ చేయండి';

  @override
  String get editDetails => 'వివరాలు మార్చండి';

  @override
  String get due => 'గడువు';

  @override
  String get medicine => 'మందు';

  @override
  String get language => 'భాష';

  @override
  String get selectAReminderFirst => 'ముందుగా ఒక రిమైండర్ ఎంచుకోండి.';

  @override
  String get couldNotOpenWhatsappIsIt =>
      'WhatsApp తెరవలేకపోయాం. ఈ పరికరంలో ఇన్‌స్టాల్ అయి ఉందా?';

  @override
  String get skipThisReminder => 'ఈ రిమైండర్ దాటవేయాలా?';

  @override
  String willNotBeRemindedAbout(Object customerName, Object productName) {
    return '$productName గురించి $customerName కు రిమైండర్ వెళ్ళదు.';
  }

  @override
  String get skip => 'దాటవేయండి';

  @override
  String get reminderMessages => 'రిమైండర్ సందేశాలు';

  @override
  String theseWordsAreFilledIn(Object f) {
    return 'ఈ పదాలు నింపబడతాయి: $f';
  }

  @override
  String messageIn(Object name) {
    return '$name లో సందేశం';
  }

  @override
  String get reminderMessagesSaved => 'రిమైండర్ సందేశాలు సేవ్ అయ్యాయి.';

  @override
  String get customersWhoAgreedToWhatsappReminders =>
      'WhatsApp రిమైండర్లకు అంగీకరించి, రీఫిల్ గడువు వచ్చిన కస్టమర్లు. పంపండి నొక్కితే సందేశం సిద్ధంగా WhatsApp తెరుచుకుంటుంది; అక్కడ Send నొక్కండి.';

  @override
  String get noRefillRemindersAreDue => 'గడువు వచ్చిన రీఫిల్ రిమైండర్లు లేవు.';

  @override
  String reminderTile(Object cells, Object cells2) {
    return '$cells · గడువు $cells2';
  }

  @override
  String get sendOnWhatsapp => 'WhatsApp లో పంపండి';

  @override
  String get editMessages => 'సందేశాలు మార్చండి';

  @override
  String get creditBills => 'క్రెడిట్ బిల్లులు';

  @override
  String get oldestBill => 'పాత బిల్';

  @override
  String get owes => 'బాకీ';

  @override
  String get selectACustomerWithDuesFirst =>
      'ముందుగా బాకీ ఉన్న కస్టమర్‌ను ఎంచుకోండి.';

  @override
  String receiveFrom(Object name) {
    return '$name నుండి స్వీకరించండి';
  }

  @override
  String owesAmount(Object owes) {
    return 'బాకీ $owes';
  }

  @override
  String get amountReceivedRequired => 'స్వీకరించిన మొత్తం (₹) *';

  @override
  String get paidBy => 'చెల్లింపు విధానం';

  @override
  String paymentFromRecorded(Object name) {
    return '$name నుండి చెల్లింపు నమోదైంది.';
  }

  @override
  String customersOweInTotalCreditBills(Object total) {
    return 'కస్టమర్ల మొత్తం బాకీ $total. చెక్అవుట్‌లో \'Credit\' ఎంచుకుంటే క్రెడిట్ బిల్ అవుతుంది.';
  }

  @override
  String get nobodyOwesAnything => 'ఎవరికీ బాకీ లేదు.';

  @override
  String creditBillsOldest(Object cells, Object cells2) {
    return '$cells క్రెడిట్ బిల్లులు · పాతది $cells2';
  }

  @override
  String get receivePayment => 'చెల్లింపు స్వీకరించండి';

  @override
  String get paymentsReceived => 'స్వీకరించిన చెల్లింపులు';

  @override
  String get date => 'తేదీ';

  @override
  String get amount => 'మొత్తం';

  @override
  String get mode => 'విధానం';

  @override
  String get by => 'చేసినవారు';

  @override
  String get noPaymentsReceivedYet => 'ఇంకా చెల్లింపులు రాలేదు.';

  @override
  String get registration => 'రిజిస్ట్రేషన్';

  @override
  String get value => 'విలువ';

  @override
  String get noDoctorsYet => 'ఇంకా డాక్టర్లు లేరు.';

  @override
  String doctorTile(Object cells) {
    return 'డా. $cells';
  }

  @override
  String limitsSavedFor(Object name) {
    return '$name పరిమితులు సేవ్ అయ్యాయి.';
  }

  @override
  String get composition => 'కాంపోజిషన్';

  @override
  String get addItWithInventoryEditProduct =>
      '— (ఇన్వెంటరీ → ప్రోడక్ట్ మార్చండి లో జోడించండి)';

  @override
  String get manufacturer => 'తయారీదారు';

  @override
  String get brandPack => 'బ్రాండ్ · ప్యాక్';

  @override
  String get category => 'వర్గం';

  @override
  String get schedule => 'షెడ్యూల్';

  @override
  String get hsnGst => 'HSN · GST';

  @override
  String get priceMrp => 'ధర · MRP';

  @override
  String perPack(Object price, Object mrp) {
    return 'ప్యాక్‌కు $price · $mrp';
  }

  @override
  String get stock => 'స్టాక్';

  @override
  String get marginOnLastPurchase => 'చివరి కొనుగోలుపై మార్జిన్';

  @override
  String get barcode => 'బార్‌కోడ్';

  @override
  String get batches => 'బ్యాచ్‌లు';

  @override
  String get expiry => 'గడువు';

  @override
  String get costPack => 'ఖరీదు/ప్యాక్';

  @override
  String get boughtFrom => 'కొన్నది ఎక్కడ';

  @override
  String get purchaseHistory => 'కొనుగోలు చరిత్ర';

  @override
  String get notBoughtThroughPurchasesYet => 'ఇంకా కొనుగోళ్ల ద్వారా కొనలేదు.';

  @override
  String get distributor => 'డిస్ట్రిబ్యూటర్';

  @override
  String get invoice => 'ఇన్వాయిస్';

  @override
  String get qtyFree => 'పరిమాణం+ఉచితం';

  @override
  String get rate => 'రేటు';

  @override
  String get netPack => 'నికర/ప్యాక్';

  @override
  String get reorderPacks => 'రీఆర్డర్ (ప్యాక్‌లు)';

  @override
  String get minStockPacks => 'కనీస స్టాక్ (ప్యాక్‌లు)';

  @override
  String get maxStockPacks => 'గరిష్ఠ స్టాక్ (ప్యాక్‌లు)';

  @override
  String get maxDisc => 'గరిష్ఠ డిస్కౌంట్ %';

  @override
  String get saveLimits => 'పరిమితులు సేవ్ చేయండి';

  @override
  String substitutesFor(Object name) {
    return '$name కు ప్రత్యామ్నాయాలు';
  }

  @override
  String get noOtherMedicineInStockHas =>
      'ఈ కాంపోజిషన్ ఉన్న వేరే మందు స్టాక్‌లో లేదు.';

  @override
  String pricePerUnit(Object unitsPerPack) {
    return 'యూనిట్‌కు $unitsPerPack';
  }

  @override
  String get tapAMedicineToAddIt => 'బిల్‌కు జోడించడానికి మందును నొక్కండి.';

  @override
  String invoiceCustomer(Object customerName) {
    return 'కస్టమర్: $customerName';
  }

  @override
  String doctorDr(Object doctorName) {
    return 'డాక్టర్: డా. $doctorName';
  }

  @override
  String billedBy(Object name) {
    return 'బిల్ చేసినవారు: $name';
  }

  @override
  String get subtotal => 'ఉప మొత్తం';

  @override
  String get discount => 'డిస్కౌంట్';

  @override
  String get cgst => 'CGST';

  @override
  String get sgst => 'SGST';

  @override
  String get igst => 'IGST';

  @override
  String get pointsRedeemed => 'వాడిన పాయింట్లు';

  @override
  String get total => 'మొత్తం';

  @override
  String pointsEarned(Object earned) {
    return 'సంపాదించిన పాయింట్లు: $earned';
  }

  @override
  String returnedOn(Object total, Object date, Object refundMode) {
    return '$date న $total తిరిగి ఇచ్చారు ($refundMode)';
  }

  @override
  String get payTo => 'చెల్లించాల్సింది';

  @override
  String aCIfsc(Object accountNumber, Object ifsc) {
    return 'ఖాతా $accountNumber · IFSC $ifsc';
  }

  @override
  String upi(Object upiId) {
    return 'UPI $upiId';
  }

  @override
  String invoicePrescription(Object filename) {
    return 'ప్రిస్క్రిప్షన్: $filename';
  }

  @override
  String get open => 'తెరవండి';

  @override
  String get saveCopy => 'కాపీ సేవ్ చేయండి';

  @override
  String get savePdf => 'PDF సేవ్ చేయండి';

  @override
  String get share => 'షేర్ చేయండి';

  @override
  String get receipt80Mm => 'రసీదు (80 mm)';

  @override
  String get printA4 => 'A4 ప్రింట్';

  @override
  String get couldNotOpenThePrescription => 'ప్రిస్క్రిప్షన్ తెరవలేకపోయాం';

  @override
  String useSaveCopyInstead(Object problem) {
    return '$problem బదులుగా కాపీ సేవ్ చేయండి వాడండి.';
  }

  @override
  String get refund => 'రీఫండ్';

  @override
  String get adjustedAgainstDues => 'బాకీలో సర్దుబాటు:';

  @override
  String returnSaved(Object id, Object verb, Object total) {
    return '$id సేవ్ అయింది · $verb $total';
  }

  @override
  String get enterWholeNumbersSentence => 'పూర్ణ సంఖ్యలు నమోదు చేయండి.';

  @override
  String returnItemsFrom(Object saleId) {
    return '$saleId నుండి ఐటమ్‌లు తిరిగి తీసుకోండి';
  }

  @override
  String batchSoldCanReturn(Object batch, Object i, Object left) {
    return 'బ్యాచ్ $batch · అమ్మింది $i · తిరిగి తీసుకోగలిగేది $left';
  }

  @override
  String get returnWord => 'రిటర్న్';

  @override
  String returnQuantityOf(Object name) {
    return '$name రిటర్న్ పరిమాణం';
  }

  @override
  String get saveReturn => 'రిటర్న్ సేవ్ చేయండి';

  @override
  String get tabletsCategory => 'టాబ్లెట్లు';

  @override
  String get capsules => 'క్యాప్సూల్స్';

  @override
  String get syrups => 'సిరప్‌లు';

  @override
  String get injections => 'ఇంజెక్షన్లు';

  @override
  String get ointments => 'ఆయింట్‌మెంట్లు';

  @override
  String get devices => 'పరికరాలు';

  @override
  String get personalCare => 'వ్యక్తిగత సంరక్షణ';

  @override
  String get wellness => 'వెల్‌నెస్';

  @override
  String get others => 'ఇతరాలు';

  @override
  String get all => 'అన్నీ';

  @override
  String get lowStock => 'తక్కువ స్టాక్';

  @override
  String get nearExpiry => 'గడువు దగ్గర';

  @override
  String get expired => 'గడువు తీరినవి';

  @override
  String get off => 'ఆఫ్';

  @override
  String get active => 'యాక్టివ్';

  @override
  String get disabled => 'నిలిపివేయబడింది';

  @override
  String earningRule(Object earnPer, int points, Object percent) {
    String _temp0 = intl.Intl.pluralLogic(
      points,
      locale: localeName,
      other: '$points పాయింట్లు',
      one: '1 పాయింట్',
    );
    return 'ప్రతి ₹$earnPer ఖర్చుకు $_temp0; బిల్‌లో $percent% వరకు పాయింట్లతో చెల్లించవచ్చు. వాడేటప్పుడు 1 పాయింట్ = ₹1.';
  }

  @override
  String stockSummary(int products, Object low, int batches) {
    String _temp0 = intl.Intl.pluralLogic(
      products,
      locale: localeName,
      other: '$products ప్రోడక్ట్‌లు',
      one: '1 ప్రోడక్ట్',
    );
    String _temp1 = intl.Intl.pluralLogic(
      batches,
      locale: localeName,
      other: '$batches బ్యాచ్‌లు',
      one: '1 బ్యాచ్',
    );
    return '$_temp0 · $low తక్కువ స్టాక్ · $_temp1 గడువు దగ్గర';
  }

  @override
  String get productNameRequired => 'ప్రోడక్ట్ పేరు *';

  @override
  String get compositionSaltStrength => 'కాంపోజిషన్ (సాల్ట్ + బలం)';

  @override
  String get hsnCode => 'HSN కోడ్';

  @override
  String get scheduleDrugsRules => 'షెడ్యూల్ (డ్రగ్స్ రూల్స్)';

  @override
  String get tabletsPerStrip1IfNot =>
      'స్ట్రిప్‌కు టాబ్లెట్లు (విడిగా అమ్మకపోతే 1)';

  @override
  String get allowLooseTabletSale => 'విడి టాబ్లెట్ అమ్మకం అనుమతించండి';

  @override
  String get ownPriceAtThisBranch => 'ఈ బ్రాంచ్‌లో సొంత ధర';

  @override
  String get sellingPricePerStripPackRequired =>
      'స్ట్రిప్/ప్యాక్ అమ్మకపు ధర (₹) *';

  @override
  String get mrpPerStripPackRequired => 'స్ట్రిప్/ప్యాక్ MRP (₹) *';

  @override
  String get gstRequired => 'GST % *';

  @override
  String get reorderLevelPacks => 'రీఆర్డర్ స్థాయి (ప్యాక్‌లు)';

  @override
  String get refillReminderAfterDaysPerPack =>
      'రీఫిల్ రిమైండర్ ఎన్ని రోజులకు (ప్యాక్‌కు రోజులు, వద్దంటే 0)';

  @override
  String get selectAProductRowFirst => 'ముందుగా ఒక ప్రోడక్ట్ వరుస ఎంచుకోండి.';

  @override
  String found(Object name) {
    return '$name దొరికింది.';
  }

  @override
  String barcodeLinkedTo(Object code, Object name) {
    return 'బార్‌కోడ్ $code $name కు జత చేయబడింది.';
  }

  @override
  String get addProduct => 'ప్రోడక్ట్ జోడించండి';

  @override
  String get newBarcodeEnterTheProductDetails =>
      'కొత్త బార్‌కోడ్ — ప్రోడక్ట్ వివరాలు నమోదు చేయండి. బార్‌కోడ్‌లో ఉన్నచోట బ్యాచ్, గడువు చదవబడ్డాయి; సరిగా లేనిది మార్చండి.';

  @override
  String get openingStockStrips => 'ప్రారంభ స్టాక్ (స్ట్రిప్‌లు)';

  @override
  String get batchNoIfStock => 'బ్యాచ్ నం. (స్టాక్ ఉంటే)';

  @override
  String get expiryDateIfStock => 'గడువు తేదీ (స్టాక్ ఉంటే)';

  @override
  String productAdded(Object name) {
    return '$name జోడించబడింది.';
  }

  @override
  String get onlyAnAdministratorCanEditProducts =>
      'అడ్మినిస్ట్రేటర్ మాత్రమే ప్రోడక్ట్‌లను మార్చగలరు.';

  @override
  String editName(Object name) {
    return '$name మార్చండి';
  }

  @override
  String changingTabletsPerStripConvertsThe(Object centralId) {
    return 'స్ట్రిప్‌కు టాబ్లెట్లు మారిస్తే ఉన్న స్టాక్ మారుతుంది (ఉదా. 5 స్ట్రిప్‌లు → 50 టాబ్లెట్లు). అడ్మినిస్ట్రేటర్లకు మాత్రమే.$centralId';
  }

  @override
  String updated(Object name) {
    return '$name నవీకరించబడింది.';
  }

  @override
  String get batchAndExpiryWereReadFrom =>
      'బ్యాచ్, గడువు బార్‌కోడ్ నుండి చదవబడ్డాయి — ప్యాక్‌తో సరిచూసి అవసరమైతే మార్చండి.';

  @override
  String get thisBarcodeHasNoBatchExpiry =>
      'ఈ బార్‌కోడ్‌లో బ్యాచ్/గడువు లేదు; ప్యాక్ నుండి నమోదు చేయండి.';

  @override
  String updatePriceMrpIfThisStock(Object note) {
    return '$noteఈ స్టాక్ ధర వేరైతే ధర/MRP మార్చండి.';
  }

  @override
  String get receiveStock => 'స్టాక్ స్వీకరించండి';

  @override
  String get receive => 'స్వీకరించండి';

  @override
  String get product => 'ప్రోడక్ట్';

  @override
  String get batchNoRequired => 'బ్యాచ్ నం. *';

  @override
  String get expiryDateRequired => 'గడువు తేదీ *';

  @override
  String quantityStripsOfRequired(Object perPack) {
    return 'పరిమాణం ($perPack చొప్పున స్ట్రిప్‌లు) *';
  }

  @override
  String get quantityRequired => 'పరిమాణం *';

  @override
  String get extraLooseTablets => 'అదనపు విడి టాబ్లెట్లు';

  @override
  String get sellingPricePerStripPack => 'స్ట్రిప్/ప్యాక్ అమ్మకపు ధర (₹)';

  @override
  String get mrpPerStripPack => 'స్ట్రిప్/ప్యాక్ MRP (₹)';

  @override
  String stockReceivedFor(Object name) {
    return '$name స్టాక్ స్వీకరించబడింది.';
  }

  @override
  String labelsFor(Object name) {
    return '$name లేబుల్స్';
  }

  @override
  String get thisProductHasNoBarcodeYet =>
      'ఈ ప్రోడక్ట్‌కు ఇంకా బార్‌కోడ్ లేదు: షాప్ బార్‌కోడ్ ఇవ్వబడుతుంది.';

  @override
  String get print => 'ప్రింట్ చేయండి';

  @override
  String get labelsToPrint => 'ప్రింట్ చేయాల్సిన లేబుల్స్';

  @override
  String get enterHowManyLabelsToPrint =>
      'ఎన్ని లేబుల్స్ ప్రింట్ చేయాలో నమోదు చేయండి (1 నుండి 500).';

  @override
  String get printLabels => 'లేబుల్స్ ప్రింట్ చేయండి';

  @override
  String get editProduct => 'ప్రోడక్ట్ మార్చండి';

  @override
  String get batchesExpiryAndReorderLevels =>
      'బ్యాచ్‌లు, గడువు, రీఆర్డర్ స్థాయిలు';

  @override
  String get scanBarcode => 'బార్‌కోడ్ స్కాన్';

  @override
  String get tapTheCameraToScanA =>
      'ప్యాక్ స్కాన్ చేయడానికి కెమెరా నొక్కండి, లేదా కోడ్ టైప్ చేయండి';

  @override
  String get scanAPackOrTypeIts =>
      'ప్యాక్ స్కాన్ చేయండి, లేదా కోడ్ టైప్ చేసి Enter నొక్కండి';

  @override
  String get find => 'కనుగొనండి';

  @override
  String get searchProducts => 'ప్రోడక్ట్‌లు వెతకండి';

  @override
  String get nameSaltMakerHsnBarcode =>
      'పేరు, సాల్ట్, తయారీదారు, HSN, బార్‌కోడ్';

  @override
  String get noProductsYetAddOneOr =>
      'ఇంకా ప్రోడక్ట్‌లు లేవు — ఒకటి జోడించండి, లేదా కొనుగోలు బిల్ స్వీకరించండి.';

  @override
  String get nothingMatches => 'ఏదీ సరిపోలలేదు.';

  @override
  String get eachBatchIsListedOnIts =>
      'ప్రతి బ్యాచ్ వేరే వరుసలో ఉంటుంది; ముందుగా గడువు తీరే బ్యాచ్ మొదట బిల్ అవుతుంది. మందు వివరాలకు వరుసపై డబుల్-క్లిక్ చేయండి.';

  @override
  String get hsn => 'HSN';

  @override
  String get gst => 'GST';

  @override
  String get perStrip => 'స్ట్రిప్‌కు';

  @override
  String get reorder => 'రీఆర్డర్';

  @override
  String get price => 'ధర';

  @override
  String get mrp => 'MRP';

  @override
  String noStock(Object price) {
    return 'స్టాక్ లేదు · $price';
  }

  @override
  String batchExpPrice(Object batch, Object expiry, Object price) {
    return 'బ్యాచ్ $batch · గడువు $expiry · $price';
  }

  @override
  String code(Object code) {
    return 'కోడ్ $code';
  }

  @override
  String batchLower(Object batch) {
    return 'బ్యాచ్ $batch';
  }

  @override
  String expiryLower(Object expiry) {
    return 'గడువు $expiry';
  }

  @override
  String get barcodeNotFound => 'బార్‌కోడ్ దొరకలేదు';

  @override
  String get addAsANewProduct => 'కొత్త ప్రోడక్ట్‌గా జోడించండి…';

  @override
  String get orThisPackIsAProduct =>
      '…లేదా ఈ ప్యాక్ జాబితాలో ఇప్పటికే ఉన్న ప్రోడక్ట్:';

  @override
  String get linkBarcode => 'బార్‌కోడ్ జత చేయండి';

  @override
  String get rewardRulesSaved => 'రివార్డ్ నియమాలు సేవ్ అయ్యాయి.';

  @override
  String get newOffer => 'కొత్త ఆఫర్';

  @override
  String get createOffer => 'ఆఫర్ సృష్టించండి';

  @override
  String get aPercentageOrARupeeAmount =>
      'మొత్తం బిల్‌పై శాతం లేదా రూపాయల తగ్గింపు; ముగింపు తేదీ వరకు చెక్అవుట్‌లో ఎంచుకోవచ్చు.';

  @override
  String get offerNameRequired => 'ఆఫర్ పేరు *';

  @override
  String get discountRequired => 'డిస్కౌంట్ *';

  @override
  String get typeWord => 'రకం';

  @override
  String get percentageOff => 'శాతం తగ్గింపు';

  @override
  String get fixedAmountOff => 'నిర్ణీత మొత్తం తగ్గింపు (₹)';

  @override
  String get validUntilRequired => 'చెల్లుబాటు తేదీ *';

  @override
  String offerCreated(Object name) {
    return 'ఆఫర్ $name సృష్టించబడింది.';
  }

  @override
  String get deleteOffer => 'ఆఫర్ తొలగించండి';

  @override
  String deleteBillsAlreadyMadeKeepTheir(Object name) {
    return '\"$name\" తొలగించాలా? ఇప్పటికే చేసిన బిల్లుల డిస్కౌంట్ అలాగే ఉంటుంది.';
  }

  @override
  String get delete => 'తొలగించండి';

  @override
  String get pointsRedemptionLimitsAndDiscountOffers =>
      'పాయింట్లు, వాడకం పరిమితులు, డిస్కౌంట్ ఆఫర్లు';

  @override
  String get pointsEarnedThisMonth => 'ఈ నెల సంపాదించిన పాయింట్లు';

  @override
  String get pointsRedeemedThisMonth => 'ఈ నెల వాడిన పాయింట్లు';

  @override
  String get customersWithAPurchase => 'కొనుగోలు చేసిన కస్టమర్లు';

  @override
  String get earningRedemption => 'సంపాదన & వాడకం';

  @override
  String get spendPerStep => 'ప్రతి దశకు ఖర్చు (₹)';

  @override
  String get pointsEarnedPerStep => 'ప్రతి దశకు పాయింట్లు';

  @override
  String get maxOfBillPayableWithPoints =>
      'పాయింట్లతో చెల్లించగల గరిష్ఠ బిల్ %';

  @override
  String get saveRules => 'నియమాలు సేవ్ చేయండి';

  @override
  String get birthdayBonusPoints => 'పుట్టినరోజు బోనస్ పాయింట్లు';

  @override
  String get wellnessProgrammePoints => 'వెల్‌నెస్ ప్రోగ్రామ్ పాయింట్లు';

  @override
  String get refillReminderBonus => 'రీఫిల్ రిమైండర్ బోనస్';

  @override
  String extraPointsWhenACustomerBuys(Object refillBonusPoints) {
    return 'WhatsApp రిమైండర్ తర్వాత కస్టమర్ మళ్ళీ కొంటే $refillBonusPoints అదనపు పాయింట్లు.';
  }

  @override
  String get offers => 'ఆఫర్లు';

  @override
  String get validUntil => 'చెల్లుబాటు తేదీ';

  @override
  String get status => 'స్థితి';

  @override
  String get noOffersYet => 'ఇంకా ఆఫర్లు లేవు.';

  @override
  String until(Object cells, Object cells2) {
    return '$cells వరకు · $cells2';
  }

  @override
  String get turnOff => 'ఆపివేయండి';

  @override
  String get turnOn => 'ఆన్ చేయండి';

  @override
  String get staff => 'సిబ్బంది';

  @override
  String get administrator => 'అడ్మినిస్ట్రేటర్';

  @override
  String get name => 'పేరు';

  @override
  String get role => 'పాత్ర';

  @override
  String get newUser => 'కొత్త యూజర్';

  @override
  String get createUser => 'యూజర్‌ను సృష్టించండి';

  @override
  String get theUserMustChooseTheirOwn =>
      'మొదటి సైన్-ఇన్‌లో యూజర్ తన సొంత పాస్‌వర్డ్ ఎంచుకోవాలి.';

  @override
  String get loginIdRequired => 'లాగిన్ ID *';

  @override
  String get lettersDigitsDotDashOrUnderscore =>
      'అక్షరాలు, అంకెలు, చుక్క, డాష్ లేదా అండర్‌స్కోర్';

  @override
  String get fullNameRequired => 'పూర్తి పేరు *';

  @override
  String get temporaryPasswordRequired => 'తాత్కాలిక పాస్‌వర్డ్ *';

  @override
  String canNowSignInWithThe(Object username) {
    return '$username ఇప్పుడు తాత్కాలిక పాస్‌వర్డ్‌తో సైన్ ఇన్ చేయవచ్చు.';
  }

  @override
  String get selectAUserFirst => 'ముందుగా ఒక యూజర్‌ను ఎంచుకోండి.';

  @override
  String editUser(Object username) {
    return '$username మార్చండి';
  }

  @override
  String get aResetPasswordIsTemporaryThe =>
      'రీసెట్ చేసిన పాస్‌వర్డ్ తాత్కాలికం: తదుపరి సైన్-ఇన్‌లో యూజర్ తన సొంతది ఎంచుకుంటారు.';

  @override
  String get fullName => 'పూర్తి పేరు';

  @override
  String get resetPasswordOptional => 'పాస్‌వర్డ్ రీసెట్ (ఐచ్ఛికం)';

  @override
  String userSaved(Object username) {
    return '$username సేవ్ అయింది.';
  }

  @override
  String get mustChangeAtNextSignIn => 'తదుపరి సైన్-ఇన్‌లో మార్చాలి';

  @override
  String get setWord => 'సెట్ అయింది';

  @override
  String get loginIdsForStaffEverySale =>
      'సిబ్బందికి లాగిన్ IDలు — ప్రతి అమ్మకంపై సైన్ ఇన్ అయిన యూజర్ పేరు ఉంటుంది';

  @override
  String get editResetPassword => 'మార్చండి / పాస్‌వర్డ్ రీసెట్';

  @override
  String userTile(Object cells, Object cells2, Object toLowerCase) {
    return '$cells · $cells2 · పాస్‌వర్డ్ $toLowerCase';
  }

  @override
  String get toDispatch => 'పంపాల్సినవి';

  @override
  String get requested => 'అభ్యర్థించినవి';

  @override
  String get inTransit => 'దారిలో ఉన్నవి';

  @override
  String get toReceive => 'స్వీకరించాల్సినవి';

  @override
  String get received => 'స్వీకరించినవి';

  @override
  String get cancelled => 'రద్దయినవి';

  @override
  String dispatchedTo(Object id, Object toName) {
    return '$id $toName కు పంపబడింది.';
  }

  @override
  String receivedIntoStock(Object id) {
    return '$id స్టాక్‌లోకి స్వీకరించబడింది.';
  }

  @override
  String get stockMovedBetweenBranchesAsThe =>
      'యజమాని కోరినట్లు బ్రాంచ్‌ల మధ్య తరలించిన స్టాక్';

  @override
  String get incoming => 'వస్తున్నవి';

  @override
  String get outgoing => 'వెళ్తున్నవి';

  @override
  String get transfer => 'బదిలీ';

  @override
  String get from => 'నుండి';

  @override
  String get to => 'కు';

  @override
  String get items => 'ఐటమ్‌లు';

  @override
  String get noStockHasBeenSentTo => 'ఈ బ్రాంచ్‌కు ఏ స్టాక్ పంపబడలేదు.';

  @override
  String get theOwnerHasNotAskedThis =>
      'యజమాని ఈ బ్రాంచ్‌ను స్టాక్ పంపమని అడగలేదు.';

  @override
  String transferTile(Object cells, Object cells2) {
    return '$cells ఐటమ్‌లు$cells2';
  }

  @override
  String get quantitiesMustBeWholeNumbers =>
      'పరిమాణాలు పూర్ణ సంఖ్యలుగా ఉండాలి.';

  @override
  String receivedQty(Object text) {
    return 'స్వీకరించినది $text';
  }

  @override
  String toBranch(Object toName) {
    return '$toName కు';
  }

  @override
  String fromBranch(Object fromName) {
    return '$fromName నుండి';
  }

  @override
  String get dispatch => 'పంపండి';

  @override
  String get enterWhatYouArePackingThe =>
      'మీరు ప్యాక్ చేస్తున్నది నమోదు చేయండి. ముందుగా గడువు తీరేది మొదట ఈ బ్రాంచ్ నుండి వెళ్తుంది.';

  @override
  String get enterWhatArrivedItIsAdded =>
      'వచ్చినది నమోదు చేయండి. అదే బ్యాచ్‌లుగా ఈ బ్రాంచ్ స్టాక్‌లో చేరుతుంది.';

  @override
  String batchExpLower(Object batch, Object expiry) {
    return 'బ్యాచ్ $batch · గడువు $expiry';
  }

  @override
  String get packs => 'ప్యాక్‌లు';

  @override
  String get loose => 'విడిగా';

  @override
  String countBills(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n బిల్లులు',
      one: '1 బిల్',
    );
    return '$_temp0';
  }

  @override
  String countItems(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ఐటమ్‌లు',
      one: '1 ఐటమ్',
    );
    return '$_temp0';
  }

  @override
  String countLines(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n లైన్‌లు',
      one: '1 లైన్',
    );
    return '$_temp0';
  }

  @override
  String countDistributors(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n డిస్ట్రిబ్యూటర్లు',
      one: '1 డిస్ట్రిబ్యూటర్',
    );
    return '$_temp0';
  }

  @override
  String countEarlierBills(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n పాత బిల్లులు',
      one: '1 పాత బిల్',
    );
    return '$_temp0';
  }

  @override
  String countRows(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n వరుసలు',
      one: '1 వరుస',
    );
    return '$_temp0';
  }

  @override
  String get addDistributor => 'డిస్ట్రిబ్యూటర్‌ను జోడించండి';

  @override
  String get saveDistributor => 'డిస్ట్రిబ్యూటర్‌ను సేవ్ చేయండి';

  @override
  String get distributorNameRequired => 'డిస్ట్రిబ్యూటర్ పేరు *';

  @override
  String get drugLicenceValidUpTo => 'డ్రగ్ లైసెన్స్ చెల్లుబాటు తేదీ';

  @override
  String get openingBalanceOwed => 'ప్రారంభ బాకీ (₹)';

  @override
  String get distributorBillsReturnsAndDuesF2 =>
      'డిస్ట్రిబ్యూటర్ బిల్లులు, రిటర్న్‌లు, బాకీలు · F2 కొత్త బిల్ · Ctrl+F2 బిల్లుల జాబితా';

  @override
  String get purchaseBills => 'కొనుగోలు బిల్లులు';

  @override
  String get returnsToDistributor => 'డిస్ట్రిబ్యూటర్‌కు రిటర్న్‌లు';

  @override
  String get distributorsDues => 'డిస్ట్రిబ్యూటర్లు & బాకీలు';

  @override
  String get returns => 'రిటర్న్‌లు';

  @override
  String get distributors => 'డిస్ట్రిబ్యూటర్లు';

  @override
  String get bill => 'బిల్';

  @override
  String get invoiceNo => 'ఇన్వాయిస్ నం.';

  @override
  String get payment => 'చెల్లింపు';

  @override
  String get enteredBy => 'నమోదు చేసినవారు';

  @override
  String get selectAPurchaseBillFirst => 'ముందుగా ఒక కొనుగోలు బిల్ ఎంచుకోండి.';

  @override
  String get cancelPurchase => 'కొనుగోలు రద్దు చేయండి';

  @override
  String cancelItsStockIsTakenBack(Object id) {
    return '$id రద్దు చేయాలా? దాని స్టాక్ ఇన్వెంటరీ నుండి తీసివేయబడుతుంది.';
  }

  @override
  String get cancelBill => 'బిల్ రద్దు చేయండి';

  @override
  String purchaseCancelled(Object id) {
    return '$id రద్దు అయింది.';
  }

  @override
  String purchasesSummary(Object bill, Object total, Object tax) {
    return '$bill · $total · GST $tax';
  }

  @override
  String get noPurchaseBillsInThisPeriod => 'ఈ కాలంలో కొనుగోలు బిల్లులు లేవు.';

  @override
  String get viewBill => 'బిల్ చూడండి';

  @override
  String distributorInvoice(Object distributorName, Object invoiceNo) {
    return '$distributorName · ఇన్వాయిస్ $invoiceNo';
  }

  @override
  String purchaseDetails(
    Object id,
    Object date,
    Object payment,
    Object status,
    Object createdBy,
  ) {
    return '$id · $date · $payment · $status · నమోదు చేసినవారు $createdBy';
  }

  @override
  String get taxable => 'పన్ను విధించదగినది';

  @override
  String purchaseLineTile(
    Object cells,
    Object cells2,
    Object cells3,
    Object cells4,
  ) {
    return 'బ్యాచ్ $cells · గడువు $cells2 · $cells3 × $cells4';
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
    return 'స్థూల $gross · లైన్ డిస్కౌంట్ −$lineDiscount · నగదు డిస్కౌంట్ $cashDiscountPct% −$cashDiscount · పన్ను విధించదగినది $taxable · GST $tax\nఅదనపు డిస్కౌంట్ −$extraDiscount · క్రెడిట్ నోట్ −$creditNote';
  }

  @override
  String totalAmount(Object total) {
    return 'మొత్తం $total';
  }

  @override
  String get purchased => 'కొన్నది';

  @override
  String get outstanding => 'బాకీ ఉన్నది';

  @override
  String get creditNotes => 'క్రెడిట్ నోట్లు';

  @override
  String get lastBill => 'చివరి బిల్';

  @override
  String get lastPaid => 'చివరి చెల్లింపు';

  @override
  String get selectADistributorFirst =>
      'ముందుగా ఒక డిస్ట్రిబ్యూటర్‌ను ఎంచుకోండి.';

  @override
  String get onlyAnAdministratorCanRecordPayments =>
      'అడ్మినిస్ట్రేటర్ మాత్రమే డిస్ట్రిబ్యూటర్లకు చెల్లింపులు నమోదు చేయగలరు.';

  @override
  String payName(Object name) {
    return '$name కు చెల్లించండి';
  }

  @override
  String outstandingAmount(Object balance) {
    return 'బాకీ $balance';
  }

  @override
  String get amountPaidRequired => 'చెల్లించిన మొత్తం (₹) *';

  @override
  String paymentToRecorded(Object name) {
    return '$name కు చెల్లింపు నమోదైంది.';
  }

  @override
  String get noDistributorsYet => 'ఇంకా డిస్ట్రిబ్యూటర్లు లేరు.';

  @override
  String get recordPaymentMade => 'చేసిన చెల్లింపు నమోదు చేయండి';

  @override
  String get paymentsMade => 'చేసిన చెల్లింపులు';

  @override
  String get noPaymentsRecordedYet => 'ఇంకా చెల్లింపులు నమోదు కాలేదు.';

  @override
  String get batchRequired => 'బ్యాచ్ *';

  @override
  String get expiryRequired => 'గడువు *';

  @override
  String get qtyPacksRequired => 'పరిమాణం (ప్యాక్‌లు) *';

  @override
  String get free => 'ఉచితం';

  @override
  String get ratePackRequired => 'రేటు/ప్యాక్ ₹ *';

  @override
  String get discPercent => 'డిస్క్ %';

  @override
  String get gstPercent => 'GST %';

  @override
  String get mrpRupees => 'MRP ₹';

  @override
  String get salePrice => 'అమ్మకపు ధర ₹';

  @override
  String notMatched(Object name) {
    return 'సరిపోలలేదు: $name';
  }

  @override
  String get chooseTheProductFromTheList =>
      'జాబితా నుండి ప్రోడక్ట్ ఎంచుకోండి (కొత్త ప్రోడక్ట్‌లను ముందుగా ఇన్వెంటరీలో జోడించండి).';

  @override
  String isNotOneOfTheShop(Object name) {
    return '\'$name\' షాప్ ప్రోడక్ట్‌లలో లేదు: పైన సరిపోయే ప్రోడక్ట్ ఎంచుకోండి (లేదా ఇన్వెంటరీలో జోడించండి), తర్వాత లైన్ నవీకరించండి.';
  }

  @override
  String get clearPurchase => 'కొనుగోలు ఖాళీ చేయండి';

  @override
  String get removeAllLines => 'అన్ని లైన్‌లు తీసివేయాలా?';

  @override
  String get fixTheLinesMarkedFirstTap =>
      'ముందుగా ⚠ గుర్తు ఉన్న లైన్‌లు సరిచేయండి (మార్చడానికి లైన్‌ను నొక్కండి).';

  @override
  String savedStockUpdated(Object id, Object invoiceNo, Object total) {
    return '$id సేవ్ అయింది · $invoiceNo · $total · స్టాక్ నవీకరించబడింది';
  }

  @override
  String get distributorBillCsv => 'డిస్ట్రిబ్యూటర్ బిల్ (CSV)';

  @override
  String get distributorRequired => 'డిస్ట్రిబ్యూటర్ *';

  @override
  String get newDistributor => 'కొత్త డిస్ట్రిబ్యూటర్';

  @override
  String get invoiceNoRequired => 'ఇన్వాయిస్ నం. *';

  @override
  String get chooseADistributorToSeePast =>
      'పాత కొనుగోళ్లు, బాకీలు చూడటానికి డిస్ట్రిబ్యూటర్‌ను ఎంచుకోండి.';

  @override
  String get productRequired => 'ప్రోడక్ట్ *';

  @override
  String get updateLine => 'లైన్ నవీకరించండి';

  @override
  String get rateIsPerPackBeforeGst =>
      'రేటు GST కి ముందు ప్యాక్‌కు. మార్చడానికి కింది లైన్‌ను నొక్కండి.';

  @override
  String get clearAll => 'అన్నీ ఖాళీ చేయండి';

  @override
  String get noLinesYetAddThemAbove =>
      'ఇంకా లైన్‌లు లేవు — పైన జోడించండి, లేదా బిల్ దిగుమతి చేయండి.';

  @override
  String get cashDiscount => 'నగదు డిస్కౌంట్ %';

  @override
  String get extraDiscount => 'అదనపు డిస్కౌంట్ ₹';

  @override
  String get creditNoteRupees => 'క్రెడిట్ నోట్ ₹';

  @override
  String available(Object creditNotes) {
    return 'అందుబాటులో $creditNotes';
  }

  @override
  String billTotal(Object total) {
    return 'బిల్ మొత్తం $total';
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
    return 'బ్యాచ్ $batch · గడువు $expiry · $qty+$free × ₹$rate · డిస్క్ $disc% · GST $gst%';
  }

  @override
  String get removeLine => 'లైన్ తీసివేయండి';

  @override
  String column(Object i) {
    return 'కాలమ్ $i';
  }

  @override
  String get matchTheBillSColumns => 'బిల్ కాలమ్‌లను సరిపోల్చండి';

  @override
  String foundPhoebixGuessedTheColumnsFrom(Object row) {
    return '$row దొరికాయి. శీర్షికల నుండి Phoebix కాలమ్‌లను ఊహించింది; తప్పుగా ఉన్నవి మార్చండి.';
  }

  @override
  String get notInFile => '(ఫైల్‌లో లేదు)';

  @override
  String get importLines => 'లైన్‌లు దిగుమతి చేయండి';

  @override
  String get chooseAProductAndBatch => 'ప్రోడక్ట్, బ్యాచ్ ఎంచుకోండి.';

  @override
  String get enterHowManyToReturn => 'ఎన్ని తిరిగి ఇవ్వాలో నమోదు చేయండి.';

  @override
  String get chooseTheDistributorTheGoodsGo =>
      'సరుకు తిరిగి వెళ్ళే డిస్ట్రిబ్యూటర్‌ను ఎంచుకోండి.';

  @override
  String savedCreditNoteFromUseIt(
    Object id,
    Object total,
    Object distributorName,
  ) {
    return '$id సేవ్ అయింది · $distributorName నుండి క్రెడిట్ నోట్ $total — వారి తదుపరి బిల్‌లో వాడండి.';
  }

  @override
  String get expiredAndExpiringWithin90Days =>
      'గడువు తీరినవి, 90 రోజుల్లో తీరేవి';

  @override
  String get nothingIsExpiredOrCloseTo =>
      'గడువు తీరినవి లేదా దగ్గరపడినవి ఏమీ లేవు.';

  @override
  String addToTheReturn(Object name) {
    return '$name ను రిటర్న్‌లో చేర్చండి';
  }

  @override
  String get returnToDistributor => 'డిస్ట్రిబ్యూటర్‌కు రిటర్న్';

  @override
  String get reason => 'కారణం';

  @override
  String get anyBatch => 'ఏ బ్యాచ్ అయినా:';

  @override
  String exp(Object batch, Object expiry, Object stock) {
    return '$batch · గడువు $expiry · $stock';
  }

  @override
  String get looseUnits => '+ విడి యూనిట్లు';

  @override
  String get blankTheCost => 'ఖాళీ: ఖరీదు ధర';

  @override
  String get add => 'జోడించండి';

  @override
  String get nothingInThisReturnYet => 'ఈ రిటర్న్‌లో ఇంకా ఏమీ లేదు.';

  @override
  String get remove => 'తీసివేయండి';

  @override
  String get saveReturnCreditNote => 'రిటర్న్ / క్రెడిట్ నోట్ సేవ్ చేయండి';

  @override
  String get creditNote => 'క్రెడిట్ నోట్';

  @override
  String get pastReturns => 'పాత రిటర్న్‌లు';

  @override
  String get noReturnsYet => 'ఇంకా రిటర్న్‌లు లేవు.';

  @override
  String distributorsSummary(Object bills, Object owed, Object credit) {
    return '$bills · మీ బాకీ $owed · క్రెడిట్ నోట్లు $credit';
  }

  @override
  String lastOn(Object date) {
    return 'చివరిది $date';
  }

  @override
  String creditAmount(Object amount) {
    return 'క్రెడిట్ $amount';
  }

  @override
  String imported(Object lines) {
    return '$lines దిగుమతి అయ్యాయి';
  }

  @override
  String needAProductChosen(Object n) {
    return '$n కు ప్రోడక్ట్ ఎంచుకోవాలి';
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
    return '$bills ($amount)$last · బాకీ $balance · క్రెడిట్ నోట్లు $credit$gstin';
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
    return '$lines$toFix · స్థూల $gross · డిస్కౌంట్లు −$discounts · పన్ను విధించదగినది $taxable · GST $tax\nఅదనపు −$extra · క్రెడిట్ నోట్ −$creditNote';
  }

  @override
  String toFix(Object n) {
    return ' (+$n సరిచేయాలి)';
  }

  @override
  String get savePurchase => 'కొనుగోలు సేవ్ చేయండి';

  @override
  String get ratePack => 'రేటు/ప్యాక్ ₹';

  @override
  String get atCost => 'ఖరీదు ధరకు';

  @override
  String ratePerPack(Object rate) {
    return 'ప్యాక్‌కు ₹$rate';
  }

  @override
  String get damaged => 'దెబ్బతిన్నది';

  @override
  String get wrongItem => 'తప్పు ఐటమ్';

  @override
  String get other => 'ఇతరం';

  @override
  String get overview => 'సారాంశం';

  @override
  String get salesBills => 'అమ్మకపు బిల్లులు';

  @override
  String get paymentsDues => 'చెల్లింపులు & బాకీలు';

  @override
  String get shifts => 'షిఫ్ట్‌లు';

  @override
  String get h1XRegisters => 'H1 / X రిజిస్టర్లు';

  @override
  String get salesReturnsStockGstPaymentsAnd =>
      'అమ్మకాలు, రిటర్న్‌లు, స్టాక్, GST, చెల్లింపులు, షిఫ్ట్‌లు · Ctrl+F1 అమ్మకాల రిపోర్ట్';

  @override
  String get exportSalesCsv => 'అమ్మకాల CSV ఎగుమతి';

  @override
  String get paymentMix => 'చెల్లింపుల విభజన';

  @override
  String get method => 'విధానం';

  @override
  String get inventoryValueByCategory => 'వర్గాల వారీగా ఇన్వెంటరీ విలువ';

  @override
  String get noStockYet => 'ఇంకా స్టాక్ లేదు.';

  @override
  String get netSalesAfterReturns => 'నికర అమ్మకాలు (రిటర్న్‌ల తర్వాత)';

  @override
  String get invoices => 'ఇన్వాయిస్‌లు';

  @override
  String get averageBasket => 'సగటు బిల్';

  @override
  String get inventoryValueSalePrice => 'ఇన్వెంటరీ విలువ (అమ్మకపు ధర)';

  @override
  String get grossProfitKnownCost => 'స్థూల లాభం (తెలిసిన ఖరీదు)';

  @override
  String get margin => 'మార్జిన్';

  @override
  String profitCountsOnlyItemsWhoseBatch(Object unknownCostSales) {
    return 'కొనుగోలు రేటు ఉన్న బ్యాచ్‌ల ఐటమ్‌లకే లాభం లెక్కిస్తుంది (కొనుగోళ్ల ద్వారా నమోదైనవి); $unknownCostSales అమ్మకాలకు ఖరీదు తెలియదు.';
  }

  @override
  String get pay => 'చెల్లింపు';

  @override
  String get returned => 'తిరిగి ఇచ్చినది';

  @override
  String get soldBy => 'అమ్మినవారు';

  @override
  String get selectABillFirst => 'ముందుగా ఒక బిల్ ఎంచుకోండి.';

  @override
  String get noPrescriptionWasAttachedToThis =>
      'ఈ బిల్‌కు ప్రిస్క్రిప్షన్ జత చేయలేదు.';

  @override
  String cancelTheStockGoesBackTo(Object id) {
    return '$id రద్దు చేయాలా? స్టాక్ ఇన్వెంటరీకి తిరిగి వెళ్తుంది, కస్టమర్ పాయింట్లు వెనక్కి తీసుకోబడతాయి.';
  }

  @override
  String saleCancelledWithNote(Object id, Object note) {
    return '$id రద్దు అయింది.\n\n$note';
  }

  @override
  String salesSummary(Object bill, Object total, Object returned) {
    return '$bill · $total · తిరిగి ఇచ్చినది $returned';
  }

  @override
  String get noBillsInThisPeriod => 'ఈ కాలంలో బిల్లులు లేవు.';

  @override
  String get returnItems => 'ఐటమ్‌లు తిరిగి తీసుకోండి';

  @override
  String get repeatBill => 'బిల్ మళ్ళీ చేయండి';

  @override
  String get toEditABillCancelIt =>
      'బిల్ మార్చాలంటే: రద్దు చేసి, బిల్ మళ్ళీ చేయండి నొక్కి మార్చండి.';

  @override
  String get openInvoice => 'ఇన్వాయిస్ తెరవండి';

  @override
  String get savePrescription => 'ప్రిస్క్రిప్షన్ సేవ్ చేయండి';

  @override
  String get number => 'నం.';

  @override
  String get customerDistributor => 'కస్టమర్ / డిస్ట్రిబ్యూటర్';

  @override
  String get refundReason => 'రీఫండ్ / కారణం';

  @override
  String fromCustomersToDistributors(
    Object toCustomers,
    Object toDistributors,
  ) {
    return 'కస్టమర్ల నుండి $toCustomers · డిస్ట్రిబ్యూటర్లకు $toDistributors';
  }

  @override
  String get noReturnsInThisPeriod => 'ఈ కాలంలో రిటర్న్‌లు లేవు.';

  @override
  String get valueAtCost => 'ఖరీదు ధరలో విలువ';

  @override
  String get atPrice => 'అమ్మకపు ధరలో';

  @override
  String get atMrp => 'MRP లో';

  @override
  String get stockAtCost => 'ఖరీదు ధరలో స్టాక్';

  @override
  String get atSellingPrice => 'అమ్మకపు ధరలో';

  @override
  String get noProductsYet => 'ఇంకా ప్రోడక్ట్‌లు లేవు.';

  @override
  String get someBatchesHaveNoPurchaseRate =>
      '* కొన్ని బ్యాచ్‌లకు ఇంకా కొనుగోలు రేటు లేదు, కాబట్టి వాటి ఖరీదు లెక్కలోకి రాలేదు.';

  @override
  String get gstRate => 'GST రేటు';

  @override
  String get salesTaxable => 'పన్ను విధించదగిన అమ్మకాలు';

  @override
  String get outputGst => 'అవుట్‌పుట్ GST';

  @override
  String get purchasesTaxable => 'పన్ను విధించదగిన కొనుగోళ్లు';

  @override
  String get inputGst => 'ఇన్‌పుట్ GST';

  @override
  String get net => 'నికరం';

  @override
  String get gstOnSalesOutput => 'అమ్మకాలపై GST (అవుట్‌పుట్)';

  @override
  String get gstOnPurchasesInput => 'కొనుగోళ్లపై GST (ఇన్‌పుట్)';

  @override
  String get netGstPayable => 'చెల్లించాల్సిన నికర GST';

  @override
  String get noTaxableSalesOrPurchasesIn =>
      'ఈ కాలంలో పన్ను విధించదగిన అమ్మకాలు లేదా కొనుగోళ్లు లేవు.';

  @override
  String gstRateTile(Object cells) {
    return 'GST $cells';
  }

  @override
  String outputInput(Object cells, Object cells2) {
    return 'అవుట్‌పుట్ $cells · ఇన్‌పుట్ $cells2';
  }

  @override
  String get salesAreNetOfCustomerReturns =>
      'అమ్మకాలు కస్టమర్ రిటర్న్‌లు తీసివేసినవి; కొనుగోళ్లు డిస్ట్రిబ్యూటర్ రిటర్న్‌లు తీసివేసినవి. దీన్ని మీ GST రిటర్న్ సారాంశంగా వాడండి — GSTR-1 / GSTR-3B మీ అకౌంటెంట్ ఫైల్ చేస్తారు.';

  @override
  String get salesByPaymentMode => 'చెల్లింపు విధానం వారీగా అమ్మకాలు';

  @override
  String get noSalesInThisPeriod => 'ఈ కాలంలో అమ్మకాలు లేవు.';

  @override
  String get moneyReceivedAndPaid => 'వచ్చిన, చెల్లించిన డబ్బు';

  @override
  String get fromTo => 'నుండి / కు';

  @override
  String get noMoneyReceivedOrPaidIn => 'ఈ కాలంలో డబ్బు రాలేదు, చెల్లించలేదు.';

  @override
  String get paidOut => 'చెల్లించినది';

  @override
  String get receivedFromCustomers => 'కస్టమర్ల నుండి వచ్చినది';

  @override
  String get paidToDistributors => 'డిస్ట్రిబ్యూటర్లకు చెల్లించినది';

  @override
  String get pharmacist => 'ఫార్మసిస్ట్';

  @override
  String get opened => 'ప్రారంభం';

  @override
  String get closed => 'ముగింపు';

  @override
  String get sales => 'అమ్మకాలు';

  @override
  String get cashSales => 'నగదు అమ్మకాలు';

  @override
  String get expectedCash => 'ఉండాల్సిన నగదు';

  @override
  String get counted => 'లెక్కించినది';

  @override
  String get difference => 'తేడా';

  @override
  String get eachPharmacistOpensAShiftWith =>
      'ప్రతి ఫార్మసిస్ట్ డ్రాయర్‌లోని నగదుతో షిఫ్ట్ ప్రారంభించి, లెక్కించి ముగిస్తారు (మెనూ → షిఫ్ట్ ప్రారంభించండి). అడ్మినిస్ట్రేటర్లు అన్ని షిఫ్ట్‌లు చూస్తారు.';

  @override
  String get noShiftsYet => 'ఇంకా షిఫ్ట్‌లు లేవు.';

  @override
  String expectedCounted(Object bill, Object cells, Object cells2) {
    return '$bill · ఉండాల్సింది $cells · లెక్కించినది $cells2';
  }

  @override
  String get patient => 'పేషెంట్';

  @override
  String get patientAddress => 'పేషెంట్ చిరునామా';

  @override
  String get prescriber => 'ప్రిస్క్రైబర్';

  @override
  String get regNo => 'రిజి. నం.';

  @override
  String get prescriberAddress => 'ప్రిస్క్రైబర్ చిరునామా';

  @override
  String get qty => 'పరిమాణం';

  @override
  String invoiceCancelled(Object invoice) {
    return '$invoice (రద్దు)';
  }

  @override
  String get scheduleH1 => 'షెడ్యూల్ H1';

  @override
  String get scheduleX => 'షెడ్యూల్ X';

  @override
  String get eachSaleOfAScheduleH1 =>
      'షెడ్యూల్ H1 లేదా X మందు ప్రతి అమ్మకం, బిల్‌లో నమోదైన పేషెంట్, ప్రిస్క్రైబర్ వివరాలతో. చివరి నమోదు నుండి మూడేళ్ల పాటు రిజిస్టర్ ఉంచండి.';

  @override
  String registerTile(
    Object cells,
    Object cells2,
    Object cells3,
    Object cells4,
  ) {
    return '$cells · $cells2 · $cells3 · డా. $cells4';
  }

  @override
  String get low => 'తక్కువ';

  @override
  String get outOfStock => 'స్టాక్ లేదు';

  @override
  String noScheduleMedicinesSoldInThis(Object schedule) {
    return 'ఈ కాలంలో షెడ్యూల్ $schedule మందులు అమ్మలేదు.';
  }

  @override
  String get storeName => 'షాప్ పేరు';

  @override
  String get branch => 'బ్రాంచ్';

  @override
  String get city => 'నగరం';

  @override
  String get pinCode => 'పిన్ కోడ్';

  @override
  String get invoicePrefix => 'ఇన్వాయిస్ ప్రిఫిక్స్';

  @override
  String get registeredPharmacist => 'నమోదిత ఫార్మసిస్ట్';

  @override
  String get pharmacyCouncilRegNo => 'ఫార్మసీ కౌన్సిల్ రిజి. నం.';

  @override
  String get accountHolder => 'ఖాతాదారు';

  @override
  String get bankName => 'బ్యాంక్ పేరు';

  @override
  String get accountNumber => 'ఖాతా నంబర్';

  @override
  String get ifsc => 'IFSC';

  @override
  String get upiId => 'UPI ID';

  @override
  String get businessNameRequired => 'వ్యాపారం పేరు *';

  @override
  String get asRegisteredForExampleSriLakshmi =>
      'నమోదైనట్లు, ఉదాహరణకు శ్రీ లక్ష్మి మెడికల్స్';

  @override
  String get ownerNameRequired => 'యజమాని పేరు *';

  @override
  String get mobileRequired => 'మొబైల్ *';

  @override
  String get emailRequired => 'ఈమెయిల్ *';

  @override
  String get yourLicenceKeyIsSentHere => 'మీ లైసెన్స్ కీ ఇక్కడికి పంపబడుతుంది';

  @override
  String get pan => 'PAN';

  @override
  String get storeNameRequired => 'షాప్ పేరు *';

  @override
  String get printedOnBills => 'బిల్లులపై ముద్రించబడుతుంది';

  @override
  String get addressRequired => 'చిరునామా *';

  @override
  String get cityRequired => 'నగరం *';

  @override
  String get stateRequired => 'రాష్ట్రం *';

  @override
  String get pinCodeRequired => 'పిన్ కోడ్ *';

  @override
  String get storePhone => 'షాప్ ఫోన్';

  @override
  String get drugLicenceNoForm20Required => 'డ్రగ్ లైసెన్స్ నం. (ఫారం 20) *';

  @override
  String get yyyyMmDdAsOnThe => 'YYYY-MM-DD, లైసెన్స్‌లో ఉన్నట్లు';

  @override
  String get forCustomersToPayByUpi =>
      'కస్టమర్లు UPI ద్వారా చెల్లించడానికి, ఉదాహరణకు store@okbank';

  @override
  String get business => 'వ్యాపారం';

  @override
  String get store => 'షాప్';

  @override
  String get bankAccount => 'బ్యాంక్ ఖాతా';

  @override
  String get review => 'సమీక్ష';

  @override
  String get removed => 'తొలగించబడింది';

  @override
  String get licencesAndPharmacistSaved =>
      'లైసెన్స్‌లు, ఫార్మసిస్ట్ వివరాలు సేవ్ అయ్యాయి.';

  @override
  String get storeProfileSaved => 'షాప్ ప్రొఫైల్ సేవ్ అయింది.';

  @override
  String get bankDetailsSaved => 'బ్యాంక్ వివరాలు సేవ్ అయ్యాయి.';

  @override
  String get phonesAndTabletsCanConnectNow =>
      'ఫోన్లు, టాబ్లెట్లు ఇప్పుడు కనెక్ట్ కావచ్చు.';

  @override
  String get phonesTabletsSettingSaved =>
      'ఫోన్లు & టాబ్లెట్ల సెట్టింగ్ సేవ్ అయింది.';

  @override
  String isPairedSignInOnIt(Object paired) {
    return '$paired జత అయింది. బిల్లింగ్ మొదలుపెట్టడానికి దానిలో సైన్ ఇన్ చేయండి.';
  }

  @override
  String readyForPhonesAtIfWindows(Object address, Object port) {
    return '$address:$port వద్ద ఫోన్ల కోసం సిద్ధం. Windows అడిగితే, ప్రైవేట్ నెట్‌వర్క్‌లలో Phoebix ను అనుమతించండి.';
  }

  @override
  String get offPhonesAndTabletsCannotConnect =>
      'ఆఫ్. ఫోన్లు, టాబ్లెట్లు కనెక్ట్ కాలేవు.';

  @override
  String get removeDevice => 'పరికరాన్ని తీసివేయండి';

  @override
  String get removeThisDeviceItStopsWorking =>
      'ఈ పరికరాన్ని తీసివేయాలా? ఇది వెంటనే పని ఆపుతుంది, Phoebix వాడాలంటే మళ్ళీ జత చేయాలి.';

  @override
  String get deviceRemoved => 'పరికరం తీసివేయబడింది.';

  @override
  String get storeProfileAndBankAccountFor =>
      'షాప్ ప్రొఫైల్, చెల్లింపుల బ్యాంక్ ఖాతా · అడ్మినిస్ట్రేటర్లకు మాత్రమే';

  @override
  String get storeBankBackupsLicenceOnlinePayments =>
      'షాప్, బ్యాంక్, బ్యాకప్‌లు, లైసెన్స్, ఆన్‌లైన్ చెల్లింపులు, ఫోన్లు & టాబ్లెట్లు · అడ్మినిస్ట్రేటర్లకు మాత్రమే';

  @override
  String get storeProfile => 'షాప్ ప్రొఫైల్';

  @override
  String get printedAtTheTopOfEvery =>
      'ప్రతి ఇన్వాయిస్ పైన ముద్రించబడుతుంది. GSTIN పెట్టిన తర్వాత బిల్లులు TAX INVOICE అవుతాయి.';

  @override
  String get saveStoreProfile => 'షాప్ ప్రొఫైల్ సేవ్ చేయండి';

  @override
  String get drugLicencesPharmacist => 'డ్రగ్ లైసెన్స్‌లు & ఫార్మసిస్ట్';

  @override
  String get theLicencesTheStateDrugsControl =>
      'రాష్ట్ర డ్రగ్స్ కంట్రోల్ అడ్మినిస్ట్రేషన్ ఈ షాప్‌కు ఇచ్చిన లైసెన్స్‌లు, ప్రతి ఇన్వాయిస్‌పై ముద్రించబడతాయి. మీ దగ్గర ఉన్న ఫారాలు మాత్రమే నింపండి. గడువు తీరడానికి 60 రోజుల ముందు Phoebix హెచ్చరిస్తుంది.';

  @override
  String licenceForm(Object form, Object form2) {
    return 'ఫారం $form · $form2';
  }

  @override
  String formLicenceNo(Object form) {
    return 'ఫారం $form లైసెన్స్ నం.';
  }

  @override
  String get validUpTo => 'చెల్లుబాటు తేదీ';

  @override
  String get refuseScheduleHWithoutADoctor =>
      'డాక్టర్ లేదా ప్రిస్క్రిప్షన్ లేకుండా షెడ్యూల్ H నిరాకరించండి';

  @override
  String get offTheCounterIsWarnedAnd =>
      'ఆఫ్: కౌంటర్‌కు హెచ్చరిక వస్తుంది, అయినా బిల్ చేయవచ్చు. షెడ్యూల్ H1, X ఎప్పుడూ తనిఖీ అవుతాయి.';

  @override
  String get saveLicences => 'లైసెన్స్‌లు సేవ్ చేయండి';

  @override
  String get bankDetailsForPayments => 'చెల్లింపుల కోసం బ్యాంక్ వివరాలు';

  @override
  String get shownOnInvoicesAsPayTo =>
      'ఇన్వాయిస్‌లపై \'చెల్లించాల్సింది\' గా చూపిస్తుంది. చూపించవద్దంటే అన్నీ ఖాళీగా ఉంచండి.';

  @override
  String get accountType => 'ఖాతా రకం';

  @override
  String get saveBankDetails => 'బ్యాంక్ వివరాలు సేవ్ చేయండి';

  @override
  String get phonesTablets => 'ఫోన్లు & టాబ్లెట్లు';

  @override
  String get letThePhoebixAndroidAppWork =>
      'షాప్ Wi-Fi ద్వారా Phoebix Android యాప్ ఈ షాప్ డేటాతో పని చేయనివ్వండి. ఈ PC ప్రధాన కాపీగా ఉంటుంది: ఫోన్‌లో చేసిన బిల్లులు వెంటనే ఇక్కడ కనిపిస్తాయి. ఫోన్లు వాడుతున్నప్పుడు ఈ PC లో Phoebix తెరిచి ఉంచండి.';

  @override
  String get allowPhonesAndTablets => 'ఫోన్లు, టాబ్లెట్లను అనుమతించండి';

  @override
  String get port => 'పోర్ట్';

  @override
  String get device => 'పరికరం';

  @override
  String get paired => 'జత అయినది';

  @override
  String get lastUsed => 'చివరిగా వాడినది';

  @override
  String get noPhonesOrTabletsPairedYet => 'ఇంకా ఫోన్లు, టాబ్లెట్లు జత కాలేదు.';

  @override
  String pairedLastUsed(Object cells, Object cells2) {
    return 'జత $cells · చివరి వాడకం $cells2';
  }

  @override
  String get turnOnAllowPhonesAndTablets =>
      'ముందుగా \'ఫోన్లు, టాబ్లెట్లను అనుమతించండి\' ఆన్ చేసి సేవ్ చేయండి.';

  @override
  String get pairAPhoneOrTablet => 'ఫోన్ లేదా టాబ్లెట్ జత చేయండి…';

  @override
  String get pairAPhoneOrTabletTitle => 'ఫోన్ లేదా టాబ్లెట్ జత చేయండి';

  @override
  String get n1ConnectThePhoneToThis =>
      '1. ఫోన్‌ను ఈ షాప్ Wi-Fi కి కనెక్ట్ చేయండి.\n2. Phoebix యాప్ తెరిచి \'PC కోడ్‌ను స్కాన్ చేయండి\' నొక్కండి.\n3. కెమెరాను ఈ కోడ్ వైపు చూపండి.';

  @override
  String get noCameraCopyThisTextInto =>
      'కెమెరా లేదా? బదులుగా ఈ టెక్స్ట్‌ను యాప్‌లోకి కాపీ చేయండి:';

  @override
  String theCodeWorksOnceUntil(Object expires) {
    return 'ఈ కోడ్ $expires వరకు ఒకసారి మాత్రమే పని చేస్తుంది.';
  }

  @override
  String get registerYourPharmacy => 'మీ ఫార్మసీని నమోదు చేయండి';

  @override
  String registrationStep(Object step, Object stepCount, Object step2) {
    return '$stepCount లో దశ $step: $step2';
  }

  @override
  String get back => 'వెనక్కి';

  @override
  String get next => 'తదుపరి';

  @override
  String get sendAndContinue => 'పంపి కొనసాగండి';

  @override
  String get tellUsWhoOwnsThePharmacy =>
      'ఫార్మసీ యజమాని ఎవరో చెప్పండి. మీ లైసెన్స్ కీ ఇవ్వడానికి ఈ వివరాలు వాడతాం.';

  @override
  String get businessType => 'వ్యాపార రకం';

  @override
  String get optionalTheAccountPrintedOnBills =>
      'ఐచ్ఛికం. బిల్లులపై \"చెల్లించాల్సింది\" గా ముద్రించే ఖాతా. తర్వాత సెట్టింగ్‌లలో జోడించవచ్చు లేదా మార్చవచ్చు.';

  @override
  String get edit => 'మార్చండి';

  @override
  String editSection(Object title) {
    return '$title మార్చండి';
  }

  @override
  String get notGiven => 'ఇవ్వలేదు';

  @override
  String sendAndContinueEmailsTheseDetails(Object to) {
    return '\"పంపి కొనసాగండి\" మీ లైసెన్స్ కీ కోసం ఈ వివరాలను $to కు ఈమెయిల్ చేసి, లైసెన్స్ యాక్టివేషన్ తెరుస్తుంది. బ్యాంక్ వివరాలు ఈ కంప్యూటర్‌లోనే ఉంటాయి, ఈమెయిల్ చేయబడవు.';
  }

  @override
  String get registrationSavedEmailNotSent =>
      'రిజిస్ట్రేషన్ సేవ్ అయింది, ఈమెయిల్ పంపబడలేదు';

  @override
  String get theRegistrationEmailCouldNotBe =>
      'రిజిస్ట్రేషన్ ఈమెయిల్ పంపలేకపోయాం.';

  @override
  String yourDetailsAreSavedOnThis(Object to) {
    return 'మీ వివరాలు ఈ కంప్యూటర్‌లో సేవ్ అయ్యాయి. వాటిని కాపీ చేసి మీరే $to కు ఈమెయిల్ చేయవచ్చు.';
  }

  @override
  String get continueToActivation => 'యాక్టివేషన్‌కు కొనసాగండి';

  @override
  String get registrationDetailsCopiedPasteThemInto =>
      'రిజిస్ట్రేషన్ వివరాలు కాపీ అయ్యాయి. ఈమెయిల్‌లో పేస్ట్ చేయండి.';

  @override
  String get backupSaved => 'బ్యాకప్ సేవ్ అయింది.';

  @override
  String get backupSavedAndCopiedToThe =>
      'బ్యాకప్ సేవ్ అయింది (క్లౌడ్ ఫోల్డర్‌కు కూడా కాపీ అయింది).';

  @override
  String get licensed => 'లైసెన్స్ ఉంది';

  @override
  String licenceValidUntilWorksOfflineUntil(
    Object until,
    Object offline,
    Object checked,
  ) {
    return 'లైసెన్స్ చెల్లుబాటు $until వరకు · $offline వరకు ఆఫ్‌లైన్‌లో పనిచేస్తుంది · చివరి ఆన్‌లైన్ తనిఖీ $checked';
  }

  @override
  String get noExpiry => 'గడువు లేదు';

  @override
  String lastSentSummary(Object when, Object waiting, Object server) {
    return 'చివరిగా పంపినది $when · $waiting · $server';
  }

  @override
  String get never => 'ఎప్పుడూ లేదు';

  @override
  String get nothingWaiting => 'ఏదీ వేచి లేదు';

  @override
  String changesWaiting(Object n) {
    return '$n మార్పులు వేచి ఉన్నాయి';
  }

  @override
  String onTheNewSalePageOffers(Object mode) {
    return 'ఆన్: కొత్త అమ్మకం పేజీ PhonePe ద్వారా UPI, కార్డ్ చెల్లింపులు అందిస్తుంది ($mode).';
  }

  @override
  String get live => 'లైవ్';

  @override
  String get testMode => 'టెస్ట్ మోడ్';

  @override
  String get backupSettingsSaved => 'బ్యాకప్ సెట్టింగ్‌లు సేవ్ అయ్యాయి.';

  @override
  String get backupSavedOnThisPcOnly => 'బ్యాకప్ ఈ PC లో మాత్రమే సేవ్ అయింది';

  @override
  String savedTheCopyToTheCloud(Object file, Object cloudError) {
    return 'సేవ్ అయింది: $file\n\nక్లౌడ్ ఫోల్డర్‌కు కాపీ విఫలమైంది: $cloudError';
  }

  @override
  String get noBackupsHaveBeenSavedYet => 'ఇంకా బ్యాకప్‌లు సేవ్ కాలేదు.';

  @override
  String get restoreBackup => 'బ్యాకప్ పునరుద్ధరించండి';

  @override
  String replaceAllCurrentDataWithThis(Object r) {
    return 'ప్రస్తుత డేటా అంతా ఈ బ్యాకప్‌తో మార్చాలా?\n\n$r\n\nముందుగా ప్రస్తుత డేటాకు భద్రతా బ్యాకప్ తీసుకుంటుంది. తర్వాత అందరూ, ఫోన్లతో సహా, మళ్ళీ సైన్ ఇన్ చేయాలి.';
  }

  @override
  String get restore => 'పునరుద్ధరించండి';

  @override
  String get backupRestored => 'బ్యాకప్ పునరుద్ధరించబడింది';

  @override
  String theDataIsNowAsIt(Object safetyBackup) {
    return 'డేటా ఇప్పుడు బ్యాకప్‌లో ఉన్నట్లు ఉంది. కొనసాగడానికి మళ్ళీ సైన్ ఇన్ చేయండి.\n\nపునరుద్ధరణకు ముందు డేటా భద్రతా బ్యాకప్:\n$safetyBackup';
  }

  @override
  String get noBackupHasBeenTakenYet => 'ఇంకా బ్యాకప్ తీసుకోలేదు.';

  @override
  String lastBackup(Object lastOk, Object lastStatus) {
    return 'చివరి బ్యాకప్ $lastOk · $lastStatus';
  }

  @override
  String get browse => 'బ్రౌజ్ చేయండి…';

  @override
  String get backups => 'బ్యాకప్‌లు';

  @override
  String get phoebixSavesACopyOfAll =>
      'Phoebix ప్రతిరోజూ, మూసేటప్పుడూ డేటా అంతటి కాపీ సేవ్ చేస్తుంది. క్లౌడ్ ఫోల్డర్ (Google Drive లేదా OneDrive for desktop) ఈ PC కి దూరంగా కూడా ఒక కాపీ ఉంచుతుంది.';

  @override
  String get backupFolder => 'బ్యాకప్ ఫోల్డర్';

  @override
  String get chooseTheBackupFolder => 'బ్యాకప్ ఫోల్డర్ ఎంచుకోండి';

  @override
  String get cloudFolderOptional => 'క్లౌడ్ ఫోల్డర్ (ఐచ్ఛికం)';

  @override
  String get eGAFolderInsideGoogle =>
      'ఉదా. Google Drive లేదా OneDrive లోపలి ఫోల్డర్';

  @override
  String get chooseACloudSyncedFolder =>
      'క్లౌడ్‌తో సింక్ అయ్యే ఫోల్డర్ ఎంచుకోండి';

  @override
  String use(Object s) {
    return '$s వాడండి';
  }

  @override
  String get backupsToKeep => 'ఉంచాల్సిన బ్యాకప్‌లు';

  @override
  String get backUpAutomatically => 'ఆటోమేటిక్‌గా బ్యాకప్ చేయండి';

  @override
  String get onceADayAndWhenPhoebix => 'రోజుకు ఒకసారి, Phoebix మూసేటప్పుడు';

  @override
  String get ok => 'సరే';

  @override
  String get restoreABackup => 'బ్యాకప్ పునరుద్ధరించండి…';

  @override
  String get openBackupFolder => 'బ్యాకప్ ఫోల్డర్ తెరవండి';

  @override
  String get saveBackupSettings => 'బ్యాకప్ సెట్టింగ్‌లు సేవ్ చేయండి';

  @override
  String get working => 'పని జరుగుతోంది…';

  @override
  String get backUpNow => 'ఇప్పుడే బ్యాకప్ చేయండి';

  @override
  String get chooseAPhoebixBackup => 'Phoebix బ్యాకప్ ఎంచుకోండి';

  @override
  String get restoreABackupTitle => 'బ్యాకప్ పునరుద్ధరించండి';

  @override
  String get backup => 'బ్యాకప్';

  @override
  String get where => 'ఎక్కడ';

  @override
  String get savedAt => 'సేవ్ అయినది';

  @override
  String get size => 'పరిమాణం';

  @override
  String get noBackupsFoundInTheBackup => 'బ్యాకప్ ఫోల్డర్లలో బ్యాకప్‌లు లేవు.';

  @override
  String get chooseAnotherFile => 'వేరే ఫైల్ ఎంచుకోండి…';

  @override
  String get licenceCheckedOnline => 'లైసెన్స్ ఆన్‌లైన్‌లో తనిఖీ అయింది.';

  @override
  String get couldNotReachTheLicenceServer =>
      'లైసెన్స్ సర్వర్‌ను చేరలేకపోయాం; సేవ్ అయిన లైసెన్స్ వాడుతోంది.';

  @override
  String get deactivateThisComputer => 'ఈ కంప్యూటర్‌ను డీయాక్టివేట్ చేయండి';

  @override
  String get releaseThisComputerSLicenceSo =>
      'వేరే కంప్యూటర్‌లో యాక్టివేట్ చేయడానికి ఈ కంప్యూటర్ లైసెన్స్ విడుదల చేయాలా?\n\nతదుపరి సారి ఇక్కడ వాడినప్పుడు Phoebix లైసెన్స్ కీ అడుగుతుంది. ఇంటర్నెట్ అవసరం.';

  @override
  String get deactivate => 'డీయాక్టివేట్ చేయండి';

  @override
  String licenceKeyComputerId(Object keyHint, Object fingerprint) {
    return 'లైసెన్స్ కీ $keyHint · కంప్యూటర్ ID $fingerprint';
  }

  @override
  String get licence => 'లైసెన్స్';

  @override
  String get deactivateThisComputerButton =>
      'ఈ కంప్యూటర్‌ను డీయాక్టివేట్ చేయండి…';

  @override
  String get checking => 'తనిఖీ జరుగుతోంది…';

  @override
  String get checkLicenceNow => 'ఇప్పుడే లైసెన్స్ తనిఖీ చేయండి';

  @override
  String get disconnectFromTheHeadOffice =>
      'హెడ్ ఆఫీస్ నుండి డిస్‌కనెక్ట్ చేయండి';

  @override
  String get stopSendingThisBranchSBills =>
      'ఈ బ్రాంచ్ బిల్లులు, స్టాక్, ఖాతాలను హెడ్ ఆఫీస్‌కు పంపడం ఆపాలా?\n\nఇక్కడ ఏదీ తొలగించబడదు. మళ్ళీ కనెక్ట్ చేయాలంటే కొత్త ఎన్‌రోల్‌మెంట్ కోడ్ కావాలి.';

  @override
  String get disconnectedFromTheHeadOffice =>
      'హెడ్ ఆఫీస్ నుండి డిస్‌కనెక్ట్ అయింది.';

  @override
  String get forAPharmacyWithSeveralBranches =>
      'చాలా బ్రాంచ్‌లు ఉన్న ఫార్మసీ కోసం: ఈ కంప్యూటర్ తన బిల్లులు, స్టాక్, ఖాతాలను హెడ్ ఆఫీస్‌కు పంపుతుంది, అక్కడ యజమాని అన్ని బ్రాంచ్‌లను కలిపి చూస్తారు. బిల్లింగ్ దీని కోసం ఆగదు, ముందులాగే ఆఫ్‌లైన్‌లో పని చేస్తుంది.';

  @override
  String get headOfficeAddress => 'హెడ్ ఆఫీస్ చిరునామా';

  @override
  String get enrolmentCode => 'ఎన్‌రోల్‌మెంట్ కోడ్';

  @override
  String get connectedToTheHeadOffice => 'హెడ్ ఆఫీస్‌కు కనెక్ట్ అయింది.';

  @override
  String get connecting => 'కనెక్ట్ అవుతోంది…';

  @override
  String connectedToAs(Object orgName, Object branchName) {
    return '✔ $orgName కు $branchName గా కనెక్ట్ అయింది';
  }

  @override
  String get disconnectButton => 'డిస్‌కనెక్ట్ చేయండి…';

  @override
  String get sentToTheHeadOffice => 'హెడ్ ఆఫీస్‌కు పంపబడింది.';

  @override
  String get syncNow => 'ఇప్పుడే సింక్ చేయండి';

  @override
  String get headOffice => 'హెడ్ ఆఫీస్';

  @override
  String get phonepeSettingsSaved => 'PhonePe సెట్టింగ్‌లు సేవ్ అయ్యాయి.';

  @override
  String get onlinePaymentsPhonepe => 'ఆన్‌లైన్ చెల్లింపులు (PhonePe)';

  @override
  String get upiAndCardPaymentsAtThe =>
      'కౌంటర్ వద్ద PhonePe ద్వారా UPI, కార్డ్ చెల్లింపులు. PhonePe బిజినెస్ డాష్‌బోర్డ్ (Developer settings) నుండి కీలు నమోదు చేయండి. ఒక చెల్లింపు విజయవంతం అయ్యే వరకు Test వాడండి.';

  @override
  String get testSandbox => 'Test (శాండ్‌బాక్స్)';

  @override
  String get liveProduction => 'Live (ప్రొడక్షన్)';

  @override
  String get clientId => 'Client ID';

  @override
  String get clientVersion => 'Client version';

  @override
  String get clientSecret => 'Client secret';

  @override
  String get savedTypeToReplace => 'సేవ్ అయింది · మార్చడానికి టైప్ చేయండి';

  @override
  String get offEnterAllThreeKeysTo =>
      'ఆఫ్: PhonePe ద్వారా UPI, కార్డ్ చెల్లింపులు తీసుకోవడానికి మూడు కీలు నమోదు చేయండి.';

  @override
  String get savePhonepeSettings => 'PhonePe సెట్టింగ్‌లు సేవ్ చేయండి';

  @override
  String batchLine(
    Object qty,
    Object price,
    Object batch,
    Object expiry,
    Object gst,
  ) {
    return '$qty × $price · బ్యాచ్ $batch · గడువు $expiry · GST $gst%';
  }

  @override
  String discSuffix(Object disc) {
    return ' · డిస్క్ $disc';
  }
}
