/// Reports: overview, sales bills (open, return, repeat, cancel, prescription), returns, stock, GST, payments
/// and shifts. Ctrl+F1 opens the sales bills.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import '../invoice.dart';
import '../sale_return.dart';
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';
import '../words.dart';

/// The tabs: key and English title (_reportTitle gives the title on screen).
const reportTabs = [
  ('overview', 'Overview'), ('sales', 'Sales bills'), ('returns', 'Returns'), ('stock', 'Stock'), ('gst', 'GST'),
  ('payments', 'Payments & dues'), ('shifts', 'Shifts'), ('registers', 'H1 / X registers'),
];

String _reportTitle(BuildContext context, String key) {
  final l = context.l;
  return switch (key) {
    'overview' => l.overview,
    'sales' => l.salesBills,
    'returns' => l.returns,
    'stock' => l.stock,
    'gst' => l.gst,
    'payments' => l.paymentsDues,
    'shifts' => l.shifts,
    'registers' => l.h1XRegisters,
    _ => key,
  };
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: reportTabs.length, vsync: this);
  late AppState _app;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    if (_app.request?.page == 'reports') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final request = _app.takeRequest('reports');
        final index = reportTabs.indexWhere((t) => t.$1 == request?.value);
        if (request?.action == 'tab' && index >= 0) _tabs.animateTo(index);
      });
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _exportSales() async {
    final text = await guard(context, () => _app.api.call('reports.csvText', {'kind': 'sales'}));
    if (text is String && mounted) await saveCsv(context, 'phoebix-sales.csv', text);
  }

  @override
  Widget build(BuildContext context) => PageFrame(
        title: context.l.reports,
        subtitle: isWide(context) ? context.l.salesReturnsStockGstPaymentsAnd : null,
        actions: [PageAction(context.l.exportSalesCsv, _exportSales, icon: Icons.download_outlined)],
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TabBar(controller: _tabs, isScrollable: true, tabAlignment: TabAlignment.start,
              tabs: [for (final (key, _) in reportTabs) Tab(text: _reportTitle(context, key))]),
          Expanded(
            child: TabBarView(controller: _tabs, children: const [
              _Overview(), _Sales(), _Returns(), _Stock(), _Gst(), _Payments(), _Shifts(), _Registers(),
            ]),
          ),
        ]),
      );
}

/// A tab's content below the tabs, scrolling as one page.
Widget _tab(List<Widget> children) => Builder(
    builder: (context) => ListView(padding: EdgeInsets.only(top: isCompact(context) ? 6 : 12), children: [
          for (final (i, child) in children.indexed) ...[if (i > 0) gap(context, 12), child],
        ]));

Widget _exportButton(BuildContext context, String fileName, List<Col> columns, List<Cells> rows) => Align(
      alignment: Alignment.centerRight,
      child: OutlinedButton.icon(onPressed: () => exportRows(context, fileName, columns, rows),
          icon: const Icon(Icons.download_outlined, size: 18), label: Text(context.l.exportCsv)),
    );

Widget _card(Widget table) => Card(clipBehavior: Clip.antiAlias, child: table);

// ---- overview ---------------------------------------------------------------------------------------------

class _Overview extends StatelessWidget {
  const _Overview();

