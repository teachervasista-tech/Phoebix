/// Customers: patients and their loyalty, credit dues and payments received, and doctors
///. Opening a customer shows their bills, which can be billed again.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/trade.dart' as trade;
import 'package:phoebix_core/text.dart';
import 'package:phoebix_core/reminders.dart';
import 'package:url_launcher/url_launcher.dart';
import '../invoice.dart';
import '../people.dart';
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';

const customerTabs = ['customers', 'dues', 'reminders', 'doctors'];

class CustomersPage extends StatefulWidget {
  const CustomersPage({super.key});

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: customerTabs.length, vsync: this);
  late AppState _app;
  final _search = TextEditingController();
  String? _selected;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    if (_app.request?.page == 'customers') WidgetsBinding.instance.addPostFrameCallback((_) => _handleRequest());
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  void _handleRequest() {
    final request = _app.takeRequest('customers');
    if (request == null) return;
    switch (request.action) {
      case 'select':
        _tabs.animateTo(0);
        setState(() {
          _search.clear();
          _selected = '${request.value}';
        });
        showCustomer(context, '${request.value}');
      case 'tab':
        final index = customerTabs.indexOf('${request.value}');
        if (index >= 0) _tabs.animateTo(index);
    }
  }

  Future<void> _adjust(List<Json> customers) async {
    final customer = customers.where((c) => c.str('id') == _selected).firstOrNull;
    if (customer == null) {
      toast(context, 'Select a customer first.');
      return;
    }
    final done = await showForm(context,
        title: 'Adjust points',
        note: 'Administrators only. Use a negative number to deduct.',
        fields: [
          FieldSpec('customer', 'Customer', kind: FieldKind.readonly,
              initial: '${customer.str('name')} (${customer.integer('points')} pts)'),
          const FieldSpec('delta', 'Points to add / deduct', initial: '0'),
        ],
        onSubmit: (v) async {
          final delta = int.tryParse(v['delta'] ?? '');
          if (delta == null) throw const ApiError('Enter a whole number of points (negative to deduct).');
          await _app.api.call('customers.adjustPoints', {'customerId': customer.str('id'), 'delta': delta});
        });
    if (done != null && mounted) {
      _app.dataChanged();
      toast(context, 'Points updated for ${customer.str('name')}.');
    }
  }

  Future<void> _export() async {
    final text = await guard(context, () => _app.api.call('reports.csvText', {'kind': 'customers'}));
    if (text is String && mounted) await saveCsv(context, 'phoebix-customers.csv', text);
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Loader<List<Json>>(
      load: () => _app.api.records('customers.list'),
      builder: (context, customers, reload) => PageFrame(
        title: 'Customers',
        subtitle: 'Patients, credit dues and doctors',
        actions: [
          PageAction('Export CSV', _export, icon: Icons.download_outlined),
          if (_app.isAdmin) PageAction('Adjust points', _selected == null ? null : () => _adjust(customers), icon: Icons.stars_outlined),
          PageAction('New customer', () => addCustomer(context), primary: true),
        ],
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TabBar(
            controller: _tabs,
            tabs: [const Tab(text: 'Customers'), Tab(text: wide ? 'Credit dues' : 'Dues'), const Tab(text: 'Reminders'),
              const Tab(text: 'Doctors')],
          ),
          Expanded(
            child: TabBarView(controller: _tabs, children: [
              _customersTab(customers),
              const _Dues(),
              const _Reminders(),
              const _Doctors(),
            ]),
          ),
        ]),
      ),
    );
  }

  static const _columns = [
    Col('Customer'), Col('Phone', 130), Col('Email', 190), Col('State', 110), Col('Tier', 80), Col.right('Points', 70),
    Col.right('Total spent', 110), Col.right('Visits', 60), Col('Joined', 100),
  ];

  Widget _customersTab(List<Json> customers) {
    final text = _search.text.trim().toLowerCase();
    final rows = [
      for (final c in customers)
        if (text.isEmpty || '${c.str('name')} ${c.str('phone')} ${c.str('email')}'.toLowerCase().contains(text))
          Cells(c.str('id'), [c.str('name'), c.str('phone'), c.str('email'), c.str('state').isEmpty ? '—' : c.str('state'),
            c.str('tier'), '${c.integer('points')}', inr0(c.money('spent')), '${c.integer('visits')}', c.str('joined')]),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: isWide(context) ? 340 : double.infinity,
            child: TextField(controller: _search, onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search customers', hintText: 'Name, phone or email')),
          ),
        ),
        gap(context, 10),
        Expanded(
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: SimpleTable(
              columns: _columns,
              rows: rows,
              selected: _selected,
              empty: customers.isEmpty ? 'No customers yet — add one here or while billing.' : 'Nobody matches.',
              onSelect: (id) => setState(() => _selected = id),
              onOpen: (id) {
                setState(() => _selected = id);
                showCustomer(context, id);
              },
              compact: (row) => ListTile(
                title: Text(row.cells[0], style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${row.cells[1]} · ${row.cells[4]} · ${row.cells[5]} pts'),
                trailing: Text(row.cells[6]),
              ),
            ),
          ),
        ),
        if (isWide(context))
          const Padding(padding: EdgeInsets.only(top: 6),
              child: Text('Double-click a customer to see their bills and bill them again.', style: TextStyles.small)),
      ]),
    );
  }
}

