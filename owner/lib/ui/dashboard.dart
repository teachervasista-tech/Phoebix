/// Every branch today: takings and bills across the pharmacy, each branch's day and how fresh its figures are,
/// the week, and stock alerts.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';
import 'package:phoebix_ui_kit/charts.dart';
import 'package:phoebix_ui_kit/tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../state.dart';
import 'branch.dart';
import 'common.dart';
import 'words.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    final day = today();
    return Loader(
      load: () => state.api.dashboard(day),
      builder: (context, data, reload) => PageFrame(
        title: context.l.dashboard,
        subtitle: context.l.asEachBranchLastSentIt(state.orgName, data.str('day')),
        scroll: true,
        actions: [PageAction(context.l.refresh, reload, icon: Icons.refresh)],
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
    final totals = data.obj('totals');
    final now = data.str('now');
    final branches = data.objects('branches');
    final day = data.str('day');
    final week = [for (final d in data['week'] as List? ?? const <Object?>[]) ('${(d as List)[0]}', d[1] as int)];
    final alerts = data.objects('alerts');

    void open(String id) {
      final branch = branches.firstWhere((b) => b.str('id') == id);
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => BranchPage(id: id, name: branch.str('name'), day: day)));
    }

    final table = Panel(
      title: context.l.branches,
      child: branches.isEmpty
          ? EmptyNote(context.l.noBranchHasConnectedYetConnect)
          : SimpleTable(
              shrinkWrap: true,
              columns: [Col(context.l.branch), Col.right(context.l.today, 110), Col.right(context.l.bills, 60),
                  Col.right(context.l.alerts, 60),
                  Col(context.l.lastSent, 110)],
              rows: [
                for (final b in branches)
                  Cells(b.str('id'), [b.str('name'), inr0(b.money('todayTotal')), '${b.integer('todayCount')}',
                      '${b.integer('alertCount')}', freshness(now, b['lastPushAt'], context.l)],
                      warn: isStale(now, b['lastPushAt'])),
              ],
              onSelect: open,
              compact: (row) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(row.cells[0]),
                subtitle: Text(context.l.billsAlertsSent(row.cells[2], row.cells[3], row.cells[4]),
                    style: row.warn ? const TextStyle(color: Palette.coral) : null),
                trailing: Text(row.cells[1], style: TextStyles.h2),
                onTap: () => open(row.id),
              ),
            ),
    );
    final chart = Panel(title: context.l.salesLast7DaysAllBranches, child: SizedBox(height: 220, child: WeekChart(week)));
    final alertPanel = Panel(
      title: context.l.stockAlerts,
      child: alerts.isEmpty
          ? EmptyNote(context.l.nothingNeedsAttention)
          : Column(children: [
              for (final a in alerts.take(30))
                Line(icon: Icons.warning_amber_rounded, title: a.str('product'), subtitle: a.str('note'),
                    trailing: a.str('branch'), onTap: () => open(a.str('branchId'))),
              if (alerts.length > 30) Text(context.l.andMoreOpenABranchTo(alerts.length - 30),
                  style: TextStyles.muted),
            ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      StatTiles([
        (context.l.todaySSales, inr0(totals.money('todayTotal'))),
        (context.l.billsToday, '${totals.integer('todayCount')}'),
        (context.l.customersOwe, inr0(totals.money('creditDue'))),
        (context.l.owedToDistributors, inr0(totals.money('payable'))),
      ]),
      gap(context, 14),
      table,
      gap(context, 12),
      if (isWide(context))
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: chart),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: alertPanel),
        ])
      else ...[chart, gap(context, 12), alertPanel],
    ]);
  }
}