  @override
  Widget build(BuildContext context) {
    final api = AppScope.of(context, listen: false).api;
    return Loader<(Json, Json, Json)>(
      load: () async =>
          (await api.record('reports.reports'), await api.record('reports.profitReport'), await api.record('reports.paymentsReport')),
      builder: (context, data, reload) {
        final (r, profit, dues) = data;
        final mix = r.obj('paymentMix');
        final total = mix.values.fold(0, (sum, v) => sum + (v as int? ?? 0));
        final categories = r.obj('byCategory').entries.toList()..sort((a, b) => a.key.compareTo(b.key));
        final wide = isWide(context);
        final mixPanel = Panel(title: context.l.paymentMix, child: SimpleTable(shrinkWrap: true,
            columns: [Col(context.l.method), Col.right(context.l.amount, 120), Col.right(context.l.share, 80)],
            rows: [
              for (final e in mix.entries)
                Cells(e.key, [e.key, inr(e.value! as int), '${total == 0 ? 0 : (100 * (e.value! as int) / total).round()}%']),
            ]));
        final categoryPanel = Panel(title: context.l.inventoryValueByCategory, child: SimpleTable(shrinkWrap: true,
            columns: [Col(context.l.category), Col.right(context.l.value, 120)],
            empty: context.l.noStockYet,
            rows: [for (final e in categories) Cells(e.key, [e.key, inr0(e.value! as int)])]));
        return _tab([
          StatTiles([
            (context.l.netSalesAfterReturns, inr0(r.money('revenue'))), (context.l.invoices, '${r.integer('invoices')}'),
            (context.l.averageBasket, inr0(r.money('average'))), (context.l.inventoryValueSalePrice,
                inr0(r.money('inventoryValue'))),
          ]),
          StatTiles([
            (context.l.grossProfitKnownCost, inr0(profit.money('profit'))), (context.l.margin, '${profit['margin']}%'),
            (context.l.customersOweYou, inr0(dues.money('receivable'))), (context.l.youOweDistributors,
                inr0(dues.money('payable'))),
          ]),
          if (wide)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: mixPanel),
              const SizedBox(width: 12),
              Expanded(child: categoryPanel),
            ])
          else ...[mixPanel, categoryPanel],
          if (profit.money('unknownCostSales') > 0)
            Text(context.l.profitCountsOnlyItemsWhoseBatch(inr0(profit.money('unknownCostSales'))),
                style: TextStyles.small),
        ]);
      },
    );
  }
}

// ---- sales bills ------------------------------------------------------------------------------------------------

class _Sales extends StatefulWidget {
  const _Sales();

  @override
  State<_Sales> createState() => _SalesState();
}

class _SalesState extends State<_Sales> {
  var _range = DateRange.lastDays(30);
  String? _selected;

  static List<Col> columns(BuildContext context) => [
    Col(context.l.invoice, 90), Col(context.l.date, 100), Col(context.l.customer), Col(context.l.doctor, 130),
        Col.right(context.l.items, 60), Col(context.l.pay, 70),
    Col(context.l.status, 90), Col.right(context.l.total, 100), Col.right(context.l.returned, 90), Col('Rx', 36),
        Col(context.l.soldBy, 90),
  ];

