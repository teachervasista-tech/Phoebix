/// A distributor's bill, typed line by line or imported from their Excel or CSV file, then saved into stock.
library;

import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/compliance.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';
import 'package:phoebix_core/trade.dart' as trade;
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';

const lineFields = [
  ('batch', 'Batch *', 120.0), ('expiry', 'Expiry *', 170.0), ('qty', 'Qty (packs) *', 100.0), ('free', 'Free', 80.0),
  ('rate', 'Rate/pack ₹ *', 110.0), ('disc', 'Disc %', 80.0), ('gst', 'GST %', 80.0), ('mrp', 'MRP ₹', 100.0),
  ('price', 'Sale price ₹', 110.0),
];

String productLabel(Json p) => p.str('brand').isEmpty ? p.str('name') : '${p.str('name')} · ${p.str('brand')}';

/// One line of the bill as typed (rupees and percentages as text), with what checking it found.
class PurchaseLineDraft {
  PurchaseLineDraft(this.raw);

  final Json raw;
  String? problem;
  int amount = 0;

  String get name => raw.str('matched').isNotEmpty ? raw.str('matched') : raw.str('name');
}

class PurchaseEntry extends StatefulWidget {
  const PurchaseEntry({required this.products, required this.distributors, required this.onAddDistributor, super.key});

  final List<Json> products;
  final List<Json> distributors;

  /// Opens the new-distributor form; gives the one created.
  final Future<Json?> Function() onAddDistributor;

  @override
  State<PurchaseEntry> createState() => PurchaseEntryState();
}

class PurchaseEntryState extends State<PurchaseEntry> {
  late AppState _app;
  String? _distributorId;
  Json? _summary;
  final _invoiceNo = TextEditingController();
  final _date = TextEditingController(text: today());
  var _payment = 'Credit';

  final _product = TextEditingController();
  final _productFocus = FocusNode();
  final _invoiceFocus = FocusNode();
  String? _productId;
  late final _fields = {for (final (key, _, _) in lineFields) key: TextEditingController(text: _blank(key))};
  int? _editing;
  String? _lineError;

  final _lines = <PurchaseLineDraft>[];
  final _cashDiscount = TextEditingController(text: '0');
  final _extraDiscount = TextEditingController(text: '0');
  final _creditNote = TextEditingController(text: '0');
  Json? _totals;
  String? _totalsError;
  var _asked = 0;

