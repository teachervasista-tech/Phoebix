// Importing a distributor's Excel bill (test/fixtures/distributor_bill.xlsx, made with openpyxl as Excel saves
// it): text, numbers and date cells are read, the header row is found under the title rows, and the lines
// match the shop's products.
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/domain/trade.dart' as trade;
import 'package:phoebix/services/core.dart';
import 'package:phoebix/services/purchasing.dart';
import 'package:phoebix/services/xlsx.dart';

import 'support.dart';

void main() {
  final bytes = File('test/fixtures/distributor_bill.xlsx').readAsBytesSync();

  test('the worksheet is read as text, with dates as YYYY-MM-DD', () {
    final rows = readXlsx(bytes);
    expect(rows.first.first, 'Sri Balaji Pharma Distributors — Tax Invoice ₹');
    expect(rows[1], ['Invoice no.', 'SB/2611/0042', '', 'Date', '2026-11-26']);
    expect(rows[2], isEmpty);
    expect(rows[4], ['Allergy Relief 10 mg', "10's", 'ALG26K01', '2028-09-30', '10', '1', '31.5', '48', '2.5', '5', '30049099']);
    expect(rows[5].sublist(0, 7), ['Calcium + D3', "15's", 'CAL26K07', '08/28', '6', '', '72.25']);
    expect(rows[6][2], '4412', reason: 'a whole number has no decimals');
  });

  test('an Excel bill becomes purchase lines matched to the products', () async {
    final svc = await demoShop();
    await svc.staff();
    final table = PurchaseService.readBillData('SB-2611-0042.xlsx', bytes);
    expect(table['headers'], ['Item Name', 'Pack', 'Batch No', 'Exp Date', 'Qty', 'Free', 'PTR', 'MRP', 'Disc%', 'GST%', 'HSN']);
    final mapping = trade.guessMapping([for (final h in table['headers']! as List) '$h']);
    final lines = svc.purchases.importLines(table, mapping);
    expect(lines, hasLength(3));
    expect(lines[0]['matched'], 'Allergy Relief 10 mg');
    expect(lines[0]['expiry'], '2028-09-30');
    expect(lines[0]['qty'], '10', reason: 'as typed in the file; the bill form checks it');
    expect(lines[1]['matched'], 'Calcium + D3');
    expect(lines[1]['expiry'], '2028-08-31', reason: 'a month without a day is its last day');
    expect(lines[2]['productId'], isNull, reason: 'a product the shop does not have yet');
    expect(lines[2]['expiry'], '2029-03-31');
  });

  test('files that are not Excel workbooks are refused with a clear message', () {
    expect(() => PurchaseService.readBillData('bill.xlsx', [1, 2, 3, 4]),
        throwsA(isA<ServiceError>().having((e) => e.message, 'message', contains('Excel'))));
    final notExcel = ZipEncoder().encodeBytes(Archive()..addFile(ArchiveFile.string('readme.txt', 'hello')));
    expect(() => PurchaseService.readBillData('bill.xlsx', notExcel),
        throwsA(isA<ServiceError>().having((e) => e.message, 'message', contains('not an Excel'))));
    expect(() => PurchaseService.readBillData('bill.xls', [1, 2, 3]),
        throwsA(isA<ServiceError>().having((e) => e.message, 'message', contains('.xls file'))));
  });
}
