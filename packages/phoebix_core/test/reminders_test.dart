// Refill reminders: WhatsApp numbers, the message in the customer's language, and when a refill is due.
import 'package:test/test.dart';
import 'package:phoebix_core/errors.dart';
import 'package:phoebix_core/reminders.dart';
import 'package:phoebix_core/rules.dart';

void main() {
  test('an Indian mobile however it is typed becomes a WhatsApp number; a landline does not', () {
    for (final typed in ['9876543210', '98765 43210', '+91 98765-43210', '919876543210', '098765 43210']) {
      expect(whatsappNumber(typed), '919876543210', reason: typed);
    }
    expect(whatsappNumber('040 2345 6789'), isNull, reason: 'a Hyderabad landline');
    expect(whatsappNumber('12345'), isNull);
  });

  test('the message fills in its fields, and the link keeps Telugu and spaces intact', () {
    final text = fillTemplate(defaultReminderTemplates['te']!,
        {'name': 'సీత', 'medicine': 'Metformin 500', 'due': '2026-12-20', 'store': 'Sri Sai', 'phone': '040 2345 6789'});
    expect(text, startsWith('నమస్తే సీత, Sri Sai నుండి తీసుకున్న మీ Metformin 500 సుమారు 2026-12-20 నాటికి'));
    final link = whatsappLink('919876543210', 'Hi Sita, 2 strips');
    expect(link, 'https://wa.me/919876543210?text=Hi%20Sita%2C%202%20strips');
    expect(Uri.decodeComponent(Uri.parse(whatsappLink('919876543210', text)).query.substring(5)), text);
    expect(fillTemplate('Hi {name}, {unknown}ok', {'name': 'Ravi'}), 'Hi Ravi, ok');
  });

  test('a template uses only the known fields', () {
    expect(validateTemplate(' Hi {name} ', 'en'), 'Hi {name}');
    expect(() => validateTemplate('', 'te'), throwsA(isA<RuleError>().having((e) => e.message, 'message',
        'Enter the తెలుగు reminder message.')));
    expect(() => validateTemplate('Hi {nmae}', 'en'), throwsA(isA<RuleError>().having((e) => e.message, 'message',
        startsWith('The English message uses {nmae}: use only {name}, {medicine}'))));
  });

  test('how long a purchase lasts: packs or loose tablets, at least a day', () {
    expect(daysSupply(30, 30, 10), 90, reason: '3 strips of 10, a strip a month');
    expect(daysSupply(30, 5, 10), 15, reason: '5 loose tablets');
    expect(daysSupply(30, 1, 100), 1);
    expect(validateRefillDays(''), 0);
    expect(validateRefillDays(' 30 '), 30);
    expect(() => validateRefillDays('400'), throwsA(isA<RuleError>()));
    expect(validateProduct({'name': 'Metformin 500', 'price': '20', 'mrp': '25', 'gst': '12', 'refillDays': '30'})
        .product.refillDays, 30);
  });

  test('a customer who agrees to reminders needs a mobile number; the language is English or Telugu', () {
    final sita = validateCustomer({'name': 'Sita', 'phone': '98765 43210', 'whatsappOptIn': 'Yes', 'language': 'te'});
    expect((sita.whatsappOptIn, sita.language), (true, 'te'));
    expect(validateCustomer({'name': 'Ravi', 'phone': '9876500000'}).toJson(),
        allOf(containsPair('whatsappOptIn', false), containsPair('language', 'en')));
    expect(() => validateCustomer({'name': 'Clinic', 'phone': '040 2345 6789', 'whatsappOptIn': 'Yes'}),
        throwsA(isA<RuleError>().having((e) => e.message, 'message', startsWith('Refill reminders go to a WhatsApp'))));
    expect(() => validateCustomer({'name': 'X', 'phone': '9876511111', 'language': 'hi'}), throwsA(isA<RuleError>()));
  });
}
