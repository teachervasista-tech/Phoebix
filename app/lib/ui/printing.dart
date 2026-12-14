/// Printing, saving and sharing the documents from lib/print: the system print dialog on the PC and on
/// Android, a PDF file, or the share sheet (WhatsApp, email) on a phone.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'package:phoebix_core/json.dart';
import '../print/documents.dart';
import 'state.dart';
import 'widgets.dart';
import 'words.dart';

PrintFonts? _fonts;

/// Roboto from the app's assets, loaded once.
Future<PrintFonts> printFonts() async => _fonts ??= PrintFonts.fromBytes(
    await rootBundle.load('assets/fonts/Roboto-Regular.ttf'), await rootBundle.load('assets/fonts/Roboto-Bold.ttf'));

bool get _phone => Platform.isAndroid || Platform.isIOS;

/// Sends [bytes] to the print dialog; a printer problem is shown, not thrown.
Future<void> printPdf(BuildContext context, String name, Uint8List bytes, {PdfPageFormat? format}) async {
  try {
    await Printing.layoutPdf(name: name, format: format ?? PdfPageFormat.a4, onLayout: (_) async => bytes);
  } on Exception catch (error) {
    if (context.mounted) await showMessage(context, context.l.couldNotPrint, '$error');
  }
}

/// On a phone the share sheet (send the PDF on WhatsApp); on the PC, Save As.
Future<void> shareOrSavePdf(BuildContext context, String fileName, Uint8List bytes) async {
  if (_phone) {
    try {
      await Printing.sharePdf(bytes: bytes, filename: fileName);
    } on Exception catch (error) {
      if (context.mounted) await showMessage(context, context.l.couldNotShare, '$error');
    }
    return;
  }
  await saveBytes(context, fileName, bytes, mimeType: 'application/pdf');
}

Future<Uint8List> _invoiceBytes(Json invoice, InvoiceFormat format) async =>
    invoicePdf(invoice, await printFonts(), format: format);

Future<void> printInvoice(BuildContext context, Json invoice, {InvoiceFormat format = InvoiceFormat.a4}) async {
  final bytes = await _invoiceBytes(invoice, format);
  if (!context.mounted) return;
  await printPdf(context, invoice.obj('sale').str('id'), bytes,
      format: format == InvoiceFormat.receipt ? PdfPageFormat.roll80 : PdfPageFormat.a4);
}

Future<void> shareInvoice(BuildContext context, Json invoice) async {
  final bytes = await _invoiceBytes(invoice, InvoiceFormat.a4);
  if (!context.mounted) return;
  await shareOrSavePdf(context, '${invoice.obj('sale').str('id')}.pdf', bytes);
}

/// Prints a sheet of barcode labels (purchases.labelsForPurchase / labelsForProducts).
Future<void> printLabels(BuildContext context, List<Json> labels) async {
  if (labels.isEmpty) {
    await showMessage(context, context.l.barcodeLabels, context.l.thereIsNothingToPrintA);
    return;
  }
  final store = AppScope.of(context, listen: false).store.str('name');
  final bytes = await labelsPdf(store, labels, await printFonts());
  if (!context.mounted) return;
  await printPdf(context, context.l.barcodeLabels, bytes);
}