  static String _blank(String key) => key == 'free' || key == 'disc' ? '0' : '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context, listen: false);
  }

  @override
  void dispose() {
    for (final c in [_invoiceNo, _date, _product, _cashDiscount, _extraDiscount, _creditNote, ..._fields.values]) {
      c.dispose();
    }
    _productFocus.dispose();
    _invoiceFocus.dispose();
    super.dispose();
  }

  // ---- distributor ---------------------------------------------------------------------------------------

  Future<void> _chooseDistributor(String? id) async {
    setState(() {
      _distributorId = id;
      _summary = null;
    });
    if (id != null) {
      final summary = await guard(context, () => _app.api.record('purchases.distributorSummary', {'distributorId': id}));
      if (mounted && _distributorId == id) setState(() => _summary = summary);
    }
    _requote();
  }

  Future<void> _newDistributor() async {
    final created = await widget.onAddDistributor();
    if (created != null) await _chooseDistributor(created.str('id'));
  }

  // ---- the line form -----------------------------------------------------------------------------------------

  Json? get _chosenProduct => widget.products.where((p) => p.str('id') == _productId).firstOrNull;

  void _productChosen(String? id) {
    setState(() => _productId = id);
    final p = _chosenProduct;
    if (p == null) return;
    _fields['mrp']!.text = typedRupees(p.money('mrp'));
    _fields['price']!.text = typedRupees(p.money('price'));
    _fields['gst']!.text = '${p.integer('gst')}';
    final rates = [for (final b in p.objects('batches')) b.money('purchaseRate')].where((r) => r > 0);
    if (_fields['rate']!.text.isEmpty && rates.isNotEmpty) _fields['rate']!.text = typedRupees(rates.last);
  }

  Json _formLine() {
    final p = _chosenProduct;
    return {
      for (final e in _fields.entries) e.key: e.value.text.trim(),
      'productId': p?.str('id'),
      'name': p?.str('name') ?? _product.text.trim(),
    };
  }

  /// Checks one line with the services: its amount, or what is wrong with it.
  Future<void> _check(PurchaseLineDraft line) async {
    if (line.raw['productId'] == null || line.raw.str('productId').isEmpty) {
      line.problem = 'not matched: ${line.raw.str('name')}';
      return;
    }
    if (line.raw.str('expiryError').isNotEmpty) {
      line.problem = line.raw.str('expiryError');
      return;
    }
    try {
      final t = await _app.api.record('purchases.preview', {'request': {'lines': [line.raw]}});
      line
        ..problem = null
        ..amount = t.objects('lines').first.money('amount');
    } on ApiError catch (error) {
      line.problem = error.message;
    }
  }

  Future<void> addLine() async {
    final raw = _formLine();
    if (raw['productId'] == null) {
      setState(() => _lineError = 'Choose the product from the list (add new products in Inventory first).');
      return;
    }
    final line = PurchaseLineDraft(raw);
    await _check(line);
    if (!mounted) return;
    if (line.problem != null) {
      setState(() => _lineError = line.problem);
      return;
    }
    setState(() {
      _lineError = null;
      if (_editing != null && _editing! < _lines.length) {
        _lines[_editing!] = line;
      } else {
        _lines.add(line);
      }
      _editing = null;
      _productId = null;
      _product.clear();
      for (final e in _fields.entries) {
        e.value.text = _blank(e.key);
      }
    });
    _productFocus.requestFocus();
    _requote();
  }

  void _editLine(int index) {
    final line = _lines[index];
    final p = widget.products.where((p) => p.str('id') == line.raw.str('productId')).firstOrNull;
    setState(() {
      _editing = index;
      _productId = p?.str('id');
      _product.text = p == null ? line.raw.str('name') : productLabel(p);
      for (final e in _fields.entries) {
        e.value.text = line.raw.str(e.key);
      }
      _lineError = p == null
          ? "'${line.raw.str('name')}' is not one of the shop's products: pick the matching product above "
              '(or add it in Inventory), then Update line.'
          : null;
    });
    _productFocus.requestFocus();
  }

  void _removeLine(int index) {
    setState(() {
      _lines.removeAt(index);
      _editing = null;
    });
    _requote();
  }

  Future<void> _clear() async {
    if (_lines.isNotEmpty && !await confirm(context, 'Clear purchase', 'Remove all lines?', action: 'Clear')) return;
    _reset();
  }

  void _reset() {
    setState(() {
      _lines.clear();
      _editing = null;
      _invoiceNo.clear();
      for (final c in [_cashDiscount, _extraDiscount, _creditNote]) {
        c.text = '0';
      }
      _totals = null;
    });
    _requote();
  }

  // ---- totals and saving --------------------------------------------------------------------------------------

  Json _request(List<PurchaseLineDraft> lines) => {
        'distributorId': _distributorId,
        'invoiceNo': _invoiceNo.text,
        'date': _date.text.trim(),
        'payment': _payment,
        'cashDiscountPct': _cashDiscount.text.trim().isEmpty ? '0' : _cashDiscount.text.trim(),
        'extraDiscount': _extraDiscount.text.trim().isEmpty ? '0' : _extraDiscount.text.trim(),
        'creditNote': _creditNote.text.trim().isEmpty ? '0' : _creditNote.text.trim(),
        'lines': [for (final l in lines) l.raw],
      };

  void _requote() => unawaited(_quote());

  Future<void> _quote() async {
    final ask = ++_asked;
    final valid = _lines.where((l) => l.problem == null).toList();
    try {
      final totals = await _app.api.record('purchases.preview', {'request': _request(valid)});
      if (mounted && ask == _asked) {
        setState(() {
          _totals = totals;
          _totalsError = null;
        });
      }
    } on ApiError catch (error) {
      if (mounted && ask == _asked) setState(() => _totalsError = error.message);
    }
  }

  Future<void> save() async {
    if (_lines.any((l) => l.problem != null)) {
      await showMessage(context, 'Phoebix', 'Fix the lines marked ⚠ first (tap a line to change it).');
      return;
    }
    final purchase = await guard(context, () => _app.api.record('purchases.save', {'request': _request(_lines)}));
    if (purchase == null || !mounted) return;
    _reset();
    await _chooseDistributor(_distributorId);
    _app.dataChanged();
    // The next bill starts at its invoice number (with a keyboard; on a touch screen nothing pops up).
    if (FocusManager.instance.highlightMode == FocusHighlightMode.traditional) _invoiceFocus.requestFocus();
    if (mounted) {
      toast(context, '${purchase.str('id')} saved · ${purchase.str('invoiceNo')} · ${inr(purchase.money('total'))} · '
          'stock updated');
    }
  }

  // ---- import --------------------------------------------------------------------------------------------------

  Future<void> importFile() async {
    final file = await FilePicker.pickFile(dialogTitle: 'Distributor bill (CSV)', type: FileType.custom,
        allowedExtensions: const ['csv', 'tsv', 'txt', 'xlsx', 'xlsm']);
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final table = await guard(context, () => _app.api.record('purchases.readBillData', {'filename': file.name, 'data': bytes}));
    if (table == null || !mounted) return;
    final imported = await showDialog<List<Json>>(context: context, builder: (_) => _MappingDialog(table));
    if (imported == null || !mounted) return;
    final drafts = [
      for (final raw in imported)
        PurchaseLineDraft({
          for (final e in raw.entries) e.key: e.value ?? '',
          'free': raw.str('free').isEmpty ? '0' : raw.str('free'),
          'disc': raw.str('disc').isEmpty ? '0' : raw.str('disc'),
          'price': raw['price'] ?? '',
          'productId': raw['productId'],
        }),
    ];
    for (final line in drafts) {
      await _check(line);
    }
    if (!mounted) return;
    setState(() => _lines.addAll(drafts));
    _requote();
    final unmatched = drafts.where((l) => l.raw['productId'] == null).length;
    toast(context, 'Imported ${counted(drafts.length, 'line')}${unmatched == 0 ? '' : ' · $unmatched need a product chosen'}');
  }

  // ---- layout ---------------------------------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final s = _summary;
    final distributor = widget.distributors.where((d) => d.str('id') == _distributorId).firstOrNull;
    final head = Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: wide ? 300 : double.infinity,
            child: Row(children: [
              Expanded(child: PickerField<String>(
                key: ValueKey('distributor-$_distributorId-${widget.distributors.length}'),
                label: 'Distributor *',
                initialSelection: _distributorId,
                entries: [for (final d in widget.distributors) DropdownMenuEntry(value: d.str('id'), label: d.str('name'))],
                onSelected: _chooseDistributor,
              )),
              IconButton(onPressed: _newDistributor, icon: const Icon(Icons.add_business_outlined), tooltip: 'New distributor'),
            ]),
          ),
          SizedBox(width: wide ? 170 : double.infinity,
              child: TextField(controller: _invoiceNo, focusNode: _invoiceFocus, decoration: const InputDecoration(labelText: 'Invoice no. *'))),
          SizedBox(width: 180, child: DateField(controller: _date, label: 'Bill date')),
          SegmentedButton<String>(
            segments: [for (final p in trade.purchasePayments) ButtonSegment(value: p, label: Text(p))],
            selected: {_payment},
            onSelectionChanged: (v) => setState(() => _payment = v.first),
          ),
        ]),
        const SizedBox(height: 8),
        Text(
          s == null
              ? 'Choose a distributor to see past purchases and dues.'
              : '${counted(s.integer('purchases'), 'earlier bill')} (${inr(s.money('purchased'))})'
                  '${s.str('lastPurchase').isEmpty ? '' : ' · last ${s.str('lastPurchase')}'} · '
                  'outstanding ${inr(s.money('balance'))} · credit notes ${inr(s.money('creditNotes'))}'
                  '${distributor == null || distributor.str('gstin').isEmpty ? '' : ' · GSTIN ${distributor.str('gstin')}'}',
          style: TextStyles.muted,
        ),
        if (distributor != null)
          if (distributorLicenceNote(distributor) case final note?)
            Padding(padding: const EdgeInsets.only(top: 6), child: ErrorNote(note)),
      ]),
    );

    final form = Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // On a phone the line's fields go two to a row, wide enough for their labels and lined up in columns.
        LayoutBuilder(builder: (context, box) {
          final half = ((box.maxWidth - 8) / 2).floorToDouble();
          return Wrap(spacing: 8, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: wide ? 340 : double.infinity,
            child: PickerField<String>(
              key: ValueKey('product-$_editing-${widget.products.length}'),
              controller: _product,
              focusNode: _productFocus,
              label: 'Product *',
              initialSelection: _productId,
              menuHeight: 320,
              entries: [
                for (final p in widget.products) DropdownMenuEntry(value: p.str('id'), label: productLabel(p)),
              ],
              onSelected: _productChosen,
            ),
          ),
          for (final (key, label, width) in lineFields)
            SizedBox(
              width: wide ? width : half,
              child: key == 'expiry'
                  ? DateField(controller: _fields[key]!, label: label, futureOnly: true)
                  : TextField(controller: _fields[key], decoration: InputDecoration(labelText: label),
                      keyboardType: key == 'batch' ? TextInputType.text : const TextInputType.numberWithOptions(decimal: true),
                      onSubmitted: (_) => addLine()),
            ),
          FilledButton.icon(
            onPressed: addLine,
            icon: Icon(_editing == null ? Icons.add : Icons.check, size: 18),
            label: Text(_editing == null ? 'Add line${wide ? ' (Ctrl+Enter)' : ''}' : 'Update line'),
          ),
          ]);
        }),
        const SizedBox(height: 6),
        Text(_lineError ?? 'Rate is per pack before GST. Tap a line below to change it.',
            style: _lineError == null ? TextStyles.small : TextStyles.error),
      ]),
    );

    final lines = Panel(
      padding: const EdgeInsets.all(8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(onPressed: importFile, icon: const Icon(Icons.upload_file, size: 18),
              label: Text('Import distributor bill (Excel or CSV)${wide ? '  Ctrl+O' : ''}')),
          OutlinedButton(onPressed: _lines.isEmpty ? null : _clear, child: const Text('Clear all')),
        ]),
        const SizedBox(height: 8),
        if (_lines.isEmpty) const EmptyNote('No lines yet — add them above, or import the bill.'),
        for (var i = 0; i < _lines.length; i++) _lineRow(i, wide),
      ]),
    );

    final t = _totals;
    final bottom = Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final (label, controller) in [
            ('Cash discount %', _cashDiscount), ('Extra discount ₹', _extraDiscount), ('Credit note ₹', _creditNote),
          ])
            SizedBox(width: 150, child: TextField(controller: controller, onChanged: (_) => _requote(),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: label,
                    helperText: controller == _creditNote && s != null ? 'available ${inr(s.money('creditNotes'))}' : null))),
        ]),
        const SizedBox(height: 10),
        Text(
          _totalsError ??
              (t == null
                  ? ''
                  : '${counted(_lines.where((l) => l.problem == null).length, 'line')}'
                      '${_lines.any((l) => l.problem != null) ? ' (+${_lines.where((l) => l.problem != null).length} to fix)' : ''}'
                      ' · Gross ${inr(t.money('gross'))} · Discounts −${inr(t.money('lineDiscount') + t.money('cashDiscount'))}'
                      ' · Taxable ${inr(t.money('taxable'))} · GST ${inr(t.money('tax'))}\n'
                      'Extra −${inr(t.money('extraDiscount'))} · Credit note −${inr(t.money('creditNote'))}'),
          style: _totalsError == null ? TextStyles.muted : TextStyles.error,
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text(t == null ? '' : 'Bill total ${inr(t.money('total'))}', key: const Key('purchase-total'),
              style: TextStyles.stat)),
          FilledButton(key: const Key('purchase-save'), onPressed: save,
              child: Text('Save purchase${wide ? ' (Ctrl+S)' : ''}')),
        ]),
      ]),
    );

    return ListView(padding: const EdgeInsets.only(top: 12), children: [
      head, const SizedBox(height: 10), form, const SizedBox(height: 10), lines, const SizedBox(height: 10), bottom,
    ]);
  }

  Widget _lineRow(int i, bool wide) {
    final line = _lines[i];
    final r = line.raw;
    final colour = line.problem != null ? Palette.coral : Palette.ink;
    final details = 'Batch ${r.str('batch', '—')} · exp ${r.str('expiry', '—')} · ${r.str('qty')}+${r.str('free')} × '
        '₹${r.str('rate')} · disc ${r.str('disc')}% · GST ${r.str('gst')}%';
    return Material(
      color: i == _editing ? Palette.greenLight : Colors.transparent,
      child: ListTile(
        dense: true,
        title: Text(line.name, style: TextStyle(color: colour, fontWeight: FontWeight.w600)),
        subtitle: Text(line.problem == null ? details : '⚠ ${line.problem}\n$details',
            style: TextStyle(color: line.problem == null ? Palette.muted : Palette.coral)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (line.problem == null) Text(inr(line.amount)),
          IconButton(icon: const Icon(Icons.close, color: Palette.coral, size: 18), tooltip: 'Remove line',
              onPressed: () => _removeLine(i)),
        ]),
        onTap: () => _editLine(i),
      ),
    );
  }
}

