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
      setState(() => _error = 'Choose a product and batch.');
      return;
    }
    final packs = int.tryParse(_packs.text.trim().isEmpty ? '0' : _packs.text.trim());
    final loose = int.tryParse(_loose.text.trim().isEmpty ? '0' : _loose.text.trim());
    if (packs == null || loose == null) {
      setState(() => _error = 'Quantities must be whole numbers.');
      return;
    }
    final perPack = p.integer('unitsPerPack', 1);
    final units = packs * perPack + loose;
    if (units < 1) {
      setState(() => _error = 'Enter how many to return.');
      return;
    }
    _add(b.str('id'), p.str('name'), b.str('batch'), units, perPack, _rate.text.trim());
    _packs.text = '0';
    _loose.text = '0';
  }

  Future<void> _save(VoidCallback reload) async {
    final id = _distributorId;
    if (id == null) {
      setState(() => _error = 'Choose the distributor the goods go back to.');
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
      toast(context, '${record.str('id')} saved · credit note ${inr(record.money('total'))} from '
          '${record.str('distributorName')} — use it on their next bill.');
    } on ApiError catch (error) {
      setState(() => _error = error.message);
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
      title: 'Expired and expiring within 90 days',
      // Shorter on a phone, so the return form below is in reach; no fixed height when there is nothing to list.
      child: SizedBox(
        height: candidates.isEmpty ? null : (wide ? 320 : 200),
        child: candidates.isEmpty
            ? const EmptyNote('Nothing is expired or close to expiry.')
            : ListView.separated(
                itemCount: candidates.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final r = candidates[i];
                  return ListTile(
                    dense: true,
                    title: Text(r.str('name'), style: TextStyle(color: r.flag('expired') ? Palette.coral : Palette.ink)),
                    subtitle: Text('${r.flag('expired') ? 'Expired · ' : ''}'
                        'Batch ${r.str('batch')} · exp ${r.str('expiry')} · ${r.str('stockText')}'
                        '${r.str('distributor').isEmpty ? '' : ' · ${r.str('distributor')}'}'),
                    trailing: IconButton(icon: const Icon(Icons.add_circle_outline, color: Palette.green),
                        tooltip: 'Add ${r.str('name')} to the return', onPressed: () => _addCandidate(r)),
                    onTap: () => _addCandidate(r),
                  );
                },
              ),
      ),
    );

    final right = Panel(
      title: 'Return to distributor',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(
            width: 260,
            child: DropdownButtonFormField<String>(
              key: ValueKey('ret-dist-$_distributorId'),
              focusNode: _distributorFocus,
              initialValue: _distributorId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Distributor *'),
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
              decoration: const InputDecoration(labelText: 'Reason'),
              items: [for (final r in trade.returnReasons) DropdownMenuItem(value: r, child: Text(r))],
              onChanged: (r) => setState(() => _reason = r ?? 'Expiry'),
            ),
          ),
        ]),
        gap(context, 12),
        const Text('Any batch:', style: TextStyles.muted),
        gap(context, 6),
        Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: 260,
            child: PickerField<String>(
              label: 'Product',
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
              decoration: const InputDecoration(labelText: 'Batch'),
              items: [
                for (final b in batches)
                  DropdownMenuItem(value: b.str('id'), child: Text('${b.str('batch')} · exp ${b.str('expiry')} · '
                      '${rules.formatStock(b.integer('stock'), perPack)}')),
              ],
              onChanged: (id) => setState(() => _batchId = id),
            ),
          ),
          SizedBox(width: 90, child: TextField(controller: _packs, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Packs'))),
          SizedBox(width: 110, child: TextField(controller: _loose, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '+ loose units'))),
          SizedBox(width: 170, child: TextField(controller: _rate, keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Rate/pack ₹', helperText: 'Blank: the cost'))),
          OutlinedButton(onPressed: _addManual, child: const Text('Add')),
        ]),
        const Divider(height: 24),
        if (_items.isEmpty) const EmptyNote('Nothing in this return yet.'),
        for (final i in _items)
          ListTile(
            dense: true,
            title: Text(i.name),
            subtitle: Text('Batch ${i.batch} · ${rules.formatStock(i.units, i.perPack)} · '
                '${i.rate.isEmpty ? 'at cost' : '₹${i.rate} per pack'}'),
            trailing: IconButton(icon: const Icon(Icons.close, color: Palette.coral, size: 18), tooltip: 'Remove',
                onPressed: () => setState(() => _items.remove(i))),
          ),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 6), child: ErrorNote(_error!)),
        gap(context, 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(onPressed: _items.isEmpty ? null : () => _save(reload),
              child: const Text('Save return / credit note')),
        ),
      ]),
    );

    const columns = [Col('Date', 100), Col('Return', 80), Col('Distributor'), Col('Reason', 110), Col.right('Items', 60),
      Col.right('Credit note', 110), Col('By', 90)];
    final past = Panel(
      title: 'Past returns',
      child: SimpleTable(
        shrinkWrap: true,
        columns: columns,
        empty: 'No returns yet.',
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
