/// The central product list: one list of products and prices for every branch. Owners add products, change them,
/// or fill the list from a branch's products; every branch takes each change at its next sync, and its price too
/// unless it keeps its own. Each product shows its price at every branch.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/barcodes.dart' show displayBarcode;
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' show gstRates;
import 'package:phoebix_ui_kit/tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../api.dart';
import '../state.dart';
import 'common.dart';

/// The branch app's product categories.
const categories = ['Tablets', 'Capsules', 'Syrups', 'Injections', 'Ointments', 'Devices', 'Personal care', 'Wellness',
  'Others'];

/// How a central product stands at its branches, in words: '2 branches · 1 own price · 1 not updated yet'.
String branchNote(Json p) {
  final linked = p.integer('linked');
  return [
    linked == 1 ? '1 branch' : '$linked branches',
    if (p.integer('ownPrice') > 0) '${p.integer('ownPrice')} own price',
    if (p.integer('behind') > 0) '${p.integer('behind')} not updated yet',
  ].join(' · ');
}

/// How the central product [product] stands at one branch ([at], from centralProduct's branches).
String branchStatus(Json product, Json at) {
  final waiting = at.flag('waiting');
  if (!at.containsKey('productId')) return waiting ? 'On its way' : 'Not linked yet';
  if (at.flag('localPrice')) return 'Keeps its own price';
  if (at.integer('price') != product.integer('price') || at.integer('mrp') != product.integer('mrp')) {
    return waiting ? 'On its way' : 'Not updated yet';
  }
  return 'Head office price';
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final _search = TextEditingController();
  var _query = '';
  var _version = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) setState(() => _version++);
  }

  /// Asks which branch, then adds its products to the list.
  Future<void> _import() async {
    final state = OwnerScope.of(context, listen: false);
    try {
      final branches = (await state.api.me()).objects('branches');
      if (!mounted) return;
      final chosen = await showDialog<Json>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Import products from'),
          children: [
            for (final b in branches)
              SimpleDialogOption(onPressed: () => Navigator.of(context).pop(b), child: Text(b.str('name'))),
          ],
        ),
      );
      if (chosen == null || !mounted) return;
      final name = chosen.str('name');
      if (!await confirm(context, 'Import from $name',
          "Add $name's products to the central list? Products already in it stay as they are. Every branch is sent "
          'the new ones at its next sync.', action: 'Import')) {
        return;
      }
      final reply = await state.api.importCentralProducts(chosen.str('id'));
      if (!mounted) return;
      final skipped = reply.integer('skipped');
      toast(context, 'Added ${reply.integer('added')} products from $name'
          '${skipped == 0 ? '' : ' ($skipped were already in the list)'}.');
      setState(() => _version++);
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        await state.sessionEnded();
      } else if (mounted) {
        await showMessage(context, 'Import', error.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    return PageFrame(
      title: 'Products',
      subtitle: 'One list for every branch: they take these details, and these prices unless they keep their own',
      actions: [
        if (state.isOwner) ...[
          PageAction('Import from a branch', _import, icon: Icons.download_outlined),
          PageAction('New product', () => _open(const ProductFormPage()), primary: true),
        ],
      ],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 280,
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(labelText: 'Search name, brand, barcode', prefixIcon: Icon(Icons.search)),
              textInputAction: TextInputAction.search,
              onSubmitted: (text) => setState(() => _query = text.trim()),
            ),
          ),
        ),
        gap(context, 12),
        Expanded(
          child: Loader(
            reloadKey: (_query, _version),
            load: () => state.api.centralProducts(search: _query),
            builder: (context, data, reload) {
              if (data.integer('total') == 0) {
                return EmptyNote(state.isOwner
                    ? 'The list is empty. Start it with Import from a branch, or add a product with New product.'
                    : 'The list is empty. An owner can start it.');
              }
              final products = data.objects('products');
              void open(String id) => _open(ProductPage(id: id));
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: Panel(
                    padding: EdgeInsets.zero,
                    child: SimpleTable(
                      columns: const [Col('Product'), Col.right('Price', 90), Col.right('MRP', 90), Col('Branches', 260)],
                      rows: [
                        for (final p in products)
                          Cells(p.str('id'), [p.str('name'), inr(p.integer('price')), inr(p.integer('mrp')), branchNote(p)],
                              warn: p.integer('behind') > 0),
                      ],
                      empty: 'No products match.',
                      onSelect: open,
                      compact: (row) => ListTile(
                        title: Text(row.cells[0], style: row.warn ? const TextStyle(color: Palette.coral) : null),
                        subtitle: Text('${row.cells[1]} · MRP ${row.cells[2]} · ${row.cells[3]}'),
                        onTap: () => open(row.id),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Coral: a branch has not taken the latest price yet.${data.flag('more') ? '   · Only the first '
                        '${products.length} are shown: search to find others.' : ''}',
                    style: TextStyles.small,
                  ),
                ),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

/// One central product: its details, and its price at each branch.
class ProductPage extends StatelessWidget {
  const ProductPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    return Scaffold(
      appBar: AppBar(title: const Text('Product')),
      body: Loader(
        load: () => state.api.centralProduct(id),
        builder: (context, data, reload) {
          final p = data.obj('product');
          final pack = p.integer('unitsPerPack', 1);
          return PageFrame(
            title: p.str('name'),
            subtitle: [p.str('brand'), p.str('category')].where((s) => s.isNotEmpty).join(' · '),
            scroll: true,
            actions: [
              PageAction('Refresh', reload, icon: Icons.refresh),
              if (state.isOwner)
                PageAction('Edit', () async {
                  await Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => ProductFormPage(product: p)));
                  reload();
                }, icon: Icons.edit_outlined),
            ],
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Panel(title: 'Details', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Price ${inr(p.integer('price'))} · MRP ${inr(p.integer('mrp'))} · GST ${p.integer('gst')}%'),
                Text(pack == 1 ? 'Sold by the unit' : '$pack to a pack${p.flag('allowLoose') ? ', sold loose too' : ''}'),
                if (p.str('composition').isNotEmpty) Text(p.str('composition')),
                Text([
                  if (p.str('hsn').isNotEmpty) 'HSN ${p.str('hsn')}',
                  p.str('barcode').isEmpty ? 'No barcode' : 'Barcode ${displayBarcode(p.str('barcode'))}',
                  if (p.str('manufacturer').isNotEmpty) p.str('manufacturer'),
                ].join(' · '), style: TextStyles.muted),
              ])),
              gap(context, 12),
              Panel(
                title: 'At each branch',
                child: SimpleTable(
                  shrinkWrap: true,
                  columns: const [Col('Branch'), Col.right('Price', 90), Col.right('MRP', 90), Col('', 180)],
                  rows: [
                    for (final b in data.objects('branches'))
                      Cells(b.str('id'), [
                        b.str('name'),
                        b.containsKey('productId') ? inr(b.integer('price')) : '—',
                        b.containsKey('productId') ? inr(b.integer('mrp')) : '—',
                        branchStatus(p, b),
                      ], warn: branchStatus(p, b) == 'Not updated yet'),
                  ],
                  compact: (row) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(row.cells[0]),
                    subtitle: Text('${row.cells[1]} · MRP ${row.cells[2]}'),
                    trailing: Text(row.cells[3], style: row.warn ? const TextStyle(color: Palette.coral) : TextStyles.muted),
                  ),
                ),
              ),
              gap(context, 6),
              const Text('A branch takes a change at its next sync. One that keeps its own price sets it in the branch '
                  "app (the product's Own price at this branch).", style: TextStyles.small),
            ]),
          );
        },
      ),
    );
  }
}

