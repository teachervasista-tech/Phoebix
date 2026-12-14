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
import 'words.dart';

/// The branch app's product categories.
const categories = ['Tablets', 'Capsules', 'Syrups', 'Injections', 'Ointments', 'Devices', 'Personal care', 'Wellness',
  'Others'];

/// How a central product stands at its branches, in words: '2 branches · 1 own price · 1 not updated yet'.
String branchNote(BuildContext context, Json p) {
  final linked = p.integer('linked');
  return [
    linked == 1 ? context.l.n1Branch : context.l.branches2(linked),
    if (p.integer('ownPrice') > 0) context.l.ownPrice(p.integer('ownPrice')),
    if (p.integer('behind') > 0) context.l.countNotUpdatedYet(p.integer('behind')),
  ].join(' · ');
}

/// How the central product [product] stands at one branch ([at], from centralProduct's branches).
String branchStatus(BuildContext context, Json product, Json at) {
  final waiting = at.flag('waiting');
  if (!at.containsKey('productId')) return waiting ? context.l.onItsWay : context.l.notLinkedYet;
  if (at.flag('localPrice')) return context.l.keepsItsOwnPrice;
  if (at.integer('price') != product.integer('price') || at.integer('mrp') != product.integer('mrp')) {
    return waiting ? context.l.onItsWay : context.l.notUpdatedYet;
  }
  return context.l.headOfficePrice;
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
          title: Text(context.l.importProductsFrom),
          children: [
            for (final b in branches)
              SimpleDialogOption(onPressed: () => Navigator.of(context).pop(b), child: Text(b.str('name'))),
          ],
        ),
      );
      if (chosen == null || !mounted) return;
      final name = chosen.str('name');
      if (!await confirm(context, context.l.importFrom(name),
          context.l.addSProductsToTheCentral(name), action: context.l.importWord)) {
        return;
      }
      final reply = await state.api.importCentralProducts(chosen.str('id'));
      if (!mounted) return;
      final skipped = reply.integer('skipped');
      final added = reply.integer('added');
      toast(context, skipped == 0 ? context.l.addedProductsFrom(added, name)
          : context.l.addedProductsFromWereAlreadyIn(added, name, skipped));
      setState(() => _version++);
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        await state.sessionEnded();
      } else if (mounted) {
        await showMessage(context, context.l.importWord, shownError(context, error.message));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    return PageFrame(
      title: context.l.products,
      subtitle: context.l.oneListForEveryBranchThey,
      actions: [
        if (state.isOwner) ...[
          PageAction(context.l.importFromABranch, _import, icon: Icons.download_outlined),
          PageAction(context.l.newProduct, () => _open(const ProductFormPage()), primary: true),
        ],
      ],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: 280,
            child: TextField(
              controller: _search,
              decoration: InputDecoration(labelText: context.l.searchNameBrandBarcode, prefixIcon: Icon(Icons.search)),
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
                    ? context.l.theListIsEmptyStartIt
                    : context.l.theListIsEmptyAnOwner);
              }
              final products = data.objects('products');
              void open(String id) => _open(ProductPage(id: id));
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  child: Panel(
                    padding: EdgeInsets.zero,
                    child: SimpleTable(
                      columns: [Col(context.l.product), Col.right(context.l.price, 90), Col.right(context.l.mrp, 90),
                          Col(context.l.branches, 260)],
                      rows: [
                        for (final p in products)
                          Cells(p.str('id'), [p.str('name'), inr(p.integer('price')), inr(p.integer('mrp')), branchNote(context, p)],
                              warn: p.integer('behind') > 0),
                      ],
                      empty: context.l.noProductsMatch,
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
                    [
                      context.l.coralABranchHasNotTaken,
                      if (data.flag('more')) context.l.onlyTheFirstAreShownSearch(products.length),
                    ].join('   · '),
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
      appBar: AppBar(title: Text(context.l.product)),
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
              PageAction(context.l.refresh, reload, icon: Icons.refresh),
              if (state.isOwner)
                PageAction(context.l.edit, () async {
                  await Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => ProductFormPage(product: p)));
                  reload();
                }, icon: Icons.edit_outlined),
            ],
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Panel(title: context.l.details, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.l.priceMrpGst(inr(p.integer('price')), inr(p.integer('mrp')), p.integer('gst'))),
                Text(pack == 1 ? context.l.soldByTheUnit
                    : p.flag('allowLoose') ? context.l.toAPackSoldLooseToo(pack) : context.l.toAPack(pack)),
                if (p.str('composition').isNotEmpty) Text(p.str('composition')),
                Text([
                  if (p.str('hsn').isNotEmpty) 'HSN ${p.str('hsn')}',
                  p.str('barcode').isEmpty ? context.l.noBarcode : context.l.barcode(displayBarcode(p.str('barcode'))),
                  if (p.str('manufacturer').isNotEmpty) p.str('manufacturer'),
                ].join(' · '), style: TextStyles.muted),
              ])),
              gap(context, 12),
              Panel(
                title: context.l.atEachBranch,
                child: SimpleTable(
                  shrinkWrap: true,
                  columns: [Col(context.l.branch), Col.right(context.l.price, 90), Col.right(context.l.mrp, 90), Col('',
                      180)],
                  rows: [
                    for (final b in data.objects('branches'))
                      Cells(b.str('id'), [
                        b.str('name'),
                        b.containsKey('productId') ? inr(b.integer('price')) : '—',
                        b.containsKey('productId') ? inr(b.integer('mrp')) : '—',
                        branchStatus(context, p, b),
                      ], warn: branchStatus(context, p, b) == context.l.notUpdatedYet),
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
              Text(context.l.aBranchTakesAChangeAt, style: TextStyles.small),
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
      toast(context, context.l.savedEveryBranchTakesItAt(reply.obj('product').str('name')));
      Navigator.of(context).pop();
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        await state.sessionEnded();
        return;
      }
      if (mounted) setState(() => _error = shownError(context, error.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.product == null ? context.l.newProduct : context.l.edit2(_p.str('name'));
    Widget field(String key, String label, {TextInputType? keyboard}) => SizedBox(
          width: 280,
          child: TextField(controller: _fields[key], decoration: InputDecoration(labelText: label), keyboardType: keyboard),
        );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PageFrame(
        title: title,
        subtitle: context.l.everyBranchTakesItAtIts,
        scroll: true,
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 12, runSpacing: 12, children: [
              field('name', context.l.productNameRequired),
              field('brand', context.l.brandPack),
              field('manufacturer', context.l.manufacturer),
              field('composition', context.l.compositionSaltStrength),
              field('barcode', context.l.barcode2),
              SizedBox(
                width: 280,
                child: DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: InputDecoration(labelText: context.l.category),
                  items: [
                    for (final c in {...categories, _category})
                      DropdownMenuItem(value: c, child: Text(shown(context, c))),
                  ],
                  onChanged: (value) => setState(() => _category = value ?? _category),
                ),
              ),
              field('hsn', context.l.hsnCode),
              field('unitsPerPack', context.l.tabletsPerStrip1IfNot, keyboard: TextInputType.number),
              field('price', context.l.sellingPricePerStripPackRequired, keyboard: TextInputType.number),
              field('mrp', context.l.mrpPerStripPackRequired, keyboard: TextInputType.number),
              SizedBox(
                width: 280,
                child: DropdownButtonFormField<int>(
                  initialValue: _gst,
                  decoration: InputDecoration(labelText: context.l.gstRequired),
                  items: [for (final g in gstRates) DropdownMenuItem(value: g, child: Text('$g'))],
                  onChanged: (value) => setState(() => _gst = value ?? _gst),
                ),
              ),
              SizedBox(
                width: 280,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.l.allowLooseTabletSale),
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
                label: Text(context.l.saveProduct),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