  Future<void> _act(String action) async {
    final id = _selected;
    final app = AppScope.of(context, listen: false);
    if (id == null) {
      toast(context, context.l.selectABillFirst);
      return;
    }
    switch (action) {
      case 'open':
        await showInvoice(context, id);
      case 'return':
        await returnItems(context, id);
      case 'repeat':
        final repeat = await guard(context, () => app.api.record('billing.repeatRequest', {'saleId': id}));
        if (repeat != null) app.open('pos', action: 'repeat', value: repeat);
      case 'rx':
        final sale = await guard(context, () => app.api.record('billing.invoice', {'saleId': id}));
        if (sale == null || !mounted) return;
        final attachments = sale.objects('attachments');
        if (attachments.isEmpty) {
          toast(context, context.l.noPrescriptionWasAttachedToThis);
          return;
        }
        for (final a in attachments) {
          if (!mounted) return;
          await savePrescription(context, a.integer('id'));
        }
      case 'cancel':
        if (!await confirm(context, context.l.cancelBill,
            context.l.cancelTheStockGoesBackTo(id), action: context.l.cancelBill)) {
          return;
        }
        if (!mounted) return;
        final result = await guard(context, () => app.api.record('billing.cancel', {'saleId': id}));
        if (result == null || !mounted) return;
        app.dataChanged();
        if (result.str('note').isNotEmpty) {
          await showMessage(context, 'Phoebix', context.l.saleCancelledWithNote(id, result.str('note')));
        } else {
          toast(context, context.l.purchaseCancelled(id));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context, listen: false);
    return Loader<Json>(
      reloadKey: _range,
      load: () => app.api.record('reports.salesReport', _range.args),
      builder: (context, data, reload) {
        final rows = [
          for (final s in data.objects('rows'))
            Cells(s.str('id'), [
              s.str('id'), s.str('date'), s.str('customerName'), s.str('doctorName').isEmpty ? '—' : s.str('doctorName'),
              // The bill's lines (2 strips and 3 tablets of one medicine are 2 items, not 5).
              '${s.objects('lines').isEmpty ? s.integer('items') : s.objects('lines').length}', s.str('payment'), s.str('status'), inr(s.money('total')),
              s.money('returned') == 0 ? '' : inr(s.money('returned')), s.flag('hasPrescription') ? 'Rx' : '',
              s.obj('soldBy').str('username', '—'),
            ], muted: s.str('status') == 'Cancelled', warn: s.str('status') == 'Credit'),
        ];
        final selected = _selected != null;
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            DateRangeBar(value: _range, onChanged: (r) => setState(() => _range = r)),
            gap(context, 8),
            Text(context.l.salesSummary(context.count(data.integer('count'), 'bill'), inr(data.money('total')),
                inr(data.money('returned'))),
                style: TextStyles.muted),
            gap(context, 8),
            Expanded(
              child: _card(SimpleTable(
                columns: columns(context),
                rows: rows,
                selected: _selected,
                empty: context.l.noBillsInThisPeriod,
                onSelect: (id) => setState(() => _selected = id),
                onOpen: (id) {
                  setState(() => _selected = id);
                  showInvoice(context, id);
                },
                compact: (row) => ListTile(
                  selected: row.id == _selected,
                  title: Text('${row.cells[0]} · ${row.cells[2]}',
                      style: TextStyle(color: row.muted ? Palette.muted : row.warn ? Palette.coral : Palette.ink)),
                  // Payment and status, once when they are the same ('Credit', not 'Credit · Credit').
                  subtitle: Text('${row.cells[1]} · ${row.cells[5]}${row.cells[6] == row.cells[5] ? '' : ' · ${row.cells[6]}'}'
                      '${row.cells[8].isEmpty ? '' : ' · returned ${row.cells[8]}'}${row.cells[9].isEmpty ? '' : ' · Rx'}'),
                  trailing: Text(row.cells[7]),
                  onTap: () => _billActions(row.id),
                ),
              )),
            ),
            if (isWide(context)) ...[
              gap(context, 8),
              Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                for (final (action, label) in [('open', context.l.open), ('return', context.l.returnItems), ('repeat',
                    context.l.repeatBill),
                  ('rx', context.l.prescription), if (app.isAdmin) ('cancel', context.l.cancelBill)])
                  OutlinedButton(onPressed: selected ? () => _act(action) : null, child: Text(label)),
                Text(context.l.toEditABillCancelIt, style: TextStyles.small),
                _exportButton(context, 'phoebix-sales-report.csv', columns(context), rows),
              ]),
            ],
          ]),
        );
      },
    );
  }

  /// On a phone, tapping a bill offers what can be done with it.
  Future<void> _billActions(String id) async {
    setState(() => _selected = id);
    final admin = AppScope.of(context, listen: false).isAdmin;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(id, style: TextStyles.h2)),
          for (final (action, label, icon) in [
            ('open', context.l.openInvoice, Icons.receipt_long_outlined), ('return', context.l.returnItems, Icons.undo),
            ('repeat', context.l.repeatBill, Icons.replay), ('rx', context.l.savePrescription, Icons.attach_file),
            if (admin) ('cancel', context.l.cancelBill, Icons.cancel_outlined),
          ])
            ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, action)),
        ]),
      ),
    );
    if (action != null) await _act(action);
  }
}

// ---- returns ------------------------------------------------------------------------------------------------------

class _Returns extends StatefulWidget {
  const _Returns();

  @override
  State<_Returns> createState() => _ReturnsState();
}

class _ReturnsState extends State<_Returns> {
  var _range = DateRange.lastDays(30);

  static List<Col> columns(BuildContext context) => [Col(context.l.date, 100), Col(context.l.typeWord, 160),
      Col(context.l.number, 80), Col(context.l.customerDistributor),
    Col(context.l.bill, 90), Col(context.l.refundReason, 130), Col.right(context.l.value, 100), Col(context.l.by, 90)];

