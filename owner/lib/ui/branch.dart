/// One branch, as its own Dashboard shows it: the day's sales, dues, the week, stock and payment alerts, the latest
/// bills.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' show formatStock;
import 'package:phoebix_ui_kit/charts.dart';
import 'package:phoebix_ui_kit/tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../state.dart';
import 'common.dart';

class BranchPage extends StatelessWidget {
  const BranchPage({required this.id, required this.name, required this.day, super.key});

  final String id;
  final String name;

  /// The owner's today, YYYY-MM-DD.
  final String day;

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: Loader(
        load: () => state.api.branch(id, day),
        builder: (context, data, reload) {
          final branch = data.obj('branch');
          final store = data.obj('store');
          final address = [store.str('address'), store.str('gstin')].where((s) => s.isNotEmpty).join(' · ');
          return PageFrame(
            title: name,
            subtitle: 'Sent ${freshness(data.str('now'), branch['lastPushAt'])}'
                '${address.isEmpty ? '' : ' · $address'}',
            scroll: true,
            actions: [PageAction('Refresh', reload, icon: Icons.refresh)],
            child: _Body(data.obj('figures')),
          );
        },
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.data);

  final Json data;

  @override
  Widget build(BuildContext context) {
    final notes = data.obj('alertNotes');
    final alerts = <(String, String, String)>[
      for (final due in data.objects('paymentAlerts'))
        (due.str('name'), inr0(due.money('balance')), 'Payment due to distributor'),
      for (final p in data.objects('alerts'))
        (p.str('name'), formatStock(p.integer('stock'), p.integer('unitsPerPack', 1)), notes.str(p.str('id'))),
    ];
    final week = [for (final d in data['week'] as List? ?? const <Object?>[]) ('${(d as List)[0]}', d[1] as int)];
    final recent = data.objects('recent');
    final alertPanel = Panel(
      title: 'Alerts — stock, expiry and payments',
      child: alerts.isEmpty
          ? const EmptyNote('Nothing needs attention.')
          : Column(children: [
              for (final (name, amount, note) in alerts)
                Line(icon: Icons.warning_amber_rounded, title: name, subtitle: note, trailing: amount),
            ]),
    );
    final recentPanel = Panel(
      title: 'Recent bills',
      child: recent.isEmpty
          ? const EmptyNote('No bills yet.')
          : Column(children: [
              for (final s in recent)
                Line(title: s.str('id'), subtitle: '${s.str('customerName')} · ${s.str('payment')} · ${s.str('date')}',
                    trailing: inr0(s.money('total'))),
            ]),
    );
    final chart = Panel(title: 'Sales — last 7 days', child: SizedBox(height: 220, child: WeekChart(week)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      StatTiles([
        ("Today's sales", inr0(data.money('todayTotal'))),
        ('Bills today', '${data.integer('todayCount')}'),
        ('Customers', '${data.integer('customerCount')}'),
        ('Customers owe', inr0(data.money('creditDue'))),
        ('Owed to distributors', inr0(data.money('payable'))),
      ]),
      gap(context, 14),
      if (isWide(context))
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: chart),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: Column(children: [alertPanel, const SizedBox(height: 12), recentPanel])),
        ])
      else ...[chart, gap(context, 12), alertPanel, gap(context, 12), recentPanel],
    ]);
  }
}
