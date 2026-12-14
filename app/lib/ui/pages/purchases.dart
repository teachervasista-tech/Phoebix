/// Purchases: enter (or import) distributor bills, list them, return stock, and manage distributors and what
/// is owed to them. F2 opens a new bill, Ctrl+F2 the list.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/trade.dart' as trade;
import '../printing.dart';
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';
import 'purchase_entry.dart';
import 'purchase_returns.dart';
import '../words.dart';

const purchaseTabs = ['entry', 'list', 'returns', 'distributors'];

class PurchasesPage extends StatefulWidget {
  const PurchasesPage({super.key});

  @override
  State<PurchasesPage> createState() => _PurchasesPageState();
}

class _PurchasesPageState extends State<PurchasesPage> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: purchaseTabs.length, vsync: this);
  final _entry = GlobalKey<PurchaseEntryState>();
  late AppState _app;
  int? _version;
  List<Json> _products = [];
  List<Json> _distributors = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    _app.setShortcuts('purchases', _shortcut);
    if (_app.dataVersion != _version) {
      _version = _app.dataVersion;
      _reload();
    }
    if (_app.request?.page == 'purchases') WidgetsBinding.instance.addPostFrameCallback((_) => _handleRequest());
  }

  @override
  void dispose() {
    _app.setShortcuts('purchases', null);
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    try {
      final (products, distributors) =
          (await _app.api.records('inventory.products'), await _app.api.records('purchases.distributors'));
      if (mounted) {
        setState(() {
          _products = products;
          _distributors = distributors;
        });
      }
    } on ApiError catch (error) {
      if (error.needsSignIn) await _app.signOut();
    }
  }

  void _handleRequest() {
    final request = _app.takeRequest('purchases');
    if (request == null) return;
    switch (request.action) {
      case 'tab':
        final index = purchaseTabs.indexOf('${request.value}');
        if (index >= 0) _tabs.animateTo(index);
      case 'purchase':
        _tabs.animateTo(purchaseTabs.indexOf('list'));
        showPurchase(context, '${request.value}');
    }
  }

  bool _shortcut(String action) {
    final onEntry = _tabs.index == 0;
    switch (action) {
      case 'save' when onEntry:
        _entry.currentState?.save();
      case 'addLine' when onEntry:
        _entry.currentState?.addLine();
      case 'import':
        _tabs.animateTo(0);
        WidgetsBinding.instance.addPostFrameCallback((_) => _entry.currentState?.importFile());
      default:
        return false;
    }
    return true;
  }

  Future<Json?> _addDistributor() async {
    Json? created;
    await showForm(context, title: context.l.addDistributor, submitText: context.l.saveDistributor, fields: [
      FieldSpec('name', context.l.distributorNameRequired), FieldSpec('phone', context.l.phone), FieldSpec('email',
          context.l.email),
      FieldSpec('gstin', context.l.gstin), FieldSpec('drugLicense', context.l.drugLicenceNo),
      FieldSpec('drugLicenseExpiry', context.l.drugLicenceValidUpTo, kind: FieldKind.date, futureOnly: true),
      FieldSpec('address', context.l.address), FieldSpec('state', context.l.state),
      if (_app.isAdmin) FieldSpec('openingBalance', context.l.openingBalanceOwed, initial: '0'),
    ], onSubmit: (v) async => created = await _app.api.record('purchases.addDistributor', {'data': v}));
    final added = created;
    if (added == null || !mounted) return null;
    _app.dataChanged();
    toast(context, context.l.productAdded(added.str('name')));
    return added;
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return PageFrame(
      title: context.l.purchases,
      subtitle: wide ? context.l.distributorBillsReturnsAndDuesF2 : null,
      actions: [PageAction(context.l.distributor, _addDistributor, icon: Icons.add_business_outlined)],
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TabBar(
          controller: _tabs,
          isScrollable: !wide,
          tabAlignment: wide ? TabAlignment.fill : TabAlignment.start,
          tabs: wide
              ? [Tab(text: context.l.newPurchaseBill), Tab(text: context.l.purchaseBills),
                  Tab(text: context.l.returnsToDistributor),
                  Tab(text: context.l.distributorsDues)]
              : [Tab(text: context.l.newBill), Tab(text: context.l.bills), Tab(text: context.l.returns),
                  Tab(text: context.l.distributors)],
        ),
        Expanded(
          child: TabBarView(controller: _tabs, children: [
            PurchaseEntry(key: _entry, products: _products, distributors: _distributors, onAddDistributor: _addDistributor),
            const _PurchaseList(),
            PurchaseReturns(products: _products, distributors: _distributors),
            _Distributors(onAdd: _addDistributor),
          ]),
        ),
      ]),
    );
  }
}