/// A new central product, or a change to [product]. Saving sends it to every branch.
class ProductFormPage extends StatefulWidget {
  const ProductFormPage({this.product, super.key});

  final Json? product;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  late final Json _p = widget.product ?? const {};
  late final _fields = {
    for (final (key, value) in [
      ('name', _p.str('name')), ('brand', _p.str('brand')), ('manufacturer', _p.str('manufacturer')),
      ('composition', _p.str('composition')), ('barcode', displayBarcode(_p.str('barcode'))), ('hsn', _p.str('hsn')),
      ('unitsPerPack', '${_p.integer('unitsPerPack', 1)}'),
      ('price', _p.isEmpty ? '' : typedRupees(_p.integer('price'))),
      ('mrp', _p.isEmpty ? '' : typedRupees(_p.integer('mrp'))),
    ])
      key: TextEditingController(text: value),
  };
  late var _category = _p.str('category').isEmpty ? 'Tablets' : _p.str('category');
  late var _gst = _p.isEmpty ? 12 : _p.integer('gst');
  late var _loose = _p.isEmpty || _p.flag('allowLoose');
  var _busy = false;
  var _error = '';

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final state = OwnerScope.of(context, listen: false);
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final reply = await state.api.saveCentralProduct(widget.product?.str('id'), {
        for (final e in _fields.entries) e.key: e.value.text.trim(),
        'category': _category, 'gst': '$_gst', 'allowLoose': _loose ? 'Yes' : 'No',
      });
      if (!mounted) return;
      toast(context, '${reply.obj('product').str('name')} saved: every branch takes it at its next sync.');
      Navigator.of(context).pop();
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        await state.sessionEnded();
        return;
      }
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.product == null ? 'New product' : 'Edit ${_p.str('name')}';
    Widget field(String key, String label, {TextInputType? keyboard}) => SizedBox(
          width: 280,
          child: TextField(controller: _fields[key], decoration: InputDecoration(labelText: label), keyboardType: keyboard),
        );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PageFrame(
        title: title,
        subtitle: 'Every branch takes it at its next sync, and the price unless it keeps its own',
        scroll: true,
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 12, runSpacing: 12, children: [
              field('name', 'Product name *'),
              field('brand', 'Brand · pack'),
              field('manufacturer', 'Manufacturer'),
              field('composition', 'Composition (salt + strength)'),
              field('barcode', 'Barcode'),
              SizedBox(
                width: 280,
                child: DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in {...categories, _category}) DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (value) => setState(() => _category = value ?? _category),
                ),
              ),
              field('hsn', 'HSN code'),
              field('unitsPerPack', 'Tablets per strip (1 if not sold loose)', keyboard: TextInputType.number),
              field('price', 'Selling price per strip/pack (₹) *', keyboard: TextInputType.number),
              field('mrp', 'MRP per strip/pack (₹) *', keyboard: TextInputType.number),
              SizedBox(
                width: 280,
                child: DropdownButtonFormField<int>(
                  initialValue: _gst,
                  decoration: const InputDecoration(labelText: 'GST % *'),
                  items: [for (final g in gstRates) DropdownMenuItem(value: g, child: Text('$g'))],
                  onChanged: (value) => setState(() => _gst = value ?? _gst),
                ),
              ),
              SizedBox(
                width: 280,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Allow loose tablet sale'),
                  value: _loose,
                  onChanged: (value) => setState(() => _loose = value),
                ),
              ),
            ]),
            if (_error.isNotEmpty) ...[gap(context, 8), ErrorNote(_error)],
            gap(context, 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save product'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
