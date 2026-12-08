/// Sales by branch for a range of days: bills, takings, items, refunds and how customers paid, branch beside
/// branch, with the pharmacy's totals.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';
import 'package:phoebix_ui_kit/tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../state.dart';
import 'common.dart';

/// The days [range] covers, as the server needs them: an open end is today, an open start a year before the end.
(String, String) span(DateRange range) {
  final end = range.end.isEmpty ? today() : range.end;
  final start = range.start.isEmpty ? addDays(end, -365) : range.start;
  return (start, end);
}

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  var _range = DateRange.lastDays(7);

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    final (start, end) = span(_range);
    return PageFrame(
      title: 'Sales by branch',
      subtitle: '$start to $end · cancelled bills left out',
      scroll: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        DateRangeBar(value: _range, onChanged: (range) => setState(() => _range = range)),
        gap(context, 12),
        SizedBox(
          height: 560,
          child: Loader(
            reloadKey: (start, end),
            load: () => state.api.sales(start, end),
            builder: (context, data, reload) => _Body(data),
          ),
        ),
      ]),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body(this.data);

  final Json data;

  @override
  Widget build(BuildContext context) {
    final branches = data.objects('branches');
    int total(String key) => branches.fold(0, (sum, b) => sum + b.integer(key));
    String modes(Json payments) {
      final paid = [for (final e in payments.entries) (e.key, e.value is int ? e.value! as int : 0)]
        ..sort((a, b) => b.$2.compareTo(a.$2));
      return [for (final (mode, amount) in paid) '$mode ${inr0(amount)}'].join(' · ');
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      StatTiles([
        ('Sales', inr0(total('total'))),
        ('Bills', '${total('count')}'),
        ('Items', '${total('items')}'),
        ('Refunds', inr0(total('refunds'))),
      ]),
      gap(context, 12),
      Expanded(
        child: Panel(
          padding: EdgeInsets.zero,
          child: SimpleTable(
            columns: const [Col('Branch', 160), Col.right('Sales', 110), Col.right('Bills', 60), Col.right('Items', 60),
                Col.right('Refunds', 100), Col('How customers paid')],
            rows: [
              for (final b in branches)
                Cells(b.str('id'), [b.str('name'), inr0(b.money('total')), '${b.integer('count')}', '${b.integer('items')}',
                    inr0(b.money('refunds')), modes(b.obj('payments'))]),
            ],
            empty: 'No branches to show.',
            compact: (row) => ListTile(
              title: Text(row.cells[0]),
              subtitle: Text('${row.cells[2]} bills · ${row.cells[3]} items · refunds ${row.cells[4]}\n${row.cells[5]}'),
              isThreeLine: true,
              trailing: Text(row.cells[1], style: TextStyles.h2),
            ),
          ),
        ),
      ),
    ]);
  }
}
