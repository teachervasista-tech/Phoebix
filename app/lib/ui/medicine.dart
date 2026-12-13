/// Medicine info (Ctrl+I) and substitutes (Alt+S), opened from New Sale and Inventory.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/compliance.dart';

import '../api/api.dart';
import 'package:phoebix_core/barcodes.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' show formatStock, isExpired;
import 'state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'widgets.dart';

typedef AddToBill = void Function(String productId);

String _pct(int bp) => bp % 100 == 0 ? '${bp ~/ 100}' : (bp / 100).toString();

Future<void> showMedicineInfo(BuildContext context, String productId, {AddToBill? onAdd}) async {
  final api = AppScope.of(context, listen: false).api;
  final info = await guard(context, () => api.record('inventory.medicineInfo', {'productId': productId}));
  if (info == null || !context.mounted) return;
  await showDialog<void>(context: context, builder: (_) => _InfoDialog(info, onAdd));
}

class _InfoDialog extends StatefulWidget {
  const _InfoDialog(this.info, this.onAdd);

  final Json info;
  final AddToBill? onAdd;

  @override
  State<_InfoDialog> createState() => _InfoDialogState();
}

class _InfoDialogState extends State<_InfoDialog> {
  late final Json p = widget.info.obj('product');
  late final _limits = {
    'reorder': TextEditingController(text: '${p.integer('reorder')}'),
    'min': TextEditingController(text: '${p.integer('minStock')}'),
    'max': TextEditingController(text: '${p.integer('maxStock')}'),
    'disc': TextEditingController(text: _pct(p.bp('maxDiscount', 10000))),
  };
  String? _error;

  @override
  void dispose() {
    for (final c in _limits.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final state = AppScope.of(context, listen: false);
    try {
      await state.api.call('inventory.setLimits', {'productId': p.str('id'), 'reorder': _limits['reorder']!.text,
          'minStock': _limits['min']!.text, 'maxStock': _limits['max']!.text, 'maxDiscount': _limits['disc']!.text});
    } on ApiError catch (error) {
      setState(() => _error = error.message);
      return;
    }
    state.dataChanged();
    if (!mounted) return;
    toast(context, 'Limits saved for ${p.str('name')}.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final admin = AppScope.of(context, listen: false).isAdmin;
    final perPack = p.integer('unitsPerPack', 1);
    final margin = info['margin'];
    final facts = [
      ('Composition', p.str('composition').isEmpty ? '— (add it with Inventory → Edit product)' : p.str('composition')),
      ('Manufacturer', p.str('manufacturer', '—')),
      ('Brand · pack', p.str('brand').isEmpty ? '—' : p.str('brand')),
      ('Category', p.str('category')),
      ('Schedule', scheduleLabels[p.str('schedule')] ?? p.str('schedule')),
      ('HSN · GST', '${p.str('hsn').isEmpty ? '—' : p.str('hsn')} · ${p.integer('gst')}%'),
      ('Price · MRP', '${inr(p.money('price'))} · ${inr(p.money('mrp'))} per pack'),
      ('Stock', '${info.str('stockText')}${info.flag('belowMin') ? '  (below minimum)' : ''}'
          '${info.flag('aboveMax') ? '  (above maximum)' : ''}'),
      ('Margin on last purchase', margin == null ? '—' : '$margin%'),
      ('Barcode', p.str('barcode').isEmpty ? '—' : displayBarcode(p.str('barcode'))),
    ];
    // A phone has no room for the tables: each row is a short paragraph of 'Heading value' pairs instead.
    final narrow = MediaQuery.sizeOf(context).width < 600;
    Widget table(List<String> headings, List<List<String>> rows, {Set<int> warn = const {}}) => narrow
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < rows.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Palette.line))),
                child: Text.rich(TextSpan(
                  style: warn.contains(i) ? const TextStyle(color: Palette.coral) : null,
                  children: [
                    TextSpan(text: rows[i].first, style: const TextStyle(fontWeight: FontWeight.w600)),
                    for (var c = 1; c < rows[i].length; c++) ...[
                      TextSpan(text: ' · ${headings[c]} ', style: TextStyles.muted),
                      TextSpan(text: rows[i][c]),
                    ],
                  ],
                )),
              ),
          ])
        : SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowHeight: 32,
            dataRowMinHeight: 30,
            dataRowMaxHeight: 36,
            columns: [for (final h in headings) DataColumn(label: Text(h))],
            rows: [
              for (var i = 0; i < rows.length; i++)
                DataRow(cells: [
                  for (final c in rows[i])
                    DataCell(Text(c, style: warn.contains(i) ? const TextStyle(color: Palette.coral) : null)),
                ]),
            ],
          ),
        );
    final batches = p.objects('batches');
    final history = info.objects('history');
    return AlertDialog(
      title: Text(p.str('name')),
      scrollable: true,
      content: SizedBox(
        width: 640,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final (label, value) in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              // On a phone the label sits above its value, which then has the full width (long barcodes stay whole).
              child: narrow
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(label, style: TextStyles.small),
                      Text(value),
                    ])
                  : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 170, child: Text(label, style: TextStyles.muted)),
                      Expanded(child: Text(value)),
                    ]),
            ),
          const SizedBox(height: 12),
          const Text('Batches', style: TextStyles.h2),
          table(['Batch', 'Expiry', 'Stock', 'Cost/pack', 'Bought from'], [
            for (final b in batches)
              // 'expired' in words too, not only the warning colour.
              [b.str('batch'), '${b.str('expiry')}${isExpired(b.str('expiry')) ? ' (expired)' : ''}',
                formatStock(b.integer('stock'), perPack),
                b.money('purchaseRate') == 0 ? '—' : inr(b.money('purchaseRate')),
                b.str('distributor').isEmpty ? '—' : b.str('distributor')],
          ], warn: {for (var i = 0; i < batches.length; i++) if (isExpired(batches[i].str('expiry'))) i}),
          const SizedBox(height: 12),
          const Text('Purchase history', style: TextStyles.h2),
          if (history.isEmpty) const EmptyNote('Not bought through Purchases yet.')
          else table(['Date', 'Distributor', 'Invoice', 'Qty+free', 'Rate', 'Disc', 'Net/pack'], [
            for (final h in history)
              [h.str('date'), h.str('distributor'), h.str('invoiceNo'), '${h.integer('qty')}+${h.integer('free')}',
                inr(h.money('rate')), '${_pct(h.bp('disc'))}%', inr(h.money('landedRate'))],
          ]),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final (key, label) in const [('reorder', 'Reorder (packs)'), ('min', 'Min stock (packs)'), ('max', 'Max stock (packs)'),
                ('disc', 'Max disc %')])
              SizedBox(width: 140, child: TextField(controller: _limits[key], readOnly: !admin,
                  decoration: InputDecoration(labelText: label))),
          ]),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_error!)),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: () => showSubstitutes(context, p.str('id'), onAdd: widget.onAdd),
          child: Text('Substitutes${isWide(context) ? ' (Alt+S)' : ''}'),
        ),
        if (widget.onAdd != null)
          TextButton(onPressed: () {
            Navigator.pop(context);
            widget.onAdd!(p.str('id'));
          }, child: const Text('Add to bill')),
        if (admin) FilledButton(onPressed: _save, child: const Text('Save limits')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }
}

