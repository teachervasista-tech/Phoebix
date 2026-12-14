/// Today at a glance: sales, dues, a week of sales, stock and payment alerts, the latest bills.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' show formatStock;
import '../invoice.dart';
import '../state.dart';
import 'package:phoebix_ui_kit/charts.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';
import '../words.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context, listen: false);
    return Loader<Json>(
      load: () => state.api.record('reports.dashboard'),
      builder: (context, data, reload) => PageFrame(
        title: context.l.dashboard,
        scroll: true,
        actions: [
          PageAction(context.l.refresh, reload, icon: Icons.refresh),
          PageAction(context.l.newSale, () => state.open('pos'), primary: true),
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
      (context.l.todaySSales, inr0(data.money('todayTotal'))),
      (context.l.billsToday, '${data.integer('todayCount')}'),
      (context.l.customers, '${data.integer('customerCount')}'),
      (context.l.customersOweYou, inr0(data.money('creditDue'))),
      (context.l.youOweDistributors, inr0(data.money('payable'))),
    ];
    final notes = data.obj('alertNotes');
    final alerts = <(String, String, String)>[
      if (data.str('backupWarning').isNotEmpty) (context.l.dataBackup, '—', data.str('backupWarning')),
      for (final note in data['licenceWarnings'] as List? ?? const []) (context.l.drugLicence, '—', '$note'),
      if (data.integer('refillsDue') > 0)
        (context.l.refillReminders, '${data.integer('refillsDue')}', context.l.toSendOnWhatsappCustomersReminders),
      for (final due in data.objects('paymentAlerts'))
        (due.str('name'), inr0(due.money('balance')), context.l.paymentDueToDistributor),
      for (final p in data.objects('alerts'))
        (p.str('name'), formatStock(p.integer('stock'), p.integer('unitsPerPack', 1)), notes.str(p.str('id'))),
    ];
    final recent = data.objects('recent');
    final week = [for (final d in (data['week'] as List? ?? const [])) (('${(d as List)[0]}'), d[1] as int)];

    final alertPanel = Panel(
      title: context.l.alertsStockExpiryAndPayments,
      child: alerts.isEmpty
          ? EmptyNote(context.l.nothingNeedsAttention)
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
      title: context.l.recentTransactions,
      child: recent.isEmpty
          ? EmptyNote(context.l.noBillsYet)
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
    final chartPanel = Panel(title: context.l.salesLast7Days, child: SizedBox(height: 220, child: WeekChart(week)));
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