  @override
  Widget build(BuildContext context) {
    final api = AppScope.of(context, listen: false).api;
    return Loader<Json>(
      reloadKey: _range,
      load: () => api.record('reports.returnsReport', _range.args),
      builder: (context, data, reload) {
        final rows = [
          for (final r in data.objects('rows'))
            Cells('${r.str('kind')}|${r.str('id')}', [r.str('date'), r.str('kind'), r.str('id'), r.str('party'),
              r.str('reference').isEmpty ? '—' : r.str('reference'), r.str('detail'), inr(r.money('total')), r.str('by')]),
        ];
        return _tab([
          DateRangeBar(value: _range, onChanged: (r) => setState(() => _range = r)),
          Text(context.l.fromCustomersToDistributors(inr(data.money('toCustomers')), inr(data.money('toDistributors'))),
              style: TextStyles.muted),
          _card(SimpleTable(shrinkWrap: true, columns: columns(context), rows: rows, empty: context.l.noReturnsInThisPeriod,
              compact: (row) => ListTile(title: Text('${row.cells[2]} · ${row.cells[3]}'),
                  subtitle: Text('${row.cells[0]} · ${row.cells[1]} · ${row.cells[5]}'), trailing: Text(row.cells[6])))),
          _exportButton(context, 'phoebix-returns.csv', columns(context), rows),
        ]);
      },
    );
  }
}

// ---- stock ---------------------------------------------------------------------------------------------------------

class _Stock extends StatelessWidget {
  const _Stock();

  static List<Col> columns(BuildContext context) => [Col(context.l.product), Col(context.l.manufacturer, 140),
      Col(context.l.category, 110), Col.right(context.l.stock, 130),
    Col.right(context.l.valueAtCost, 120), Col.right(context.l.atPrice, 110), Col.right(context.l.atMrp, 110),
        Col(context.l.status, 100)];

  @override
  Widget build(BuildContext context) {
    final api = AppScope.of(context, listen: false).api;
    return Loader<Json>(
      load: () => api.record('reports.stockReport'),
      builder: (context, data, reload) {
        final totals = data.obj('totals');
        final rows = [
          for (final r in data.objects('rows'))
            Cells(r.str('id'), [r.str('name'), r.str('manufacturer').isEmpty ? '—' : r.str('manufacturer'), r.str('category'),
              r.str('stockText'), '${inr(r.money('cost'))}${r.flag('unknownCost') ? ' *' : ''}', inr(r.money('sale')),
              inr(r.money('mrp')), shown(context, r.str('status'))], warn: const {'Low', 'Out of stock'}.contains(r.str('status'))),
        ];
        return _tab([
          StatTiles([(context.l.stockAtCost, inr0(totals.money('cost'))), (context.l.atSellingPrice,
              inr0(totals.money('sale'))),
            (context.l.atMrp, inr0(totals.money('mrp')))]),
          _card(SimpleTable(shrinkWrap: true, columns: columns(context), rows: rows, empty: context.l.noProductsYet,
              compact: (row) => ListTile(
                  title: Text(row.cells[0], style: TextStyle(color: row.warn ? Palette.coral : Palette.ink)),
                  subtitle: Text('${row.cells[3]} · ${row.cells[7]}'), trailing: Text(row.cells[4])))),
          Text(context.l.someBatchesHaveNoPurchaseRate, style: TextStyles.small),
          _exportButton(context, 'phoebix-stock.csv', columns(context), rows),
        ]);
      },
    );
  }
}

// ---- GST ---------------------------------------------------------------------------------------------------------------

class _Gst extends StatefulWidget {
  const _Gst();

  @override
  State<_Gst> createState() => _GstState();
}

class _GstState extends State<_Gst> {
  var _range = DateRange.lastDays(30);

  static List<Col> columns(BuildContext context) => [Col(context.l.gstRate, 90), Col.right(context.l.salesTaxable, 130),
      Col.right(context.l.outputGst, 120),
    Col.right(context.l.purchasesTaxable, 140), Col.right(context.l.inputGst, 120), Col.right(context.l.net, 120)];

