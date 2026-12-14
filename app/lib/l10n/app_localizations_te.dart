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
}
