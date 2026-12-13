/// Printable documents as PDF: the invoice on A4 or an
/// 80 mm receipt roll, and a sheet of barcode labels. Pure Dart, so phones, the PC and tests build the same
/// bytes; the screens print, save or share them.
library;

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';

/// The fonts documents are set in (Roboto, which has the rupee sign); the screens load them from the app.
class PrintFonts {
  const PrintFonts(this.regular, this.bold);

  /// From the raw TTF bytes.
  factory PrintFonts.fromBytes(ByteData regular, ByteData bold) => PrintFonts(pw.Font.ttf(regular), pw.Font.ttf(bold));

  final pw.Font regular;
  final pw.Font bold;

  pw.ThemeData theme(double size) => pw.ThemeData.withFont(base: regular, bold: bold).copyWith(
        defaultTextStyle: pw.TextStyle(font: regular, fontBold: bold, fontSize: size),
      );
}

enum InvoiceFormat { a4, receipt }

/// '10 tab', '2 strip' or plain '3'.
/// '2 strips', '1 tab', or just '3' for single items.
String qtyText(Json line) {
  final qty = line.integer('qty');
  final unit = line.str('unitLabel');
  return unit.isEmpty ? '$qty' : counted(qty, unit);
}

String _pct(int bp) => bp % 100 == 0 ? '${bp ~/ 100}' : (bp / 100).toStringAsFixed(bp % 10 == 0 ? 1 : 2);

/// '5%' for a discounted line, '—' otherwise.
String discText(Json line) => line.bp('disc') == 0 ? '—' : '${_pct(line.bp('disc'))}%';

String _join(List<String> parts, [String by = ' ']) => parts.where((p) => p.trim().isNotEmpty).join(by);

// ---- invoice --------------------------------------------------------------------------------------------------

/// The customer's copy of a bill (billing.invoice), as a PDF.
Future<Uint8List> invoicePdf(Json invoice, PrintFonts fonts, {InvoiceFormat format = InvoiceFormat.a4}) {
  final receipt = format == InvoiceFormat.receipt;
  final doc = pw.Document(title: invoice.obj('sale').str('id'), author: invoice.obj('store').str('name'),
      theme: fonts.theme(receipt ? 7.5 : 9.5));
  final pageFormat = receipt ? PdfPageFormat.roll80.copyWith(marginLeft: 8, marginRight: 8, marginTop: 10, marginBottom: 10)
      : PdfPageFormat.a4.copyWith(marginLeft: 36, marginRight: 36, marginTop: 36, marginBottom: 36);
  final body = receipt ? _receipt(invoice) : _a4(invoice);
  if (receipt) {
    // A roll has no page breaks: one tall page.
    doc.addPage(pw.Page(pageFormat: pageFormat, build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: body)));
  } else {
    doc.addPage(pw.MultiPage(pageFormat: pageFormat, build: (_) => body,
        footer: (context) => pw.Align(alignment: pw.Alignment.centerRight,
            child: pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)))));
  }
  return doc.save();
}

const _muted = PdfColors.grey700;
const _rule = PdfColors.grey300;

int _sum(List<Json> lines, String key) => lines.fold(0, (total, l) => total + l.money(key));

List<(String, String, bool)> _totals(Json invoice) {
  final totals = invoice.obj('sale').obj('totals');
  final lines = invoice.objects('lines');
  return [
    ('Subtotal', inr(totals.money('subtotal')), false),
    if (totals.money('discount') != 0) ('Discount', '−${inr(totals.money('discount'))}', false),
    if (invoice.flag('intra')) ...[
      ('CGST', inr(_sum(lines, 'cgst')), false),
      ('SGST', inr(_sum(lines, 'sgst')), false),
    ] else
      ('IGST', inr(_sum(lines, 'igst')), false),
    if (totals.integer('redeem') != 0) ('Points redeemed', '−${inr(pointsToPaise(totals.integer('redeem')))}', false),
    ('Total', inr(totals.money('total')), true),
  ];
}

