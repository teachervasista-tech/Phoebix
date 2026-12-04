// Domain checks beyond Python parity: rules the Dart port sets on purpose.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/domain/barcodes.dart';
import 'package:phoebix/domain/errors.dart';
import 'package:phoebix/domain/exact.dart';
import 'package:phoebix/domain/models.dart';
import 'package:phoebix/domain/money.dart';
import 'package:phoebix/domain/rules.dart';
import 'package:phoebix/domain/security.dart';
import 'package:phoebix/domain/text.dart';

void main() {
  test('a redeemed point is worth one rupee', () {
    expect(pointsToPaise(5), 500);
    expect(inr(pointsToPaise(5)), '₹5.00');
  });

  test('counts read as words: 1 bill, 2 bills, 1 batch, 2 batches', () {
    expect(counted(1, 'bill'), '1 bill');
    expect(counted(0, 'bill'), '0 bills');
    expect(counted(2, 'batch', 'batches'), '2 batches');
  });

  test('a stored EAN-13 shows as the 13 digits on the pack', () {
    expect(displayBarcode(normalizeBarcode('8901234567890')), '8901234567890');
    expect(displayBarcode('12345678901234'), '12345678901234');
    expect(displayBarcode('ABC-123'), 'ABC-123');
  });

  test('optional phone, email and PIN code are checked when given', () {
    final rule = throwsA(isA<RuleError>());
    checkOptionalPhone('');
    checkOptionalPhone('+91 98765 43210');
    expect(() => checkOptionalPhone('12345'), rule);
    checkOptionalEmail('');
    checkOptionalEmail('shop@example.in');
    expect(() => checkOptionalEmail('shop@example'), rule);
    expect(() => checkOptionalEmail('no at sign.in'), rule);
    expect(validateStore({'pincode': '400 001', 'phone': '022 2345 6789'}).pincode, '400 001');
    expect(() => validateStore({'pincode': '4000'}), rule);
    expect(() => validateStore({'phone': '123'}), rule);
  });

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
