// Domain checks beyond Python parity: rules the Dart port sets on purpose.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/domain/exact.dart';
import 'package:phoebix/domain/models.dart';
import 'package:phoebix/domain/money.dart';
import 'package:phoebix/domain/rules.dart';
import 'package:phoebix/domain/security.dart';

void main() {
  test('half a paisa rounds up, never down to binary noise', () {
    expect(Exact.parse('0.125').times(100).roundHalfUp(), 13);
    expect(Exact.parse('-0.125').times(100).roundHalfUp(), -13);
    expect(paiseFromRupees(0.135), 14);
    expect(paiseFromRupees('1,250.50'), 125050);
    expect(paiseFromRupees('₹99'), 9900);
    expect(Exact.parse('1e-2').times(100).roundHalfUp(), 1);
  });

  test('a cart of tiny amounts stays exact', () {
    final lines = [for (var i = 0; i < 3; i++) const CartLine(qty: 1, price: 10, gst: 12)]; // 3 x ₹0.10
    final totals = cartTotals(lines, const LoyaltyRules());
    expect(totals.subtotal, 30);
    expect(totals.tax, 4); // 3.6 paise
    expect(totals.total, 34);
  });

  test('rupee text uses Indian grouping', () {
    expect(inr(123456750), '₹12,34,567.50');
    expect(inr(-5), '-₹0.05');
    expect(inr0(10000), '₹100');
  });

  test('passwords round-trip and wrong ones fail', () async {
    final stored = await hashPassword('correct horse', random: Random(1));
    expect(stored, startsWith('pbkdf2_sha256\$240000\$'));
    expect(await verifyPassword('correct horse', stored), isTrue);
    expect(await verifyPassword('wrong horse', stored), isFalse);
    expect(await verifyPassword('anything', 'not-a-hash'), isFalse);
  });
}
