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
  String get finishOrDismissThePhonepePayment =>
      'మరో బిల్ తెరిచే ముందు PhonePe చెల్లింపును పూర్తి చేయండి లేదా వదిలేయండి.';

  @override
  String get finishOrDismissThePhonepePayment2 =>
      'బిల్లులు మార్చే ముందు PhonePe చెల్లింపును పూర్తి చేయండి లేదా వదిలేయండి.';

  @override
  String get finishOrDismissThePhonepePayment3 =>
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
  String bill(Object total) {
    return 'బిల్ · $total';
  }

  @override
  String bill2(Object number, Object cart) {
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
  String subtotal(Object subtotal) {
    return 'ఉప మొత్తం  $subtotal';
  }

  @override
  String billDiscount2(Object discount) {
    return 'బిల్ డిస్కౌంట్  −$discount';
  }

  @override
  String gst(Object tax) {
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
  String add(Object name) {
    return '$name జోడించండి';
  }

  @override
  String tabletsPerStripAvailable(Object packSize, Object packSize2) {
    return 'స్ట్రిప్‌కు $packSize టాబ్లెట్లు · అందుబాటులో $packSize2';
  }

  @override
  String get strips => 'స్ట్రిప్‌లు';

  @override
  String perStrip(Object strip) {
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
  String dr2(Object cells) {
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
  String customer2(Object customerName) {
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
  String get subtotal2 => 'ఉప మొత్తం';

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
  String prescription2(Object filename) {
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
  String saved2(Object id, Object verb, Object total) {
    return '$id సేవ్ అయింది · $verb $total';
  }

  @override
  String get enterWholeNumbers2 => 'పూర్ణ సంఖ్యలు నమోదు చేయండి.';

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
  String added2(Object name) {
    return '$name జోడించబడింది.';
  }

  @override
  String get onlyAnAdministratorCanEditProducts =>
      'అడ్మినిస్ట్రేటర్ మాత్రమే ప్రోడక్ట్‌లను మార్చగలరు.';

  @override
  String edit(Object name) {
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
  String get gst2 => 'GST';

  @override
  String get perStrip2 => 'స్ట్రిప్‌కు';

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
  String batchExp2(Object batch, Object expiry, Object price) {
    return 'బ్యాచ్ $batch · గడువు $expiry · $price';
  }

  @override
  String code(Object code) {
    return 'కోడ్ $code';
  }

  @override
  String batch2(Object batch) {
    return 'బ్యాచ్ $batch';
  }

  @override
  String expiry2(Object expiry) {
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
  String edit2(Object username) {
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
  String saved3(Object username) {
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
  String items2(Object cells, Object cells2) {
    return '$cells ఐటమ్‌లు$cells2';
  }

  @override
  String get quantitiesMustBeWholeNumbers =>
      'పరిమాణాలు పూర్ణ సంఖ్యలుగా ఉండాలి.';

  @override
  String received2(Object text) {
    return 'స్వీకరించినది $text';
  }

  @override
  String to2(Object toName) {
    return '$toName కు';
  }

  @override
  String from2(Object fromName) {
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
  String batchExp3(Object batch, Object expiry) {
    return 'బ్యాచ్ $batch · గడువు $expiry';
  }

  @override
  String get packs => 'ప్యాక్‌లు';

  @override
  String get loose => 'విడిగా';
}
