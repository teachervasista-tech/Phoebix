/// Returns to the distributor: expired, expiring or damaged stock goes back and becomes a credit note for
/// their next bill.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/trade.dart' as trade;
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';
import '../words.dart';
import 'purchase_entry.dart' show productLabel;

class _Item {
  const _Item(this.batchId, this.name, this.batch, this.units, this.perPack, this.rate);

  final String batchId;
  final String name;
  final String batch;
  final int units;
  final int perPack;

  /// Rupees per pack as typed; blank means the batch's cost.
  final String rate;
}

class PurchaseReturns extends StatefulWidget {
  const PurchaseReturns({required this.products, required this.distributors, super.key});

  final List<Json> products;
  final List<Json> distributors;

  @override
  State<PurchaseReturns> createState() => _PurchaseReturnsState();
}

class _PurchaseReturnsState extends State<PurchaseReturns> {
  late AppState _app;
  String? _distributorId;
  var _reason = 'Expiry';
  String? _productId;
  String? _batchId;
  final _packs = TextEditingController(text: '0');
  final _loose = TextEditingController(text: '0');
  final _rate = TextEditingController();
  // Kept here: the dropdowns are rebuilt (new key) on each choice, and their focus must survive that.
  final _distributorFocus = FocusNode();
  final _reasonFocus = FocusNode();
  final _items = <_Item>[];
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context, listen: false);
  }

  @override
  void dispose() {
    _packs.dispose();
    _loose.dispose();
    _rate.dispose();
    _distributorFocus.dispose();
    _reasonFocus.dispose();
    super.dispose();
  }

  Json? get _product => widget.products.where((p) => p.str('id') == _productId).firstOrNull;

  void _add(String batchId, String name, String batch, int units, int perPack, String rate) => setState(() {
        _items
          ..removeWhere((i) => i.batchId == batchId)
          ..add(_Item(batchId, name, batch, units, perPack, rate));
        _error = null;
      });

  void _addCandidate(Json row) {
    if (row.str('distributorId').isNotEmpty && _distributorId == null &&
        widget.distributors.any((d) => d.str('id') == row.str('distributorId'))) {
      _distributorId = row.str('distributorId');
    }
    _reason = row.flag('expired') ? 'Expiry' : 'Near expiry';
    _add(row.str('batchId'), row.str('name'), row.str('batch'), row.integer('stock'), row.integer('unitsPerPack', 1), '');
  }

  void _addManual() {
    final p = _product;
    final b = p?.objects('batches').where((b) => b.str('id') == _batchId).firstOrNull;
    if (p == null || b == null) {
      setState(() => _error = context.l.chooseAProductAndBatch);
      return;
    }
    final packs = int.tryParse(_packs.text.trim().isEmpty ? '0' : _packs.text.trim());
    final loose = int.tryParse(_loose.text.trim().isEmpty ? '0' : _loose.text.trim());
    if (packs == null || loose == null) {
      setState(() => _error = context.l.quantitiesMustBeWholeNumbers);
      return;
    }
    final perPack = p.integer('unitsPerPack', 1);
    final units = packs * perPack + loose;
    if (units < 1) {
      setState(() => _error = context.l.enterHowManyToReturn);
      return;
    }
    _add(b.str('id'), p.str('name'), b.str('batch'), units, perPack, _rate.text.trim());
    _packs.text = '0';
    _loose.text = '0';
  }

  Future<void> _save(VoidCallback reload) async {
    final id = _distributorId;
    if (id == null) {
      setState(() => _error = context.l.chooseTheDistributorTheGoodsGo);
      return;
    }
    try {
      final record = await _app.api.record('purchases.returnToDistributor', {
        'distributorId': id,
        'reason': _reason,
        'items': [for (final i in _items) {'batchId': i.batchId, 'units': i.units, 'rate': i.rate}],
      });
      if (!mounted) return;
      setState(_items.clear);
      _app.dataChanged();
      toast(context, context.l.savedCreditNoteFromUseIt(record.str('id'), inr(record.money('total')),
          record.str('distributorName')));
    } on ApiError catch (error) {
      setState(() => _error = shownError(context, error.message));
    }
  }

  @override
  Widget build(BuildContext context) => Loader<(List<Json>, List<Json>)>(
        load: () async => (await _app.api.records('purchases.returnCandidates'), await _app.api.records('purchases.returns')),
        builder: (context, data, reload) => _body(context, data.$1, data.$2, reload),
      );

  Widget _body(BuildContext context, List<Json> candidates, List<Json> history, VoidCallback reload) {
    final wide = isWide(context);
    final product = _product;
    final batches = [for (final b in product?.objects('batches') ?? const <Json>[]) if (b.integer('stock') > 0) b];
    final perPack = product?.integer('unitsPerPack', 1) ?? 1;

    final left = Panel(
      title: context.l.expiredAndExpiringWithin90Days,
      // Shorter on a phone, so the return form below is in reach; no fixed height when there is nothing to list.
      child: SizedBox(
        height: candidates.isEmpty ? null : (wide ? 320 : 200),
        child: candidates.isEmpty
            ? EmptyNote(context.l.nothingIsExpiredOrCloseTo)
            : ListView.separated(
                itemCount: candidates.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = candidates[i];
                  return ListTile(
                    dense: true,
                    title: Text(r.str('name'), style: TextStyle(color: r.flag('expired') ? Palette.coral : Palette.ink)),
                    subtitle: Text('${r.flag('expired') ? '${shown(context, 'Expired')} · ' : ''}'
                        '${context.l.batchExp(r.str('batch'), r.str('expiry'))} · ${r.str('stockText')}'
                        '${r.str('distributor').isEmpty ? '' : ' · ${r.str('distributor')}'}'),
                    trailing: IconButton(icon: const Icon(Icons.add_circle_outline, color: Palette.green),
                        tooltip: context.l.addToTheReturn(r.str('name')), onPressed: () => _addCandidate(r)),
                    onTap: () => _addCandidate(r),
                  );
                },
              ),
      ),
    );

    final right = Panel(
      title: context.l.returnToDistributor,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(
            width: 260,
            child: DropdownButtonFormField<String>(
              key: ValueKey('ret-dist-$_distributorId'),
              focusNode: _distributorFocus,
              initialValue: _distributorId,
              isExpanded: true,
              decoration: InputDecoration(labelText: context.l.distributorRequired),
              items: [for (final d in widget.distributors) DropdownMenuItem(value: d.str('id'), child: Text(d.str('name')))],
              onChanged: (id) => setState(() => _distributorId = id),
            ),
          ),
          SizedBox(
            width: 160,
            child: DropdownButtonFormField<String>(
              key: ValueKey('ret-reason-$_reason'),
              focusNode: _reasonFocus,
              initialValue: _reason,
              isExpanded: true,
              decoration: InputDecoration(labelText: context.l.reason),
              items: [for (final r in trade.returnReasons) DropdownMenuItem(value: r, child: Text(shown(context, r)))],
              onChanged: (r) => setState(() => _reason = r ?? 'Expiry'),
            ),
          ),
        ]),
        gap(context, 12),
        Text(context.l.anyBatch, style: TextStyles.muted),
        gap(context, 6),
        Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: 260,
            child: PickerField<String>(
              label: context.l.product,
              entries: [
                for (final p in widget.products) DropdownMenuEntry(value: p.str('id'), label: productLabel(p)),
              ],
              onSelected: (id) => setState(() {
                _productId = id;
                final first = widget.products.where((p) => p.str('id') == id).firstOrNull?.objects('batches')
                    .where((b) => b.integer('stock') > 0).firstOrNull;
                _batchId = first?.str('id');
              }),
            ),
          ),
          SizedBox(
            width: 260,
            child: DropdownButtonFormField<String>(
              key: ValueKey('ret-batch-$_productId'),
              initialValue: _batchId,
              isExpanded: true,
              decoration: InputDecoration(labelText: context.l.batch),
              items: [
                for (final b in batches)
                  DropdownMenuItem(value: b.str('id'), child: Text(context.l.exp(b.str('batch'), b.str('expiry'),
                      rules.formatStock(b.integer('stock'), perPack)))),
              ],
              onChanged: (id) => setState(() => _batchId = id),
            ),
          ),
          SizedBox(width: 90, child: TextField(controller: _packs, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.l.packs))),
          SizedBox(width: 110, child: TextField(controller: _loose, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.l.looseUnits))),
          SizedBox(width: 170, child: TextField(controller: _rate, keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: context.l.ratePack, helperText: context.l.blankTheCost))),
          OutlinedButton(onPressed: _addManual, child: Text(context.l.add)),
        ]),
        const Divider(height: 24),
        if (_items.isEmpty) EmptyNote(context.l.nothingInThisReturnYet),
        for (final i in _items)
          ListTile(
            dense: true,
            title: Text(i.name),
            subtitle: Text('${context.l.batch} ${i.batch} · ${rules.formatStock(i.units, i.perPack)} · '
                '${i.rate.isEmpty ? context.l.atCost : context.l.ratePerPack(i.rate)}'),
            trailing: IconButton(icon: const Icon(Icons.close, color: Palette.coral, size: 18), tooltip: context.l.remove,
                onPressed: () => setState(() => _items.remove(i))),
          ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 6), child: ErrorNote(_error!)),
        gap(context, 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(onPressed: _items.isEmpty ? null : () => _save(reload),
              child: Text(context.l.saveReturnCreditNote)),
        ),
      ]),
    );

    final columns = [Col(context.l.date, 100), Col(context.l.returnWord, 80), Col(context.l.distributor),
        Col(context.l.reason, 110), Col.right(context.l.items, 60),
      Col.right(context.l.creditNote, 110), Col(context.l.by, 90)];
    final past = Panel(
      title: context.l.pastReturns,
      child: SimpleTable(
        shrinkWrap: true,
        columns: columns,
        empty: context.l.noReturnsYet,
        rows: [
          for (final r in history)
            Cells(r.str('id'), [r.str('date'), r.str('id'), r.str('distributorName'), r.str('reason'),
              '${r.objects('lines').length}', inr(r.money('total')), r.str('createdBy')]),
        ],
        compact: (row) => ListTile(dense: true, title: Text('${row.cells[1]} · ${row.cells[2]}'),
            subtitle: Text('${row.cells[0]} · ${row.cells[3]}'), trailing: Text(row.cells[5])),
      ),
    );

    return ListView(padding: const EdgeInsets.only(top: 12), children: [
      if (wide)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ])
      else ...[left, gap(context, 12), right],
      gap(context, 12),
      past,
    ]);
  }
}
