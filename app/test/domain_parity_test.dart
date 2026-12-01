// Parity with the Python app: every case in fixtures/domain_parity.json was recorded from its business rules
// (before it was removed) and must give the same result or the same error message here. The fixtures are now
// fixed: when a rule changes on purpose, update its case by hand.
// Money may differ by at most 1 paisa: Dart does exact arithmetic and rounds halves up; Python used floats.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/domain/barcodes.dart';
import 'package:phoebix/domain/errors.dart';
import 'package:phoebix/domain/json.dart';
import 'package:phoebix/domain/models.dart';
import 'package:phoebix/domain/money.dart';
import 'package:phoebix/domain/rules.dart';
import 'package:phoebix/domain/security.dart';
import 'package:phoebix/domain/trade.dart';

Json _j(Object? value) => value is Map ? value.cast<String, Object?>() : <String, Object?>{};
List<Json> _js(Object? value) => value is List ? [for (final v in value) _j(v)] : const [];
List<Object?> _list(Object? value) => value is List ? value : const [];
Map<String, int> _reserved(Object? value) => {for (final e in _j(value).entries) e.key: (e.value! as num).toInt()};

// Python's dicts hold rupees and percentages; Dart records hold paise and basis points. These bridge the two
// by field name, for arguments that are records and for results that are records.
const _moneyKeys = {'price', 'mrp', 'rate', 'purchaseRate', 'spent', 'lineDiscount', 'subtotal', 'discount',
    'taxable', 'tax', 'gross', 'total', 'amount', 'cgst', 'sgst', 'igst', 'cashDiscount', 'extraDiscount',
    'creditNote', 'openingBalance', 'creditUsed'};
const _percentKeys = {'disc', 'maxDiscount', 'cashDiscountPct'};

Object? toRecord(Object? value) {
  if (value is List) return [for (final v in value) toRecord(v)];
  if (value is! Map) return value;
  return {
    for (final e in value.entries)
      e.key as String: e.value is num && _moneyKeys.contains(e.key)
          ? paiseFromRupees(e.value)
          : e.value is num && _percentKeys.contains(e.key)
              ? basisPoints(e.value)
              : toRecord(e.value),
  };
}

Object? toPython(Object? value) {
  if (value is List) return [for (final v in value) toPython(v)];
  if (value is! Map) return value;
  return {
    for (final e in value.entries)
      e.key as String: e.value is int && (_moneyKeys.contains(e.key) || _percentKeys.contains(e.key))
          ? (e.value! as int) / 100
          : toPython(e.value),
  };
}

Json _r(Object? value) => _j(toRecord(value));
List<Json> _rs(Object? value) => _js(toRecord(value));

