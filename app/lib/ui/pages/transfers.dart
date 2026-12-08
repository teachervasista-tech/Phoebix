/// Stock transfers with the other branches of the head office: the owner asks for them in the owner app. An
/// outgoing one is dispatched here (the stock leaves, soonest expiry first); an incoming one is received here (the
/// stock is added as the same batches). Shown only on a PC connected to a head office.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_sync_protocol/sync_protocol.dart' show TransferStatus;
import 'package:phoebix_ui_kit/theme.dart';

import '../state.dart';
import '../tables.dart';
import '../widgets.dart';

/// Where [t] stands, as this branch reads it.
String transferStatus(Json t) {
  final out = t.str('direction') == 'out';
  return switch (t.str('status')) {
    TransferStatus.requested => out ? 'To dispatch' : 'Requested',
    TransferStatus.inTransit => out ? 'In transit' : 'To receive',
    TransferStatus.received => 'Received',
    TransferStatus.cancelled => 'Cancelled',
    _ => t.str('status'),
  };
}

/// Whether [t] waits for this branch.
bool waitsHere(Json t) =>
    (t.str('direction') == 'out' && t.str('status') == TransferStatus.requested) ||
    (t.str('direction') == 'in' && t.str('status') == TransferStatus.inTransit);

class TransfersPage extends StatefulWidget {
  const TransfersPage({super.key});

  @override
  State<TransfersPage> createState() => _TransfersPageState();
}

class _TransfersPageState extends State<TransfersPage> {
  var _incoming = true;

  Future<void> _open(Json t, VoidCallback reload) async {
    final state = AppScope.of(context, listen: false);
    final out = t.str('direction') == 'out';
    final units = await showDialog<List<int>>(context: context, builder: (_) => _TransferDialog(t));
    if (units == null || !mounted) return;
    final done = await guard<Json>(context, () => state.api.record(out ? 'transfer.dispatch' : 'transfer.receive',
        {'transferId': t.str('id'), 'units': units}));
    if (done == null || !mounted) return;
    toast(context, out ? '${t.str('id')} dispatched to ${t.str('toName')}.' : '${t.str('id')} received into stock.');
    await state.reloadTransfers();
    state.dataChanged();
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context, listen: false);
    return Loader<List<Json>>(
      load: () => state.api.records('transfer.list'),
      builder: (context, all, reload) {
        final shown = all.where((t) => (t.str('direction') == 'in') == _incoming).toList();
        int waiting(bool incoming) => all.where((t) => (t.str('direction') == 'in') == incoming && waitsHere(t)).length;
        String label(String text, int n) => n == 0 ? text : '$text ($n)';
        return PageFrame(
          title: 'Transfers',
          subtitle: 'Stock moved between branches, as the owner asked',
          actions: [PageAction('Refresh', reload, icon: Icons.refresh)],
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 8, children: [
              ChoiceChip(label: Text(label('Incoming', waiting(true))), selected: _incoming,
                  onSelected: (_) => setState(() => _incoming = true)),
              ChoiceChip(label: Text(label('Outgoing', waiting(false))), selected: !_incoming,
                  onSelected: (_) => setState(() => _incoming = false)),
            ]),
            gap(context, 12),
            Expanded(
              child: Panel(
                padding: EdgeInsets.zero,
                child: SimpleTable(
                  columns: [const Col('Transfer', 100), Col(_incoming ? 'From' : 'To', 160), const Col.right('Items', 60),
                      const Col('Status', 120), const Col('Note')],
                  rows: [
                    for (final t in shown)
                      Cells(t.str('id'), [t.str('id'), _incoming ? t.str('fromName') : t.str('toName'),
                          '${t.objects('lines').length}', transferStatus(t), t.str('note')],
                          warn: waitsHere(t), muted: t.str('status') == TransferStatus.cancelled),
                  ],
                  empty: _incoming ? 'No stock has been sent to this branch.' : 'The owner has not asked this branch to send stock.',
                  onSelect: (id) => _open(shown.firstWhere((t) => t.str('id') == id), reload),
                  compact: (row) => ListTile(
                    title: Text('${row.cells[0]} · ${row.cells[1]}'),
                    subtitle: Text('${row.cells[2]} items${row.cells[4].isEmpty ? '' : ' · ${row.cells[4]}'}'),
                    trailing: Text(row.cells[3], style: row.warn ? const TextStyle(color: Palette.coral) : null),
                    onTap: () => _open(shown.firstWhere((t) => t.str('id') == row.id), reload),
                  ),
                ),
              ),
            ),
          ]),
        );
      },
    );
  }
}

