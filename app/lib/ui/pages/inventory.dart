/// Inventory: every batch with its expiry and stock, barcode scanning, adding and editing products,
/// receiving stock, and a CSV export.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../api/api.dart';
import 'package:phoebix_core/barcodes.dart';
import 'package:phoebix_core/compliance.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/text.dart';
import '../medicine.dart';
import '../printing.dart';
import '../scan.dart';
import '../state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';

const categories = ['Tablets', 'Capsules', 'Syrups', 'Injections', 'Ointments', 'Devices', 'Personal care', 'Wellness',
  'Others'];
const filters = ['All', 'Low stock', 'Near expiry', 'Expired'];

/// Editable product fields, filled from an existing product and/or a scan.
List<FieldSpec> productFields(Json? p, Json scan) {
  final category = p?.str('category') ?? 'Tablets';
  return [
    FieldSpec('name', 'Product name *', initial: p?.str('name') ?? ''),
    FieldSpec('brand', 'Brand · pack', initial: p?.str('brand') ?? ''),
    FieldSpec('manufacturer', 'Manufacturer', initial: p?.str('manufacturer') ?? ''),
    FieldSpec('composition', 'Composition (salt + strength)', initial: p?.str('composition') ?? ''),
    FieldSpec('barcode', 'Barcode', initial: scan.str('code').isNotEmpty ? scan.str('code') : displayBarcode(p?.str('barcode') ?? '')),
    FieldSpec('category', 'Category', kind: FieldKind.choice,
        options: categories.contains(category) ? categories : [...categories, category], initial: category),
    FieldSpec('hsn', 'HSN code', initial: p?.str('hsn') ?? ''),
    FieldSpec('schedule', 'Schedule (Drugs Rules)', kind: FieldKind.choice, options: drugSchedules,
        optionLabels: scheduleLabels, initial: p?.str('schedule') ?? ''),
    FieldSpec('unitsPerPack', 'Tablets per strip (1 if not sold loose)', initial: '${p?.integer('unitsPerPack', 1) ?? 1}'),
    FieldSpec('allowLoose', 'Allow loose tablet sale', kind: FieldKind.choice, options: const ['Yes', 'No'],
        initial: (p == null || p.flag('allowLoose')) ? 'Yes' : 'No'),
    if (p != null && p.str('centralId').isNotEmpty)
      FieldSpec('localPrice', 'Own price at this branch', kind: FieldKind.choice, options: const ['No', 'Yes'],
          initial: p.flag('localPrice') ? 'Yes' : 'No'),
    FieldSpec('price', 'Selling price per strip/pack (₹) *', initial: p == null ? '' : typedRupees(p.money('price'))),
    FieldSpec('mrp', 'MRP per strip/pack (₹) *', initial: p == null ? '' : typedRupees(p.money('mrp'))),
    FieldSpec('gst', 'GST % *', kind: FieldKind.choice, options: [for (final g in rules.gstRates) '$g'],
        initial: '${p?.integer('gst', 12) ?? 12}'),
    FieldSpec('reorder', 'Reorder level (packs)', initial: '${p?.integer('reorder', 10) ?? 10}'),
    FieldSpec('refillDays', 'Refill reminder after (days per pack, 0 for none)',
        initial: '${p?.integer('refillDays') ?? 0}'),
  ];
}

/// One row of the table: a batch of a product (or the product alone when it has no batches).
class _Row {
  const _Row(this.product, this.batch, {required this.alert});

  final Json product;
  final Json? batch;