/// A customer's details and bills; a bill can be opened or billed again on New Sale.
Future<void> showCustomer(BuildContext context, String customerId) async {
  final app = AppScope.of(context, listen: false);
  final (customers, sales) = await guard(context, () async =>
          (await app.api.records('customers.list'), await app.api.records('billing.sales'))) ??
      (const <Json>[], const <Json>[]);
  final c = customers.where((c) => c.str('id') == customerId).firstOrNull;
  if (c == null || !context.mounted) return;
  final bills = sales.where((s) => s.str('customerId') == customerId).toList();
  final action = await showDialog<(String, String)>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(c.str('name')),
      scrollable: true,
      content: SizedBox(
        width: 560,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text([c.str('phone'), if (c.str('email').isNotEmpty && c.str('email') != '—') c.str('email'),
            if (c.str('address').isNotEmpty) c.str('address')].join(' · '), style: TextStyles.muted),
          gap(context, 6),
          Text('${c.str('tier')} · ${c.integer('points')} points · spent ${inr0(c.money('spent'))} over '
              '${c.integer('visits')} visits · since ${c.str('joined')}'),
          const Divider(height: 24),
          const Text('Bills', style: TextStyles.h2),
          if (bills.isEmpty) const EmptyNote('No bills yet.'),
          for (final s in bills)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text('${s.str('id')} · ${s.str('date')}'),
              // Items are the bill's lines: 2 strips and 3 tablets of one medicine are 2 items, not 5.
              subtitle: Text('${s.str('payment')}${s.str('status') == s.str('payment') ? '' : ' · ${s.str('status')}'} · '
                  '${counted(s.objects('lines').isEmpty ? s.integer('items') : s.objects('lines').length, 'item')}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(inr(s.money('total'))),
                IconButton(icon: const Icon(Icons.replay, size: 18), tooltip: 'Bill these items again',
                    onPressed: () => Navigator.pop(context, ('repeat', s.str('id')))),
              ]),
              onTap: () => Navigator.pop(context, ('open', s.str('id'))),
            ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, ('edit', '')), child: const Text('Edit details')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    ),
  );
  if (action == null || !context.mounted) return;
  final (kind, saleId) = action;
  if (kind == 'edit') {
    await editCustomer(context, c);
  } else if (kind == 'open') {
    await showInvoice(context, saleId);
  } else {
    final repeat = await guard(context, () => app.api.record('billing.repeatRequest', {'saleId': saleId}));
    if (repeat != null) app.open('pos', action: 'repeat', value: repeat);
  }
}

// ---- credit dues ---------------------------------------------------------------------------------------------

/// Refill reminders that have fallen due, for customers who agreed to WhatsApp reminders. Send opens WhatsApp with
/// the message filled in, in the customer's language; a person presses Send there. Nothing goes out on its own.
class _Reminders extends StatefulWidget {
  const _Reminders();

  @override
  State<_Reminders> createState() => _RemindersState();
}

class _RemindersState extends State<_Reminders> {
  String? _selected;

  static const columns = [Col('Due', 100), Col('Customer'), Col('Phone', 130), Col('Medicine'), Col('Language', 90)];

  Json? _pick(List<Json> due) {
    final refill = due.where((f) => '${f['id']}' == _selected).firstOrNull;
    if (refill == null) toast(context, 'Select a reminder first.');
    return refill;
  }

