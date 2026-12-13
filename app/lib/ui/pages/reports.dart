/// Reports: overview, sales bills (open, return, repeat, cancel, prescription), returns, stock, GST, payments
/// and shifts. Ctrl+F1 opens the sales bills.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';
import '../invoice.dart';
import '../sale_return.dart';
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';

const reportTabs = [
  ('overview', 'Overview'), ('sales', 'Sales bills'), ('returns', 'Returns'), ('stock', 'Stock'), ('gst', 'GST'),
  ('payments', 'Payments & dues'), ('shifts', 'Shifts'), ('registers', 'H1 / X registers'),
];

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
        title: 'Reports',
        subtitle: isWide(context) ? 'Sales, returns, stock, GST, payments and shifts · Ctrl+F1 sales report' : null,
        actions: [PageAction('Export sales CSV', _exportSales, icon: Icons.download_outlined)],
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TabBar(controller: _tabs, isScrollable: true, tabAlignment: TabAlignment.start,
              tabs: [for (final (_, label) in reportTabs) Tab(text: label)]),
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
          icon: const Icon(Icons.download_outlined, size: 18), label: const Text('Export CSV')),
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
        final mixPanel = Panel(title: 'Payment mix', child: SimpleTable(shrinkWrap: true,
            columns: const [Col('Method'), Col.right('Amount', 120), Col.right('Share', 80)],
            rows: [
              for (final e in mix.entries)
                Cells(e.key, [e.key, inr(e.value! as int), '${total == 0 ? 0 : (100 * (e.value! as int) / total).round()}%']),
            ]));
        final categoryPanel = Panel(title: 'Inventory value by category', child: SimpleTable(shrinkWrap: true,
            columns: const [Col('Category'), Col.right('Value', 120)],
            empty: 'No stock yet.',
            rows: [for (final e in categories) Cells(e.key, [e.key, inr0(e.value! as int)])]));
        return _tab([
          StatTiles([
            ('Net sales (after returns)', inr0(r.money('revenue'))), ('Invoices', '${r.integer('invoices')}'),
            ('Average basket', inr0(r.money('average'))), ('Inventory value (sale price)', inr0(r.money('inventoryValue'))),
          ]),
          StatTiles([
            ('Gross profit (known cost)', inr0(profit.money('profit'))), ('Margin', '${profit['margin']}%'),
            ('Customers owe you', inr0(dues.money('receivable'))), ('You owe distributors', inr0(dues.money('payable'))),
          ]),
          if (wide)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: mixPanel),
              const SizedBox(width: 12),
              Expanded(child: categoryPanel),
            ])
          else ...[mixPanel, categoryPanel],
          if (profit.money('unknownCostSales') > 0)
            Text('Profit counts only items whose batch has a purchase rate (entered through Purchases); '
                '${inr0(profit.money('unknownCostSales'))} of sales had no known cost.', style: TextStyles.small),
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

  static const columns = [
    Col('Invoice', 90), Col('Date', 100), Col('Customer'), Col('Doctor', 130), Col.right('Items', 60), Col('Pay', 70),
    Col('Status', 90), Col.right('Total', 100), Col.right('Returned', 90), Col('Rx', 36), Col('Sold by', 90),
  ];

  Future<void> _act(String action) async {
    final id = _selected;
    final app = AppScope.of(context, listen: false);
    if (id == null) {
      toast(context, 'Select a bill first.');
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
          toast(context, 'No prescription was attached to this bill.');
          return;
        }
        for (final a in attachments) {
          if (!mounted) return;
          await savePrescription(context, a.integer('id'));
        }
      case 'cancel':
        if (!await confirm(context, 'Cancel bill',
            'Cancel $id? The stock goes back to inventory and the customer\'s points are reversed.', action: 'Cancel bill')) {
          return;
        }
        if (!mounted) return;
        final result = await guard(context, () => app.api.record('billing.cancel', {'saleId': id}));
        if (result == null || !mounted) return;
        app.dataChanged();
        if (result.str('note').isNotEmpty) {
          await showMessage(context, 'Phoebix', '$id cancelled.\n\n${result.str('note')}');
        } else {
          toast(context, '$id cancelled.');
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
            Text('${counted(data.integer('count'), 'bill')} · ${inr(data.money('total'))} · returned ${inr(data.money('returned'))}',
                style: TextStyles.muted),
            gap(context, 8),
            Expanded(
              child: _card(SimpleTable(
                columns: columns,
                rows: rows,
                selected: _selected,
                empty: 'No bills in this period.',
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
                for (final (action, label) in [('open', 'Open'), ('return', 'Return items'), ('repeat', 'Repeat bill'),
                  ('rx', 'Prescription'), if (app.isAdmin) ('cancel', 'Cancel bill')])
                  OutlinedButton(onPressed: selected ? () => _act(action) : null, child: Text(label)),
                const Text('To edit a bill: cancel it, then Repeat bill and change it.', style: TextStyles.small),
                _exportButton(context, 'phoebix-sales-report.csv', columns, rows),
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
            ('open', 'Open invoice', Icons.receipt_long_outlined), ('return', 'Return items', Icons.undo),
            ('repeat', 'Repeat bill', Icons.replay), ('rx', 'Save prescription', Icons.attach_file),
            if (admin) ('cancel', 'Cancel bill', Icons.cancel_outlined),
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

  static const columns = [Col('Date', 100), Col('Type', 160), Col('No.', 80), Col('Customer / distributor'),
    Col('Bill', 90), Col('Refund / reason', 130), Col.right('Value', 100), Col('By', 90)];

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
          Text('From customers ${inr(data.money('toCustomers'))} · to distributors ${inr(data.money('toDistributors'))}',
              style: TextStyles.muted),
          _card(SimpleTable(shrinkWrap: true, columns: columns, rows: rows, empty: 'No returns in this period.',
              compact: (row) => ListTile(title: Text('${row.cells[2]} · ${row.cells[3]}'),
                  subtitle: Text('${row.cells[0]} · ${row.cells[1]} · ${row.cells[5]}'), trailing: Text(row.cells[6])))),
          _exportButton(context, 'phoebix-returns.csv', columns, rows),
        ]);
      },
    );
  }
}

