/// The Drugs and Cosmetics Rules, 1945 as a retail pharmacy in Telangana or Andhra Pradesh meets them: the
/// schedule a medicine is sold under, what a bill of a scheduled medicine needs before it is made, and the shop's
/// licences by form with the days left on each.
///
/// Check the forms and the register's columns against the State Drugs Control Administration's current
/// requirements before a release: this file is the one place they are written down.
library;

import 'errors.dart';
import 'json.dart';
import 'models.dart';
import 'text.dart';

/// '' is an ordinary medicine (or not a medicine). G, H, H1 and X are the Drugs Rules' schedules.
const drugSchedules = ['', 'G', 'H', 'H1', 'X'];

/// Short enough for a form's drop-down.
const scheduleLabels = {'': 'None', 'G': 'G', 'H': 'H · Rx', 'H1': 'H1 · Rx, register', 'X': 'X · Rx, 20F'};

/// The licence forms a pharmacy holds (Drugs Rules, Part VI), with what each allows.
const licenceForms = {
  '20': 'Retail: drugs other than Schedules C, C1 and X',
  '21': 'Retail: Schedule C and C1 drugs other than X',
  '20B': 'Wholesale: drugs other than Schedules C, C1 and X',
  '21B': 'Wholesale: Schedule C and C1 drugs other than X',
  '20F': 'Retail: Schedule X drugs',
  '20G': 'Wholesale: Schedule X drugs',
};

/// A licence is flagged this many days before it lapses.
const licenceWarningDays = 60;

/// A schedule as typed or imported ('h1', 'Schedule H1', ' x ') in its stored form, or the error.
String validateSchedule(Object? value) {
  var text = '${value ?? ''}'.trim().toUpperCase();
  if (text.startsWith('SCHEDULE')) text = text.substring(8).trim();
  if (text == 'NONE' || text == '-') text = '';
  if (!drugSchedules.contains(text)) throw const RuleError('Schedule must be blank, G, H, H1 or X.');
  return text;
}

/// The shop's licences from the settings form: a list of {form, number, validUpto}, or when that is missing or
/// empty (older screens, the registration form) one 'drugLicense' number, taken as a Form 20 valid up to
/// 'drugLicenseUpto' when given. Rows with no number are left out.
List<DrugLicence> validateLicences(Json data) {
  final listed = data['licences'];
  if (listed is! List || listed.isEmpty) {
    final single = cleanText(data['drugLicense'], 'Drug licence', 40);
    final upto = cleanText(data['drugLicenseUpto'], 'Drug licence valid up to', 10);
    return single.isEmpty ? const [] : [DrugLicence(form: '20', number: single,
        validUpto: upto.isEmpty ? '' : validateDate(upto, 'Drug licence valid up to'))];
  }
  final licences = <DrugLicence>[];
  for (final row in listed) {
    if (row is! Map) throw const RuleError('Each licence needs a form and a number.');
    final j = row.cast<String, Object?>();
    final number = cleanText(j['number'], 'Licence number', 40);
    if (number.isEmpty) continue;
    final form = cleanText(j['form'], 'Licence form', 4).toUpperCase();
    if (!licenceForms.containsKey(form)) {
      throw RuleError('Licence form must be one of ${licenceForms.keys.join(', ')}.');
    }
    if (licences.any((l) => l.form == form)) throw RuleError('Form $form is listed twice.');
    final upto = cleanText(j['validUpto'], 'Valid up to', 10);
    licences.add(DrugLicence(form: form, number: number,
        validUpto: upto.isEmpty ? '' : validateDate(upto, 'Form $form valid up to')));
  }
  return licences;
}

/// A bill line as the check needs it.
typedef ScheduledLine = ({String name, String schedule});

/// What stands in the way of a bill: [errors] refuse it; [warnings] are for the counter to confirm.
class ScheduleFindings {
  const ScheduleFindings(this.errors, this.warnings);

  final List<String> errors;
  final List<String> warnings;

  bool get clear => errors.isEmpty && warnings.isEmpty;

  Json toJson() => {'errors': errors, 'warnings': warnings};
}

String _names(Iterable<ScheduledLine> lines) {
  final names = {for (final l in lines) l.name}.toList();
  return names.length <= 3 ? names.join(', ') : '${names.take(3).join(', ')} and ${names.length - 3} more';
}

String _blank(Json? record, String key) => '${record?[key] ?? ''}'.trim();