  @override
  Widget build(BuildContext context) {
    final api = AppScope.of(context, listen: false).api;
    return Loader<Json>(
      reloadKey: _range,
      load: () => api.record('reports.gstReport', _range.args),
      builder: (context, data, reload) {
        final rows = [
          for (final r in data.objects('rows'))
            Cells(r.str('rate'), ['${r.str('rate')}%', inr(r.money('outTaxable')), inr(r.money('outTax')),
              inr(r.money('inTaxable')), inr(r.money('inTax')), inr(r.money('outTax') - r.money('inTax'))]),
        ];
        return _tab([
          DateRangeBar(value: _range, onChanged: (r) => setState(() => _range = r)),
          StatTiles([(context.l.gstOnSalesOutput, inr0(data.money('outputTax'))),
            (context.l.gstOnPurchasesInput, inr0(data.money('inputTax'))), (context.l.netGstPayable,
                inr0(data.money('net')))]),
          _card(SimpleTable(shrinkWrap: true, columns: columns(context), rows: rows,
              empty: context.l.noTaxableSalesOrPurchasesIn,
              compact: (row) => ListTile(title: Text(context.l.gstRateTile(row.cells[0])),
                  subtitle: Text(context.l.outputInput(row.cells[2], row.cells[4])), trailing: Text(row.cells[5])))),
          Text(context.l.salesAreNetOfCustomerReturns, style: TextStyles.small),
          _exportButton(context, 'phoebix-gst.csv', columns(context), rows),
        ]);
      },
    );
  }
}

// ---- payments and dues ---------------------------------------------------------------------------------------------------

class _Payments extends StatefulWidget {
  const _Payments();

  @override
  State<_Payments> createState() => _PaymentsState();
}

class _PaymentsState extends State<_Payments> {
  var _range = DateRange.lastDays(30);

  @override
  Widget build(BuildContext context) {
    final api = AppScope.of(context, listen: false).api;
    return Loader<Json>(
      reloadKey: _range,
      load: () => api.record('reports.paymentsReport', _range.args),
      builder: (context, data, reload) {
        final mix = data.obj('salesMix').entries.toList()..sort((a, b) => a.key.compareTo(b.key));
        final mixPanel = Panel(title: context.l.salesByPaymentMode, child: SimpleTable(shrinkWrap: true,
            columns: [Col(context.l.mode), Col.right(context.l.amount, 120)], empty: context.l.noSalesInThisPeriod,
            rows: [for (final e in mix) Cells(e.key, [e.key, inr(e.value! as int)])]));
        final moneyPanel = Panel(title: context.l.moneyReceivedAndPaid, child: SimpleTable(shrinkWrap: true,
            columns: [Col(context.l.date, 100), Col(context.l.typeWord, 100), Col(context.l.fromTo),
                Col.right(context.l.amount, 110), Col(context.l.mode, 110),
              Col(context.l.by, 90)],
            empty: context.l.noMoneyReceivedOrPaidIn,
            rows: [
              for (final p in data.objects('rows'))
                Cells('${p['id']}', [p.str('date'),
                    p.str('partyType') == 'customer' ? context.l.received : context.l.paidOut,
                  p.str('partyName'), inr(p.money('amount')), p.str('mode'), p.str('createdBy')]),
            ],
            compact: (row) => ListTile(dense: true, title: Text('${row.cells[1]} · ${row.cells[2]}'),
                subtitle: Text('${row.cells[0]} · ${row.cells[4]}'), trailing: Text(row.cells[3]))));
        return _tab([
          DateRangeBar(value: _range, onChanged: (r) => setState(() => _range = r)),
          StatTiles([(context.l.receivedFromCustomers, inr0(data.money('received'))), (context.l.paidToDistributors,
              inr0(data.money('paid'))),
            (context.l.customersOweYou, inr0(data.money('receivable'))), (context.l.youOweDistributors,
                inr0(data.money('payable')))]),
          if (isWide(context))
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: mixPanel),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: moneyPanel),
            ])
          else ...[mixPanel, moneyPanel],
        ]);
      },
    );
  }
}

// ---- shifts ------------------------------------------------------------------------------------------------------------------

class _Shifts extends StatelessWidget {
  const _Shifts();

  static List<Col> columns(BuildContext context) => [Col(context.l.pharmacist, 130), Col(context.l.opened, 150),
      Col(context.l.closed, 150), Col.right(context.l.bills, 60),
    Col.right(context.l.sales, 100), Col.right(context.l.cashSales, 100), Col.right(context.l.expectedCash, 120),
        Col.right(context.l.counted, 100),
    Col.right(context.l.difference, 100)];