// ---- stock ---------------------------------------------------------------------------------------------------------

class _Stock extends StatelessWidget {
  const _Stock();

  static const columns = [Col('Product'), Col('Manufacturer', 140), Col('Category', 110), Col.right('Stock', 130),
    Col.right('Value at cost', 120), Col.right('At price', 110), Col.right('At MRP', 110), Col('Status', 100)];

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
              inr(r.money('mrp')), r.str('status')], warn: const {'Low', 'Out of stock'}.contains(r.str('status'))),
        ];
        return _tab([
          StatTiles([('Stock at cost', inr0(totals.money('cost'))), ('At selling price', inr0(totals.money('sale'))),
            ('At MRP', inr0(totals.money('mrp')))]),
          _card(SimpleTable(shrinkWrap: true, columns: columns, rows: rows, empty: 'No products yet.',
              compact: (row) => ListTile(
                  title: Text(row.cells[0], style: TextStyle(color: row.warn ? Palette.coral : Palette.ink)),
                  subtitle: Text('${row.cells[3]} · ${row.cells[7]}'), trailing: Text(row.cells[4])))),
          const Text('* some batches have no purchase rate yet, so their cost is not counted.', style: TextStyles.small),
          _exportButton(context, 'phoebix-stock.csv', columns, rows),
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

  static const columns = [Col('GST rate', 90), Col.right('Sales taxable', 130), Col.right('Output GST', 120),
    Col.right('Purchases taxable', 140), Col.right('Input GST', 120), Col.right('Net', 120)];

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
          StatTiles([('GST on sales (output)', inr0(data.money('outputTax'))),
            ('GST on purchases (input)', inr0(data.money('inputTax'))), ('Net GST payable', inr0(data.money('net')))]),
          _card(SimpleTable(shrinkWrap: true, columns: columns, rows: rows, empty: 'No taxable sales or purchases in this period.',
              compact: (row) => ListTile(title: Text('GST ${row.cells[0]}'),
                  subtitle: Text('Output ${row.cells[2]} · input ${row.cells[4]}'), trailing: Text(row.cells[5])))),
          const Text('Sales are net of customer returns; purchases net of returns to distributors. Use this as a summary for '
              'your GST return — your accountant files GSTR-1 / GSTR-3B.', style: TextStyles.small),
          _exportButton(context, 'phoebix-gst.csv', columns, rows),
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
        final mixPanel = Panel(title: 'Sales by payment mode', child: SimpleTable(shrinkWrap: true,
            columns: const [Col('Mode'), Col.right('Amount', 120)], empty: 'No sales in this period.',
            rows: [for (final e in mix) Cells(e.key, [e.key, inr(e.value! as int)])]));
        final moneyPanel = Panel(title: 'Money received and paid', child: SimpleTable(shrinkWrap: true,
            columns: const [Col('Date', 100), Col('Type', 100), Col('From / to'), Col.right('Amount', 110), Col('Mode', 110),
              Col('By', 90)],
            empty: 'No money received or paid in this period.',
            rows: [
              for (final p in data.objects('rows'))
                Cells('${p['id']}', [p.str('date'), p.str('partyType') == 'customer' ? 'Received' : 'Paid out',
                  p.str('partyName'), inr(p.money('amount')), p.str('mode'), p.str('createdBy')]),
            ],
            compact: (row) => ListTile(dense: true, title: Text('${row.cells[1]} · ${row.cells[2]}'),
                subtitle: Text('${row.cells[0]} · ${row.cells[4]}'), trailing: Text(row.cells[3]))));
        return _tab([
          DateRangeBar(value: _range, onChanged: (r) => setState(() => _range = r)),
          StatTiles([('Received from customers', inr0(data.money('received'))), ('Paid to distributors', inr0(data.money('paid'))),
            ('Customers owe you', inr0(data.money('receivable'))), ('You owe distributors', inr0(data.money('payable')))]),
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

  static const columns = [Col('Pharmacist', 130), Col('Opened', 150), Col('Closed', 150), Col.right('Bills', 60),
    Col.right('Sales', 100), Col.right('Cash sales', 100), Col.right('Expected cash', 120), Col.right('Counted', 100),
    Col.right('Difference', 100)];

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
          const Text('Each pharmacist opens a shift with the cash in the drawer and closes it with a count (menu → Start '
              'shift). Administrators see every shift.', style: TextStyles.muted),
          _card(SimpleTable(shrinkWrap: true, columns: columns, rows: rows, empty: 'No shifts yet.',
              compact: (row) => ListTile(
                  title: Text('${row.cells[0]} · ${row.cells[1]}', style: TextStyle(color: row.warn ? Palette.coral : Palette.ink)),
                  subtitle: Text('${counted(int.tryParse(row.cells[3]) ?? 0, 'bill')} · expected ${row.cells[6]} · counted ${row.cells[7]}'),
                  trailing: Text(row.cells[8])))),
          _exportButton(context, 'phoebix-shifts.csv', columns, rows),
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

  static const columns = [Col('Date', 100), Col('Bill', 90), Col('Patient', 140), Col('Patient address', 180),
    Col('Prescriber', 140), Col('Reg. no.', 110), Col('Prescriber address', 180), Col('Medicine', 160),
    Col('Batch', 90), Col('Qty', 80), Col('Prescription', 120)];

  @override
  Widget build(BuildContext context) {
    final api = AppScope.of(context, listen: false).api;
    return Loader<Json>(
      reloadKey: (_range, _schedule),
      load: () => api.record('reports.registerReport', {..._range.args, 'schedule': _schedule}),
      builder: (context, data, reload) {
        final rows = [
          for (final (i, r) in data.objects('rows').indexed)
            Cells('$i', [r.str('date'), r.str('status') == 'Cancelled' ? '${r.str('invoice')} (cancelled)' : r.str('invoice'),
              r.str('patient'), r.str('patientAddress'), r.str('prescriber'), r.str('registration'),
              r.str('prescriberAddress'), r.str('medicine'), r.str('batch'), r.str('quantity'),
              r.str('prescription').isEmpty ? '—' : r.str('prescription')], muted: r.str('status') == 'Cancelled'),
        ];
        return _tab([
          Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SegmentedButton<String>(
              segments: const [ButtonSegment(value: 'H1', label: Text('Schedule H1')),
                ButtonSegment(value: 'X', label: Text('Schedule X'))],
              selected: {_schedule},
              onSelectionChanged: (s) => setState(() => _schedule = s.first),
            ),
            DateRangeBar(value: _range, onChanged: (r) => setState(() => _range = r)),
          ]),
          const Text('Each sale of a Schedule H1 or X medicine, with the patient and prescriber as the bill recorded '
              'them. Keep the register for three years from the last entry.', style: TextStyles.muted),
          _card(SimpleTable(shrinkWrap: true, columns: columns, rows: rows,
              empty: 'No Schedule $_schedule medicines sold in this period.',
              compact: (row) => ListTile(title: Text('${row.cells[7]} · ${row.cells[9]}'),
                  subtitle: Text('${row.cells[0]} · ${row.cells[1]} · ${row.cells[2]} · Dr ${row.cells[4]}')))),
          _exportButton(context, 'phoebix-schedule-${_schedule.toLowerCase()}-register.csv', columns, rows),
        ]);
      },
    );
  }
}
