/// Stock transfers between branches: the list, a new one (from, to, what and how much, from the sending branch's
/// stock as it last sent it), and one transfer: what was asked for, sent and received, and cancelling it before it
/// is dispatched.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/rules.dart' show formatStock;
import 'package:phoebix_sync_protocol/sync_protocol.dart' show TransferStatus;
import 'package:phoebix_ui_kit/tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../api.dart';
import '../state.dart';
import 'common.dart';

String statusLabel(String status) => switch (status) {
      TransferStatus.requested => 'Requested',
      TransferStatus.inTransit => 'In transit',
      TransferStatus.received => 'Received',
      TransferStatus.cancelled => 'Cancelled',
      _ => status,
    };

int _sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);

/// Per requested line of [t]: (asked, sent, received) base units; sent and received are null until known. A
/// line may go as several batches (sent[j].line is the requested line), and received[k].line is a sent batch.
List<(int, int?, int?)> lineTotals(Json t) {
  final sent = t.objects('sent');
  final received = t.objects('received');
  int receivedOf(int j) => _sum([for (final r in received) if (r.integer('line', -1) == j) r.integer('units')]);
  return [
    for (final (i, line) in t.objects('lines').indexed)
      (
        line.integer('units'),
        sent.isEmpty ? null : _sum([for (final s in sent) if (s.integer('line', -1) == i) s.integer('units')]),
        received.isEmpty
            ? null
            : _sum([for (final (j, s) in sent.indexed) if (s.integer('line', -1) == i) receivedOf(j)]),
      ),
  ];
}

class TransfersPage extends StatefulWidget {
  const TransfersPage({super.key});

  @override
  State<TransfersPage> createState() => _TransfersPageState();
}

class _TransfersPageState extends State<TransfersPage> {
  var _status = '';
  var _version = 0;

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    return PageFrame(
      title: 'Transfers',
      subtitle: 'Stock moved between branches: the sending branch dispatches it, the receiving branch receives it',
      actions: [PageAction('New transfer', () => _open(const NewTransferPage()), primary: true)],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final status in ['', ...TransferStatus.all])
            ChoiceChip(label: Text(status.isEmpty ? 'All' : statusLabel(status)), selected: _status == status,
                onSelected: (_) => setState(() => _status = status)),
        ]),
        gap(context, 12),
        Expanded(
          child: Loader(
            reloadKey: (_status, _version),
            load: () => state.api.transfers(status: _status),
            builder: (context, data, reload) {
              final transfers = data.objects('transfers');
              void open(String id) => _open(TransferPage(id: id));
              return Panel(
                padding: EdgeInsets.zero,
                child: SimpleTable(
                  columns: const [Col('Transfer', 90), Col('From', 130), Col('To', 130), Col.right('Items', 60),
                      Col('Status', 100), Col('Note')],
                  rows: [
                    for (final t in transfers)
                      Cells(t.str('id'), [t.str('id'), t.obj('from').str('name'), t.obj('to').str('name'),
                          '${t.objects('lines').length}', statusLabel(t.str('status')), t.str('note')],
                          warn: lineTotals(t).any((l) => l.$3 != null && l.$3! < (l.$2 ?? 0)),
                          muted: t.str('status') == TransferStatus.cancelled),
                  ],
                  empty: 'No transfers yet. Start one with New transfer.',
                  onSelect: open,
                  compact: (row) => ListTile(
                    title: Text('${row.cells[0]} · ${row.cells[1]} → ${row.cells[2]}'),
                    subtitle: Text('${row.cells[3]} items${row.cells[5].isEmpty ? '' : ' · ${row.cells[5]}'}'),
                    trailing: Text(row.cells[4], style: row.warn ? const TextStyle(color: Palette.coral) : null),
                    onTap: () => open(row.id),
                  ),
                ),
              );
            },
          ),
        ),
        gap(context, 6),
        const Text('Coral: less arrived than was sent.', style: TextStyles.small),
      ]),
    );
  }
}

