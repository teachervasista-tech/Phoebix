/// Pharmacist shifts: open with the cash in the drawer, close with a count; everything billed in between is
/// counted against the shift.
library;

import '../data/database.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';
import 'core.dart';

int _cash(Object? value, String label) {
  final paise = wrap(() => moneyInput(value, label));
  return paise;
}

class ShiftService {
  ShiftService(this.db, this.session);

  final Database db;
  final Session session;

  Rec? current() {
    final user = session.requireUser();
    return db.read((r) => r.shifts.openFor(user['id']! as int));
  }

  Rec open([Object? openingCash = 0]) {
    final user = session.requireUser();
    final amount = _cash(openingCash, 'Opening cash');
    return db.write((r) {
      if (r.shifts.openFor(user['id']! as int) != null) throw const ServiceError('Your shift is already open.');
      return r.shifts.get(r.shifts.open(user, nowStamp(), amount))!;
    });
  }

  Rec _figures(Repos r, Rec shift) {
    final id = shift['id'];
    final sales = r.sales.all().where((s) => s['shiftId'] == id && s['status'] != 'Cancelled').toList();
    final refunds = r.saleReturns.all().where((x) => x['shiftId'] == id);
    final ledger = r.ledger.all().where((p) => p['shiftId'] == id);
    final byMode = <String, int>{};
    for (final s in sales) {
      final mode = s['payment']! as String;
      byMode[mode] = (byMode[mode] ?? 0) + intOf(s['total']);
    }
    int sum(Iterable<Rec> rows, String key) => rows.fold<int>(0, (total, row) => total + intOf(row[key]));
    final cashRefunds = sum(refunds.where((x) => x['refundMode'] == 'Cash'), 'total');
    final collected = sum(ledger.where((p) => p['partyType'] == 'customer' && p['mode'] == 'Cash'), 'amount');
    final paidOut = sum(ledger.where((p) => p['partyType'] == 'distributor' && p['mode'] == 'Cash'), 'amount');
    final expected = intOf(shift['openingCash']) + (byMode['Cash'] ?? 0) + collected - cashRefunds - paidOut;
    final closing = shift['closingCash'];
    return {'shift': shift, 'bills': sales.length, 'sales': sum(sales, 'total'), 'byMode': byMode,
        'cashRefunds': cashRefunds, 'collected': collected, 'paidOut': paidOut, 'expectedCash': expected,
        'difference': closing == null ? null : intOf(closing) - expected};
  }

  /// The figures of a shift: the user's open one, or (by id) any of theirs; administrators see every shift.
  Rec summary([int? shiftId]) {
    final user = session.requireUser();
    return db.read((r) {
      final shift = shiftId != null ? r.shifts.get(shiftId) : r.shifts.openFor(user['id']! as int);
      if (shift == null) throw const ServiceError('No open shift.');
      if (shift['userId'] != user['id'] && !session.isAdmin) throw const ServiceError('You can only see your own shifts.');
      return _figures(r, shift);
    });
  }

  Rec close(Object? countedCash, [Object? note = '']) {
    final user = session.requireUser();
    final counted = _cash(countedCash, 'Counted cash');
    final text = wrap(() => cleanText(note, 'Note', 200));
    return db.write((r) {
      final shift = r.shifts.openFor(user['id']! as int);
      if (shift == null) throw const ServiceError('You have no open shift.');
      final figures = _figures(r, shift);
      r.shifts.close(shift['id']! as int, nowStamp(), counted, intOf(figures['expectedCash']), text);
      return _figures(r, r.shifts.get(shift['id']! as int)!);
    });
  }

  /// All shifts for administrators; a staff member sees their own.
  List<Rec> history() {
    final user = session.requireUser();
    return db.read((r) => [
          for (final s in r.shifts.all())
            if (session.isAdmin || s['userId'] == user['id']) _figures(r, s),
        ]);
  }
}