/// Which column of the distributor's file holds which detail, guessed from the headings.
class _MappingDialog extends StatefulWidget {
  const _MappingDialog(this.table);

  final Json table;

  @override
  State<_MappingDialog> createState() => _MappingDialogState();
}

class _MappingDialogState extends State<_MappingDialog> {
  late final List<String> _headers = [
    for (final (i, h) in (widget.table['headers'] as List? ?? const []).indexed)
      '$h'.isEmpty ? 'Column ${i + 1}' : '$h',
  ];
  late final Map<String, int?> _mapping = () {
    final guess = trade.guessMapping([for (final h in widget.table['headers'] as List? ?? const []) '$h']);
    return {for (final (field, _) in trade.importFields) field: guess[field]};
  }();
  String? _error;

  List<List<String>> get _rows => [
        for (final row in (widget.table['rows'] as List? ?? const []))
          if (row is List) [for (final c in row) '$c'],
      ];

  Future<void> _submit() async {
    final mapping = {for (final e in _mapping.entries) if (e.value != null) e.key: e.value!};
    final api = AppScope.of(context, listen: false).api;
    try {
      final lines = await api.records('purchases.importLines', {'table': widget.table, 'mapping': mapping});
      if (mounted) Navigator.pop(context, lines);
    } on ApiError catch (error) {
      setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final shown = _headers.length > 8 ? 8 : _headers.length;
    return AlertDialog(
      title: const Text("Match the bill's columns"),
      scrollable: true,
      content: SizedBox(
        width: 720,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${counted(rows.length, 'row')} found. Phoebix guessed the columns from their headings; change any that are wrong.',
              style: TextStyles.muted),
          const SizedBox(height: 12),
          Wrap(spacing: 12, runSpacing: 10, children: [
            for (final (field, label) in trade.importFields)
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<int?>(
                  initialValue: _mapping[field],
                  isExpanded: true,
                  decoration: InputDecoration(labelText: label),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('(not in file)')),
                    for (var i = 0; i < _headers.length; i++) DropdownMenuItem(value: i, child: Text(_headers[i])),
                  ],
                  onChanged: (v) => setState(() => _mapping[field] = v),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: SimpleTable(
              columns: [for (var i = 0; i < shown; i++) Col(_headers[i], 110)],
              rows: [for (final (i, row) in rows.take(6).indexed) Cells('$i', row.take(shown).toList())],
            ),
          ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_error!)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _submit, child: const Text('Import lines')),
      ],
    );
  }
}
