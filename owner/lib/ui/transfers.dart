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
import 'words.dart';

String statusLabel(BuildContext context, String status) => switch (status) {
      TransferStatus.requested => context.l.requested,
      TransferStatus.inTransit => context.l.inTransit,
      TransferStatus.received => context.l.received,
      TransferStatus.cancelled => context.l.cancelled,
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
      title: context.l.transfers,
      subtitle: context.l.stockMovedBetweenBranchesTheSending,
      actions: [PageAction(context.l.newTransfer, () => _open(const NewTransferPage()), primary: true)],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final status in ['', ...TransferStatus.all])
            ChoiceChip(label: Text(status.isEmpty ? context.l.all : statusLabel(context, status)),
                selected: _status == status,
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
                  columns: [Col(context.l.transfer, 90), Col(context.l.from, 130), Col(context.l.to, 130),
                      Col.right(context.l.items, 60),
                      Col(context.l.status, 100), Col(context.l.note)],
                  rows: [
                    for (final t in transfers)
                      Cells(t.str('id'), [t.str('id'), t.obj('from').str('name'), t.obj('to').str('name'),
                          '${t.objects('lines').length}', statusLabel(context, t.str('status')), t.str('note')],
                          warn: lineTotals(t).any((l) => l.$3 != null && l.$3! < (l.$2 ?? 0)),
                          muted: t.str('status') == TransferStatus.cancelled),
                  ],
                  empty: context.l.noTransfersYetStartOneWith,
                  onSelect: open,
                  compact: (row) => ListTile(
                    title: Text('${row.cells[0]} · ${row.cells[1]} → ${row.cells[2]}'),
                    subtitle: Text([context.l.itemCount(row.cells[3]), if (row.cells[5].isNotEmpty) row.cells[5]]
                        .join(' · ')),
                    trailing: Text(row.cells[4], style: row.warn ? const TextStyle(color: Palette.coral) : null),
                    onTap: () => open(row.id),
                  ),
                ),
              );
            },
          ),
        ),
        gap(context, 6),
        Text(context.l.coralLessArrivedThanWasSent, style: TextStyles.small),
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
            context.l.askedBy(t.str('createdBy'), t.str('createdAt').split('T').first),
            if (t.str('dispatchedAt').isNotEmpty) context.l.dispatchedBy(t.str('dispatchedBy'),
                t.str('dispatchedAt').split('T').first),
            if (t.str('receivedAt').isNotEmpty) context.l.receivedBy(t.str('receivedBy'),
                t.str('receivedAt').split('T').first),
            if (t.str('cancelledAt').isNotEmpty) context.l.cancelledBy(t.str('cancelledBy'),
                t.str('cancelledAt').split('T').first),
          ];
          return PageFrame(
            title: id,
            subtitle: '${t.obj('from').str('name')} → ${t.obj('to').str('name')} · ${statusLabel(context, t.str('status'))}'
                '${t.str('note').isEmpty ? '' : ' · ${t.str('note')}'}',
            scroll: true,
            actions: [
              PageAction(context.l.refresh, reload, icon: Icons.refresh),
              if (t.str('status') == TransferStatus.requested)
                PageAction(context.l.cancelTransfer, () async {
                  if (!await confirm(context, context.l.cancel2(id),
                      context.l.tellNotToSendThisStock(t.obj('from').str('name')),
                      action: context.l.cancelTransfer)) {
                    return;
                  }
                  try {
                    await state.api.cancelTransfer(id);
                    reload();
                  } on ApiError catch (error) {
                    if (context.mounted) {
                      await showMessage(context, context.l.transfer, shownError(context, error.message));
                    }
                    reload();
                  }
                }, icon: Icons.close),
            ],
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Panel(title: context.l.progress, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final step in steps) Text(step),
                if (t.str('status') == TransferStatus.requested)
                  Text(context.l.waitingForToDispatchIt(t.obj('from').str('name')), style: TextStyles.muted),
                if (t.str('status') == TransferStatus.inTransit)
                  Text(context.l.waitingForToReceiveIt(t.obj('to').str('name')), style: TextStyles.muted),
              ])),
              gap(context, 12),
              Panel(
                title: context.l.products,
                child: SimpleTable(
                  shrinkWrap: true,
                  columns: [Col(context.l.product), Col.right(context.l.asked, 120), Col.right(context.l.sent2, 120),
                      Col.right(context.l.received, 120)],
                  rows: [
                    for (final (i, line) in t.objects('lines').indexed)
                      Cells('$i', [line.str('name'), units(totals[i].$1, line), units(totals[i].$2, line),
                          units(totals[i].$3, line)],
                          warn: totals[i].$3 != null && totals[i].$3! < (totals[i].$2 ?? 0)),
                  ],
                  compact: (row) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(row.cells[0], style: row.warn ? const TextStyle(color: Palette.coral) : null),
                    subtitle: Text(context.l.askedSentReceived(row.cells[1], row.cells[2], row.cells[3])),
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
      setState(() => _error = context.l.enterAQuantityForEachProduct);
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
      toast(context, context.l.sentToItDispatchesItNext(reply.obj('transfer').str('id'), _branchName(_from)));
      Navigator.of(context).pop();
    } on ApiError catch (error) {
      if (error.needsSignIn) {
        await _state.sessionEnded();
        return;
      }
      if (mounted) setState(() => _error = shownError(context, error.message));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Json> _branches = const [];

  String _branchName(String? id) => _branches.where((b) => b.str('id') == id).firstOrNull?.str('name') ?? '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.l.newTransfer)),
        body: Loader(
          load: _state.api.me,
          builder: (context, me, _) {
            _branches = me.objects('branches');
            if (_branches.length < 2) {
              return EmptyNote(context.l.transfersNeedTwoConnectedBranchesThat);
            }
            Widget pick(String label, String? value, ValueChanged<String?> chosen) => DropdownButtonFormField<String>(
                  initialValue: value,
                  decoration: InputDecoration(labelText: label),
                  items: [for (final b in _branches) DropdownMenuItem(value: b.str('id'), child: Text(b.str('name')))],
                  onChanged: chosen,
                );
            return PageFrame(
              title: context.l.newTransfer,
              subtitle: context.l.theSendingBranchDispatchesItThen,
              scroll: true,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Wrap(spacing: 12, runSpacing: 12, children: [
                  SizedBox(width: 240, child: pick(context.l.from, _from, (id) => setState(() {
                        _from = id;
                        for (final l in _lines) {
                          l.dispose();
                        }
                        _lines.clear();
                      }))),
                  SizedBox(width: 240, child: pick(context.l.to, _to, (id) => setState(() => _to = id))),
                ]),
                gap(context, 12),
                if (_from != null) ...[
                  Panel(
                    title: context.l.products,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (_lines.isEmpty) EmptyNote(context.l.addProductsFromTheSendingBranch),
                      for (final l in _lines)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(children: [
                            Expanded(child: Text(context.l.at2(l.product.str('name'), _branchName(_from),
                                formatStock(l.product.integer('stock'), l.perPack)))),
                            SizedBox(width: 80, child: TextField(controller: l.packs,
                                decoration: InputDecoration(labelText: context.l.packs),
                                    keyboardType: TextInputType.number)),
                            if (l.perPack > 1) ...[
                              const SizedBox(width: 8),
                              SizedBox(width: 80, child: TextField(controller: l.loose,
                                  decoration: InputDecoration(labelText: context.l.loose),
                                      keyboardType: TextInputType.number)),
                            ],
                            IconButton(
                              tooltip: context.l.remove(l.product.str('name')),
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(() {
                                _lines.remove(l);
                                l.dispose();
                              }),
                            ),
                          ]),
                        ),
                      TextField(controller: _note, decoration: InputDecoration(labelText: context.l.noteOptional)),
                      if (_error.isNotEmpty) ...[gap(context, 8), ErrorNote(_error)],
                      gap(context, 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: _busy || _lines.isEmpty || _to == null ? null : _send,
                          icon: const Icon(Icons.local_shipping_outlined),
                          label: Text(context.l.sendTransfer),
                        ),
                      ),
                    ]),
                  ),
                  gap(context, 12),
                  Panel(
                    title: context.l.stockAt(_branchName(_from)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      TextField(
                        controller: _search,
                        decoration: InputDecoration(labelText: context.l.searchNameBrandBarcode,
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
                            if (products.isEmpty) return EmptyNote(context.l.nothingInStockMatches);
                            return ListView(children: [
                              for (final p in products)
                                Line(
                                  title: p.str('name'),
                                  subtitle: '${formatStock(p.integer('stock'), p.integer('unitsPerPack', 1))}'
                                      '${p.str('expiry').isEmpty ? '' : ' · first expiry ${p.str('expiry')}'}',
                                  trailing: _lines.any((l) => l.product.str('productId') == p.str('productId'))
                                      ? 'added'
                                      : context.l.add,
                                  onTap: _lines.any((l) => l.product.str('productId') == p.str('productId'))
                                      ? null
                                      : () => setState(() => _lines.add(_Line(p))),
                                ),
                              if (stock.flag('more'))
                                Text(context.l.searchToFindMore, style: TextStyles.small),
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