  /// Why the row is shown in the warning colour, in words ('Low stock · Expired'); empty when it is not.
  final String alert;
  bool get warn => alert.isNotEmpty;
}

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  late AppState _app;
  int? _version;
  List<Json> _products = [];
  var _loaded = false;
  final _scan = TextEditingController();
  final _scanFocus = FocusNode();
  final _search = TextEditingController();
  var _filter = 'All';
  String? _selected;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    if (_app.dataVersion != _version) {
      _version = _app.dataVersion;
      _reload();
    }
    if (_app.request?.page == 'inventory' && _loaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _handleRequest());
    }
  }

  @override
  void dispose() {
    _scan.dispose();
    _scanFocus.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    try {
      final products = await _app.api.records('inventory.products');
      if (!mounted) return;
      setState(() {
        _products = products;
        _loaded = true;
      });
      if (_app.request?.page == 'inventory') _handleRequest();
    } on ApiError catch (error) {
      if (error.needsSignIn) await _app.signOut();
    }
  }

  void _handleRequest() {
    final request = _app.takeRequest('inventory');
    if (request == null) return;
    switch (request.action) {
      case 'search':
        setState(() {
          _search.text = '${request.value}';
          _filter = 'All';
        });
      case 'product':
        setState(() {
          _search.clear();
          _filter = 'All';
          _selected = '${request.value}';
        });
        showMedicineInfo(context, '${request.value}');
    }
  }

  Json? get _selectedProduct => _products.where((p) => p.str('id') == _selected).firstOrNull;

  Json? _needSelection() {
    final product = _selectedProduct;
    if (product == null) toast(context, 'Select a product row first.');
    return product;
  }

  // ---- table ------------------------------------------------------------------------------------------

  (List<_Row>, int, int) _rows() {
    final words = _search.text.trim().toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final rows = <_Row>[];
    var low = 0;
    var near = 0;
    for (final p in _products) {
      final product = Product.fromJson(p);
      final low_ = rules.isLowStock(product);
      if (low_) low++;
      final batches = p.objects('batches');
      for (final b in batches) {
        if (b.integer('stock') > 0 && rules.isNearExpiry(b.str('expiry'))) near++;
      }
      final haystack = '${p.str('name')} ${p.str('brand')} ${p.str('category')} ${p.str('hsn')} ${p.str('barcode')} '
          '${p.str('manufacturer')} ${p.str('composition')}'.toLowerCase();
      if (!words.every(haystack.contains)) continue;
      for (final b in batches.isEmpty ? <Json?>[null] : batches) {
        final expiry = b?.str('expiry') ?? '';
        final expired = expiry.isNotEmpty && rules.isExpired(expiry);
        final nearExpiry = b != null && b.integer('stock') > 0 && expiry.isNotEmpty && rules.isNearExpiry(expiry);
        final keep = switch (_filter) {
          'Low stock' => low_,
          'Near expiry' => nearExpiry,
          'Expired' => expired,
          _ => true,
        };
        if (keep) {
          rows.add(_Row(p, b, alert: [if (low_) 'Low stock', if (expired) 'Expired' else if (nearExpiry) 'Near expiry']
              .join(' · ')));
        }
      }
    }
    return (rows, low, near);
  }

  // ---- scanning -------------------------------------------------------------------------------------------

  Future<void> _onScan() async {
    final text = _scan.text;
    _scan.clear();
    _scanFocus.requestFocus();
    if (text.trim().isEmpty) return;
    final scan = await guard(context, () => _app.api.record('inventory.lookupScan', {'raw': text}));
    if (scan == null || !mounted) return;
    final found = scan['product'];
    if (found is Map) {
      final product = found.cast<String, Object?>();
      setState(() => _selected = product.str('id'));
      toast(context, 'Found ${product.str('name')}.');
      await _receive(product, scan);
    } else {
      await _unknownBarcode(scan);
    }
  }

  Future<void> _unknownBarcode(Json scan) async {
    final choice = await showDialog<Object>(context: context, builder: (_) => _UnknownBarcodeDialog(scan, _products));
    if (!mounted || choice == null) return;
    if (choice == 'new') {
      await _add(scan);
    } else if (choice is Json) {
      final updated = await guard(context,
          () => _app.api.record('inventory.linkBarcode', {'productId': choice.str('id'), 'barcode': scan.str('code')}));
      if (updated == null || !mounted) return;
      _app.dataChanged();
      toast(context, 'Barcode ${scan.str('code')} linked to ${updated.str('name')}.');
      await _receive(updated, scan);
    }
  }

  // ---- dialogs -------------------------------------------------------------------------------------------

  Future<void> _add([Json scan = const {}]) async {
    Json? added;
    await showForm(context,
        title: 'Add product',
        submitText: 'Add product',
        note: scan.isEmpty ? null : 'New barcode — enter the product details. Batch and expiry were read from the '
            'barcode where available; change anything that is not right.',
        fields: [
          ...productFields(null, scan),
          const FieldSpec('stock', 'Opening stock (strips)', initial: '0'),
          FieldSpec('batch', 'Batch no. (if stock)', initial: scan.str('batch')),
          FieldSpec('expiry', 'Expiry date (if stock)', kind: FieldKind.date, futureOnly: true, initial: scan.str('expiry')),
        ],
        onSubmit: (v) async => added = await _app.api.record('inventory.addProduct', {'data': v}));
    final product = added;
    if (product == null || !mounted) return;
    setState(() => _selected = product.str('id'));
    _app.dataChanged();
    toast(context, '${product.str('name')} added.');
  }

  Future<void> _edit() async {
    if (!_app.isAdmin) {
      toast(context, 'Only an administrator can edit products.');
      return;
    }
    final product = _needSelection();
    if (product == null) return;
    Json? updated;
    await showForm(context,
        title: 'Edit ${product.str('name')}',
        submitText: 'Save changes',
        note: 'Changing tablets per strip converts the stock on hand (e.g. 5 strips → 50 tablets). Administrators only.'
            '${product.str('centralId').isEmpty ? '' : ' This product comes from the head office: its details, and its '
                'price unless this branch keeps its own, change when the head office changes them.'}',
        fields: productFields(product, const {}),
        onSubmit: (v) async =>
            updated = await _app.api.record('inventory.updateProduct', {'productId': product.str('id'), 'data': v}));
    if (updated == null || !mounted) return;
    _app.dataChanged();
    toast(context, '${updated!.str('name')} updated.');
  }

  Future<void> _receive(Json product, [Json scan = const {}]) async {
    final perPack = product.integer('unitsPerPack', 1);
    final admin = _app.isAdmin;
    final priceKind = admin ? FieldKind.text : FieldKind.readonly;
    var note = scan.str('batch').isNotEmpty || scan.str('expiry').isNotEmpty
        ? 'Batch and expiry were read from the barcode — check them against the pack and change if needed.'
        : scan.isNotEmpty
            ? 'This barcode has no batch/expiry; enter them from the pack.'
            : null;
    if (admin) note = '${note == null ? '' : '$note '}Update price/MRP if this stock is priced differently.';
    final done = await showForm(context,
        title: 'Receive stock',
        submitText: 'Receive',
        note: note,
        fields: [
          FieldSpec('product', 'Product', kind: FieldKind.readonly, initial: product.str('name')),
          FieldSpec('barcode', 'Barcode', kind: FieldKind.readonly,
              initial: product.str('barcode').isEmpty ? '—' : displayBarcode(product.str('barcode'))),
          FieldSpec('batch', 'Batch no. *', initial: scan.str('batch')),
          FieldSpec('expiry', 'Expiry date *', kind: FieldKind.date, futureOnly: true, initial: scan.str('expiry')),
          FieldSpec('quantity', perPack > 1 ? 'Quantity (strips of $perPack) *' : 'Quantity *'),
          if (perPack > 1) const FieldSpec('loose', 'Extra loose tablets', initial: '0'),
          FieldSpec('price', 'Selling price per strip/pack (₹)', kind: priceKind, initial: typedRupees(product.money('price'))),
          FieldSpec('mrp', 'MRP per strip/pack (₹)', kind: priceKind, initial: typedRupees(product.money('mrp'))),
        ],
        onSubmit: (v) => _app.api.call('inventory.receiveStock', {
              'productId': product.str('id'), 'batch': v['batch'], 'expiry': v['expiry'], 'quantity': v['quantity'],
              'loose': (v['loose'] ?? '').isEmpty ? '0' : v['loose'], 'price': v['price'], 'mrp': v['mrp'],
            }));
    if (done == null || !mounted) return;
    _app.dataChanged();
    toast(context, 'Stock received for ${product.str('name')}.');
  }

  Future<void> _export() async {
    final text = await guard(context, () => _app.api.call('reports.csvText', {'kind': 'inventory'}));
    if (text is String && mounted) await saveCsv(context, 'phoebix-inventory.csv', text);
  }

  /// Barcode labels for [product]: asks how many (one per pack by default), gives it an in-store barcode when it
  /// has none, then prints the sheet.
  Future<void> _printLabels(Json product) async {
    final packs = product.integer('stock') ~/ product.integer('unitsPerPack', 1);
    List<Json>? labels;
    await showForm(context,
        title: 'Labels for ${product.str('name')}',
        note: product.str('barcode').isEmpty ? 'This product has no barcode yet: an in-store one is given to it.' : null,
        submitText: 'Print',
        fields: [FieldSpec('copies', 'Labels to print', initial: '${packs.clamp(1, 500)}')],
        onSubmit: (values) async {
          final copies = int.tryParse(values['copies']!.trim());
          if (copies == null || copies < 1 || copies > 500) throw const ApiError('Enter how many labels to print (1 to 500).');
          labels = await _app.api.records('purchases.labelsForProducts', {'productIds': [product.str('id')], 'copies': copies});
        });
    final ready = labels;
    if (ready == null || !mounted) return;
    _app.dataChanged();
    await printLabels(context, ready);
  }

  /// On a phone, tapping a product offers what can be done with it.
  Future<void> _productActions(Json product) async {
    setState(() => _selected = product.str('id'));
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(product.str('name'), style: TextStyles.h2),
              subtitle: Text(rules.formatStock(product.integer('stock'), product.integer('unitsPerPack', 1)))),
          ListTile(leading: const Icon(Icons.info_outline), title: const Text('Medicine info'),
              onTap: () => Navigator.pop(context, 'info')),
          ListTile(leading: const Icon(Icons.add_box_outlined), title: const Text('Receive stock'),
              onTap: () => Navigator.pop(context, 'receive')),
          ListTile(leading: const Icon(Icons.qr_code_2), title: const Text('Print labels'),
              onTap: () => Navigator.pop(context, 'labels')),
          if (_app.isAdmin)
            ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Edit product'),
                onTap: () => Navigator.pop(context, 'edit')),
        ]),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'info':
        await showMedicineInfo(context, product.str('id'));
      case 'receive':
        await _receive(product);
      case 'edit':
        await _edit();
      case 'labels':
        await _printLabels(product);
    }
  }

  // ---- layout ---------------------------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final (rows, low, near) = _rows();
    final selected = _selectedProduct;
    return PageFrame(
      title: 'Inventory',
      subtitle: 'Batches, expiry and reorder levels',
      actions: [
        PageAction('Export CSV', _export, icon: Icons.download_outlined),
        if (wide) ...[
          PageAction('Medicine info', selected == null ? null : () => showMedicineInfo(context, selected.str('id')),
              icon: Icons.info_outline),
          if (_app.isAdmin) PageAction('Edit product', selected == null ? null : _edit, icon: Icons.edit_outlined),
          PageAction('Receive stock', selected == null ? null : () => _receive(selected), icon: Icons.add_box_outlined),
          PageAction('Print labels', selected == null ? null : () => _printLabels(selected), icon: Icons.qr_code_2),
        ],
        PageAction('Add product', _add, primary: true),
      ],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Card(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isCompact(context) ? 8 : 12, vertical: isCompact(context) ? 6 : 10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  key: const Key('inventory-scan'),
                  controller: _scan,
                  focusNode: _scanFocus,
                  autofocus: wide,
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.qr_code_scanner), labelText: 'Scan barcode',
                      // No room for the tip on a phone on its side: the list below needs the height.
                      helperText: MediaQuery.sizeOf(context).height < 480 ? null
                          : cameraScanning ? 'Tap the camera to scan a pack, or type its code'
                          : 'Scan a pack, or type its code + Enter',
                      suffixIcon: cameraButton(context, (code) {
                        _scan.text = code;
                        _onScan();
                      })),
                  onSubmitted: (_) => _onScan(),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: _onScan, child: const Text('Find')),
            ]),
          ),
        ),
        gap(context),
        Wrap(spacing: 8, runSpacing: isCompact(context) ? 2 : 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: wide ? 320 : double.infinity,
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search products',
                  hintText: 'Name, salt, maker, HSN, barcode'),
              onChanged: (_) => setState(() {}),
            ),
          ),
          DropdownButton<String>(
            value: _filter,
            isDense: isCompact(context),
            underline: const SizedBox(),
            items: [for (final f in filters) DropdownMenuItem(value: f, child: Text(f))],
            onChanged: (f) => setState(() => _filter = f ?? 'All'),
          ),
          Text('${counted(_products.length, 'product')} · $low low stock · ${counted(near, 'batch', 'batches')} near expiry', style: TextStyles.muted),
        ]),
        gap(context),
        Expanded(
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: !_loaded
                ? const Center(child: CircularProgressIndicator())
                : rows.isEmpty
                    ? EmptyNote(_products.isEmpty ? 'No products yet — add one, or receive a purchase bill.' : 'Nothing matches.')
                    : wide
                        ? _table(rows)
                        : ListView.separated(
                            itemCount: rows.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (context, i) => _tile(rows[i]),
                          ),
          ),
        ),
        if (wide)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('Each batch is listed on its own row; the earliest-expiry batch is billed first. '
                'Double-click a row for medicine info.', style: TextStyles.small),
          ),
      ]),
    );
  }

  static const _columns = [
    ('Product', 0, TextAlign.left), ('Category', 110, TextAlign.left), ('HSN', 80, TextAlign.left),
    ('GST', 50, TextAlign.right), ('Batch', 100, TextAlign.left), ('Expiry', 96, TextAlign.left),
    ('Per strip', 80, TextAlign.right), ('Stock', 130, TextAlign.right), ('Reorder', 70, TextAlign.right),
    ('Price', 86, TextAlign.right), ('MRP', 86, TextAlign.right),
  ];

  List<String> _cells(_Row row) {
    final p = row.product;
    final b = row.batch;
    final perPack = p.integer('unitsPerPack', 1);
    return [
      p.str('name'), p.str('category'), p.str('hsn'), '${p.integer('gst')}%', b?.str('batch') ?? '—',
      b?.str('expiry') ?? '—', perPack > 1 ? '$perPack${p.flag('allowLoose') ? ' · loose' : ''}' : '—',
      rules.formatStock(b?.integer('stock') ?? 0, perPack), rules.formatStock(p.integer('reorder') * perPack, perPack),
      inr(p.money('price')), inr(p.money('mrp')),
    ];
  }

  // A gap between columns, so the right-aligned GST never runs into the batch number after it.
  Widget _cellsRow(List<String> cells, {TextStyle? style}) => Row(children: [
        for (var i = 0; i < _columns.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          if (_columns[i].$2 == 0)
            Expanded(child: Text(cells[i], style: style, overflow: TextOverflow.ellipsis))
          else
            SizedBox(width: _columns[i].$2.toDouble(),
                child: Text(cells[i], style: style, textAlign: _columns[i].$3, overflow: TextOverflow.ellipsis)),
        ],
      ]);

  Widget _table(List<_Row> rows) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          color: const Color(0xFFF1F4F6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            const SizedBox(width: 22),
            Expanded(child: _cellsRow([for (final c in _columns) c.$1],
                style: const TextStyle(color: Palette.muted, fontWeight: FontWeight.w600, fontSize: 12))),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: rows.length,
            itemExtent: 36,
            itemBuilder: (context, i) {
              final row = rows[i];
              final id = row.product.str('id');
              return Material(
                color: id == _selected ? Palette.greenLight : (i.isEven ? Palette.card : const Color(0xFFFAFBFC)),
                child: InkWell(
                  onTap: () => setState(() => _selected = id),
                  onDoubleTap: () => showMedicineInfo(context, id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Row(children: [
                        // The colour alone does not say why: the icon carries the reason, for its tooltip and
                        // for screen readers.
                        SizedBox(width: 22, child: row.warn
                            ? Tooltip(message: row.alert, child: Icon(Icons.warning_amber_rounded, size: 16,
                                color: Palette.coral, semanticLabel: row.alert))
                            : null),
                        Expanded(child: _cellsRow(_cells(row),
                            style: TextStyle(color: row.warn ? Palette.coral : Palette.ink))),
                      ]),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ]);

  Widget _tile(_Row row) {
    final p = row.product;
    final b = row.batch;
    final perPack = p.integer('unitsPerPack', 1);
    return ListTile(
      title: Text(p.str('name'), style: TextStyle(color: row.warn ? Palette.coral : Palette.ink, fontWeight: FontWeight.w600)),
      subtitle: Text.rich(TextSpan(children: [
        // The reason in words, not only the colour of the name.
        if (row.warn) TextSpan(text: '${row.alert} · ', style: const TextStyle(color: Palette.coral, fontWeight: FontWeight.w600)),
        TextSpan(text: b == null
            ? 'No stock · ${inr(p.money('price'))}'
            : 'Batch ${b.str('batch')} · exp ${b.str('expiry')} · ${inr(p.money('price'))}'),
      ])),
      trailing: Text(rules.formatStock(b?.integer('stock') ?? 0, perPack)),
      onTap: () => _productActions(p),
    );
  }
}

/// A barcode that matches no product: add a new product, or attach it to one already in the list.
class _UnknownBarcodeDialog extends StatefulWidget {
  const _UnknownBarcodeDialog(this.scan, this.products);

  final Json scan;
  final List<Json> products;

  @override
  State<_UnknownBarcodeDialog> createState() => _UnknownBarcodeDialogState();
}

class _UnknownBarcodeDialogState extends State<_UnknownBarcodeDialog> {
  Json? _choice;

  @override
  Widget build(BuildContext context) {
    final scan = widget.scan;
    // Products without a barcode first; they are the likely match.
    final products = [...widget.products]
      ..sort((a, b) {
        final byCode = (a.str('barcode').isEmpty ? 0 : 1).compareTo(b.str('barcode').isEmpty ? 0 : 1);
        return byCode != 0 ? byCode : a.str('name').toLowerCase().compareTo(b.str('name').toLowerCase());
      });
    final details = [
      'Code ${scan.str('code')}',
      if (scan.str('batch').isNotEmpty) 'batch ${scan.str('batch')}',
      if (scan.str('expiry').isNotEmpty) 'expiry ${scan.str('expiry')}',
    ].join(' · ');
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context)},
      child: AlertDialog(
        title: const Text('Barcode not found'),
        // Scrolls on a phone on its side. Not `scrollable: true`: that measures intrinsic sizes, which the
        // product picker (sized with a LayoutBuilder) cannot give.
        content: SingleChildScrollView(child: SizedBox(
          width: 460,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(details, style: TextStyles.muted),
            const SizedBox(height: 14),
            FilledButton(onPressed: () => Navigator.pop(context, 'new'), child: const Text('Add as a new product…')),
            const SizedBox(height: 16),
            const Text('…or this pack is a product already in the list:'),
            const SizedBox(height: 8),
            PickerField<Json>(
              label: 'Product',
              entries: [
                for (final p in products)
                  DropdownMenuEntry(value: p, label: '${p.str('name')} · ${p.str('brand')}'
                      '${p.str('barcode').isEmpty ? '' : ' (has a barcode)'}'),
              ],
              onSelected: (p) => setState(() => _choice = p),
            ),
          ]),
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          OutlinedButton(onPressed: _choice == null ? null : () => Navigator.pop(context, _choice),
              child: const Text('Link barcode')),
        ],
      ),
    );
  }
}