  @override
  Widget build(BuildContext context) {
    final api = AppScope.of(context, listen: false).api;
    return Loader<List<Json>>(
      load: () => api.records('shifts.history'),
      builder: (context, shifts, reload) {
        final rows = [
          for (final f in shifts)
            () {
              final s = f.obj('shift');
              final diff = f['difference'] as int?;
              return Cells('${s['id']}', [
                s.str('name'), s.str('openedAt').replaceAll('T', ' '),
                s.str('closedAt').isEmpty ? 'open' : s.str('closedAt').replaceAll('T', ' '), '${f.integer('bills')}',
                inr(f.money('sales')), inr(f.obj('byMode').money('Cash')), inr(f.money('expectedCash')),
                s['closingCash'] == null ? '—' : inr(s.money('closingCash')), diff == null ? '—' : inr(diff),
              ], warn: diff != null && diff.abs() >= 100);
            }(),
        ];
        return _tab([
          Text(context.l.eachPharmacistOpensAShiftWith, style: TextStyles.muted),
          _card(SimpleTable(shrinkWrap: true, columns: columns(context), rows: rows, empty: context.l.noShiftsYet,
              compact: (row) => ListTile(
                  title: Text('${row.cells[0]} · ${row.cells[1]}', style: TextStyle(color: row.warn ? Palette.coral : Palette.ink)),
                  subtitle: Text(context.l.expectedCounted(context.count(int.tryParse(row.cells[3]) ?? 0, 'bill'),
                      row.cells[6], row.cells[7])),
                  trailing: Text(row.cells[8])))),
          _exportButton(context, 'phoebix-shifts.csv', columns(context), rows),
        ]);
      },
    );
  }
}

// ---- Schedule H1 and X registers -------------------------------------------------------------------------------

class _Registers extends StatefulWidget {
  const _Registers();

  @override
  State<_Registers> createState() => _RegistersState();
}

class _RegistersState extends State<_Registers> {
  var _range = DateRange.lastDays(30);
  var _schedule = 'H1';

  static List<Col> columns(BuildContext context) => [Col(context.l.date, 100), Col(context.l.bill, 90),
      Col(context.l.patient, 140), Col(context.l.patientAddress, 180),
    Col(context.l.prescriber, 140), Col(context.l.regNo, 110), Col(context.l.prescriberAddress, 180),
        Col(context.l.medicine, 160),
    Col(context.l.batch, 90), Col(context.l.qty, 80), Col(context.l.prescription, 120)];

  @override
  Widget build(BuildContext context) {
    final api = AppScope.of(context, listen: false).api;
    return Loader<Json>(
      reloadKey: (_range, _schedule),
      load: () => api.record('reports.registerReport', {..._range.args, 'schedule': _schedule}),
      builder: (context, data, reload) {
        final rows = [
          for (final (i, r) in data.objects('rows').indexed)
            Cells('$i', [r.str('date'),
                r.str('status') == 'Cancelled' ? context.l.invoiceCancelled(r.str('invoice')) : r.str('invoice'),
              r.str('patient'), r.str('patientAddress'), r.str('prescriber'), r.str('registration'),
              r.str('prescriberAddress'), r.str('medicine'), r.str('batch'), r.str('quantity'),
              r.str('prescription').isEmpty ? '—' : r.str('prescription')], muted: r.str('status') == 'Cancelled'),
        ];
        return _tab([
          Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SegmentedButton<String>(
              segments: [ButtonSegment(value: 'H1', label: Text(context.l.scheduleH1)),
                ButtonSegment(value: 'X', label: Text(context.l.scheduleX))],
              selected: {_schedule},
              onSelectionChanged: (s) => setState(() => _schedule = s.first),
            ),
            DateRangeBar(value: _range, onChanged: (r) => setState(() => _range = r)),
          ]),
          Text(context.l.eachSaleOfAScheduleH1, style: TextStyles.muted),
          _card(SimpleTable(shrinkWrap: true, columns: columns(context), rows: rows,
              empty: context.l.noScheduleMedicinesSoldInThis(_schedule),
              compact: (row) => ListTile(title: Text('${row.cells[7]} · ${row.cells[9]}'),
                  subtitle: Text(context.l.registerTile(row.cells[0], row.cells[1], row.cells[2], row.cells[4]))))),
          _exportButton(context, 'phoebix-schedule-${_schedule.toLowerCase()}-register.csv', columns(context), rows),
        ]);
      },
    );
  }
}