Future<void> showSubstitutes(BuildContext context, String productId, {AddToBill? onAdd}) async {
  final api = AppScope.of(context, listen: false).api;
  List<Json> found;
  Json product;
  try {
    found = await api.records('inventory.substitutes', {'productId': productId});
    product = (await api.record('inventory.medicineInfo', {'productId': productId})).obj('product');
  } on ApiError catch (error) {
    if (context.mounted) toast(context, error.message);
    return;
  }
  if (!context.mounted) return;
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Substitutes for ${product.str('name')}'),
      content: SizedBox(
        width: 600,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(product.str('composition'), style: TextStyles.muted),
          const SizedBox(height: 8),
          if (found.isEmpty) const EmptyNote('No other medicine in stock has this composition.'),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final s in found)
                ListTile(
                  dense: true,
                  enabled: s.integer('stock') > 0,
                  title: Text(s.str('name')),
                  subtitle: Text('${s.str('manufacturer', '—')} · '
                      '${formatStock(s.integer('stock'), s.integer('unitsPerPack', 1))}'),
                  trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(inr(s.money('price'))),
                        Text('${inr((s.money('price') / s.integer('unitsPerPack', 1).clamp(1, 1 << 30)).round())} / unit',
                            style: TextStyles.small),
                      ]),
                  onTap: onAdd == null ? null : () => Navigator.pop(context, s.str('id')),
                ),
            ]),
          ),
          if (onAdd != null && found.isNotEmpty)
            const Padding(padding: EdgeInsets.only(top: 6), child: Text('Tap a medicine to add it to the bill.',
                style: TextStyles.small)),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
    ),
  );
  if (chosen != null) onAdd?.call(chosen);
}
