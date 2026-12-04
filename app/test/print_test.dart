// Invoices and label sheets as PDF, built from the demo shop's records with the bundled Roboto fonts.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/domain/json.dart';
import 'package:phoebix/print/documents.dart';
import 'package:phoebix/services/container.dart';

import 'support.dart';

PrintFonts fonts() => PrintFonts.fromBytes(
    ByteData.sublistView(File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync()),
    ByteData.sublistView(File('assets/fonts/Roboto-Bold.ttf').readAsBytesSync()));

/// Pages in a PDF, counted from its page objects.
int pageCount(Uint8List pdf) => RegExp(r'/Type\s*/Page[^s]').allMatches(String.fromCharCodes(pdf)).length;

void main() {
  late Services svc;
  late String saleId;

  setUp(() async {
    svc = await demoShop();
    await svc.admin();
    final lines = [
      for (final p in svc.inventory.products().take(6))
        if (batchesOf(p).any((b) => (b['stock']! as int) > 2))
          {'productId': p['id'], 'batchId': batchesOf(p).firstWhere((b) => (b['stock']! as int) > 2)['id'], 'qty': 2},
    ];
    saleId = svc.billing.checkout({'lines': lines}, 'Cash')['id']! as String;
  });

  test('an invoice prints on A4 and on an 80 mm roll', () async {
    final invoice = svc.billing.invoice(saleId);
    final a4 = await invoicePdf(invoice, fonts());
    final roll = await invoicePdf(invoice, fonts(), format: InvoiceFormat.receipt);
    for (final pdf in [a4, roll]) {
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
      expect(pageCount(pdf), 1);
    }
    // 80 mm wide is 226.77 points.
    expect(String.fromCharCodes(roll), contains('/MediaBox[0 0 226.77'));
  });

  test('a long bill runs on to more A4 pages', () async {
    final invoice = svc.billing.invoice(saleId);
    final line = invoice.objects('lines').first;
    final long = {...invoice, 'lines': List.filled(80, line)};
    expect(pageCount(await invoicePdf(long, fonts())), greaterThan(1));
  });

  test('labels: one per copy, with in-store EAN-13 barcodes given where missing', () async {
    final product = svc.inventory.products().firstWhere((p) => '${p['barcode'] ?? ''}'.isEmpty,
        orElse: () => svc.inventory.products().first);
    final labels = svc.purchases.labelsForProducts([product['id']! as String], copies: 3);
    expect(labels.single['copies'], 3);
    final code = labels.single['barcode']! as String;
    expect(barcodeFor(code), isNotNull, reason: 'every label gets a scannable code');
    final pdf = await labelsPdf('Phoebix Pharmacy', labels, fonts());
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
    expect(pageCount(pdf), 1);
    final many = await labelsPdf('Phoebix Pharmacy', [{...labels.single, 'copies': 2000}], fonts());
    expect(pageCount(many), (maxLabels / 36).ceil(), reason: 'at most $maxLabels labels, 36 to a sheet');
  });

  test('which barcode a code gets', () {
    expect(barcodeFor('8901234567890')!.$2, '8901234567890');
    expect(barcodeFor('08901234567890')!.$2, '8901234567890', reason: 'a GTIN-14 with a leading 0 is an EAN-13');
    expect(barcodeFor('ABC-123')!.$2, 'ABC-123', reason: 'other codes print as Code 128');
    expect(barcodeFor(''), isNull);
    expect(qtyText({'qty': 10, 'unitLabel': 'tab'}), '10 tabs');
    expect(qtyText({'qty': 1, 'unitLabel': 'strip'}), '1 strip');
    expect(qtyText({'qty': 3, 'unitLabel': ''}), '3');
    expect(discText({'disc': 550}), '5.5%');
    expect(discText({'disc': 0}), '—');
  });
}
