/// Taking items back from a bill: stock returns to the same batch, and the refund is paid in cash or taken
/// off the customer's dues (credit bills only).
library;

import 'package:flutter/material.dart';

import '../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/trade.dart' as trade;
import 'invoice.dart' show qtyText;
import 'state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'widgets.dart';
import 'words.dart';

/// Opens the return form for [saleId]; true when a return was saved.
Future<bool> returnItems(BuildContext context, String saleId) async {
  final api = AppScope.of(context, listen: false).api;
  final found = await guard(context, () => api.record('billing.returnable', {'saleId': saleId}));
  if (found == null || !context.mounted) return false;
  final record = await showDialog<Json>(context: context, builder: (_) => _ReturnDialog(saleId, found));
  if (record == null || !context.mounted) return false;
  final verb = record.str('refundMode') == 'Cash' ? context.l.refund : context.l.adjustedAgainstDues;
  AppScope.of(context, listen: false).dataChanged();
  toast(context, context.l.returnSaved(record.str('id'), verb, inr(record.money('total'))));
  return true;
}

class _ReturnDialog extends StatefulWidget {
  const _ReturnDialog(this.saleId, this.returnable);

  final String saleId;
  final Json returnable;

  @override
  State<_ReturnDialog> createState() => _ReturnDialogState();
}

class _ReturnDialogState extends State<_ReturnDialog> {
  late final Json sale = widget.returnable.obj('sale');
  late final List<Json> lines = widget.returnable.objects('lines');
  late final _qty = [for (final _ in lines) TextEditingController(text: '0')];
  late final bool credit = sale.str('status') == 'Credit';
  late String _mode = credit ? trade.refundModes.last : 'Cash';
  String? _error;
  var _busy = false;

  @override
  void dispose() {
    for (final c in _qty) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final items = <Json>[];
    for (var i = 0; i < lines.length; i++) {
      final qty = int.tryParse(_qty[i].text.trim().isEmpty ? '0' : _qty[i].text.trim());
      if (qty == null || qty < 0) {
        setState(() => _error = context.l.enterWholeNumbersSentence);
        return;
      }
      items.add({'index': lines[i].integer('index'), 'qty': qty});
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final api = AppScope.of(context, listen: false).api;
      final record = await api.record('billing.returnItems', {'saleId': widget.saleId, 'items': items, 'refundMode': _mode});
      if (mounted) Navigator.pop(context, record);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = shownError(context, error.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.l.returnItemsFrom(widget.saleId)),
        scrollable: true,
        content: SizedBox(
          width: 520,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${sale.str('date')} · ${sale.str('customerName')} · ${inr(sale.money('total'))} · ${sale.str('payment')}',
                style: TextStyles.muted),
            const SizedBox(height: 12),
            for (var i = 0; i < lines.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(lines[i].str('name'), style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(context.l.batchSoldCanReturn(lines[i].str('batch'), qtyText(lines[i]), lines[i].integer('left')),
                          style: TextStyles.small),
                    ]),
                  ),
                  SizedBox(
                    width: 90,
                    child: TextField(
                      controller: _qty[i],
                      enabled: lines[i].integer('left') > 0,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      // Shows 'Return'; a screen reader also hears which product, as each line has one.
                      decoration: InputDecoration(
                          label: Text(context.l.returnWord,
                              semanticsLabel: context.l.returnQuantityOf(lines[i].str('name')))),
                      onSubmitted: (_) => _busy ? null : _save(),
                    ),
                  ),
                ]),
              ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _mode,
              decoration: InputDecoration(labelText: context.l.refund),
              items: [for (final m in credit ? trade.refundModes : const ['Cash']) DropdownMenuItem(value: m, child: Text(m))],
              onChanged: (m) => setState(() => _mode = m ?? 'Cash'),
            ),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_error!)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.cancel)),
          FilledButton(onPressed: _busy ? null : _save, child: Text(context.l.saveReturn)),
        ],
      );
}