// ---- bill list ----------------------------------------------------------------------------------------------

class _PurchaseList extends StatefulWidget {
  const _PurchaseList();

  @override
  State<_PurchaseList> createState() => _PurchaseListState();
}

class _PurchaseListState extends State<_PurchaseList> {
  var _range = DateRange.lastDays(30);
  String? _selected;

  List<Col> get columns => [
    Col(context.l.date, 100), Col(context.l.bill, 80), Col(context.l.invoiceNo, 120), Col(context.l.distributor),
        Col.right(context.l.items, 60),
    Col(context.l.payment, 80), Col(context.l.status, 90), Col.right(context.l.gst, 90), Col.right(context.l.total,
        110), Col(context.l.enteredBy, 100),
  ];

  /// One label per pack received on the selected bill; products without a barcode get an in-store one.
  Future<void> _labels() async {
    final id = _selected;
    if (id == null) return;
    final app = AppScope.of(context, listen: false);
    final labels = await guard(context, () => app.api.records('purchases.labelsForPurchase', {'purchaseId': id}));
    if (labels == null || !mounted) return;
    app.dataChanged();
    await printLabels(context, labels);
  }

  Future<void> _cancel(VoidCallback reload) async {
    final id = _selected;
    final app = AppScope.of(context, listen: false);
    if (id == null) {
      toast(context, context.l.selectAPurchaseBillFirst);
      return;
    }
    if (!await confirm(context, context.l.cancelPurchase, context.l.cancelItsStockIsTakenBack(id),
        action: context.l.cancelBill)) {
      return;
    }
    if (!mounted) return;
    final done = await guard(context, () => app.api.call('purchases.cancel', {'purchaseId': id}));
    if (done == null || !mounted) return;
    app.dataChanged();
    toast(context, context.l.purchaseCancelled(id));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context, listen: false);
    return Loader<Json>(
      reloadKey: _range,
      load: () => app.api.record('reports.purchasesReport', _range.args),
      builder: (context, data, reload) {
        final rows = [
          for (final p in data.objects('rows'))
            Cells(p.str('id'), [p.str('date'), p.str('id'), p.str('invoiceNo'), p.str('distributorName'),
              '${p.objects('lines').length}', p.str('payment'), p.str('status'), inr(p.obj('totals').money('tax')),
              inr(p.money('total')), p.str('createdBy')], muted: p.str('status') == 'Cancelled'),
        ];
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DateRangeBar(value: _range, onChanged: (r) => setState(() => _range = r)),
            gap(context, 8),
            Text(context.l.purchasesSummary(context.count(data.integer('count'), 'bill'), inr(data.money('total')),
                inr(data.money('tax'))),
                style: TextStyles.muted),
            gap(context, 8),
            Expanded(
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: SimpleTable(
                  columns: columns,
                  rows: rows,
                  selected: _selected,
                  empty: context.l.noPurchaseBillsInThisPeriod,
                  onSelect: (id) => setState(() => _selected = id),
                  onOpen: (id) => showPurchase(context, id),
                  compact: (row) => ListTile(
                    title: Text('${row.cells[3]} · ${row.cells[2]}',
                        style: TextStyle(color: row.muted ? Palette.muted : Palette.ink)),
                    subtitle: Text('${row.cells[0]} · ${row.cells[1]} · ${row.cells[5]} · ${row.cells[6]}'),
                    trailing: Text(row.cells[8]),
                  ),
                ),
              ),
            ),
            gap(context, 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(onPressed: _selected == null ? null : () => showPurchase(context, _selected!),
                  child: Text(context.l.viewBill)),
              OutlinedButton(onPressed: _selected == null ? null : _labels, child: Text(context.l.printLabels)),
              if (app.isAdmin)
                OutlinedButton(onPressed: _selected == null ? null : () => _cancel(reload),
                    child: Text(context.l.cancelBill)),
              OutlinedButton.icon(onPressed: () => exportRows(context, 'phoebix-purchases.csv', columns, rows),
                  icon: const Icon(Icons.download_outlined, size: 18), label: Text(context.l.exportCsv)),
            ]),
          ]),
        );
      },
    );
  }
}

