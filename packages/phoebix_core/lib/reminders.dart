/// Refill reminders on WhatsApp: when a regular medicine runs out, the message in the customer's language, and
/// the wa.me link the counter opens to send it (WhatsApp's click-to-chat: no account or fee; a person presses
/// Send). Only customers who agreed to reminders get them.
library;

import 'errors.dart';
import 'text.dart';

/// The languages a reminder is written in: English and Telugu.
const reminderLanguages = {'en': 'English', 'te': 'తెలుగు'};

/// Points a customer earns for buying a refill they were reminded of, when the loyalty rule is on.
const refillBonusPoints = 10;

/// The longest a medicine can be set to last, in days per pack.
const maxRefillDays = 365;

/// The words a template may use, each written in braces: {name}.
const templateFields = ['name', 'medicine', 'due', 'store', 'phone'];

const defaultReminderTemplates = {
  'en': 'Namaste {name}, your {medicine} from {store} will run out around {due}. Reply here or call {phone} and we '
      'will keep your refill ready.',
  'te': 'నమస్తే {name}, {store} నుండి తీసుకున్న మీ {medicine} సుమారు {due} నాటికి అయిపోతుంది. మీ రీఫిల్ సిద్ధంగా '
      'ఉంచమంటే ఇక్కడ రిప్లై ఇవ్వండి లేదా {phone} కు కాల్ చేయండి.',
};

/// The WhatsApp number for an Indian mobile as typed ('98765 43210', '+91 98765-43210', '098765 43210'): '91'
/// and the 10 digits, or null when it is not a mobile number (a landline cannot get WhatsApp messages).
String? whatsappNumber(String phone) {
  var digits = digitsOf(phone);
  if (digits.length == 12 && digits.startsWith('91')) digits = digits.substring(2);
  if (digits.length == 11 && digits.startsWith('0')) digits = digits.substring(1);
  if (digits.length != 10 || !RegExp(r'^[6-9]').hasMatch(digits)) return null;
  return '91$digits';
}

/// [template] with each {field} replaced from [values]; an unknown or missing field is left blank.
String fillTemplate(String template, Map<String, String> values) =>
    template.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => values[m.group(1)] ?? '').replaceAll(RegExp(r' {2,}'), ' ');

/// The link that opens WhatsApp (the app on a phone, WhatsApp Desktop or the web on a PC) with [text] ready to
/// send to [number] (from [whatsappNumber]). Spaces are %20, not '+', which some WhatsApp builds show as is.
String whatsappLink(String number, String text) => 'https://wa.me/$number?text=${Uri.encodeComponent(text)}';

/// A template as typed in Settings: not empty, at most 600 characters, and using only [templateFields].
String validateTemplate(Object? value, String language) {
  final text = cleanText(value, 'Message', 600);
  final label = reminderLanguages[language] ?? language;
  if (text.isEmpty) throw RuleError('Enter the $label reminder message.');
  for (final m in RegExp(r'\{(\w*)\}').allMatches(text)) {
    if (!templateFields.contains(m.group(1))) {
      throw RuleError('The $label message uses {${m.group(1)}}: use only ${templateFields.map((f) => '{$f}').join(', ')}.');
    }
  }
  return text;
}

/// Days per pack as typed on the product form: a whole number from 0 (not a regular medicine) to [maxRefillDays].
int validateRefillDays(Object? value) {
  if (value == null || '$value'.trim().isEmpty) return 0;
  final days = int.tryParse('$value'.trim());
  if (days == null || days < 0 || days > maxRefillDays) {
    throw const RuleError('Refill after must be a whole number of days from 0 to $maxRefillDays.');
  }
  return days;
}

/// How many days [baseQty] base units last when a pack of [unitsPerPack] lasts [daysPerPack] days: at least one.
int daysSupply(int daysPerPack, int baseQty, int unitsPerPack) {
  final days = daysPerPack * baseQty ~/ (unitsPerPack < 1 ? 1 : unitsPerPack);
  return days < 1 ? 1 : days;
}