/// One transfer: from, to, its progress, and per product what was asked for, sent and received.
class TransferPage extends StatelessWidget {
  const TransferPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    return Scaffold(
      appBar: AppBar(title: Text(id)),
      body: Loader(
        load: () => state.api.transfer(id),
        builder: (context, data, reload) {
          final t = data.obj('transfer');
          final totals = lineTotals(t);
          String units(int? n, Json line) => n == null ? '—' : formatStock(n, line.integer('unitsPerPack', 1));
          final steps = [
            'Asked by ${t.str('createdBy')} · ${t.str('createdAt').split('T').first}',
            if (t.str('dispatchedAt').isNotEmpty) 'Dispatched by ${t.str('dispatchedBy')} · ${t.str('dispatchedAt').split('T').first}',
            if (t.str('receivedAt').isNotEmpty) 'Received by ${t.str('receivedBy')} · ${t.str('receivedAt').split('T').first}',
            if (t.str('cancelledAt').isNotEmpty) 'Cancelled by ${t.str('cancelledBy')} · ${t.str('cancelledAt').split('T').first}',
          ];
          return PageFrame(
            title: id,
            subtitle: '${t.obj('from').str('name')} → ${t.obj('to').str('name')} · ${statusLabel(t.str('status'))}'
                '${t.str('note').isEmpty ? '' : ' · ${t.str('note')}'}',
            scroll: true,
            actions: [
              PageAction('Refresh', reload, icon: Icons.refresh),
              if (t.str('status') == TransferStatus.requested)
                PageAction('Cancel transfer', () async {
                  if (!await confirm(context, 'Cancel $id', 'Tell ${t.obj('from').str('name')} not to send this stock?',
                      action: 'Cancel transfer')) {
                    return;
                  }
                  try {
                    await state.api.cancelTransfer(id);
                    reload();
                  } on ApiError catch (error) {
                    if (context.mounted) await showMessage(context, 'Transfer', error.message);
                    reload();
                  }
                }, icon: Icons.close),
            ],
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Panel(title: 'Progress', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final step in steps) Text(step),
                if (t.str('status') == TransferStatus.requested)
                  Text('Waiting for ${t.obj('from').str('name')} to dispatch it.', style: TextStyles.muted),
                if (t.str('status') == TransferStatus.inTransit)
                  Text('Waiting for ${t.obj('to').str('name')} to receive it.', style: TextStyles.muted),
              ])),
              gap(context, 12),
              Panel(
                title: 'Products',
                child: SimpleTable(
                  shrinkWrap: true,
                  columns: const [Col('Product'), Col.right('Asked', 120), Col.right('Sent', 120), Col.right('Received', 120)],
                  rows: [
                    for (final (i, line) in t.objects('lines').indexed)
                      Cells('$i', [line.str('name'), units(totals[i].$1, line), units(totals[i].$2, line),
                          units(totals[i].$3, line)],
                          warn: totals[i].$3 != null && totals[i].$3! < (totals[i].$2 ?? 0)),
                  ],
                  compact: (row) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(row.cells[0], style: row.warn ? const TextStyle(color: Palette.coral) : null),
                    subtitle: Text('asked ${row.cells[1]} · sent ${row.cells[2]} · received ${row.cells[3]}'),
                  ),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}

/// A product on a new transfer and how much of it, in packs and loose units.
class _Line {
  _Line(this.product);

  final Json product;
  final packs = TextEditingController(text: '1');
  final loose = TextEditingController(text: '0');

  int get perPack => product.integer('unitsPerPack', 1);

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

class NewTransferPage extends StatefulWidget {
  const NewTransferPage({super.key});

  @override
  State<NewTransferPage> createState() => _NewTransferPageState();
}

class _NewTransferPageState extends State<NewTransferPage> {
  late final OwnerState _state = OwnerScope.of(context, listen: false);
  final _search = TextEditingController();
  final _note = TextEditingController();
  final _lines = <_Line>[];
  String? _from;
  String? _to;
  var _query = '';
  var _busy = false;
  String _error = '';

  @override
  void dispose() {
    _search.dispose();
    _note.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    final units = [for (final l in _lines) l.units];
    if (units.any((u) => u == null || u == 0)) {
      setState(() => _error = 'Enter a quantity for each product, in whole packs and loose units.');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final reply = await _state.api.createTransfer(from: _from!, to: _to!, note: _note.text.trim(), lines: [
        for (final (i, l) in _lines.indexed) {'productId': l.product.str('productId'), 'units': units[i]},
      ]);
      if (!mounted) return;
      toast(context, '${reply.obj('transfer').str('id')} sent to ${_branchName(_from)}: it dispatches it next.');
      Navigator.of(context).pop();
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        await _state.sessionEnded();
        return;
      }
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Json> _branches = const [];

  String _branchName(String? id) => _branches.where((b) => b.str('id') == id).firstOrNull?.str('name') ?? '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New transfer')),
        body: Loader(
          load: _state.api.me,
          builder: (context, me, _) {
            _branches = me.objects('branches');
            if (_branches.length < 2) {
              return const EmptyNote('Transfers need two connected branches that you can see.');
            }
            Widget pick(String label, String? value, ValueChanged<String?> chosen) => DropdownButtonFormField<String>(
                  initialValue: value,
                  decoration: InputDecoration(labelText: label),
                  items: [for (final b in _branches) DropdownMenuItem(value: b.str('id'), child: Text(b.str('name')))],
                  onChanged: chosen,
                );
            return PageFrame(
              title: 'New transfer',
              subtitle: 'The sending branch dispatches it, then the receiving branch receives it',
              scroll: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Wrap(spacing: 12, runSpacing: 12, children: [
                  SizedBox(width: 240, child: pick('From', _from, (id) => setState(() {
                        _from = id;
                        for (final l in _lines) {
                          l.dispose();
                        }
                        _lines.clear();
                      }))),
                  SizedBox(width: 240, child: pick('To', _to, (id) => setState(() => _to = id))),
                ]),
                gap(context, 12),
                if (_from != null) ...[
                  Panel(
                    title: 'Products',
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (_lines.isEmpty) const EmptyNote('Add products from the sending branch\'s stock below.'),
                      for (final l in _lines)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            Expanded(child: Text('${l.product.str('name')}\n'
                                'at ${_branchName(_from)}: ${formatStock(l.product.integer('stock'), l.perPack)}')),
                            SizedBox(width: 80, child: TextField(controller: l.packs,
                                decoration: const InputDecoration(labelText: 'Packs'), keyboardType: TextInputType.number)),
                            if (l.perPack > 1) ...[
                              const SizedBox(width: 8),
                              SizedBox(width: 80, child: TextField(controller: l.loose,
                                  decoration: const InputDecoration(labelText: 'Loose'), keyboardType: TextInputType.number)),
                            ],
                            IconButton(
                              tooltip: 'Remove ${l.product.str('name')}',
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(() {
                                _lines.remove(l);
                                l.dispose();
                              }),
                            ),
                          ]),
                        ),
                      TextField(controller: _note, decoration: const InputDecoration(labelText: 'Note (optional)')),
                      if (_error.isNotEmpty) ...[gap(context, 8), ErrorNote(_error)],
                      gap(context, 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _busy || _lines.isEmpty || _to == null ? null : _send,
                          icon: const Icon(Icons.local_shipping_outlined),
                          label: const Text('Send transfer'),
                        ),
                      ),
                    ]),
                  ),
                  gap(context, 12),
                  Panel(
                    title: 'Stock at ${_branchName(_from)}',
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      TextField(
                        controller: _search,
                        decoration: const InputDecoration(labelText: 'Search name, brand, barcode',
                            prefixIcon: Icon(Icons.search)),
                        onSubmitted: (text) => setState(() => _query = text.trim()),
                      ),
                      gap(context, 8),
                      SizedBox(
                        height: 320,
                        child: Loader(
                          reloadKey: (_from, _query),
                          load: () => _state.api.transferStock(_from!, search: _query),
                          builder: (context, stock, _) {
                            final products = stock.objects('products');
                            if (products.isEmpty) return const EmptyNote('Nothing in stock matches.');
                            return ListView(children: [
                              for (final p in products)
                                Line(
                                  title: p.str('name'),
                                  subtitle: '${formatStock(p.integer('stock'), p.integer('unitsPerPack', 1))}'
                                      '${p.str('expiry').isEmpty ? '' : ' · first expiry ${p.str('expiry')}'}',
                                  trailing: _lines.any((l) => l.product.str('productId') == p.str('productId'))
                                      ? 'added'
                                      : 'Add',
                                  onTap: _lines.any((l) => l.product.str('productId') == p.str('productId'))
                                      ? null
                                      : () => setState(() => _lines.add(_Line(p))),
                                ),
                              if (stock.flag('more'))
                                const Text('Search to find more.', style: TextStyles.small),
                            ]);
                          },
                        ),
                      ),
                    ]),
                  ),
                ],
              ]),
            );
          },
        ),
      );
}
