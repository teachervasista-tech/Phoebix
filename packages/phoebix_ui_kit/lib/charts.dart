/// A week of takings as bars, one per day: the branch's dashboard and the owner app's.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';

import 'theme.dart';
import 'words.dart';
import 'widgets.dart';

class WeekChart extends StatelessWidget {
  const WeekChart(this.week, {super.key});

  /// (YYYY-MM-DD, paise), oldest first.
  final List<(String, int)> week;

  @override
  Widget build(BuildContext context) {
    if (week.isEmpty) return EmptyNote(context.kit.noSalesYet);
    final days = context.kit.weekdays.split(',');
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
              Text(days[(parseIsoDate(day)?.weekday ?? 1) - 1], style: TextStyles.small),
            ]),
          ),
        ),
    ]);
  }
}
