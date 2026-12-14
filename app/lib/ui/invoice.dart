/// The invoice of a bill, as the customer's copy shows it, with printing (A4 or an 80 mm receipt), PDF and
/// sharing, and the prescription kept with the bill.
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import '../platform/files.dart';
import '../print/documents.dart';
import 'printing.dart';
import 'state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'widgets.dart';
import 'words.dart';

export '../print/documents.dart' show discText, qtyText;

/// The paper last printed on (Ctrl+P on New Sale uses it again).
var lastInvoiceFormat = InvoiceFormat.a4;

/// Shows the invoice of [saleId]; [print] sends it to the printer first (Save and print on New Sale).
Future<void> showInvoice(BuildContext context, String saleId, {bool print = false}) async {
  final api = AppScope.of(context, listen: false).api;
  final invoice = await guard(context, () => api.record('billing.invoice', {'saleId': saleId}));
  if (invoice == null || !context.mounted) return;
  if (print) {
    await printInvoice(context, invoice, format: lastInvoiceFormat);
    if (!context.mounted) return;
  }
  await showDialog<void>(context: context, builder: (_) => InvoiceDialog(invoice));
}

class InvoiceDialog extends StatelessWidget {
  const InvoiceDialog(this.invoice, {super.key});

  final Json invoice;

  @override
  Widget build(BuildContext context) {
    final sale = invoice.obj('sale');
    final store = invoice.obj('store');
    final bank = invoice.obj('bank');
    final totals = sale.obj('totals');
    final lines = invoice.objects('lines');
    final intra = invoice.flag('intra');
    int sum(String key) => lines.fold(0, (total, l) => total + l.money(key));
    Widget row(String label, String value, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text(label, style: bold ? TextStyles.h2 : null)),
            Text(value, style: bold ? TextStyles.h2 : null),
          ]),
        );
    final soldBy = sale.obj('soldBy');
    return AlertDialog(
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(store.str('name')),
        Text(invoice.str('title'), style: TextStyles.small),
      ]),
      scrollable: true,
      content: SizedBox(
        width: 560,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${sale.str('id')} · ${sale.str('date')} · ${sale.str('payment')} (${sale.str('status')})'),
          Text(context.l.invoiceCustomer(sale.str('customerName'))),
          if (sale.str('doctorName').isNotEmpty) Text(context.l.doctorDr(sale.str('doctorName'))),
          Text(context.l.billedBy(soldBy.str('name', '—')), style: TextStyles.muted),
          const Divider(height: 24),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(l.str('name'), style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('${context.l.batchLine(qtyText(l), inr(l.money('price')), l.str('batch'), l.str('expiry'),
                        l.integer('gst'))}${l.bp('disc') == 0 ? '' : context.l.discSuffix(discText(l))}',
                        style: TextStyles.small),
                  ]),
                ),
                Text(inr(l.money('taxable') + l.money('tax'))),
              ]),
            ),
          const Divider(height: 24),
          row(context.l.subtotal, inr(totals.money('subtotal'))),
          row(context.l.discount, '-${inr(totals.money('discount'))}'),
          if (intra) ...[row(context.l.cgst, inr(sum('cgst'))), row(context.l.sgst,
              inr(sum('sgst')))] else row(context.l.igst, inr(sum('igst'))),
          if (totals.integer('redeem') != 0) row(context.l.pointsRedeemed,
              '-${inr(pointsToPaise(totals.integer('redeem')))}'),
          row(context.l.total, inr(totals.money('total')), bold: true),
          const SizedBox(height: 6),
          Text(context.l.pointsEarned(sale.integer('earned')), style: TextStyles.muted),
          for (final r in invoice.objects('returns'))
            Text(context.l.returnedOn(inr(r.money('total')), r.str('date'), r.str('refundMode')), style: TextStyles.muted),
          if (invoice.flag('hasBank')) ...[
            const SizedBox(height: 12),
            Text(context.l.payTo, style: TextStyle(fontWeight: FontWeight.w600)),
            Text('${bank.str('accountHolder')} — ${bank.str('bankName')}'),
            Text(context.l.aCIfsc(bank.str('accountNumber'), bank.str('ifsc'))),
            if (bank.str('upiId').isNotEmpty) Text(context.l.upi(bank.str('upiId'))),
          ],
          for (final a in invoice.objects('attachments'))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [
                const Icon(Icons.attach_file, size: 16, color: Palette.muted),
                Expanded(child: Text(context.l.invoicePrescription(a.str('filename')), style: TextStyles.muted)),
                TextButton(onPressed: () => openPrescription(context, a.integer('id')), child: Text(context.l.open)),
                TextButton(onPressed: () => savePrescription(context, a.integer('id')), child: Text(context.l.saveCopy)),
              ]),
            ),
        ]),
      ),
      actionsOverflowButtonSpacing: 8,
      actions: [
        TextButton(onPressed: () => shareInvoice(context, invoice),
            child: Text(isWide(context) ? context.l.savePdf : context.l.share)),
        OutlinedButton(
          onPressed: () {
            lastInvoiceFormat = InvoiceFormat.receipt;
            printInvoice(context, invoice, format: InvoiceFormat.receipt);
          },
          child: Text(context.l.receipt80Mm),
        ),
        FilledButton.icon(
          onPressed: () {
            lastInvoiceFormat = InvoiceFormat.a4;
            printInvoice(context, invoice);
          },
          icon: const Icon(Icons.print_outlined, size: 18),
          label: Text(context.l.printA4),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.close)),
      ],
    );
  }
}

/// Opens a prescription kept with a bill in the device's photo or PDF viewer.
Future<void> openPrescription(BuildContext context, int attachmentId) async {
  final api = AppScope.of(context, listen: false).api;
  final found = await guard(context, () => api.record('billing.attachment', {'attachmentId': attachmentId}));
  if (found == null || !context.mounted) return;
  final problem = await openBytes(found.str('name'), (found['data']! as List).cast<int>());
  if (problem != null && context.mounted) {
    await showMessage(context, context.l.couldNotOpenThePrescription, context.l.useSaveCopyInstead(problem));
  }
}

/// Saves a copy of a prescription attached to a bill (to open it, or send it on).
Future<void> savePrescription(BuildContext context, int attachmentId) async {
  final api = AppScope.of(context, listen: false).api;
  final found = await guard(context, () => api.record('billing.attachment', {'attachmentId': attachmentId}));
  if (found == null || !context.mounted) return;
  await saveBytes(context, found.str('name'), (found['data']! as List).cast<int>());
}