/// The licence numbers by form ('DL 20: TS/1 · 21: TS/2'); a store saved with one number shows that.
String _licenceLine(Json store) {
  final licences = store.objects('licences');
  if (licences.isEmpty) return store.str('drugLicense').isEmpty ? '' : 'DL ${store.str('drugLicense')}';
  return 'DL ${[for (final l in licences) '${l.str('form')}: ${l.str('number')}'].join(' · ')}';
}

/// The store's lines under its name: address; phone and GSTIN; licences; pharmacist.
List<String> storeLines(Json store) => [
      _join([store.str('address'), store.str('city'), store.str('state'), store.str('pincode')]),
      _join([
        if (store.str('phone').isNotEmpty) 'Ph ${store.str('phone')}',
        if (store.str('gstin').isNotEmpty) 'GSTIN ${store.str('gstin')}',
      ], ' · '),
      if (_licenceLine(store).isNotEmpty) _licenceLine(store),
      if (store.str('pharmacistName').isNotEmpty)
        'Pharmacist: ${store.str('pharmacistName')}'
            '${store.str('pharmacistRegNo').isEmpty ? '' : ' (Reg. ${store.str('pharmacistRegNo')})'}',
    ].where((l) => l.isNotEmpty).toList();

/// The item as printed: its name, marked Rx (Schedule H), Rx H1 or Rx X.
String itemName(Json line) => switch (line.str('schedule')) {
      'H' => '${line.str('name')} (Rx)',
      'H1' => '${line.str('name')} (Rx H1)',
      'X' => '${line.str('name')} (Rx X)',
      _ => line.str('name'),
    };

List<String> _bankLines(Json bank) => [
      bank.str('accountHolder'),
      _join([bank.str('bankName'), bank.str('branch')]),
      if (bank.str('accountNumber').isNotEmpty) 'A/c ${bank.str('accountNumber')} (${bank.str('accountType')})',
      if (bank.str('ifsc').isNotEmpty) 'IFSC ${bank.str('ifsc')}',
      if (bank.str('upiId').isNotEmpty) 'UPI ${bank.str('upiId')}',
    ].where((l) => l.trim().isNotEmpty).toList();

/// The bill's own lines: number and date, customer, patient address and doctor for a register bill, who billed.
List<String> billLines(Json invoice) {
  final sale = invoice.obj('sale');
  final customer = invoice['customer'] is Map ? invoice.obj('customer') : null;
  final register = sale.obj('register');
  final patient = register.obj('patient');
  final prescriber = register.obj('prescriber');
  return [
    '${sale.str('id')} · ${sale.str('date')} · ${sale.str('payment')} (${sale.str('status')})',
    _join(['Customer: ${sale.str('customerName')}', if (customer != null) customer.str('phone'),
      if (customer != null && customer.str('gstin').isNotEmpty) 'GSTIN ${customer.str('gstin')}'], ' · '),
    if (patient.str('address').isNotEmpty) 'Patient address: ${patient.str('address')}',
    if (sale.str('doctorName').isNotEmpty)
      _join(['Doctor: Dr ${sale.str('doctorName')}',
        if (prescriber.str('registration').isNotEmpty) 'Reg. ${prescriber.str('registration')}',
        if (prescriber.str('address').isNotEmpty) prescriber.str('address')], ' · '),
    'Billed by: ${sale.obj('soldBy').str('name', '—')}',
  ];
}

List<String> _returnLines(Json invoice) => [
      for (final r in invoice.objects('returns'))
        'Returned ${r.str('date')} (${r.str('id')}): ${inr(r.money('total'))} · ${r.str('refundMode')}',
    ];