/// A line's quantity as packs and loose units, filled with [units].
class _Quantity {
  _Quantity(int units, this.perPack)
      : packs = TextEditingController(text: '${units ~/ perPack}'),
        loose = TextEditingController(text: '${units % perPack}');

  final int perPack;
  final TextEditingController packs;
  final TextEditingController loose;

  /// Base units, or null when not whole numbers.
  int? get units {
    final p = int.tryParse(packs.text.trim().isEmpty ? '0' : packs.text.trim());
    final l = int.tryParse(loose.text.trim().isEmpty ? '0' : loose.text.trim());
    return p == null || l == null || p < 0 || l < 0 ? null : p * perPack + l;
  }

  void dispose() {
    packs.dispose();
    loose.dispose();
  }
}

/// One transfer's lines. When it waits for this branch, the quantities to dispatch (filled with what was asked
/// for) or to receive (filled with what was sent); the dialog gives them, in base units.
class _TransferDialog extends StatefulWidget {
  const _TransferDialog(this.transfer);

  final Json transfer;

  @override
  State<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<_TransferDialog> {
  late final Json _t = widget.transfer;
  late final bool _out = _t.str('direction') == 'out';
  late final bool _acting = waitsHere(_t);

  /// What the dialog lists: asked-for lines to dispatch, sent lines (batches) otherwise.
  late final List<Json> _lines = _out && _t.str('status') == TransferStatus.requested ? _t.objects('lines') : _t.objects('sent');
  late final List<_Quantity> _quantities = [
    for (final l in _lines) _Quantity(l.integer('units'), l.integer('unitsPerPack', 1)),
  ];
  String _error = '';

  @override
  void dispose() {
    for (final q in _quantities) {
      q.dispose();
    }
    super.dispose();
  }

  void _confirm() {
    final units = [for (final q in _quantities) q.units];
    if (units.contains(null)) {
      setState(() => _error = 'Quantities must be whole numbers.');
      return;
    }
    Navigator.of(context).pop(units.cast<int>());
  }

  String _received(int i) {
    final got = _t.objects('received').where((r) => r.integer('line', -1) == i).firstOrNull;
    if (got == null) return '';
    final sent = _lines[i].integer('units');
    final units = got.integer('units');
    final text = rules.formatStock(units, _lines[i].integer('unitsPerPack', 1));
    return units == sent ? 'received' : 'received $text';
  }

  @override
  Widget build(BuildContext context) {
    final who = _out ? 'To ${_t.str('toName')}' : 'From ${_t.str('fromName')}';
    final action = _out ? 'Dispatch' : 'Receive';
    return AlertDialog(
      title: Text('${_t.str('id')} · ${transferStatus(_t)}'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('$who${_t.str('note').isEmpty ? '' : ' · ${_t.str('note')}'}', style: TextStyles.muted),
            if (_acting)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_out
                    ? 'Enter what you are packing. The stock leaves this branch, soonest expiry first.'
                    : 'Enter what arrived. It is added to this branch\'s stock as the same batches.',
                    style: TextStyles.small),
              ),
            gap(context, 12),
            for (final (i, line) in _lines.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(line.str('name')),
                    Text([
                      if (line.str('batch').isNotEmpty) 'batch ${line.str('batch')} · exp ${line.str('expiry')}',
                      '${_out && _acting ? 'asked' : 'sent'} ${rules.formatStock(line.integer('units'), line.integer('unitsPerPack', 1))}',
                      if (!_acting && _received(i).isNotEmpty) _received(i),
                    ].join(' · '), style: TextStyles.small),
                  ])),
                  if (_acting) ...[
                    SizedBox(width: 80, child: TextField(controller: _quantities[i].packs,
                        decoration: const InputDecoration(labelText: 'Packs'), keyboardType: TextInputType.number)),
                    if (_quantities[i].perPack > 1) ...[
                      const SizedBox(width: 8),
                      SizedBox(width: 80, child: TextField(controller: _quantities[i].loose,
                          decoration: const InputDecoration(labelText: 'Loose'), keyboardType: TextInputType.number)),
                    ],
                  ],
                ]),
              ),
            if (_error.isNotEmpty) ErrorNote(_error),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(_acting ? 'Cancel' : 'Close')),
        if (_acting) FilledButton(onPressed: _confirm, child: Text(action)),
      ],
    );
  }
}
