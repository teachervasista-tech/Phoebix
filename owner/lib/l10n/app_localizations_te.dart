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
  String get changePassword => 'పాస్‌వర్డ్ మార్చండి';

  @override
  String get signOut => 'సైన్ అవుట్';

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
  String get never => 'ఎప్పుడూ లేదు';

  @override
  String get justNow => 'ఇప్పుడే';

  @override
  String minutesAgo(int n) {
    return '$n నిమి. క్రితం';
  }

  @override
  String hoursAgo(int n) {
    return '$n గం. క్రితం';
  }

  @override
  String daysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n రోజుల క్రితం',
      one: '1 రోజు క్రితం',
    );
    return '$_temp0';
  }

  @override
  String get alertSettingsSaved => 'హెచ్చరిక సెట్టింగ్‌లు సేవ్ అయ్యాయి.';

  @override
  String get alerts => 'హెచ్చరికలు';

  @override
  String get whatNeedsALookAtThe => 'బ్రాంచ్‌లలో చూడాల్సినవి';

  @override
  String get refresh => 'రిఫ్రెష్ చేయండి';

  @override
  String get settings => 'సెట్టింగ్‌లు';

  @override
  String get all => 'అన్నీ';

  @override
  String get openNow => 'ఇప్పుడు తెరిచి ఉన్నవి';

  @override
  String get nothingOpenEveryBranchIsSyncing =>
      'తెరిచి ఉన్నవి ఏమీ లేవు: ప్రతి బ్రాంచ్ సింక్ అవుతోంది, స్టాక్ బాగుంది.';

  @override
  String get noAlertsInTheLast30 => 'గత 30 రోజుల్లో హెచ్చరికలు లేవు.';

  @override
  String get openAlertsStayUntilTheyClear =>
      'తెరిచి ఉన్న హెచ్చరికలు తీరే వరకు ఉంటాయి; మిగతావి 30 రోజులు ఉంచబడతాయి.';

  @override
  String cleared(Object cleared) {
    return '$cleared తీరింది';
  }

  @override
  String get newWord => 'కొత్తది';

  @override
  String get notifications => 'నోటిఫికేషన్లు';

  @override
  String get notifyThisBrowser => 'ఈ బ్రౌజర్‌కు తెలియజేయండి';

  @override
  String get alertSettings => 'హెచ్చరిక సెట్టింగ్‌లు';

  @override
  String get raiseRefundsOfOrMore =>
      'ఇంత (₹) లేదా ఎక్కువ రీఫండ్‌లకు హెచ్చరించండి';

  @override
  String get leaveItEmptyToStopRefund =>
      'రీఫండ్ హెచ్చరికలు ఆపడానికి ఖాళీగా వదిలేయండి. రద్దయిన బిల్లులు, తక్కువ మరియు ఎక్స్‌పైర్ అవుతున్న స్టాక్, సింక్ ఆగిపోయిన బ్రాంచ్‌లకు ఎప్పుడూ హెచ్చరిక వస్తుంది.';

  @override
  String get cancel => 'రద్దు చేయండి';

  @override
  String get save => 'సేవ్ చేయండి';

  @override
  String get signIn => 'సైన్ ఇన్';

  @override
  String get headOfficeAddress => 'హెడ్ ఆఫీస్ చిరునామా';

  @override
  String get username => 'యూజర్‌నేమ్';

  @override
  String get password => 'పాస్‌వర్డ్';

  @override
  String get signingIn => 'సైన్ ఇన్ అవుతోంది…';

  @override
  String get vasistaTechGivesYouYourUsername =>
      'Vasista Tech మీకు యూజర్‌నేమ్, తాత్కాలిక పాస్‌వర్డ్ ఇస్తుంది.';

  @override
  String get passwordChanged => 'పాస్‌వర్డ్ మారింది.';

  @override
  String get current => 'ప్రస్తుతది';

  @override
  String get chooseYourPassword => 'మీ పాస్‌వర్డ్ ఎంచుకోండి';

  @override
  String get youSignedInWithATemporary =>
      'మీరు తాత్కాలిక పాస్‌వర్డ్‌తో సైన్ ఇన్ చేశారు. కొనసాగే ముందు మీ సొంత పాస్‌వర్డ్ ఎంచుకోండి: 8 లేదా ఎక్కువ అక్షరాలు.';

  @override
  String get currentTemporaryPassword => 'ప్రస్తుత (తాత్కాలిక) పాస్‌వర్డ్';

  @override
  String get currentPassword => 'ప్రస్తుత పాస్‌వర్డ్';

  @override
  String get newPassword => 'కొత్త పాస్‌వర్డ్';

  @override
  String get newPasswordAgain => 'కొత్త పాస్‌వర్డ్ మళ్ళీ';

  @override
  String get dashboard => 'డాష్‌బోర్డ్';

  @override
  String get stock => 'స్టాక్';

  @override
  String get sales => 'అమ్మకాలు';

  @override
  String get transfers => 'బదిలీలు';

  @override
  String get products => 'ప్రోడక్ట్‌లు';

  @override
  String get staff => 'సిబ్బంది';

  @override
  String get account => 'ఖాతా';

  @override
  String alertsNew(Object unread) {
    return 'హెచ్చరికలు: $unread కొత్తవి';
  }

  @override
  String sent(Object lastPushAt, Object address) {
    return 'పంపింది $lastPushAt$address';
  }

  @override
  String get paymentDueToDistributor =>
      'డిస్ట్రిబ్యూటర్‌కు చెల్లించాల్సిన మొత్తం';

  @override
  String get alertsStockExpiryAndPayments =>
      'హెచ్చరికలు — స్టాక్, ఎక్స్‌పైరీ, చెల్లింపులు';

  @override
  String get nothingNeedsAttention => 'పట్టించుకోవాల్సినది ఏమీ లేదు.';

  @override
  String get recentBills => 'ఇటీవలి బిల్లులు';

  @override
  String get noBillsYet => 'ఇంకా బిల్లులు లేవు.';

  @override
  String get salesLast7Days => 'అమ్మకాలు — గత 7 రోజులు';

  @override
  String get todaySSales => 'ఈరోజు అమ్మకాలు';

  @override
  String get billsToday => 'ఈరోజు బిల్లులు';

  @override
  String get customers => 'కస్టమర్లు';

  @override
  String get customersOwe => 'కస్టమర్లు ఇవ్వాల్సినది';

  @override
  String get owedToDistributors => 'డిస్ట్రిబ్యూటర్లకు ఇవ్వాల్సినది';

  @override
  String get tryAgain => 'మళ్ళీ ప్రయత్నించండి';

  @override
  String showingTheLastFigures(Object message) {
    return 'చివరి అంకెలు చూపిస్తున్నాం: $message';
  }

  @override
  String asEachBranchLastSentIt(Object orgName, Object day) {
    return '$orgName · $day · ప్రతి బ్రాంచ్ చివరిగా పంపినట్లు';
  }

  @override
  String get branches => 'బ్రాంచ్‌లు';

  @override
  String get noBranchHasConnectedYetConnect =>
      'ఇంకా ఏ బ్రాంచ్ కనెక్ట్ కాలేదు. బ్రాంచ్ PC లో Settings → Head office లో కనెక్ట్ చేయండి.';

  @override
  String get branch => 'బ్రాంచ్';

  @override
  String get today => 'ఈరోజు';

  @override
  String get bills => 'బిల్లులు';

  @override
  String get lastSent => 'చివరిగా పంపింది';

  @override
  String billsAlertsSent(Object cells, Object cells2, Object cells3) {
    return '$cells బిల్లులు · $cells2 హెచ్చరికలు · పంపింది $cells3';
  }

  @override
  String get salesLast7DaysAllBranches =>
      'అమ్మకాలు — గత 7 రోజులు, అన్ని బ్రాంచ్‌లు';

  @override
  String get stockAlerts => 'స్టాక్ హెచ్చరికలు';

  @override
  String andMoreOpenABranchTo(Object alerts) {
    return 'ఇంకా $alerts: అన్నీ చూడటానికి బ్రాంచ్ తెరవండి.';
  }

  @override
  String get n1Branch => '1 బ్రాంచ్';

  @override
  String branches2(Object linked) {
    return '$linked బ్రాంచ్‌లు';
  }

  @override
  String ownPrice(Object ownPrice) {
    return '$ownPrice సొంత ధర';
  }

  @override
  String countNotUpdatedYet(Object behind) {
    return '$behind ఇంకా అప్‌డేట్ కాలేదు';
  }

  @override
  String get onItsWay => 'దారిలో ఉంది';

  @override
  String get notLinkedYet => 'ఇంకా లింక్ కాలేదు';

  @override
  String get keepsItsOwnPrice => 'సొంత ధర ఉంచుకుంటుంది';

  @override
  String get headOfficePrice => 'హెడ్ ఆఫీస్ ధర';

  @override
  String get importProductsFrom => 'ప్రోడక్ట్‌లు ఇక్కడి నుండి దిగుమతి చేయండి';

  @override
  String importFrom(Object name) {
    return '$name నుండి దిగుమతి';
  }

  @override
  String addSProductsToTheCentral(Object name) {
    return '$name ప్రోడక్ట్‌లను కేంద్ర జాబితాలో చేర్చాలా? ఇప్పటికే ఉన్నవి అలాగే ఉంటాయి. కొత్తవి ప్రతి బ్రాంచ్‌కు తదుపరి సింక్‌లో పంపబడతాయి.';
  }

  @override
  String get importWord => 'దిగుమతి చేయండి';

  @override
  String addedProductsFrom(Object added, Object name) {
    return '$name నుండి $added ప్రోడక్ట్‌లు చేర్చబడ్డాయి.';
  }

  @override
  String addedProductsFromWereAlreadyIn(
    Object added,
    Object name,
    Object skipped,
  ) {
    return '$name నుండి $added ప్రోడక్ట్‌లు చేర్చబడ్డాయి ($skipped ఇప్పటికే జాబితాలో ఉన్నాయి).';
  }

  @override
  String get oneListForEveryBranchThey =>
      'అన్ని బ్రాంచ్‌లకు ఒకే జాబితా: అవి ఈ వివరాలు, సొంత ధర ఉంచుకోకపోతే ఈ ధరలు తీసుకుంటాయి';

  @override
  String get importFromABranch => 'బ్రాంచ్ నుండి దిగుమతి';

  @override
  String get newProduct => 'కొత్త ప్రోడక్ట్';

  @override
  String get searchNameBrandBarcode => 'పేరు, బ్రాండ్, బార్‌కోడ్ వెతకండి';

  @override
  String get theListIsEmptyStartIt =>
      'జాబితా ఖాళీగా ఉంది. \"బ్రాంచ్ నుండి దిగుమతి\"తో ప్రారంభించండి, లేదా \"కొత్త ప్రోడక్ట్\"తో ప్రోడక్ట్ జోడించండి.';

  @override
  String get theListIsEmptyAnOwner =>
      'జాబితా ఖాళీగా ఉంది. యజమాని దీన్ని ప్రారంభించవచ్చు.';

  @override
  String get product => 'ప్రోడక్ట్';

  @override
  String get price => 'ధర';

  @override
  String get mrp => 'MRP';

  @override
  String get noProductsMatch => 'సరిపోయే ప్రోడక్ట్‌లు లేవు.';

  @override
  String get coralABranchHasNotTaken =>
      'కోరల్ రంగు: ఒక బ్రాంచ్ ఇంకా తాజా ధర తీసుకోలేదు.';

  @override
  String onlyTheFirstAreShownSearch(Object productCount) {
    return 'మొదటి $productCount మాత్రమే చూపబడ్డాయి: మిగతావాటి కోసం వెతకండి.';
  }

  @override
  String get edit => 'మార్చండి';

  @override
  String get details => 'వివరాలు';

  @override
  String priceMrpGst(Object price, Object mrp, Object gst) {
    return 'ధర $price · MRP $mrp · GST $gst%';
  }

  @override
  String get soldByTheUnit => 'ఒక్కొక్కటిగా అమ్ముతారు';

  @override
  String toAPackSoldLooseToo(Object pack) {
    return 'ప్యాక్‌కు $pack, విడిగా కూడా అమ్ముతారు';
  }

  @override
  String toAPack(Object pack) {
    return 'ప్యాక్‌కు $pack';
  }

  @override
  String get noBarcode => 'బార్‌కోడ్ లేదు';

  @override
  String barcode(Object barcode) {
    return 'బార్‌కోడ్ $barcode';
  }

  @override
  String get atEachBranch => 'ప్రతి బ్రాంచ్‌లో';

  @override
  String get aBranchTakesAChangeAt =>
      'బ్రాంచ్ మార్పును తదుపరి సింక్‌లో తీసుకుంటుంది. సొంత ధర ఉంచుకునే బ్రాంచ్ దాన్ని బ్రాంచ్ యాప్‌లో సెట్ చేస్తుంది (ప్రోడక్ట్ యొక్క \"ఈ బ్రాంచ్‌లో సొంత ధర\").';

  @override
  String savedEveryBranchTakesItAt(Object name) {
    return '$name సేవ్ అయింది: ప్రతి బ్రాంచ్ తదుపరి సింక్‌లో తీసుకుంటుంది.';
  }

  @override
  String edit2(Object name) {
    return '$name మార్చండి';
  }

  @override
  String get everyBranchTakesItAtIts =>
      'ప్రతి బ్రాంచ్ తదుపరి సింక్‌లో దీన్ని, సొంత ధర ఉంచుకోకపోతే ధరను కూడా తీసుకుంటుంది';

  @override
  String get productNameRequired => 'ప్రోడక్ట్ పేరు *';

  @override
  String get brandPack => 'బ్రాండ్ · ప్యాక్';

  @override
  String get manufacturer => 'తయారీదారు';

  @override
  String get compositionSaltStrength => 'కాంపోజిషన్ (సాల్ట్ + బలం)';

  @override
  String get barcode2 => 'బార్‌కోడ్';

  @override
  String get category => 'వర్గం';

  @override
  String get hsnCode => 'HSN కోడ్';

  @override
  String get tabletsPerStrip1IfNot =>
      'స్ట్రిప్‌కు టాబ్లెట్లు (విడిగా అమ్మకపోతే 1)';

  @override
  String get sellingPricePerStripPackRequired =>
      'స్ట్రిప్/ప్యాక్ అమ్మకపు ధర (₹) *';

  @override
  String get mrpPerStripPackRequired => 'స్ట్రిప్/ప్యాక్ MRP (₹) *';

  @override
  String get gstRequired => 'GST % *';

  @override
  String get allowLooseTabletSale => 'విడి టాబ్లెట్ అమ్మకం అనుమతించండి';

  @override
  String get saveProduct => 'ప్రోడక్ట్ సేవ్ చేయండి';

  @override
  String get salesByBranch => 'బ్రాంచ్ వారీగా అమ్మకాలు';

  @override
  String toCancelledBillsLeftOut(Object start, Object end) {
    return '$start నుండి $end · రద్దయిన బిల్లులు లెక్కలో లేవు';
  }

  @override
  String get items => 'ఐటమ్‌లు';

  @override
  String get refunds => 'రీఫండ్‌లు';

  @override
  String get howCustomersPaid => 'కస్టమర్లు ఎలా చెల్లించారు';

  @override
  String get noBranchesToShow => 'చూపడానికి బ్రాంచ్‌లు లేవు.';

  @override
  String billsItemsRefunds(
    Object cells,
    Object cells2,
    Object cells3,
    Object cells4,
  ) {
    return '$cells బిల్లులు · $cells2 ఐటమ్‌లు · రీఫండ్‌లు $cells3\n$cells4';
  }

  @override
  String get administrator => 'అడ్మినిస్ట్రేటర్';

  @override
  String get cashier => 'క్యాషియర్';

  @override
  String newAccount(Object username, Object name, Object role) {
    return 'కొత్త ఖాతా $username ($name, $role)';
  }

  @override
  String switchOn(Object username) {
    return '$username ఆన్ చేయండి';
  }

  @override
  String switchOff(Object username) {
    return '$username ఆఫ్ చేయండి';
  }

  @override
  String newPasswordFor(Object username) {
    return '$username కు కొత్త పాస్‌వర్డ్';
  }

  @override
  String aChangeTo(Object username) {
    return '$username కు ఒక మార్పు';
  }

  @override
  String get temporaryPassword => 'తాత్కాలిక పాస్‌వర్డ్';

  @override
  String giveThisTemporaryPassword(Object username) {
    return '$username కు ఈ తాత్కాలిక పాస్‌వర్డ్ ఇవ్వండి:';
  }

  @override
  String itWorksAtOnceTheBranch(Object branch, Object username) {
    return 'బ్రాంచ్ సింక్ అయిన తర్వాత (ఆన్‌లైన్‌లో ఉంటే ఒక నిమిషంలో) ఇది $branch లో పనిచేస్తుంది. $username మొదటి సైన్ ఇన్‌లో సొంత పాస్‌వర్డ్ ఎంచుకుంటారు. ఇది మళ్ళీ చూపబడదు.';
  }

  @override
  String get done => 'పూర్తయింది';

  @override
  String at(Object username, Object branchName) {
    return '$branchName లో $username';
  }

  @override
  String get switchOff2 => 'ఆఫ్ చేయండి';

  @override
  String get switchOn2 => 'ఆన్ చేయండి';

  @override
  String switchOff3(Object username) {
    return '$username ఆఫ్ చేయండి';
  }

  @override
  String cannotSignInAtOnceIt(Object username, Object branchName) {
    return '$branchName సింక్ అయిన తర్వాత $username అక్కడ సైన్ ఇన్ చేయలేరు. వారు చేసిన బిల్లులు ఉంచబడతాయి.';
  }

  @override
  String isSwitchedOffAtSNext(Object username, Object branchName) {
    return '$branchName తదుపరి సింక్‌లో $username ఆఫ్ అవుతారు.';
  }

  @override
  String isSwitchedOnAtSNext(Object username, Object branchName) {
    return '$branchName తదుపరి సింక్‌లో $username ఆన్ అవుతారు.';
  }

  @override
  String giveANewTemporaryPasswordTheir(Object username, Object branchName) {
    return '$username కు కొత్త తాత్కాలిక పాస్‌వర్డ్ ఇవ్వాలా? $branchName సింక్ అయిన తర్వాత వారి ప్రస్తుత పాస్‌వర్డ్ పనిచేయదు.';
  }

  @override
  String get branchStaff => 'బ్రాంచ్ సిబ్బంది';

  @override
  String get theAccountsAtEachBranchAs =>
      'ప్రతి బ్రాంచ్ చివరిగా పంపిన ఖాతాలు. మార్పు బ్రాంచ్‌కు తదుపరి సింక్‌లో చేరుతుంది';

  @override
  String get addStaff => 'సిబ్బందిని జోడించండి';

  @override
  String get noBranchesYouLookAfterYet => 'మీరు చూసుకునే బ్రాంచ్‌లు ఇంకా లేవు.';

  @override
  String lastSent2(Object name, Object lastPushAt) {
    return '$name · చివరిగా పంపింది $lastPushAt';
  }

  @override
  String get name => 'పేరు';

  @override
  String get role => 'పాత్ర';

  @override
  String get switchedOff => 'ఆఫ్ చేయబడింది';

  @override
  String get mustChooseAPassword => 'పాస్‌వర్డ్ ఎంచుకోవాలి';

  @override
  String get active => 'యాక్టివ్';

  @override
  String hasNotSentItsAccountsYet(Object name) {
    return '$name ఇంకా ఖాతాలు పంపలేదు.';
  }

  @override
  String onItsWay2(Object w) {
    return 'దారిలో ఉంది: $w';
  }

  @override
  String get chooseTheBranch => 'బ్రాంచ్ ఎంచుకోండి.';

  @override
  String get aNewAccountAtABranch =>
      'బ్రాంచ్‌లో కొత్త ఖాతా, అందజేయడానికి తాత్కాలిక పాస్‌వర్డ్‌తో';

  @override
  String get fullName => 'పూర్తి పేరు';

  @override
  String get lettersDigits => 'అక్షరాలు, అంకెలు, . - _';

  @override
  String get addAccount => 'ఖాతా జోడించండి';

  @override
  String get lowStock => 'తక్కువ స్టాక్';

  @override
  String get expiringSoon => 'త్వరలో ఎక్స్‌పైర్ అయ్యేవి';

  @override
  String get stockAcrossBranches => 'అన్ని బ్రాంచ్‌ల స్టాక్';

  @override
  String get asEachBranchLastSentIt2 => 'ప్రతి బ్రాంచ్ చివరిగా పంపినట్లు';

  @override
  String get total => 'మొత్తం';

  @override
  String get lowStockExpiringSoon => '↓ తక్కువ స్టాక్   ⌛ త్వరలో ఎక్స్‌పైర్';

  @override
  String get requested => 'అభ్యర్థించినవి';

  @override
  String get inTransit => 'దారిలో ఉన్నవి';

  @override
  String get received => 'స్వీకరించినవి';

  @override
  String get cancelled => 'రద్దయినవి';

  @override
  String get stockMovedBetweenBranchesTheSending =>
      'బ్రాంచ్‌ల మధ్య స్టాక్ తరలింపు: పంపే బ్రాంచ్ డిస్పాచ్ చేస్తుంది, అందుకునే బ్రాంచ్ స్వీకరిస్తుంది';

  @override
  String get newTransfer => 'కొత్త బదిలీ';

  @override
  String get transfer => 'బదిలీ';

  @override
  String get from => 'నుండి';

  @override
  String get to => 'కు';

  @override
  String get status => 'స్థితి';

  @override
  String get note => 'నోట్';

  @override
  String get noTransfersYetStartOneWith =>
      'ఇంకా బదిలీలు లేవు. \"కొత్త బదిలీ\"తో ప్రారంభించండి.';

  @override
  String itemCount(Object cells) {
    return '$cells ఐటమ్‌లు';
  }

  @override
  String get coralLessArrivedThanWasSent =>
      'కోరల్ రంగు: పంపిన దానికంటే తక్కువ చేరింది.';

  @override
  String askedBy(Object createdBy, Object T) {
    return 'అడిగింది $createdBy · $T';
  }

  @override
  String dispatchedBy(Object dispatchedBy, Object T) {
    return 'డిస్పాచ్ చేసింది $dispatchedBy · $T';
  }

  @override
  String receivedBy(Object receivedBy, Object T) {
    return 'స్వీకరించింది $receivedBy · $T';
  }

  @override
  String cancelledBy(Object cancelledBy, Object T) {
    return 'రద్దు చేసింది $cancelledBy · $T';
  }

  @override
  String get cancelTransfer => 'బదిలీ రద్దు చేయండి';

  @override
  String cancel2(Object id) {
    return '$id రద్దు చేయండి';
  }

  @override
  String tellNotToSendThisStock(Object name) {
    return 'ఈ స్టాక్ పంపవద్దని $name కు చెప్పాలా?';
  }

  @override
  String get progress => 'పురోగతి';

  @override
  String waitingForToDispatchIt(Object name) {
    return '$name డిస్పాచ్ చేయడం కోసం వేచి ఉంది.';
  }

  @override
  String waitingForToReceiveIt(Object name) {
    return '$name స్వీకరించడం కోసం వేచి ఉంది.';
  }

  @override
  String get asked => 'అడిగినవి';

  @override
  String get sent2 => 'పంపినవి';

  @override
  String askedSentReceived(Object cells, Object cells2, Object cells3) {
    return 'అడిగినవి $cells · పంపినవి $cells2 · స్వీకరించినవి $cells3';
  }

  @override
  String get enterAQuantityForEachProduct =>
      'ప్రతి ప్రోడక్ట్‌కు పరిమాణం ఇవ్వండి, పూర్తి ప్యాక్‌లు మరియు విడి యూనిట్లలో.';

  @override
  String sentToItDispatchesItNext(Object id, Object from) {
    return '$id $from కు పంపబడింది: తర్వాత అది డిస్పాచ్ చేస్తుంది.';
  }

  @override
  String get transfersNeedTwoConnectedBranchesThat =>
      'బదిలీలకు మీరు చూడగలిగే రెండు కనెక్ట్ అయిన బ్రాంచ్‌లు కావాలి.';

  @override
  String get theSendingBranchDispatchesItThen =>
      'పంపే బ్రాంచ్ డిస్పాచ్ చేస్తుంది, తర్వాత అందుకునే బ్రాంచ్ స్వీకరిస్తుంది';

  @override
  String get addProductsFromTheSendingBranch =>
      'కింద ఉన్న పంపే బ్రాంచ్ స్టాక్ నుండి ప్రోడక్ట్‌లు జోడించండి.';

  @override
  String at2(Object name, Object from, Object stock) {
    return '$name\n$from లో: $stock';
  }

  @override
  String get packs => 'ప్యాక్‌లు';

  @override
  String get loose => 'విడిగా';

  @override
  String remove(Object name) {
    return '$name తీసివేయండి';
  }

  @override
  String get noteOptional => 'నోట్ (ఐచ్ఛికం)';

  @override
  String get sendTransfer => 'బదిలీ పంపండి';

  @override
  String stockAt(Object from) {
    return '$from లో స్టాక్';
  }

  @override
  String get nothingInStockMatches => 'స్టాక్‌లో సరిపోయేది ఏదీ లేదు.';

  @override
  String get add => 'జోడించండి';

  @override
  String get searchToFindMore => 'మరిన్నింటి కోసం వెతకండి.';

  @override
  String get notUpdatedYet => 'ఇంకా అప్‌డేట్ కాలేదు';
}
