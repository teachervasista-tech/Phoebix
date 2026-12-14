/// Refill reminders: who is due a refill, the WhatsApp message for them in their language, and what the counter
/// did with it. Reminders are made and closed with bills (billing.dart); this sends nothing itself: the screen
/// opens the wa.me link and a person presses Send.
library;

import '../data/database.dart';
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/reminders.dart';
import 'package:phoebix_core/text.dart';
import 'catalog.dart';
import 'core.dart';

/// The settings key for the reminder messages: {en, te}.
const _templatesKey = 'reminders';

/// '2026-12-20' as people write it: 20-12-2026.
String _dayText(String iso) => iso.length == 10 ? '${iso.substring(8)}-${iso.substring(5, 7)}-${iso.substring(0, 4)}' : iso;

class RefillService {
  RefillService(this.db, this.session);

  final Database db;
  final Session session;

  /// Reminders to send that fall due by [on] (today), soonest first, with the customer's name, phone and language.
  List<Rec> due({String? on}) {
    session.requireUser();
    return db.read((r) => r.refills.due(on ?? today()));
  }

  /// The reminder messages, {en, te}, as saved or the defaults.
  Rec templates() => db.read((r) => {...defaultReminderTemplates, ...r.settings.get(_templatesKey, const {})});

  Rec saveTemplates(Rec data) {
    session.requireAdmin();
    final saved = {for (final language in reminderLanguages.keys) language: wrap(() => validateTemplate(data[language], language))};
    db.write((r) => r.settings.put(_templatesKey, saved));
    return saved;
  }

  /// The message for reminder [id] in its customer's language, and the link that opens WhatsApp with it:
  /// {text, url, number}.
  Rec message(int id) {
    session.requireUser();
    final (refill, store, templates) = db.read((r) => (r.refills.get(id), r.settings.get('store', defaultStore),
        {...defaultReminderTemplates, ...r.settings.get(_templatesKey, const {})}));
    if (refill == null) throw const ServiceError('Reminder not found.');
    if (refill['whatsappOptIn'] != true) {
      throw ServiceError('${refill['customerName']} has not agreed to WhatsApp reminders.');
    }
    final number = whatsappNumber('${refill['phone'] ?? ''}');
    if (number == null) throw ServiceError("${refill['customerName']}'s phone is not a mobile number for WhatsApp.");
    final profile = StoreProfile.fromJson(store);
    final template = '${templates[refill['language']] ?? templates['en']}';
    final text = fillTemplate(template, {
      'name': '${refill['customerName']}', 'medicine': '${refill['productName']}', 'due': _dayText('${refill['dueDate']}'),
      'store': profile.name, 'phone': profile.phone,
    });
    return {'text': text, 'url': whatsappLink(number, text), 'number': number};
  }

  /// The counter opened WhatsApp with the message: it is sent, by the signed-in user.
  Rec markSent(int id) => _set(id, 'sent');

  /// The counter chose not to send it (the customer already bought elsewhere, or asked not to be reminded).
  Rec skip(int id) => _set(id, 'skipped');

  Rec _set(int id, String status) {
    final user = session.requireUser();
    return db.write((r) {
      final refill = r.refills.get(id);
      if (refill == null) throw const ServiceError('Reminder not found.');
      if (refill['status'] != 'due') throw ServiceError('This reminder was already ${refill['status']}.');
      r.refills.setStatus(id, status, at: nowStamp(), by: '${user['username']}');
      return r.refills.get(id)!;
    });
  }
}