List<pw.Widget> _a4(Json invoice) {
  final sale = invoice.obj('sale');
  final store = invoice.obj('store');
  final lines = invoice.objects('lines');
  const right = pw.Alignment.centerRight;
  pw.Widget cell(String text, {bool bold = false, pw.Alignment align = pw.Alignment.centerLeft, String? small}) =>
      pw.Container(
        alignment: align,
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 3),
        child: small == null
            ? pw.Text(text, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null))
            : pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text(text),
                pw.Text(small, style: const pw.TextStyle(fontSize: 7.5, color: _muted)),
              ]),
      );
  return [
    pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      pw.Expanded(
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(store.str('name'), style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          for (final l in storeLines(store)) pw.Text(l, style: const pw.TextStyle(color: _muted)),
        ]),
      ),
      pw.Text(invoice.str('title'), style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
    ]),
    pw.SizedBox(height: 12),
    for (final l in billLines(invoice)) pw.Text(l),
    pw.SizedBox(height: 10),
    pw.Table(
      columnWidths: const {
        0: pw.FlexColumnWidth(4), 1: pw.FlexColumnWidth(1.1), 2: pw.FlexColumnWidth(1.2), 3: pw.FlexColumnWidth(0.8),
        4: pw.FlexColumnWidth(0.7), 5: pw.FlexColumnWidth(1.3), 6: pw.FlexColumnWidth(1.3),
      },
      border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: _rule, width: 0.5),
          bottom: pw.BorderSide(color: _rule, width: 0.5)),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            cell('Item', bold: true), cell('Qty', bold: true, align: right), cell('Rate', bold: true, align: right),
            cell('Disc', bold: true, align: right), cell('GST', bold: true, align: right),
            cell('Taxable', bold: true, align: right), cell('Amount', bold: true, align: right),
          ],
        ),
        for (final l in lines)
          pw.TableRow(children: [
            cell(itemName(l), small: 'HSN ${l.str('hsn')} · Batch ${l.str('batch')} · Exp ${l.str('expiry')}'),
            cell(qtyText(l), align: right), cell(inr(l.money('price')), align: right), cell(discText(l), align: right),
            cell('${l.integer('gst')}%', align: right), cell(inr(l.money('taxable')), align: right),
            cell(inr(l.money('taxable') + l.money('tax')), align: right),
          ]),
      ],
    ),
    pw.SizedBox(height: 8),
    pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.SizedBox(
        width: 220,
        child: pw.Column(children: [
          for (final (label, value, bold) in _totals(invoice))
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
              child: pw.Row(children: [
                pw.Expanded(child: pw.Text(label, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null,
                    fontSize: bold ? 11 : null))),
                pw.Text(value, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null, fontSize: bold ? 11 : null)),
              ]),
            ),
        ]),
      ),
    ),
    pw.SizedBox(height: 6),
    pw.Text('Points earned: ${sale.integer('earned')}'),
    for (final l in _returnLines(invoice)) pw.Text(l, style: const pw.TextStyle(color: _muted, fontSize: 8)),
    if (invoice.flag('hasBank')) ...[
      pw.SizedBox(height: 10),
      pw.Text('Pay to', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      for (final l in _bankLines(invoice.obj('bank'))) pw.Text(l),
    ],
    pw.SizedBox(height: 14),
    pw.Text('Thank you for choosing ${store.str('name')}.', style: const pw.TextStyle(color: _muted)),
  ];
}