  Future<void> _send(List<Json> due, VoidCallback reload) async {
    final app = AppScope.of(context, listen: false);
    final refill = _pick(due);
    if (refill == null) return;
    final message = await guard(context, () => app.api.call('refills.message', {'id': refill['id']}));
    if (message is! Map || !mounted) return;
    final uri = Uri.parse('${message['url']}');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) toast(context, 'Could not open WhatsApp. Is it installed on this device?');
      return;
    }
    if (!mounted) return;
    await guard(context, () => app.api.call('refills.markSent', {'id': refill['id']}));
    if (!mounted) return;
    setState(() => _selected = null);
    app.dataChanged();
    reload();
  }

  Future<void> _skip(List<Json> due, VoidCallback reload) async {
    final app = AppScope.of(context, listen: false);
    final refill = _pick(due);
    if (refill == null) return;
    final ok = await confirm(context, 'Skip this reminder?',
        '${refill.str('customerName')} will not be reminded about ${refill.str('productName')}.', action: 'Skip');
    if (!ok || !mounted) return;
    await guard(context, () => app.api.call('refills.skip', {'id': refill['id']}));
    if (!mounted) return;
    setState(() => _selected = null);
    app.dataChanged();
    reload();
  }

  Future<void> _editMessages() async {
    final app = AppScope.of(context, listen: false);
    final templates = await guard(context, () => app.api.call('refills.templates'));
    if (templates is! Map || !mounted) return;
    final done = await showForm(context,
        title: 'Reminder messages',
        note: 'These words are filled in: ${templateFields.map((f) => '{$f}').join(' ')}',
        fields: [
          for (final MapEntry(key: language, value: name) in reminderLanguages.entries)
            FieldSpec(language, 'Message in $name', kind: FieldKind.multiline, initial: '${templates[language] ?? ''}'),
        ],
        onSubmit: (v) => app.api.call('refills.saveTemplates', {'data': v}));
    if (done != null && mounted) toast(context, 'Reminder messages saved.');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context, listen: false);
    return Loader<List<Json>>(
      load: () => app.api.records('refills.due'),
      builder: (context, due, reload) {
        final now = today();
        final rows = [
          for (final f in due)
            Cells('${f['id']}', [f.str('dueDate'), f.str('customerName'), f.str('phone'), f.str('productName'),
              reminderLanguages[f.str('language')] ?? f.str('language')], warn: f.str('dueDate').compareTo(now) < 0),
        ];
        return ListView(padding: const EdgeInsets.only(top: 12), children: [
          const Text('Customers who agreed to WhatsApp reminders and are due a refill. Send opens WhatsApp with the '
              'message ready; press Send there.', style: TextStyles.muted),
          gap(context, 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SimpleTable(
              shrinkWrap: true,
              columns: columns,
              rows: rows,
              selected: _selected,
              empty: 'No refill reminders are due.',
              onSelect: (id) => setState(() => _selected = id),
              compact: (row) => ListTile(
                selected: row.id == _selected,
                title: Text(row.cells[1], style: TextStyle(color: row.warn ? Palette.coral : Palette.ink)),
                subtitle: Text('${row.cells[3]} · due ${row.cells[0]}'),
                trailing: Text(row.cells[4]),
              ),
            ),
          ),
          gap(context, 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(onPressed: _selected == null ? null : () => _send(due, reload),
                icon: const Icon(Icons.send_outlined, size: 18), label: const Text('Send on WhatsApp')),
            OutlinedButton(onPressed: _selected == null ? null : () => _skip(due, reload), child: const Text('Skip')),
            if (app.isAdmin)
              OutlinedButton.icon(onPressed: _editMessages, icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit messages')),
          ]),
        ]);
      },
    );
  }
}

class _Dues extends StatefulWidget {
  const _Dues();

  @override
  State<_Dues> createState() => _DuesState();
}

class _DuesState extends State<_Dues> {
  String? _selected;

  static const columns = [Col('Customer'), Col('Phone', 130), Col.right('Credit bills', 100), Col('Oldest bill', 110),
    Col.right('Owes', 120)];

