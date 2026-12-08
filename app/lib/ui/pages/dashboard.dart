/// Today at a glance: sales, dues, a week of sales, stock and payment alerts, the latest bills.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' show formatStock;
import 'package:phoebix_core/text.dart';
import '../invoice.dart';
import '../state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context, listen: false);
    return Loader<Json>(
      load: () => state.api.record('reports.dashboard'),
      builder: (context, data, reload) => PageFrame(
        title: 'Dashboard',
        scroll: true,
        actions: [
          PageAction('Refresh', reload, icon: Icons.refresh),
          PageAction('New sale', () => state.open('pos'), primary: true),
        ],
        child: _Body(data),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.data);

  final Json data;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final tiles = [
      ('Today\'s sales', inr0(data.money('todayTotal'))),
      ('Bills today', '${data.integer('todayCount')}'),
      ('Customers', '${data.integer('customerCount')}'),
      ('Customers owe you', inr0(data.money('creditDue'))),
      ('You owe distributors', inr0(data.money('payable'))),
    ];
    final notes = data.obj('alertNotes');
    final alerts = <(String, String, String)>[
      if (data.str('backupWarning').isNotEmpty) ('Data backup', '—', data.str('backupWarning')),
      for (final due in data.objects('paymentAlerts'))
        (due.str('name'), inr0(due.money('balance')), 'Payment due to distributor'),
      for (final p in data.objects('alerts'))
        (p.str('name'), formatStock(p.integer('stock'), p.integer('unitsPerPack', 1)), notes.str(p.str('id'))),
    ];
    final recent = data.objects('recent');
    final week = [for (final d in (data['week'] as List? ?? const [])) (('${(d as List)[0]}'), d[1] as int)];

    final alertPanel = Panel(
      title: 'Alerts — stock, expiry and payments',
      child: alerts.isEmpty
          ? const EmptyNote('Nothing needs attention.')
          : Column(children: [
              for (final (name, stock, note) in alerts)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.warning_amber_rounded, color: Palette.coral, size: 20),
                  title: Text(name),
                  subtitle: Text(note),
                  trailing: Text(stock, style: TextStyles.muted),
                ),
            ]),
    );
    final recentPanel = Panel(
      title: 'Recent transactions',
      child: recent.isEmpty
          ? const EmptyNote('No bills yet.')
          : Column(children: [
              for (final s in recent)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.str('id')),
                  subtitle: Text(s.str('customerName')),
                  trailing: Text(inr0(s.money('total'))),
                  onTap: () => showInvoice(context, s.str('id')),
                ),
            ]),
    );
    final chartPanel = Panel(title: 'Sales — last 7 days', child: SizedBox(height: 220, child: _WeekChart(week)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(builder: (context, box) {
        final perRow = box.maxWidth >= 1000 ? 5 : (box.maxWidth >= 560 ? 3 : 2);
        final width = (box.maxWidth - 12 * (perRow - 1)) / perRow;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final (caption, value) in tiles)
            SizedBox(
              width: width,
              child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(caption, style: TextStyles.muted),
                  const SizedBox(height: 6),
                  FittedBox(child: Text(value, style: TextStyles.stat)),
                ],
              ))),
            ),
        ]);
      }),
      const SizedBox(height: 14),
      if (wide)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: chartPanel),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: Column(children: [alertPanel, const SizedBox(height: 12), recentPanel])),
        ])
      else ...[chartPanel, const SizedBox(height: 12), alertPanel, const SizedBox(height: 12), recentPanel],
    ]);
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart(this.week);

  final List<(String, int)> week;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    if (week.isEmpty) return const EmptyNote('No sales yet.');
    final top = week.map((d) => d.$2).fold(1, (a, b) => a > b ? a : b);
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (final (day, value) in week)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (value > 0) FittedBox(child: Text(inr0(value), style: const TextStyle(fontSize: 11))),
              const SizedBox(height: 4),
              LayoutBuilder(builder: (context, box) => Container(
                height: (150 * value / top).clamp(value > 0 ? 2.0 : 0.0, 150.0),
                decoration: const BoxDecoration(color: Palette.green, borderRadius: BorderRadius.vertical(top: Radius.circular(4))),
              )),
              const SizedBox(height: 6),
              Text(_days[(parseIsoDate(day)?.weekday ?? 1) - 1], style: TextStyles.small),
            ]),
          ),
        ),
    ]);
  }
}
