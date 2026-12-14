/// The owner app's own error messages in Telugu, keyed by their English; the head office's and the rules' are in
/// phoebix_ui_kit's sharedErrorsTe. {0}, {1}… stand for the parts that change. test/l10n_test.dart checks that
/// each English one is still in the sources.
library;

// The English must match the sources exactly: do not reword one side only.
const teluguErrors = <String, String>{
  'The head office took too long to answer. Try again.':
      'హెడ్ ఆఫీస్ స్పందించడానికి చాలా సమయం తీసుకుంది. మళ్ళీ ప్రయత్నించండి.',
  'Cannot reach the head office. Check the address and the internet connection.':
      'హెడ్ ఆఫీస్ అందుబాటులో లేదు. చిరునామా, ఇంటర్నెట్ కనెక్షన్ చూడండి.',
  'The head office gave an answer Phoebix cannot read ({0}). Check the address.':
      'హెడ్ ఆఫీస్ ఇచ్చిన సమాధానం Phoebix చదవలేకపోయింది ({0}). చిరునామా చూడండి.',
  'The head office refused ({0}).': 'హెడ్ ఆఫీస్ తిరస్కరించింది ({0}).',
  'This browser is not allowed to show notifications from Phoebix. Allow them in the browser\'s site settings for this address, then try again.':
      'Phoebix నుండి నోటిఫికేషన్లు చూపడానికి ఈ బ్రౌజర్‌కు అనుమతి లేదు. ఈ చిరునామా కోసం బ్రౌజర్ సైట్ సెట్టింగ్‌లలో అనుమతించి, మళ్ళీ ప్రయత్నించండి.',
  'This browser could not turn notifications on ({0}).': 'ఈ బ్రౌజర్ నోటిఫికేషన్లు ఆన్ చేయలేకపోయింది ({0}).',
  'Enter your username and password.': 'మీ యూజర్‌నేమ్, పాస్‌వర్డ్ ఇవ్వండి.',
  'The two new passwords are not the same.': 'రెండు కొత్త పాస్‌వర్డ్‌లు ఒకేలా లేవు.',
};
