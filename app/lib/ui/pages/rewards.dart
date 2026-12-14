/// Rewards & Offers (administrators): how points are earned and redeemed, bonus rules, and bill offers.
library;

import 'package:flutter/material.dart';

import '../../api/api.dart';
import 'package:phoebix_core/reminders.dart' show refillBonusPoints;
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';
import '../state.dart';
import '../tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import '../widgets.dart';

String offerValue(Json o) {
  if (o.str('type') != 'percent') return inr(o.money('discount'));
  final bp = o.bp('discount');
  return '${bp % 100 == 0 ? bp ~/ 100 : bp / 100}%';
}

String offerState(Json o) => !o.flag('enabled') ? 'Off' : o.str('end').compareTo(today()) < 0 ? 'Expired' : 'Active';

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  late AppState _app;
  final _fields = {for (final k in const ['earnPer', 'pointsPerRupee', 'redeemMaxPercent']) k: TextEditingController()};
  Json? _shownRules;
  String? _selected;
  String? _rulesError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context, listen: false);
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Puts the saved rules into the boxes, once per load (so typing is not overwritten by a reload).
  void _show(Json rules) {
    if (identical(rules, _shownRules)) return;
    _shownRules = rules;
    for (final e in _fields.entries) {
      e.value.text = '${rules.integer(e.key)}';
    }
  }

  Future<void> _saveRules() async {
    try {
      await _app.api.call('loyalty.saveRules', {'data': {for (final e in _fields.entries) e.key: e.value.text.trim()}});
    } on ApiError catch (error) {
      setState(() => _rulesError = error.message);
      return;
    }
    if (!mounted) return;
    setState(() => _rulesError = null);
    _app.dataChanged();
    toast(context, 'Reward rules saved.');
  }

  Future<void> _call(String method, Json args) async {
    final done = await guard(context, () => _app.api.call(method, args).then((_) => true));
    if (done == true) _app.dataChanged();
  }

  Future<void> _addOffer() async {
    final done = await showForm(context,
        title: 'New offer',
        submitText: 'Create offer',
        note: 'A percentage or a rupee amount off the whole bill, chosen at checkout until the date it ends.',
        fields: const [
          FieldSpec('name', 'Offer name *'),
          FieldSpec('discount', 'Discount *', initial: '10'),
          FieldSpec('type', 'Type', kind: FieldKind.choice, options: ['percent', 'fixed'],
              optionLabels: {'percent': 'Percentage off', 'fixed': 'Fixed amount off (₹)'}, initial: 'percent'),
          FieldSpec('end', 'Valid until *', kind: FieldKind.date, futureOnly: true),
        ],
        onSubmit: (v) => _app.api.call('loyalty.addOffer',
            {'name': v['name'], 'discount': v['discount'], 'kind': v['type'], 'end': v['end']}));
    if (done != null && mounted) {
      _app.dataChanged();
      toast(context, 'Offer ${done['name']} created.');
    }
  }

  Future<void> _delete(List<Json> offers) async {
    final offer = offers.where((o) => o.str('id') == _selected).firstOrNull;
    if (offer == null) return;
    if (!await confirm(context, 'Delete offer', 'Delete "${offer.str('name')}"? Bills already made keep their discount.',
        action: 'Delete')) {
      return;
    }
    await _call('loyalty.deleteOffer', {'offerId': offer.str('id')});
    if (mounted) setState(() => _selected = null);
  }

  @override
  Widget build(BuildContext context) => Loader<(Json, Json, List<Json>)>(
        load: () async => (
          await _app.api.record('loyalty.stats'),
          await _app.api.record('loyalty.rules'),
          await _app.api.records('loyalty.offers'),
        ),
        builder: (context, data, reload) {
          final (stats, rules, offers) = data;
          _show(rules);
          return PageFrame(
            title: 'Rewards & Offers',
            subtitle: 'Points, redemption limits and discount offers',
            scroll: true,
            actions: [PageAction('New offer', _addOffer, primary: true)],
            child: _body(stats, rules, offers),
          );
        },
      );

  Widget _body(Json stats, Json rules, List<Json> offers) {
    final wide = isWide(context);
    final tiles = [
      ('Points earned this month', '${stats.integer('earned')}'),
      ('Points redeemed this month', '${stats.integer('redeemed')}'),
      ('Customers with a purchase', '${stats.integer('memberVisitPercent')}%'),
    ];
    final rulesPanel = Panel(
      title: 'Earning & redemption',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        for (final (key, label) in const [
          ('earnPer', 'Spend (₹) per step'), ('pointsPerRupee', 'Points earned per step'),
          ('redeemMaxPercent', 'Max % of bill payable with points'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(controller: _fields[key], keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: label), onSubmitted: (_) => _saveRules()),
          ),
        Text('Each ₹${rules.integer('earnPer')} spent earns ${rules.integer('pointsPerRupee')} point'
            '${rules.integer('pointsPerRupee') == 1 ? '' : 's'}; points can pay up to '
            '${rules.integer('redeemMaxPercent')}% of a bill. 1 point = ₹1 when redeemed.', style: TextStyles.small),
        if (_rulesError != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_rulesError!)),
        gap(context, 10),
        Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: _saveRules, child: const Text('Save rules'))),
        const Divider(height: 28),
        for (final (key, label) in const [
          ('birthday', 'Birthday bonus points'), ('wellness', 'Wellness programme points'), ('refill', 'Refill reminder bonus'),
        ])
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            subtitle: key == 'refill'
                ? const Text('$refillBonusPoints extra points when a customer buys again after a WhatsApp reminder.',
                    style: TextStyles.small)
                : null,
            value: rules.flag(key),
            onChanged: (_) => _call('loyalty.toggleRule', {'key': key}),
          ),
      ]),
    );
    final selected = offers.where((o) => o.str('id') == _selected).firstOrNull;
    final offersPanel = Panel(
      title: 'Offers',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        SimpleTable(
          shrinkWrap: true,
          columns: const [Col('Offer'), Col.right('Discount', 100), Col('Valid until', 110), Col('Status', 90)],
          rows: [
            for (final o in offers)
              Cells(o.str('id'), [o.str('name'), offerValue(o), o.str('end'), offerState(o)],
                  muted: offerState(o) != 'Active'),
          ],
          selected: _selected,
          empty: 'No offers yet.',
          onSelect: (id) => setState(() => _selected = id),
          compact: (row) => ListTile(
            selected: row.id == _selected,
            title: Text(row.cells[0], style: TextStyle(color: row.muted ? Palette.muted : Palette.ink)),
            subtitle: Text('until ${row.cells[2]} · ${row.cells[3]}'),
            trailing: Text(row.cells[1]),
          ),
        ),
        gap(context, 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(
            onPressed: selected == null ? null : () => _call('loyalty.toggleOffer', {'offerId': selected.str('id')}),
            child: Text(selected != null && selected.flag('enabled') ? 'Turn off' : 'Turn on'),
          ),
          OutlinedButton(onPressed: selected == null ? null : () => _delete(offers), child: const Text('Delete')),
        ]),
      ]),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(builder: (context, box) {
        final perRow = box.maxWidth >= 560 ? 3 : 1;
        final width = (box.maxWidth - 12 * (perRow - 1)) / perRow;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final (caption, value) in tiles)
            SizedBox(width: width, child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(caption, style: TextStyles.muted), gap(context, 6), Text(value, style: TextStyles.stat)],
            )))),
        ]);
      }),
      gap(context, 14),
      if (wide)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 2, child: rulesPanel),
          const SizedBox(width: 12),
          Expanded(flex: 3, child: offersPanel),
        ])
      else ...[rulesPanel, gap(context, 12), offersPanel],
    ]);
  }
}