/// A saved purchase bill: its lines and totals.
Future<void> showPurchase(BuildContext context, String purchaseId) async {
  final api = AppScope.of(context, listen: false).api;
  final p = await guard(context, () => api.record('purchases.purchase', {'purchaseId': purchaseId}));
  if (p == null || !context.mounted) return;
  final t = p.obj('totals');
  String pct(int bp) => bp % 100 == 0 ? '${bp ~/ 100}' : '${bp / 100}';
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l.distributorInvoice(p.str('distributorName'), p.str('invoiceNo'))),
      scrollable: true,
      content: SizedBox(
        width: 760,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.l.purchaseDetails(p.str('id'), p.str('date'), p.str('payment'), p.str('status'), p.str('createdBy')),
              style: TextStyles.muted),
          gap(context, 10),
          SimpleTable(
            shrinkWrap: true,
            columns: [Col(context.l.product), Col(context.l.batch, 90), Col(context.l.expiry, 96),
                Col.right(context.l.qtyFree, 80),
              Col.right(context.l.rate, 80), Col.right(context.l.disc, 60), Col.right(context.l.gst, 50),
                  Col.right(context.l.taxable, 90),
              Col.right(context.l.amount, 96)],
            rows: [
              for (final (i, l) in p.objects('lines').indexed)
                Cells('$i', [l.str('name'), l.str('batch'), l.str('expiry'), '${l.integer('qty')}+${l.integer('free')}',
                  inr(l.money('rate')), '${pct(l.bp('disc'))}%', '${l.integer('gst')}%', inr(l.money('taxable')),
                  inr(l.money('amount'))]),
            ],
            compact: (row) => ListTile(dense: true, title: Text(row.cells[0]),
                subtitle: Text(context.l.purchaseLineTile(row.cells[1], row.cells[2], row.cells[3], row.cells[4])),
                trailing: Text(row.cells[8])),
          ),
          gap(context, 10),
          Text(context.l.grossLineDiscountCashDiscountTaxable(inr(t.money('gross')), inr(t.money('lineDiscount')),
              pct(t.bp('cashDiscountPct')), inr(t.money('cashDiscount')), inr(t.money('taxable')), inr(t.money('tax')),
              inr(t.money('extraDiscount')), inr(t.money('creditNote'))), textAlign: TextAlign.right,
              style: TextStyles.muted),
          Align(alignment: Alignment.centerRight, child: Text(context.l.totalAmount(inr(t.money('total'))),
              style: TextStyles.h2)),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.close))],
    ),
  );
}

// ---- distributors and payments ---------------------------------------------------------------------------------

class _Distributors extends StatefulWidget {
  const _Distributors({required this.onAdd});

  final Future<Json?> Function() onAdd;

  @override
  State<_Distributors> createState() => _DistributorsState();
}

class _DistributorsState extends State<_Distributors> {
  String? _selected;

  List<Col> get columns => [
    Col(context.l.distributor), Col(context.l.phone, 120), Col(context.l.gstin, 150), Col.right(context.l.bills, 60),
        Col.right(context.l.purchased, 110),
    Col.right(context.l.outstanding, 110), Col.right(context.l.creditNotes, 110), Col(context.l.lastBill, 100),
        Col(context.l.lastPaid, 100),
  ];