/// What a bill of [lines] needs under the schedules, given its [doctor] and [customer] records (or null), whether
/// a prescription is attached, and the store's profile.
///
/// * H1 and X: they go in the register, so the doctor's name, registration and address and the patient's name
///   and address are required, and a registered pharmacist must be on the store profile.
/// * X also needs the prescription attached and a Form 20F licence that has not lapsed.
/// * H needs a doctor or a prescription: a warning, or an error when the store is set to be strict.
ScheduleFindings scheduleCheck(Iterable<ScheduledLine> lines,
    {Json? doctor, Json? customer, required bool hasPrescription, required StoreProfile store, String? on}) {
  final errors = <String>[];
  final warnings = <String>[];
  final registered = [for (final l in lines) if (l.schedule == 'H1' || l.schedule == 'X') l];
  final x = [for (final l in registered) if (l.schedule == 'X') l];
  final h = [for (final l in lines) if (l.schedule == 'H') l];
  if (registered.isNotEmpty) {
    final which = x.isEmpty ? 'Schedule H1' : registered.length == x.length ? 'Schedule X' : 'Schedule H1 and X';
    final named = _names(registered);
    if (doctor == null) {
      errors.add('Choose the prescribing doctor: $named ${registered.length == 1 ? 'is' : 'are'} $which.');
    } else if (_blank(doctor, 'registration').isEmpty || _blank(doctor, 'address').isEmpty) {
      errors.add("Add Dr ${_blank(doctor, 'name')}'s registration number and address: the $which register needs them.");
    }
    if (customer == null) {
      errors.add("Choose the patient: the $which register needs the patient's name and address for $named.");
    } else if (_blank(customer, 'address').isEmpty) {
      errors.add("Add ${_blank(customer, 'name')}'s address: the $which register needs it.");
    }
    if (store.pharmacistName.isEmpty || store.pharmacistRegNo.isEmpty) {
      errors.add("Add the registered pharmacist's name and registration number in Settings before selling $which "
          'medicines.');
    }
  }
  if (x.isNotEmpty) {
    if (!hasPrescription) errors.add('Attach the prescription: ${_names(x)} ${x.length == 1 ? 'is' : 'are'} Schedule X.');
    final licence = store.licences.where((l) => l.form == '20F').firstOrNull;
    if (licence == null) {
      errors.add('This store has no Form 20F licence for Schedule X medicines. Add it in Settings.');
    } else if (licence.validUpto.isNotEmpty && licence.validUpto.compareTo(on ?? today()) < 0) {
      errors.add('The Form 20F licence lapsed on ${licence.validUpto}: Schedule X medicines cannot be sold.');
    }
  }
  if (h.isNotEmpty && doctor == null && !hasPrescription) {
    final message = '${_names(h)} ${h.length == 1 ? 'is' : 'are'} Schedule H: sell only against a prescription. '
        'Choose the doctor or attach the prescription.';
    (store.strictScheduleH ? errors : warnings).add(message);
  }
  return ScheduleFindings(errors, warnings);
}

/// How one licence stands on a day.
enum LicenceState { ok, soon, expired, undated }

typedef LicenceStatus = ({DrugLicence licence, LicenceState state, int? daysLeft});

/// Each licence with its state on [on] (today by default): lapsed, within [licenceWarningDays], fine, or with no
/// date entered.
List<LicenceStatus> licenceStatus(StoreProfile store, {String? on}) {
  final day = parseIsoDate(on ?? today())!;
  return [
    for (final l in store.licences)
      if (parseIsoDate(l.validUpto) case final upto?)
        (licence: l, daysLeft: upto.difference(day).inDays,
            state: upto.isBefore(day) ? LicenceState.expired
                : upto.difference(day).inDays <= licenceWarningDays ? LicenceState.soon : LicenceState.ok)
      else
        (licence: l, state: LicenceState.undated, daysLeft: null),
  ];
}

/// One line for a licence that needs attention, or null: 'Form 20 licence TS/1234 lapsed on 2026-01-31.'
String? licenceNotice(LicenceStatus s) => switch (s.state) {
      LicenceState.expired => 'Form ${s.licence.form} licence ${s.licence.number} lapsed on ${s.licence.validUpto}.',
      LicenceState.soon => 'Form ${s.licence.form} licence ${s.licence.number} lapses on ${s.licence.validUpto} '
          '(${counted(s.daysLeft!, 'day')} left).',
      LicenceState.undated => 'Form ${s.licence.form} licence ${s.licence.number} has no valid-up-to date.',
      LicenceState.ok => null,
    };

/// One line for each licence that has lapsed, lapses within [licenceWarningDays] or has no date; none when the
/// shop has no licences entered (a new shop is reminded by registration and Settings instead).
List<String> licenceWarnings(StoreProfile store, {String? on}) =>
    [for (final s in licenceStatus(store, on: on)) ?licenceNotice(s)];

/// A word for the purchase screen when [distributor]'s drug licence has lapsed or lapses within 30 days (the
/// Drugs Rules allow buying only from a licensed dealer), or null.
String? distributorLicenceNote(Json distributor, {String? on}) {
  final upto = parseIsoDate(distributor.str('drugLicenseExpiry'));
  if (upto == null) return null;
  final days = upto.difference(parseIsoDate(on ?? today())!).inDays;
  final name = distributor.str('name');
  if (days < 0) {
    return "$name's drug licence lapsed on ${distributor.str('drugLicenseExpiry')}. Buy only from a licensed dealer: "
        'ask for the renewed licence.';
  }
  return days <= 30 ? "$name's drug licence lapses on ${distributor.str('drugLicenseExpiry')}." : null;
}
