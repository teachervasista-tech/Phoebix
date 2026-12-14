/// The shop app's own error messages in Telugu (its services, API and data), keyed by their English; the rules'
/// and head office's are in phoebix_ui_kit's sharedErrorsTe. {0}, {1}… stand for the parts that change.
/// test/l10n_test.dart checks that each English one is still in the sources.
library;

// The English must match the sources exactly: do not reword one side only.
const teluguErrors = <String, String>{
  'Turn on phones and tablets first.': 'ముందుగా ఫోన్‌లు మరియు టాబ్లెట్‌లను ఆన్ చేయండి.',
  'Unknown request: {0}': 'తెలియని అభ్యర్థన: {0}',
  'This action is not available on phones and tablets.': 'ఈ పని ఫోన్‌లు మరియు టాబ్లెట్‌లలో అందుబాటులో లేదు.',
  'Send the prescription file itself, not a file path.': 'ఫైల్ పాత్ కాదు, ప్రిస్క్రిప్షన్ ఫైల్‌నే పంపండి.',
  'Something went wrong: {0}': 'ఏదో తప్పు జరిగింది: {0}',
  'Phoebix could not open its database: {0}': 'Phoebix తన డేటాబేస్‌ను తెరవలేకపోయింది: {0}',
  'Phoebix could not start: {0}': 'Phoebix ప్రారంభం కాలేదు: {0}',
  'Phoebix is closing.': 'Phoebix మూసివేయబడుతోంది.',
  'Can\'t reach the Phoebix PC. Check that Phoebix is open on the PC and that this device is on the shop\'s Wi-Fi.':
      'Phoebix PC అందుబాటులో లేదు. PC లో Phoebix తెరిచి ఉందో, ఈ పరికరం షాప్ Wi-Fi లో ఉందో చూడండి.',
  'The Phoebix PC sent a reply this device could not read.': 'Phoebix PC పంపిన సమాధానాన్ని ఈ పరికరం చదవలేకపోయింది.',
  'The PC at this address is not the Phoebix PC this device was paired with. Pair the device again.':
      'ఈ చిరునామాలోని PC, ఈ పరికరం జత చేయబడిన Phoebix PC కాదు. పరికరాన్ని మళ్ళీ జత చేయండి.',
  'The Phoebix PC did not answer in time. Try again.': 'Phoebix PC సమయానికి స్పందించలేదు. మళ్ళీ ప్రయత్నించండి.',
  'The connection to the Phoebix PC was lost. Try again.': 'Phoebix PC తో కనెక్షన్ పోయింది. మళ్ళీ ప్రయత్నించండి.',
  'The database could not be opened: {0}': 'డేటాబేస్ తెరవలేకపోయాం: {0}',
  'This database file was made by an earlier version of Phoebix and cannot be opened by Phoebix 2. It has not been changed.':
      'ఈ డేటాబేస్ ఫైల్ Phoebix పాత వెర్షన్‌లో తయారైంది, Phoebix 2 దీన్ని తెరవలేదు. దీనిలో ఏ మార్పూ చేయలేదు.',
  'This database was made by a newer Phoebix (version {0}). Update Phoebix to open it.':
      'ఈ డేటాబేస్ కొత్త Phoebix (వెర్షన్ {0}) లో తయారైంది. దీన్ని తెరవడానికి Phoebix ను అప్‌డేట్ చేయండి.',
  'This file is not a readable database: {0}': 'ఈ ఫైల్ చదవగలిగే డేటాబేస్ కాదు: {0}',
  'The backup file is damaged (integrity check failed).': 'బ్యాకప్ ఫైల్ పాడైంది (సమగ్రత తనిఖీ విఫలమైంది).',
  'This file is not a Phoebix database backup.': 'ఈ ఫైల్ Phoebix డేటాబేస్ బ్యాకప్ కాదు.',
  'This backup was made by an earlier version of Phoebix and cannot be restored by Phoebix 2.':
      'ఈ బ్యాకప్ Phoebix పాత వెర్షన్‌లో తయారైంది, Phoebix 2 దీన్ని పునరుద్ధరించలేదు.',
  'This backup was made by a newer Phoebix (version {0}). Update Phoebix to restore it.':
      'ఈ బ్యాకప్ కొత్త Phoebix (వెర్షన్ {0}) లో తయారైంది. పునరుద్ధరించడానికి Phoebix ను అప్‌డేట్ చేయండి.',
  'That username is already taken.': 'ఆ యూజర్‌నేమ్ ఇప్పటికే వాడుకలో ఉంది.',
  'Product not found.': 'ప్రోడక్ట్ కనబడలేదు.',
  'Some batches have loose units left; sell or adjust them before changing pack size.':
      'కొన్ని బ్యాచ్‌లలో విడి యూనిట్లు మిగిలి ఉన్నాయి; ప్యాక్ సైజ్ మార్చే ముందు వాటిని అమ్మండి లేదా సర్దుబాటు చేయండి.',
  'Too many failed attempts. Try again in {0} seconds.': 'చాలా విఫల ప్రయత్నాలు. {0} సెకన్ల తర్వాత మళ్ళీ ప్రయత్నించండి.',
  'Incorrect username or password.': 'యూజర్‌నేమ్ లేదా పాస్‌వర్డ్ తప్పు.',
  'Choose a new password that is different from the current one.':
      'ప్రస్తుత పాస్‌వర్డ్‌కు భిన్నమైన కొత్త పాస్‌వర్డ్ ఎంచుకోండి.',
  'Current password is incorrect.': 'ప్రస్తుత పాస్‌వర్డ్ తప్పు.',
  'Username must be 3-32 characters: letters, digits, dot, dash or underscore.':
      'యూజర్‌నేమ్ 3-32 అక్షరాలు ఉండాలి: అక్షరాలు, అంకెలు, చుక్క, డాష్ లేదా అండర్‌స్కోర్.',
  'Enter the user\'s full name.': 'యూజర్ పూర్తి పేరు ఇవ్వండి.',
  'Role must be admin or staff.': 'పాత్ర అడ్మిన్ లేదా స్టాఫ్ అయి ఉండాలి.',
  'You cannot remove your own administrator access or deactivate your own account.':
      'మీ సొంత అడ్మినిస్ట్రేటర్ అధికారాన్ని తీసివేయలేరు, మీ సొంత ఖాతాను నిలిపివేయలేరు.',
  'User not found.': 'యూజర్ కనబడలేదు.',
  'At least one active administrator is required.': 'కనీసం ఒక యాక్టివ్ అడ్మినిస్ట్రేటర్ ఉండాలి.',
  'The backup zip is damaged.': 'బ్యాకప్ zip పాడైంది.',
  'This zip is not a Phoebix backup.': 'ఈ zip Phoebix బ్యాకప్ కాదు.',
  'Number of backups to keep must be a whole number.': 'ఉంచాల్సిన బ్యాకప్‌ల సంఖ్య పూర్ణ సంఖ్య అయి ఉండాలి.',
  'Keep between 3 and 365 backups.': '3 నుండి 365 బ్యాకప్‌లు ఉంచండి.',
  '{0} must be a full path, e.g. D:\\Backups.': '{0} పూర్తి పాత్ అయి ఉండాలి, ఉదా. D:\\Backups.',
  'Choose a different cloud folder from the local backup folder.':
      'లోకల్ బ్యాకప్ ఫోల్డర్ కాకుండా వేరే క్లౌడ్ ఫోల్డర్ ఎంచుకోండి.',
  'Choose a backup folder in Settings first.': 'ముందుగా సెట్టింగ్‌లలో బ్యాకప్ ఫోల్డర్ ఎంచుకోండి.',
  'Backup failed: {0}': 'బ్యాకప్ విఫలమైంది: {0}',
  'Backup file not found.': 'బ్యాకప్ ఫైల్ కనబడలేదు.',
  'Could not back up the current data before restoring: {0}':
      'పునరుద్ధరించే ముందు ప్రస్తుత డేటాను బ్యాకప్ చేయలేకపోయాం: {0}',
  'Unknown sale unit.': 'తెలియని అమ్మకపు యూనిట్.',
  '{0} can only be sold as a full pack.': '{0} పూర్తి ప్యాక్‌గా మాత్రమే అమ్మవచ్చు.',
  'Add at least one item to the bill.': 'బిల్లుకు కనీసం ఒక ఐటమ్ జోడించండి.',
  'Each line needs a whole quantity of at least 1.': 'ప్రతి లైన్‌కు కనీసం 1 పూర్ణ పరిమాణం ఉండాలి.',
  'A selected product batch no longer exists.': 'ఎంచుకున్న ప్రోడక్ట్ బ్యాచ్ ఇప్పుడు లేదు.',
  '{0} batch {1} is expired.': '{0} బ్యాచ్ {1} ఎక్స్‌పైర్ అయింది.',
  'Only {0} of {1} batch {2} in stock.': '{1} బ్యాచ్ {2} స్టాక్‌లో {0} మాత్రమే ఉంది.',
  'Enter a valid discount.': 'సరైన డిస్కౌంట్ ఇవ్వండి.',
  'Selected customer was not found.': 'ఎంచుకున్న కస్టమర్ కనబడలేదు.',
  'Selected doctor was not found.': 'ఎంచుకున్న డాక్టర్ కనబడలేదు.',
  'The selected offer is not active.': 'ఎంచుకున్న ఆఫర్ యాక్టివ్‌గా లేదు.',
  'The customer does not have that many points.': 'కస్టమర్ వద్ద అన్ని పాయింట్లు లేవు.',
  'The bill total must be greater than zero.': 'బిల్లు మొత్తం సున్నా కంటే ఎక్కువ ఉండాలి.',
  'Only an administrator can date a bill in the past.': 'గత తేదీతో బిల్లు వేయడం అడ్మినిస్ట్రేటర్ మాత్రమే చేయగలరు.',
  'The prescription file could not be read.': 'ప్రిస్క్రిప్షన్ ఫైల్ చదవలేకపోయాం.',
  'Attach a prescription image (JPG, PNG…) or PDF.': 'ప్రిస్క్రిప్షన్ చిత్రం (JPG, PNG…) లేదా PDF జత చేయండి.',
  'Prescription file is larger than 10 MB; scan it at a lower resolution.':
      'ప్రిస్క్రిప్షన్ ఫైల్ 10 MB కంటే పెద్దది; తక్కువ రిజల్యూషన్‌లో స్కాన్ చేయండి.',
  'Stock for {0} changed; please review the bill.': '{0} స్టాక్ మారింది; దయచేసి బిల్లును మళ్ళీ చూడండి.',
  'The customer\'s points changed; please review the bill.': 'కస్టమర్ పాయింట్లు మారాయి; దయచేసి బిల్లును మళ్ళీ చూడండి.',
  'Card and UPI payments are completed through PhonePe.': 'కార్డ్ మరియు UPI చెల్లింపులు PhonePe ద్వారా పూర్తవుతాయి.',
  'Select a customer for a credit sale.': 'క్రెడిట్ అమ్మకానికి కస్టమర్‌ను ఎంచుకోండి.',
  'Invoice not found.': 'ఇన్వాయిస్ కనబడలేదు.',
  'This is a sample transaction without line items, so it cannot be reprinted.':
      'ఇది ఐటమ్‌లు లేని నమూనా లావాదేవీ, కాబట్టి మళ్ళీ ప్రింట్ చేయలేం.',
  'Attachment not found.': 'జత చేసిన ఫైల్ కనబడలేదు.',
  'This sample bill has no line items to repeat.': 'ఈ నమూనా బిల్లులో మళ్ళీ వేయడానికి ఐటమ్‌లు లేవు.',
  '{0} is already cancelled.': '{0} ఇప్పటికే రద్దయింది.',
  'Sample bills without line items cannot be cancelled.': 'ఐటమ్‌లు లేని నమూనా బిల్లులను రద్దు చేయలేం.',
  'Items from this bill were already returned; return the rest instead of cancelling.':
      'ఈ బిల్లులోని ఐటమ్‌లు ఇప్పటికే వాపసు అయ్యాయి; రద్దు చేయకుండా మిగతావి వాపసు చేయండి.',
  'Batch {0} of {1} no longer exists.': '{1} యొక్క బ్యాచ్ {0} ఇప్పుడు లేదు.',
  'Choose how the refund is given.': 'రీఫండ్ ఎలా ఇస్తారో ఎంచుకోండి.',
  'Enter a quantity to return for at least one item.': 'కనీసం ఒక ఐటమ్‌కు వాపసు పరిమాణం ఇవ్వండి.',
  'Invoice not found or has no line items.': 'ఇన్వాయిస్ కనబడలేదు లేదా దానిలో ఐటమ్‌లు లేవు.',
  'This bill is cancelled.': 'ఈ బిల్లు రద్దయింది.',
  'Only a credit bill can be adjusted against the customer\'s dues.':
      'క్రెడిట్ బిల్లును మాత్రమే కస్టమర్ బాకీలో సర్దుబాటు చేయవచ్చు.',
  'Unknown bill line.': 'తెలియని బిల్లు లైన్.',
  'Only {0} of {1} can still be returned.': '{1} లో ఇంకా {0} మాత్రమే వాపసు చేయవచ్చు.',
  'This sample bill has no line items.': 'ఈ నమూనా బిల్లులో ఐటమ్‌లు లేవు.',
  'Doctor not found.': 'డాక్టర్ కనబడలేదు.',
  'Customer not found.': 'కస్టమర్ కనబడలేదు.',
  '{0} owes only {1}.': '{0} బాకీ {1} మాత్రమే.',
  'Barcode {0} already belongs to {1}.': 'బార్‌కోడ్ {0} ఇప్పటికే {1} కు చెందినది.',
  'Only an administrator can change prices. Leave price and MRP as they are.':
      'ధరలు అడ్మినిస్ట్రేటర్ మాత్రమే మార్చగలరు. ధర, MRP అలాగే ఉంచండి.',
  '{0} Edit the product to do that.': '{0} అందుకు ప్రోడక్ట్‌ను మార్చండి.',
  'Nothing was scanned.': 'ఏదీ స్కాన్ కాలేదు.',
  'Scan or type a barcode.': 'బార్‌కోడ్ స్కాన్ చేయండి లేదా టైప్ చేయండి.',
  '{0} already has barcode {1}; only an administrator can replace it.':
      '{0} కు ఇప్పటికే బార్‌కోడ్ {1} ఉంది; అడ్మినిస్ట్రేటర్ మాత్రమే మార్చగలరు.',
  'Stock levels must be whole numbers and the discount a number.':
      'స్టాక్ స్థాయిలు పూర్ణ సంఖ్యలు, డిస్కౌంట్ సంఖ్య అయి ఉండాలి.',
  'Stock levels cannot be negative.': 'స్టాక్ స్థాయిలు రుణాత్మకంగా ఉండకూడదు.',
  'Minimum stock cannot be more than maximum stock.': 'కనిష్ఠ స్టాక్ గరిష్ఠ స్టాక్ కంటే ఎక్కువ ఉండకూడదు.',
  'Maximum discount must be between 0 and 100 percent.': 'గరిష్ఠ డిస్కౌంట్ 0 నుండి 100 శాతం మధ్య ఉండాలి.',
  'Add the composition (salt) of {0} to see its substitutes.':
      'ప్రత్యామ్నాయాలు చూడటానికి {0} కాంపోజిషన్ (సాల్ట్) జోడించండి.',
  'Points cannot go below zero.': 'పాయింట్లు సున్నా కంటే తగ్గకూడదు.',
  'Unknown reward rule.': 'తెలియని రివార్డ్ నియమం.',
  'Offer not found.': 'ఆఫర్ కనబడలేదు.',
  'Only an administrator can do this.': 'ఇది అడ్మినిస్ట్రేటర్ మాత్రమే చేయగలరు.',
  'Port must be a number.': 'పోర్ట్ సంఖ్య అయి ఉండాలి.',
  'Choose a port between 1024 and 65535.': '1024 నుండి 65535 మధ్య పోర్ట్ ఎంచుకోండి.',
  'This pairing code is not valid. Start pairing again on the PC.':
      'ఈ జత కోడ్ సరైనది కాదు. PC లో మళ్ళీ జత చేయడం ప్రారంభించండి.',
  'This pairing code has expired. Start pairing again on the PC.':
      'ఈ జత కోడ్ గడువు ముగిసింది. PC లో మళ్ళీ జత చేయడం ప్రారంభించండి.',
  'Device not found or already removed.': 'పరికరం కనబడలేదు లేదా ఇప్పటికే తీసివేయబడింది.',
  'This computer is already connected to a head office.': 'ఈ కంప్యూటర్ ఇప్పటికే హెడ్ ఆఫీస్‌కు కనెక్ట్ అయింది.',
  'Enter the 9-character enrolment code, such as 7K4-Q2M-95X.': '9 అక్షరాల నమోదు కోడ్ ఇవ్వండి, ఉదా. 7K4-Q2M-95X.',
  'Cannot reach the head office. Check the address and the internet connection.':
      'హెడ్ ఆఫీస్ అందుబాటులో లేదు. చిరునామా, ఇంటర్నెట్ కనెక్షన్ చూడండి.',
  'The head office gave an answer Phoebix does not understand. Check the address.':
      'హెడ్ ఆఫీస్ ఇచ్చిన సమాధానం Phoebix కు అర్థం కాలేదు. చిరునామా చూడండి.',
  'This computer is not connected to a head office.': 'ఈ కంప్యూటర్ హెడ్ ఆఫీస్‌కు కనెక్ట్ కాలేదు.',
  'The licence file is damaged. Connect to the internet and activate again.':
      'లైసెన్స్ ఫైల్ పాడైంది. ఇంటర్నెట్‌కు కనెక్ట్ చేసి మళ్ళీ యాక్టివేట్ చేయండి.',
  'Unsupported licence file algorithm \'{0}\'.': 'లైసెన్స్ ఫైల్ అల్గారిథమ్ \'{0}\' కు మద్దతు లేదు.',
  'The licence file is not genuine.': 'లైసెన్స్ ఫైల్ నిజమైనది కాదు.',
  'This licence file belongs to another computer or licence key.':
      'ఈ లైసెన్స్ ఫైల్ వేరే కంప్యూటర్ లేదా లైసెన్స్ కీకి చెందినది.',
  'The licence file has no validity period.': 'లైసెన్స్ ఫైల్‌కు చెల్లుబాటు కాలం లేదు.',
  'This computer\'s date and time are wrong (earlier than the licence was issued). Correct the clock and start Phoebix again.':
      'ఈ కంప్యూటర్ తేదీ, సమయం తప్పుగా ఉన్నాయి (లైసెన్స్ ఇచ్చిన తేదీ కంటే ముందు). గడియారం సరిచేసి Phoebix మళ్ళీ ప్రారంభించండి.',
  'The licence needs to be renewed online. Connect this computer to the internet and start Phoebix again.':
      'లైసెన్స్‌ను ఆన్‌లైన్‌లో పునరుద్ధరించాలి. ఈ కంప్యూటర్‌ను ఇంటర్నెట్‌కు కనెక్ట్ చేసి Phoebix మళ్ళీ ప్రారంభించండి.',
  'This licence file belongs to another computer.': 'ఈ లైసెన్స్ ఫైల్ వేరే కంప్యూటర్‌కు చెందినది.',
  'Licence status: {0}.': 'లైసెన్స్ స్థితి: {0}.',
  'Activation failed: {0}': 'యాక్టివేషన్ విఫలమైంది: {0}',
  'Could not download the licence file: {0}': 'లైసెన్స్ ఫైల్ డౌన్‌లోడ్ చేయలేకపోయాం: {0}',
  'Keygen did not return a licence file.': 'Keygen లైసెన్స్ ఫైల్ ఇవ్వలేదు.',
  'This copy of Phoebix has no licence configuration. Contact your supplier.':
      'ఈ Phoebix కాపీకి లైసెన్స్ కాన్ఫిగరేషన్ లేదు. మీ సరఫరాదారుని సంప్రదించండి.',
  'Enter your licence key.': 'మీ లైసెన్స్ కీ ఇవ్వండి.',
  'Licence not valid: {0}': 'లైసెన్స్ చెల్లదు: {0}',
  'Cannot reach the licence server. Check the internet connection and try again.':
      'లైసెన్స్ సర్వర్ అందుబాటులో లేదు. ఇంటర్నెట్ కనెక్షన్ చూసి మళ్ళీ ప్రయత్నించండి.',
  'This computer is not activated.': 'ఈ కంప్యూటర్ యాక్టివేట్ కాలేదు.',
  'Deactivating needs an internet connection.': 'డీయాక్టివేట్ చేయడానికి ఇంటర్నెట్ కనెక్షన్ కావాలి.',
  'Deactivation failed: {0}': 'డీయాక్టివేషన్ విఫలమైంది: {0}',
  'Online payments are not set up.': 'ఆన్‌లైన్ చెల్లింపులు సెటప్ కాలేదు.',
  'Choose Test (sandbox) or Live (production) for PhonePe.':
      'PhonePe కోసం Test (sandbox) లేదా Live (production) ఎంచుకోండి.',
  '{0} looks wrong: no spaces allowed.': '{0} తప్పుగా ఉంది: ఖాళీలు అనుమతించబడవు.',
  'Choose UPI or Card for online payment.': 'ఆన్‌లైన్ చెల్లింపుకు UPI లేదా కార్డ్ ఎంచుకోండి.',
  'PhonePe is not set up. An administrator can add the PhonePe keys in Settings.':
      'PhonePe సెటప్ కాలేదు. అడ్మినిస్ట్రేటర్ సెట్టింగ్‌లలో PhonePe కీలు జోడించవచ్చు.',
  'Online payments must be at least ₹1.': 'ఆన్‌లైన్ చెల్లింపులు కనీసం ₹1 ఉండాలి.',
  'Payment order not found.': 'చెల్లింపు ఆర్డర్ కనబడలేదు.',
  'PhonePe reports a completed payment whose amount does not match the invoice. Do not issue goods; reconcile it in the PhonePe dashboard.':
      'PhonePe పూర్తయిన చెల్లింపును చూపిస్తోంది కానీ మొత్తం ఇన్వాయిస్‌తో సరిపోలడం లేదు. సరుకు ఇవ్వకండి; PhonePe డాష్‌బోర్డ్‌లో సరిచూడండి.',
  'The bill total changed during payment.': 'చెల్లింపు సమయంలో బిల్లు మొత్తం మారింది.',
  'PhonePe request failed: {0}': 'PhonePe అభ్యర్థన విఫలమైంది: {0}',
  'PhonePe returned an invalid response.': 'PhonePe సరికాని సమాధానం ఇచ్చింది.',
  'PhonePe could not be reached. Online payments need an internet connection.':
      'PhonePe అందుబాటులో లేదు. ఆన్‌లైన్ చెల్లింపులకు ఇంటర్నెట్ కనెక్షన్ కావాలి.',
  'PhonePe did not return an authorization token.': 'PhonePe అధికార టోకెన్ ఇవ్వలేదు.',
  'PhonePe did not return a valid checkout session.': 'PhonePe సరైన చెక్అవుట్ సెషన్ ఇవ్వలేదు.',
  'Only an administrator can set an opening balance.': 'ప్రారంభ బ్యాలెన్స్ అడ్మినిస్ట్రేటర్ మాత్రమే సెట్ చేయగలరు.',
  'Distributor not found.': 'డిస్ట్రిబ్యూటర్ కనబడలేదు.',
  'Choose the shop\'s product for \'{0}\'.': '\'{0}\' కోసం షాప్ ప్రోడక్ట్‌ను ఎంచుకోండి.',
  'Enter the distributor\'s invoice number.': 'డిస్ట్రిబ్యూటర్ ఇన్వాయిస్ నంబర్ ఇవ్వండి.',
  'Payment must be Credit or Cash.': 'చెల్లింపు క్రెడిట్ లేదా నగదు అయి ఉండాలి.',
  'Add at least one item to the purchase.': 'కొనుగోలుకు కనీసం ఒక ఐటమ్ జోడించండి.',
  'Choose the distributor.': 'డిస్ట్రిబ్యూటర్‌ను ఎంచుకోండి.',
  'Invoice {0} from {1} is already entered.': '{1} నుండి ఇన్వాయిస్ {0} ఇప్పటికే నమోదైంది.',
  'The purchase total must be greater than zero.': 'కొనుగోలు మొత్తం సున్నా కంటే ఎక్కువ ఉండాలి.',
  '{0} has only {1} of credit notes.': '{0} వద్ద {1} క్రెడిట్ నోట్‌లు మాత్రమే ఉన్నాయి.',
  '{0}: price/MRP differ from the shop\'s ({1}/{2}). Only an administrator can change prices; ask one to save this bill.':
      '{0}: ధర/MRP షాప్ ధరలకు ({1}/{2}) భిన్నంగా ఉన్నాయి. ధరలు అడ్మినిస్ట్రేటర్ మాత్రమే మార్చగలరు; ఈ బిల్లు సేవ్ చేయమని వారిని అడగండి.',
  '{0}: batch {1} is in stock with expiry {2}, not {3}.': '{0}: బ్యాచ్ {1} స్టాక్‌లో ఎక్స్‌పైరీ {2} తో ఉంది, {3} కాదు.',
  'Purchase not found.': 'కొనుగోలు కనబడలేదు.',
  'This purchase is already cancelled.': 'ఈ కొనుగోలు ఇప్పటికే రద్దయింది.',
  'Part of {0} batch {1} has been sold or returned, so this purchase cannot be cancelled. Use a purchase return instead.':
      '{0} బ్యాచ్ {1} లో కొంత అమ్మబడింది లేదా వాపసు అయింది, కాబట్టి ఈ కొనుగోలును రద్దు చేయలేం. బదులుగా కొనుగోలు వాపసు చేయండి.',
  'The bill file could not be read.': 'బిల్లు ఫైల్ చదవలేకపోయాం.',
  'This file is too large to be a bill (over 5 MB).': 'ఈ ఫైల్ బిల్లుకు చాలా పెద్దది (5 MB కంటే ఎక్కువ).',
  'This is an old Excel .xls file. Open it in Excel and save it as .xlsx or CSV.':
      'ఇది పాత Excel .xls ఫైల్. Excel లో తెరిచి .xlsx లేదా CSV గా సేవ్ చేయండి.',
  'Choose a CSV file (or Excel .xlsx) exported from the distributor\'s bill.':
      'డిస్ట్రిబ్యూటర్ బిల్లు నుండి ఎగుమతి చేసిన CSV ఫైల్ (లేదా Excel .xlsx) ఎంచుకోండి.',
  'The file has no item rows.': 'ఫైల్‌లో ఐటమ్ వరుసలు లేవు.',
  'Map at least the product name (or barcode) column.': 'కనీసం ప్రోడక్ట్ పేరు (లేదా బార్‌కోడ్) కాలమ్‌ను జత చేయండి.',
  'Choose a reason for the return.': 'వాపసుకు కారణం ఎంచుకోండి.',
  'Choose at least one batch to return.': 'వాపసుకు కనీసం ఒక బ్యాచ్ ఎంచుకోండి.',
  'A selected batch no longer exists.': 'ఎంచుకున్న బ్యాచ్ ఇప్పుడు లేదు.',
  'Quantities and rates must be numbers.': 'పరిమాణాలు, రేట్లు సంఖ్యలు అయి ఉండాలి.',
  '{0}: enter a quantity to return.': '{0}: వాపసు పరిమాణం ఇవ్వండి.',
  '{0}: rate cannot be negative.': '{0}: రేటు రుణాత్మకంగా ఉండకూడదు.',
  'Reminder not found.': 'రిమైండర్ కనబడలేదు.',
  '{0} has not agreed to WhatsApp reminders.': '{0} WhatsApp రిమైండర్‌లకు అంగీకరించలేదు.',
  '{0}\'s phone is not a mobile number for WhatsApp.': '{0} ఫోన్ WhatsApp మొబైల్ నంబర్ కాదు.',
  'This reminder was already {0}.': 'ఈ రిమైండర్ ఇప్పటికే {0}.',
  'This computer does not need registering.': 'ఈ కంప్యూటర్‌ను నమోదు చేయాల్సిన అవసరం లేదు.',
  'Choose the Schedule H1 or X register.': 'షెడ్యూల్ H1 లేదా X రిజిస్టర్ ఎంచుకోండి.',
  'Unknown export.': 'తెలియని ఎగుమతి.',
  'Your shift is already open.': 'మీ షిఫ్ట్ ఇప్పటికే తెరిచి ఉంది.',
  'No open shift.': 'తెరిచిన షిఫ్ట్ లేదు.',
  'You can only see your own shifts.': 'మీరు మీ సొంత షిఫ్ట్‌లను మాత్రమే చూడగలరు.',
  'You have no open shift.': 'మీకు తెరిచిన షిఫ్ట్ లేదు.',
  'Transfer not found.': 'బదిలీ కనబడలేదు.',
  'The owner cancelled this transfer. Nothing needs to be sent.':
      'యజమాని ఈ బదిలీని రద్దు చేశారు. ఏదీ పంపాల్సిన అవసరం లేదు.',
  'This transfer was already dispatched.': 'ఈ బదిలీ ఇప్పటికే డిస్పాచ్ అయింది.',
  '{0}: send at most the {1} asked for.': '{0}: అడిగిన {1} కంటే ఎక్కువ పంపకండి.',
  '{0} is no longer in this branch\'s products.': '{0} ఇప్పుడు ఈ బ్రాంచ్ ప్రోడక్ట్‌లలో లేదు.',
  '{0}: only {1} in stock that has not expired.': '{0}: ఎక్స్‌పైర్ కాని స్టాక్ {1} మాత్రమే ఉంది.',
  '{0}: the stock changed. Try again.': '{0}: స్టాక్ మారింది. మళ్ళీ ప్రయత్నించండి.',
  'Enter what you are sending.': 'మీరు పంపుతున్నది ఇవ్వండి.',
  'This transfer was already received.': 'ఈ బదిలీ ఇప్పటికే స్వీకరించబడింది.',
  'This transfer has not been sent yet.': 'ఈ బదిలీ ఇంకా పంపబడలేదు.',
  '{0}: {1} were sent; enter no more.': '{0}: {1} పంపబడ్డాయి; అంతకంటే ఎక్కువ ఇవ్వకండి.',
  '{0}: packs of {1} were sent but this branch keeps packs of {2}; receive whole packs.':
      '{0}: {1} చొప్పున ప్యాక్‌లు పంపబడ్డాయి కానీ ఈ బ్రాంచ్ {2} చొప్పున ప్యాక్‌లు ఉంచుతుంది; పూర్తి ప్యాక్‌లుగా స్వీకరించండి.',
  'Enter a quantity for each line.': 'ప్రతి లైన్‌కు పరిమాణం ఇవ్వండి.',
  'Quantities cannot be negative.': 'పరిమాణాలు రుణాత్మకంగా ఉండకూడదు.',
  'Quantities must be whole numbers.': 'పరిమాణాలు పూర్ణ సంఖ్యలు అయి ఉండాలి.',
  'This Excel file could not be opened. Save it again in Excel, or as CSV.':
      'ఈ Excel ఫైల్ తెరవలేకపోయాం. Excel లో మళ్ళీ సేవ్ చేయండి, లేదా CSV గా సేవ్ చేయండి.',
  'This Excel file is too large to be a bill.': 'ఈ Excel ఫైల్ బిల్లుకు చాలా పెద్దది.',
  'This Excel file is damaged. Save it again in Excel, or as CSV.':
      'ఈ Excel ఫైల్ పాడైంది. Excel లో మళ్ళీ సేవ్ చేయండి, లేదా CSV గా సేవ్ చేయండి.',
  'This is not an Excel .xlsx file. Save the bill as .xlsx or CSV.':
      'ఇది Excel .xlsx ఫైల్ కాదు. బిల్లును .xlsx లేదా CSV గా సేవ్ చేయండి.',
  'The Excel file has no worksheet.': 'Excel ఫైల్‌లో వర్క్‌షీట్ లేదు.',
};