  Future<void> _pay(List<Json> summaries) async {
    final app = AppScope.of(context, listen: false);
    final s = summaries.where((s) => s.obj('distributor').str('id') == _selected).firstOrNull;
    if (s == null) {
      toast(context, context.l.selectADistributorFirst);
      return;
    }
    if (!app.isAdmin) {
      toast(context, context.l.onlyAnAdministratorCanRecordPayments);
      return;
    }
    final d = s.obj('distributor');
    final balance = s.money('balance');
    final done = await showForm(context,
        title: context.l.payName(d.str('name')),
        note: context.l.outstandingAmount(inr(balance)),
        fields: [
          FieldSpec('amount', context.l.amountPaidRequired, initial: typedRupees(balance > 0 ? balance : 0)),
          FieldSpec('mode', context.l.paidBy, kind: FieldKind.choice, options: trade.ledgerModes,
              initial: trade.ledgerModes.first),
          FieldSpec('note', context.l.note),
        ],
        onSubmit: (v) => app.api.call('purchases.payDistributor',
            {'distributorId': d.str('id'), 'amount': v['amount'], 'mode': v['mode'], 'note': v['note']}));
    if (done == null || !mounted) return;
    app.dataChanged();
    toast(context, context.l.paymentToRecorded(d.str('name')));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context, listen: false);
    return Loader<(List<Json>, List<Json>)>(
      load: () async => (await app.api.records('purchases.summaries'), await app.api.records('purchases.distributorPayments')),
      builder: (context, data, reload) {
        final (summaries, payments) = data;
        final rows = [
          for (final s in summaries)
            () {
              final d = s.obj('distributor');
              return Cells(d.str('id'), [d.str('name'), d.str('phone', '—'), d.str('gstin').isEmpty ? '—' : d.str('gstin'),
                '${s.integer('purchases')}', inr(s.money('purchased')), inr(s.money('balance')), inr(s.money('creditNotes')),
                s.str('lastPurchase', '—'), s.str('lastPaid', '—')], warn: s.money('balance') > 0);
            }(),
        ];
        final owed = summaries.fold(0, (sum, s) => sum + (s.money('balance') > 0 ? s.money('balance') : 0));
        final credit = summaries.fold(0, (sum, s) => sum + s.money('creditNotes'));
        return ListView(padding: const EdgeInsets.only(top: 12), children: [
          Text(context.l.distributorsSummary(context.count(summaries.length, 'distributor'), inr(owed), inr(credit)),
              style: TextStyles.muted),
          gap(context, 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SimpleTable(
              shrinkWrap: true,
              columns: columns,
              rows: rows,
              selected: _selected,
              empty: context.l.noDistributorsYet,
              onSelect: (id) => setState(() => _selected = id),
              compact: (row) => ListTile(
                selected: row.id == _selected,
                title: Text(row.cells[0], style: TextStyle(color: row.warn ? Palette.coral : Palette.ink)),
                subtitle: Text('${context.count(int.tryParse(row.cells[3]) ?? 0, 'bill')}'
                    '${row.cells[7].isEmpty || row.cells[7] == '—' ? '' : ' · ${context.l.lastOn(row.cells[7])}'}'
                    ' · ${context.l.creditAmount(row.cells[6])}'),
                trailing: Text(row.cells[5]),
              ),
            ),
          ),
          gap(context, 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(onPressed: widget.onAdd, icon: const Icon(Icons.add, size: 18),
                label: Text(context.l.addDistributor)),
            if (app.isAdmin)
              FilledButton(onPressed: _selected == null ? null : () => _pay(summaries),
                  child: Text(context.l.recordPaymentMade)),
            OutlinedButton.icon(onPressed: () => exportRows(context, 'phoebix-distributors.csv', columns, rows),
                icon: const Icon(Icons.download_outlined, size: 18), label: Text(context.l.exportCsv)),
          ]),
          gap(context, 16),
          Text(context.l.paymentsMade, style: TextStyles.h2),
          gap(context, 6),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SimpleTable(
              shrinkWrap: true,
              columns: [Col(context.l.date, 100), Col(context.l.distributor), Col.right(context.l.amount, 110),
                  Col(context.l.mode, 120),
                Col(context.l.note, 200), Col(context.l.by, 90)],
              empty: context.l.noPaymentsRecordedYet,
              rows: [
                for (final p in payments)
                  Cells('${p['id']}', [p.str('date'), p.str('partyName'), inr(p.money('amount')), p.str('mode'),
                    p.str('note'), p.str('createdBy')]),
              ],
              compact: (row) => ListTile(dense: true, title: Text(row.cells[1]),
                  subtitle: Text('${row.cells[0]} · ${row.cells[3]}'), trailing: Text(row.cells[2])),
            ),
          ),
        ]);
      },
    );
  }
}