List<pw.Widget> _receipt(Json invoice) {
  final store = invoice.obj('store');
  final sale = invoice.obj('sale');
  pw.Widget pair(String left, String right, {bool bold = false}) => pw.Row(children: [
        pw.Expanded(child: pw.Text(left, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null))),
        pw.Text(right, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null)),
      ]);
  // A new widget each time: a pdf widget keeps its layout, so one instance cannot appear twice.
  pw.Widget divider() => pw.Divider(height: 8, thickness: 0.5, color: PdfColors.grey600, borderStyle: pw.BorderStyle.dashed);
  return [
    pw.Text(store.str('name'), textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
    for (final l in storeLines(store)) pw.Text(l, textAlign: pw.TextAlign.center),
    pw.SizedBox(height: 4),
    pw.Text(invoice.str('title'), textAlign: pw.TextAlign.center, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
    divider(),
    for (final l in billLines(invoice)) pw.Text(l),
    divider(),
    for (final l in invoice.objects('lines')) ...[
      pw.Text(itemName(l), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      pair('${qtyText(l)} × ${inr(l.money('price'))}${l.bp('disc') == 0 ? '' : ' −${discText(l)}'} · GST ${l.integer('gst')}%',
          inr(l.money('taxable') + l.money('tax'))),
      pw.Text('Batch ${l.str('batch')} · Exp ${l.str('expiry')} · HSN ${l.str('hsn')}',
          style: const pw.TextStyle(fontSize: 6.5, color: _muted)),
      pw.SizedBox(height: 2),
    ],
    divider(),
    for (final (label, value, bold) in _totals(invoice)) pair(label, value, bold: bold),
    pw.SizedBox(height: 3),
    pw.Text('Points earned: ${sale.integer('earned')}'),
    for (final l in _returnLines(invoice)) pw.Text(l),
    if (invoice.flag('hasBank')) ...[
      divider(),
      pw.Text('Pay to', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
      for (final l in _bankLines(invoice.obj('bank'))) pw.Text(l),
    ],
    divider(),
    pw.Text('Thank you for choosing ${store.str('name')}.', textAlign: pw.TextAlign.center),
  ];
}

// ---- labels ---------------------------------------------------------------------------------------------------

const maxLabels = 600;

/// The barcode to draw for a product code, and the data it encodes: EAN-13 for 13-digit codes (and 14-digit
/// GTINs starting with 0), Code 128 for any other manufacturer code, none when there is no code.
(pw.Barcode, String)? barcodeFor(String code) {
  final ean = code.length == 14 && code.startsWith('0') ? code.substring(1) : code;
  if (RegExp(r'^\d{13}$').hasMatch(ean) && pw.Barcode.ean13().isValid(ean)) return (pw.Barcode.ean13(), ean);
  if (code.isNotEmpty && pw.Barcode.code128().isValid(code)) return (pw.Barcode.code128(), code);
  return null;
}

const _perRow = 4;
const _gap = 2 * PdfPageFormat.mm;

/// A sheet of 48 × 30 mm labels on A4, four across and nine down: name, barcode, batch, expiry and MRP,
/// [label.copies] of each (at most [maxLabels] in all).
Future<Uint8List> labelsPdf(String storeName, List<Json> labels, PrintFonts fonts) {
  final cells = <pw.Widget>[];
  outer:
  for (final label in labels) {
    for (var i = 0; i < (label.integer('copies', 1) < 1 ? 1 : label.integer('copies', 1)); i++) {
      if (cells.length >= maxLabels) break outer;
      cells.add(_label(storeName, label, fonts));
    }
  }
  final rows = [
    for (var i = 0; i < cells.length; i += _perRow)
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: _gap),
        child: pw.Row(children: [
          for (final (n, cell) in cells.sublist(i, i + _perRow > cells.length ? cells.length : i + _perRow).indexed) ...[
            if (n > 0) pw.SizedBox(width: _gap),
            cell,
          ],
        ]),
      ),
  ];
  final doc = pw.Document(title: 'Barcode labels', theme: fonts.theme(7));
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4.copyWith(marginLeft: 5 * PdfPageFormat.mm, marginRight: 5 * PdfPageFormat.mm,
        marginTop: 4 * PdfPageFormat.mm, marginBottom: 4 * PdfPageFormat.mm),
    build: (_) => [
      ...rows,
      if (cells.length >= maxLabels) pw.Text('Only the first $maxLabels labels are printed.'),
    ],
  ));
  return doc.save();
}

pw.Widget _label(String storeName, Json label, PrintFonts fonts) {
  final code = label.str('barcode');
  final barcode = barcodeFor(code);
  final name = label.str('name');
  return pw.Container(
    width: 48 * PdfPageFormat.mm,
    height: 30 * PdfPageFormat.mm,
    padding: const pw.EdgeInsets.all(2 * PdfPageFormat.mm),
    decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300, width: 0.5)),
    child: pw.Column(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
      pw.Text(name.length > 34 ? name.substring(0, 34) : name, maxLines: 1,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 7.5)),
      if (barcode == null)
        pw.Text(code.isEmpty ? 'no barcode' : code)
      else
        pw.BarcodeWidget(barcode: barcode.$1, data: barcode.$2,
            width: 40 * PdfPageFormat.mm, height: 13 * PdfPageFormat.mm, textStyle: pw.TextStyle(font: fonts.regular, fontSize: 6.5)),
      pw.Text('B ${label.str('batch', '—')} · Exp ${label.str('expiry', '—')} · MRP ${inr(label.money('mrp'))}',
          style: const pw.TextStyle(fontSize: 6)),
      pw.Text(storeName, maxLines: 1, style: const pw.TextStyle(fontSize: 6, color: _muted)),
    ]),
  );
}