Future<Object?> run(String fn, List<Object?> a) async {
  switch (fn) {
    case 'rules.cart_totals':
      final offer = a[3] == null ? null : BillDiscount.typed(_j(a[3]).str('type'), _j(a[3])['discount']);
      final manual = a[4] == null ? null : BillDiscount.typed(_list(a[4])[0]! as String, _list(a[4])[1]);
      return toPython(cartTotals([for (final l in _rs(a[0])) CartLine.fromJson(l)], LoyaltyRules.fromJson(_j(a[1])),
          customer: a[2] == null ? null : Customer.fromJson(_r(a[2])), offer: offer, manual: manual,
          redeemInput: (a[5]! as num).toInt()).toJson());
    case 'rules.points_earned':
      return pointsEarned(CartTotals.fromJson(_r(a[0])), LoyaltyRules.fromJson(_j(a[1])),
          a[2] == null ? null : Customer.fromJson(_r(a[2])));
    case 'rules.invoice_lines':
      return toPython([
        for (final l in invoiceLines([for (final l in _rs(a[0])) CartLine.fromJson(l)], CartTotals.fromJson(_r(a[1])),
            intra: a[2]! as bool))
          l.toJson(),
      ]);
    case 'rules.tier_for':
      return tierFor(paiseFromRupees(a[0]));
    case 'rules.is_intra_state':
      return isIntraState(StoreProfile.fromJson(_j(a[0])), a[1] == null ? null : Customer.fromJson(_r(a[1])));
    case 'rules.format_stock':
      return formatStock(a[0]! as int, a[1]! as int);
    case 'rules.unit_price':
      return rupees(unitPrice(Product.fromJson(_r(a[0])), a[1]! as String));
    case 'rules.base_qty':
      return baseQty(Product.fromJson(_r(a[0])), a[1]! as String, a[2]! as int);
    case 'rules.unit_label':
      return unitLabel(a[0]! as String, a[1]! as int);
    case 'rules.parse_units_per_pack':
      return parseUnitsPerPack(a[0]);
    case 'rules.allocate':
      final plan = allocate(Product.fromJson(_r(a[0])), _reserved(a[1]), a[2]! as String, a[3]! as int,
          on: a[4]! as String);
      return plan == null ? null : toPython([for (final (batch, qty) in plan) [batch.toJson(), qty]]);
    case 'rules.free_units':
      final (units, packs) = freeUnits(Product.fromJson(_r(a[0])), _reserved(a[1]), on: a[2]! as String);
      return [units, packs];
    case 'rules.available_batch':
      return toPython(availableBatch(Product.fromJson(_r(a[0])), _reserved(a[1]), on: a[2]! as String,
          need: a[3]! as int)?.toJson());
    case 'rules.is_low_stock':
      final j = _j(a[0]);
      return isLowStock(Product(reorder: j.integer('reorder'), unitsPerPack: j.integer('unitsPerPack', 1),
          batches: [Batch(id: 'x', batch: 'x', expiry: '', stock: j.integer('stock'))]));
    case 'rules.parse_scan':
      return parseScan(a[0]! as String).toJson();
    case 'rules.normalize_barcode':
      return normalizeBarcode(a[0] as String?);
    case 'trade.internal_ean13':
      return internalEan13(a[0]! as int);
    case 'trade.ean13_modules':
      return ean13Modules(a[0]! as String);
    case 'trade.ean13_check':
      return ean13Check(a[0]! as String);
    case 'rules.validate_customer':
      return toPython(validateCustomer(_j(a[0]), existingPhones: _list(a[1]).cast<String>()).toJson());
    case 'rules.validate_prices':
      final (price, mrp) = validatePrices(a[0], a[1]);
      return [rupees(price), rupees(mrp)];
    case 'rules.validate_product':
      return toPython(validateProduct(_j(a[0])).toJson());
    case 'rules.validate_receive':
      final (batch, total) = validateReceive(a[0], a[1], a[2], _js(a[3]), unitsPerPack: a[4]! as int, loose: a[5]);
      return [batch, total];
    case 'rules.validate_rules':
      return validateRules(_j(a[0])).toJson();
    case 'rules.validate_offer':
      final offer = validateOffer(a[0], a[1], a[2], a[3]);
      return [offer.name, offer.discount.value / 100, offer.discount.kind, offer.end];
    case 'rules.validate_store':
      return validateStore(_j(a[0])).toJson();
    case 'rules.validate_bank':
      return validateBank(_j(a[0])).toJson();
    case 'rules.validate_line_discount':
      return validateLineDiscount(a[0], basisPoints(a[1]), a[2]! as String) / 100;
    case 'rules.validate_bill_date':
      return validateBillDate(a[0], on: a[1]! as String);
    case 'rules.validate_password':
      return validatePassword(a[0]);
    case 'rules.initials_for':
      return initialsFor(a[0]! as String);
    case 'rules.is_expired':
      return isExpired(a[0]! as String, on: a[1]! as String);
    case 'rules.is_near_expiry':
      return isNearExpiry(a[0]! as String, on: a[1]! as String);
    case 'trade.validate_purchase_line':
      return toPython(validatePurchaseLine(_j(a[0]), _r(a[1]), on: a[2]! as String).toJson());
    case 'trade.purchase_totals':
      return toPython(purchaseTotals([for (final l in _rs(a[0])) PurchaseLine.fromJson(l)], cashDiscountPct: a[1],
          extraDiscount: a[2], creditNote: a[3]).toJson());
    case 'trade.landed_rate':
      final j = _r(a[0]);
      return rupees(landedRate(j.integer('qty'), j.integer('free'), j.money('taxable')));
    case 'trade.return_value':
      final (taxable, tax) = returnValue(a[0]! as int, a[1]! as int, paiseFromRupees(a[2]), a[3]! as int);
      return [rupees(taxable), rupees(tax)];
    case 'trade.distributor_balance':
      return rupees(distributorBalance(paiseFromRupees(a[0]), _rs(a[1]), _rs(a[2])));
    case 'trade.credit_note_balance':
      return rupees(creditNoteBalance(_rs(a[0]), _rs(a[1])));
    case 'trade.customer_balance':
      return rupees(customerBalance(_rs(a[0]), _rs(a[1]), _rs(a[2])));
    case 'trade.validate_payment':
      final (amount, mode, note) = validatePayment(a[0], a[1], a[2]);
      return [rupees(amount), mode, note];
    case 'trade.validate_distributor':
      return toPython(validateDistributor(_j(a[0]), existingNames: _list(a[1]).cast<String>()).toJson());
    case 'trade.validate_doctor':
      return validateDoctor(_j(a[0])).toJson();
    case 'trade.parse_expiry':
      return parseExpiry(a[0]! as String);
    case 'trade.guess_mapping':
      return guessMapping(_list(a[0]).cast<String>());
    case 'trade.rows_from_table':
      return rowsFromTable([for (final r in _list(a[0])) _list(r)],
          {for (final e in _j(a[1]).entries) e.key: (e.value! as num).toInt()});
    case 'trade.composition_key':
      return compositionKey(a[0]! as String);
    case 'trade.calculate':
      return calculate(a[0]! as String);
    case 'security.verify_password':
      return verifyPassword(a[0]! as String, a[1]! as String);
  }
  throw UnimplementedError(fn);
}

