// The Drugs Rules: schedules, what a scheduled bill needs, and the shop's licences.
import 'package:test/test.dart';
import 'package:phoebix_core/compliance.dart';
import 'package:phoebix_core/errors.dart';
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/rules.dart';
import 'package:phoebix_core/trade.dart';

const _pharmacist = {'pharmacistName': 'K. Lakshmi', 'pharmacistRegNo': 'TSPC/12345'};

StoreProfile _store([Map<String, Object?> extra = const {}]) => StoreProfile.fromJson({
      ..._pharmacist,
      'licences': [
        {'form': '20', 'number': 'TS/HYD/2024/1001', 'validUpto': '2029-03-31'},
        {'form': '20F', 'number': 'TS/HYD/2024/X07', 'validUpto': '2029-03-31'},
      ],
      ...extra,
    });

const _doctor = {'name': 'Rao', 'registration': 'TSMC 4521', 'address': 'Ameerpet, Hyderabad'};
const _patient = {'name': 'Sita', 'address': 'KPHB, Hyderabad'};

ScheduledLine _line(String name, String schedule) => (name: name, schedule: schedule);

void main() {
  test('a schedule is read however it is typed, and nothing else is accepted', () {
    expect(validateSchedule(null), '');
    expect(validateSchedule(' h1 '), 'H1');
    expect(validateSchedule('Schedule X'), 'X');
    expect(validateSchedule('none'), '');
    expect(() => validateSchedule('Z'), throwsA(isA<RuleError>()));
    expect(validateProduct({'name': 'Alprax 0.5', 'price': '40', 'mrp': '45', 'gst': '12', 'schedule': 'h1'})
        .product.schedule, 'H1');
  });

  test('ordinary and Schedule G medicines need nothing', () {
    final found = scheduleCheck([_line('Dolo 650', ''), _line('Glucon-D', 'G')], hasPrescription: false,
        store: const StoreProfile());
    expect(found.clear, isTrue);
  });

  test('Schedule H1 needs the doctor and patient for the register, and a pharmacist on the profile', () {
    final lines = [_line('Augmentin 625', 'H1')];
    final none = scheduleCheck(lines, hasPrescription: false, store: const StoreProfile());
    expect(none.errors, [
      'Choose the prescribing doctor: Augmentin 625 is Schedule H1.',
      "Choose the patient: the Schedule H1 register needs the patient's name and address for Augmentin 625.",
      "Add the registered pharmacist's name and registration number in Settings before selling Schedule H1 medicines.",
    ]);
    final partial = scheduleCheck(lines, doctor: {'name': 'Rao'}, customer: {'name': 'Sita'}, hasPrescription: false,
        store: _store());
    expect(partial.errors, [
      "Add Dr Rao's registration number and address: the Schedule H1 register needs them.",
      "Add Sita's address: the Schedule H1 register needs it.",
    ]);
    expect(scheduleCheck(lines, doctor: _doctor, customer: _patient, hasPrescription: false, store: _store()).clear,
        isTrue, reason: 'H1 needs the register details, not an attached prescription');
  });

  test('Schedule X also needs the prescription and a Form 20F licence that has not lapsed', () {
    final lines = [_line('Ritalin 10', 'X')];
    final noRx = scheduleCheck(lines, doctor: _doctor, customer: _patient, hasPrescription: false, store: _store());
    expect(noRx.errors, ['Attach the prescription: Ritalin 10 is Schedule X.']);
    final no20F = scheduleCheck(lines, doctor: _doctor, customer: _patient, hasPrescription: true,
        store: _store({'licences': [{'form': '20', 'number': 'TS/1'}]}));
    expect(no20F.errors, ['This store has no Form 20F licence for Schedule X medicines. Add it in Settings.']);
    final lapsed = scheduleCheck(lines, doctor: _doctor, customer: _patient, hasPrescription: true,
        store: _store({'licences': [{'form': '20F', 'number': 'TS/X', 'validUpto': '2026-01-31'}]}), on: '2026-02-01');
    expect(lapsed.errors, ['The Form 20F licence lapsed on 2026-01-31: Schedule X medicines cannot be sold.']);
    expect(scheduleCheck(lines, doctor: _doctor, customer: _patient, hasPrescription: true, store: _store()).clear,
        isTrue);
  });

  test('Schedule H wants a doctor or a prescription: a warning, or an error for a strict store', () {
    final lines = [_line('Azithral 500', 'H'), _line('Pan 40', 'H')];
    final warned = scheduleCheck(lines, hasPrescription: false, store: _store());
    expect(warned.errors, isEmpty);
    expect(warned.warnings, ['Azithral 500, Pan 40 are Schedule H: sell only against a prescription. '
        'Choose the doctor or attach the prescription.']);
    expect(scheduleCheck(lines, hasPrescription: false, store: _store({'strictScheduleH': true})).errors, hasLength(1));
    expect(scheduleCheck(lines, hasPrescription: true, store: _store()).clear, isTrue);
    expect(scheduleCheck(lines, doctor: {'name': 'Rao'}, hasPrescription: false, store: _store()).clear, isTrue);
  });

  test('licences are checked by form; an older profile’s single number becomes a Form 20', () {
    final old = StoreProfile.fromJson({'drugLicense': 'AP/VJA/88'});
    expect(old.licences.single.toJson(), {'form': '20', 'number': 'AP/VJA/88', 'validUpto': ''});
    expect(old.drugLicense, 'AP/VJA/88');
    expect(validateStore({'name': 'Sri Sai', 'invoicePrefix': 'SS', 'drugLicense': 'AP/VJA/88'}).licences.single.form,
        '20');
    final both = validateStore({'name': 'Sri Sai', 'invoicePrefix': 'SS', 'licences': [
      {'form': '20', 'number': 'TS/1', 'validUpto': '2028-12-31'}, {'form': '21', 'number': 'TS/2'},
      {'form': '20F', 'number': ''},
    ]});
    expect([for (final l in both.licences) l.form], ['20', '21'], reason: 'a row without a number is left out');
    expect(both.drugLicense, '20: TS/1, 21: TS/2');
    expect(() => validateStore({'name': 'S', 'invoicePrefix': 'S', 'licences': [{'form': '99', 'number': '1'}]}),
        throwsA(isA<RuleError>().having((e) => e.message, 'message', startsWith('Licence form must be one of'))));
    expect(() => validateStore({'name': 'S', 'invoicePrefix': 'S', 'licences': [
      {'form': '20', 'number': '1'}, {'form': '20', 'number': '2'}]}),
        throwsA(isA<RuleError>().having((e) => e.message, 'message', 'Form 20 is listed twice.')));
    expect(() => validateRegisteredStore({'name': 'S', 'invoicePrefix': 'S', 'address': 'a', 'city': 'c',
      'state': 'Telangana', 'pincode': '500072', 'licences': <Object>[]}),
        throwsA(isA<RuleError>().having((e) => e.message, 'message', 'Enter the drug licence number.')));
  });

  test('each licence is fine, lapsing soon, lapsed or undated', () {
    final store = StoreProfile.fromJson({'licences': [
      {'form': '20', 'number': 'A', 'validUpto': '2027-12-31'},
      {'form': '21', 'number': 'B', 'validUpto': '2027-01-20'},
      {'form': '20F', 'number': 'C', 'validUpto': '2026-12-01'},
      {'form': '20B', 'number': 'D'},
    ]});
    final status = licenceStatus(store, on: '2026-12-14');
    expect([for (final s in status) s.state],
        [LicenceState.ok, LicenceState.soon, LicenceState.expired, LicenceState.undated]);
    expect([for (final s in status) licenceNotice(s)], [
      null,
      'Form 21 licence B lapses on 2027-01-20 (37 days left).',
      'Form 20F licence C lapsed on 2026-12-01.',
      'Form 20B licence D has no valid-up-to date.',
    ]);
  });

  test("a doctor's address and a distributor's licence date are kept", () {
    expect(validateDoctor({'name': 'Rao', 'address': ' Ameerpet '}).address, 'Ameerpet');
    expect(validateDistributor({'name': 'Sri Venkateswara Pharma', 'drugLicenseExpiry': '2027-06-30'}).drugLicenseExpiry,
        '2027-06-30');
    expect(() => validateDistributor({'name': 'X', 'drugLicenseExpiry': '30/06/2027'}), throwsA(isA<RuleError>()));
  });

  test("a distributor's lapsed or lapsing licence is pointed out at purchase", () {
    Map<String, Object?> dealer(String upto) => {'name': 'Sri Venkateswara Pharma', 'drugLicenseExpiry': upto};
    expect(distributorLicenceNote(dealer('2026-12-01'), on: '2026-12-14'),
        "Sri Venkateswara Pharma's drug licence lapsed on 2026-12-01. Buy only from a licensed dealer: ask for the "
        'renewed licence.');
    expect(distributorLicenceNote(dealer('2027-01-10'), on: '2026-12-14'),
        "Sri Venkateswara Pharma's drug licence lapses on 2027-01-10.");
    expect(distributorLicenceNote(dealer('2027-06-30'), on: '2026-12-14'), isNull);
    expect(distributorLicenceNote(dealer(''), on: '2026-12-14'), isNull);
    expect(licenceWarnings(StoreProfile.fromJson({'licences': [
      {'form': '20', 'number': 'A', 'validUpto': '2027-12-31'}, {'form': '21', 'number': 'B'}]}), on: '2026-12-14'),
        ['Form 21 licence B has no valid-up-to date.']);
  });
}
