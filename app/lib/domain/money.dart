/// Money is held as whole paise (int) everywhere: in the database, in rules and on the wire.
/// Rupee text is only made for display, and rupee numbers only for JSON/CSV that people read.
library;

import 'exact.dart';
import 'errors.dart';

/// Paise as an exact fraction, for maths that must round only at the end.
Exact paiseExact(int paise) => Exact.integer(paise);

/// Rupees (as typed or as a JSON number) to paise, rounding half-up at the paisa.
int paiseFromRupees(Object? rupees) => rupeesExact(rupees).times(100).roundHalfUp();

/// An exact rupee amount from user input or JSON: numbers, or text like '1,250.50' or '₹99'.
Exact rupeesExact(Object? value) {
  if (value is num) return Exact.of(value);
  if (value is String) {
    final cleaned = value.replaceAll(',', '').replaceAll('₹', '').trim();
    return Exact.parse(cleaned);
  }
  throw const FormatException('Not an amount');
}

/// What redeemed loyalty points are worth: 1 point = ₹1. Bills keep the redeemed points as a count.
int pointsToPaise(int points) => points * 100;

/// Paise to a rupee number for JSON and CSV (2 decimals).
double rupees(int paise) => paise / 100;

/// '₹12,34,567.50': rupees with Indian digit grouping.
String inr(int paise) {
  final negative = paise < 0;
  final abs = paise.abs();
  var whole = (abs ~/ 100).toString();
  final fraction = (abs % 100).toString().padLeft(2, '0');
  if (whole.length > 3) {
    var head = whole.substring(0, whole.length - 3);
    final tail = whole.substring(whole.length - 3);
    final groups = <String>[];
    while (head.length > 2) {
      groups.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    if (head.isNotEmpty) groups.insert(0, head);
    whole = [...groups, tail].join(',');
  }
  return '${negative ? '-' : ''}₹$whole.$fraction';
}

/// inr() without '.00' for whole rupees: '₹100'.
String inr0(int paise) {
  final text = inr(paise);
  return text.endsWith('.00') ? text.substring(0, text.length - 3) : text;
}

/// A percentage held as basis points: 12.5% is 1250. Inputs are rounded half-up to 2 decimals.
int basisPoints(Object? percent) => rupeesExact(percent).times(100).roundHalfUp();

/// Validated money input: a number of rupees, at most 2 decimals kept (rounded half-up), never negative
/// unless allowed. The error names the field as people see it.
int moneyInput(Object? value, String label, {bool allowNegative = false}) {
  final raw = value == null || value == '' ? 0 : value;
  int amount;
  try {
    amount = paiseFromRupees(raw);
  } on FormatException {
    throw RuleError('$label must be a number.');
  }
  if (amount < 0 && !allowNegative) throw RuleError('$label cannot be negative.');
  return amount;
}

/// Paise as a form would show the rupees: '32', '32.5', '32.05'.
String typedRupees(int paise) {
  final whole = paise ~/ 100;
  final fraction = (paise % 100).abs();
  if (fraction == 0) return '$whole';
  final cents = fraction.toString().padLeft(2, '0');
  return '$whole.${cents.endsWith('0') ? cents[0] : cents}';
}