/// Differences between Python's [expected] and Dart's [actual]: Dart may add keys to maps, and numbers may
/// differ by [tolerance] (money: 1 paisa).
void compare(Object? expected, Object? actual, String path, double tolerance, List<String> problems) {
  if (expected is Map) {
    if (actual is! Map) {
      problems.add('$path: expected a map, got $actual');
      return;
    }
    for (final key in expected.keys) {
      if (!actual.containsKey(key)) {
        problems.add('$path.$key: missing');
      } else {
        compare(expected[key], actual[key], '$path.$key', tolerance, problems);
      }
    }
  } else if (expected is List) {
    if (actual is! List || actual.length != expected.length) {
      problems.add('$path: expected $expected, got $actual');
      return;
    }
    for (var i = 0; i < expected.length; i++) {
      compare(expected[i], actual[i], '$path[$i]', tolerance, problems);
    }
  } else if (expected is num && actual is num) {
    final exact = expected is int && actual is int;
    if (exact ? expected != actual : (expected - actual).abs() > tolerance + 1e-9) {
      problems.add('$path: expected $expected, got $actual');
    }
  } else if (expected != actual) {
    problems.add('$path: expected ${jsonEncode(expected)}, got ${jsonEncode(actual)}');
  }
}

void main() {
  final fixture = jsonDecode(File('test/fixtures/domain_parity.json').readAsStringSync()) as Map<String, Object?>;
  final cases = (fixture['cases']! as List).cast<Map<String, Object?>>();
  final byFn = <String, List<(int, Map<String, Object?>)>>{};
  for (var i = 0; i < cases.length; i++) {
    byFn.putIfAbsent(cases[i]['fn']! as String, () => []).add((i, cases[i]));
  }

  for (final entry in byFn.entries) {
    test(entry.key, () async {
      final problems = <String>[];
      final tolerance = entry.key == 'trade.calculate' ? 0.0001 : 0.01;
      for (final (index, c) in entry.value) {
        final args = (c['args']! as List).cast<Object?>();
        // A distributor bill's totals add up its rounded lines, and each line may round a half paisa the
        // other way (Python's float vs exact half-up), so allow 1 paisa per line there.
        final allowed = entry.key == 'trade.purchase_totals' ? 0.01 * _list(args[0]).length : tolerance;
        try {
          final result = await run(entry.key, args);
          if (c.containsKey('error')) {
            problems.add('#$index: expected error "${c['error']}", got ${jsonEncode(result)}');
          } else {
            compare(c['out'], result, '#$index', allowed, problems);
          }
        } on RuleError catch (error) {
          if (!c.containsKey('error')) {
            problems.add('#$index: unexpected error "${error.message}" for ${jsonEncode(args)}');
          } else if (error.message != c['error']) {
            problems.add('#$index: expected error "${c['error']}", got "${error.message}"');
          }
        }
      }
      expect(problems, isEmpty, reason: problems.take(15).join('\n'));
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