  Future<void> _collect(List<Json> balances) async {
    final app = AppScope.of(context, listen: false);
    final b = balances.where((b) => b.obj('customer').str('id') == _selected).firstOrNull;
    if (b == null) {
      toast(context, 'Select a customer with dues first.');
      return;
    }
    final customer = b.obj('customer');
    final owes = b.money('balance');
    final done = await showForm(context,
        title: 'Receive from ${customer.str('name')}',
        note: 'Owes ${inr(owes)}',
        fields: [
          FieldSpec('amount', 'Amount received (₹) *', initial: typedRupees(owes > 0 ? owes : 0)),
          FieldSpec('mode', 'Paid by', kind: FieldKind.choice, options: trade.ledgerModes, initial: trade.ledgerModes.first),
          const FieldSpec('note', 'Note'),
        ],
        onSubmit: (v) => app.api.call('credit.collect',
            {'customerId': customer.str('id'), 'amount': v['amount'], 'mode': v['mode'], 'note': v['note']}));
    if (done == null || !mounted) return;
    app.dataChanged();
    // Dues collected in cash count towards the open shift.
    unawaited(app.reloadShift());
    toast(context, 'Payment from ${customer.str('name')} recorded.');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context, listen: false);
    return Loader<(List<Json>, List<Json>)>(
      load: () async => (await app.api.records('credit.balances'), await app.api.records('credit.payments')),
      builder: (context, data, reload) {
        final (balances, payments) = data;
        final rows = [
          for (final b in balances)
            Cells(b.obj('customer').str('id'), [b.obj('customer').str('name'), b.obj('customer').str('phone'),
              '${b.integer('creditBills')}', b.str('oldest').isEmpty ? '—' : b.str('oldest'), inr(b.money('balance'))],
                warn: b.money('balance') > 0),
        ];
        final total = balances.fold(0, (sum, b) => sum + (b.money('balance') > 0 ? b.money('balance') : 0));
        return ListView(padding: const EdgeInsets.only(top: 12), children: [
          Text("Customers owe ${inr(total)} in total. Credit bills are made by choosing 'Credit' at checkout.",
              style: TextStyles.muted),
          gap(context, 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SimpleTable(
              shrinkWrap: true,
              columns: columns,
              rows: rows,
              selected: _selected,
              empty: 'Nobody owes anything.',
              onSelect: (id) => setState(() => _selected = id),
              compact: (row) => ListTile(
                selected: row.id == _selected,
                title: Text(row.cells[0], style: TextStyle(color: row.warn ? Palette.coral : Palette.ink)),
                subtitle: Text('${row.cells[2]} credit bills · oldest ${row.cells[3]}'),
                trailing: Text(row.cells[4]),
              ),
            ),
          ),
          gap(context, 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(onPressed: _selected == null ? null : () => _collect(balances), child: const Text('Receive payment')),
            OutlinedButton.icon(onPressed: () => exportRows(context, 'phoebix-dues.csv', columns, rows),
                icon: const Icon(Icons.download_outlined, size: 18), label: const Text('Export CSV')),
          ]),
          gap(context, 16),
          const Text('Payments received', style: TextStyles.h2),
          gap(context, 6),
          Card(
            clipBehavior: Clip.antiAlias,
            child: SimpleTable(
              shrinkWrap: true,
              columns: const [Col('Date', 100), Col('Customer'), Col.right('Amount', 110), Col('Mode', 120), Col('Note', 200),
                Col('By', 90)],
              empty: 'No payments received yet.',
              rows: [
                for (final p in payments)
                  Cells('${p['id']}', [p.str('date'), p.str('partyName'), inr(p.money('amount')), p.str('mode'), p.str('note'),
                    p.str('createdBy')]),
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

// ---- doctors ----------------------------------------------------------------------------------------------------

class _Doctors extends StatefulWidget {
  const _Doctors();

  @override
  State<_Doctors> createState() => _DoctorsState();
}

class _DoctorsState extends State<_Doctors> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context, listen: false);
    return Loader<List<Json>>(
      load: () => app.api.records('doctors.summary'),
      builder: (context, doctors, reload) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: SimpleTable(
                columns: const [Col('Doctor'), Col('Specialty', 150), Col('Phone', 130), Col('Registration', 130),
                  Col.right('Bills', 60), Col.right('Value', 110)],
                empty: 'No doctors yet.',
                selected: _selected,
                onSelect: (id) => setState(() => _selected = id),
                onOpen: (id) async {
                  final doctor = doctors.where((d) => d.str('id') == id).firstOrNull;
                  if (doctor != null) await editDoctor(context, doctor);
                },
                rows: [
                  for (final d in doctors)
                    Cells(d.str('id'), [d.str('name'), d.str('specialty').isEmpty ? '—' : d.str('specialty'),
                      d.str('phone').isEmpty ? '—' : d.str('phone'),
                      d.str('registration').isEmpty ? '—' : d.str('registration'), '${d.integer('bills')}',
                      inr0(d.money('value'))]),
                ],
                compact: (row) => ListTile(title: Text('Dr ${row.cells[0]}'),
                    subtitle: Text('${row.cells[1]} · ${counted(int.tryParse(row.cells[4]) ?? 0, 'bill')}'), trailing: Text(row.cells[5])),
              ),
            ),
          ),
          gap(context, 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(onPressed: () => addDoctor(context), icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add doctor')),
              OutlinedButton.icon(
                onPressed: doctors.any((d) => d.str('id') == _selected)
                    ? () => editDoctor(context, doctors.firstWhere((d) => d.str('id') == _selected))
                    : null,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit doctor'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
