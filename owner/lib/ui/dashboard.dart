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

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    final day = today();
    return Loader(
      load: () => state.api.dashboard(day),
      builder: (context, data, reload) => PageFrame(
        title: 'Dashboard',
        subtitle: '${state.orgName} · ${data.str('day')} · as each branch last sent it',
        scroll: true,
        actions: [PageAction('Refresh', reload, icon: Icons.refresh)],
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
      title: 'Branches',
      child: branches.isEmpty
          ? const EmptyNote('No branch has connected yet. Connect one under Settings → Head office on its PC.')
          : SimpleTable(
              shrinkWrap: true,
              columns: const [Col('Branch'), Col.right('Today', 110), Col.right('Bills', 60), Col.right('Alerts', 60),
                  Col('Last sent', 110)],
              rows: [
                for (final b in branches)
                  Cells(b.str('id'), [b.str('name'), inr0(b.money('todayTotal')), '${b.integer('todayCount')}',
                      '${b.integer('alertCount')}', freshness(now, b['lastPushAt'])],
                      warn: isStale(now, b['lastPushAt'])),
              ],
              onSelect: open,
              compact: (row) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(row.cells[0]),
                subtitle: Text('${row.cells[2]} bills · ${row.cells[3]} alerts · sent ${row.cells[4]}',
                    style: row.warn ? const TextStyle(color: Palette.coral) : null),
                trailing: Text(row.cells[1], style: TextStyles.h2),
                onTap: () => open(row.id),
              ),
            ),
    );
    final chart = Panel(title: 'Sales — last 7 days, all branches', child: SizedBox(height: 220, child: WeekChart(week)));
    final alertPanel = Panel(
      title: 'Stock alerts',
      child: alerts.isEmpty
          ? const EmptyNote('Nothing needs attention.')
          : Column(children: [
              for (final a in alerts.take(30))
                Line(icon: Icons.warning_amber_rounded, title: a.str('product'), subtitle: a.str('note'),
                    trailing: a.str('branch'), onTap: () => open(a.str('branchId'))),
              if (alerts.length > 30) Text('and ${alerts.length - 30} more: open a branch to see all.',
                  style: TextStyles.muted),
            ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      StatTiles([
        ("Today's sales", inr0(totals.money('todayTotal'))),
        ('Bills today', '${totals.integer('todayCount')}'),
        ('Customers owe', inr0(totals.money('creditDue'))),
        ('Owed to distributors', inr0(totals.money('payable'))),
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
