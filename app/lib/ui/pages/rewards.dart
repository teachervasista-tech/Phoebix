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
import '../words.dart';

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
      setState(() => _rulesError = shownError(context, error.message));
      return;
    }
    if (!mounted) return;
    setState(() => _rulesError = null);
    _app.dataChanged();
    toast(context, context.l.rewardRulesSaved);
  }

  Future<void> _call(String method, Json args) async {
    final done = await guard(context, () => _app.api.call(method, args).then((_) => true));
    if (done == true) _app.dataChanged();
  }

  Future<void> _addOffer() async {
    final done = await showForm(context,
        title: context.l.newOffer,
        submitText: context.l.createOffer,
        note: context.l.aPercentageOrARupeeAmount,
        fields: [
          FieldSpec('name', context.l.offerNameRequired),
          FieldSpec('discount', context.l.discountRequired, initial: '10'),
          FieldSpec('type', context.l.typeWord, kind: FieldKind.choice, options: ['percent', 'fixed'],
              optionLabels: {'percent': context.l.percentageOff, 'fixed': context.l.fixedAmountOff}, initial: 'percent'),
          FieldSpec('end', context.l.validUntilRequired, kind: FieldKind.date, futureOnly: true),
        ],
        onSubmit: (v) => _app.api.call('loyalty.addOffer',
            {'name': v['name'], 'discount': v['discount'], 'kind': v['type'], 'end': v['end']}));
    if (done != null && mounted) {
      _app.dataChanged();
      toast(context, context.l.offerCreated(done['name'] ?? ''));
    }
  }

  Future<void> _delete(List<Json> offers) async {
    final offer = offers.where((o) => o.str('id') == _selected).firstOrNull;
    if (offer == null) return;
    if (!await confirm(context, context.l.deleteOffer, context.l.deleteBillsAlreadyMadeKeepTheir(offer.str('name')),
        action: context.l.delete)) {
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
            title: context.l.rewardsOffers,
            subtitle: context.l.pointsRedemptionLimitsAndDiscountOffers,
            scroll: true,
            actions: [PageAction(context.l.newOffer, _addOffer, primary: true)],
            child: _body(stats, rules, offers),
          );
        },
      );

  Widget _body(Json stats, Json rules, List<Json> offers) {
    final wide = isWide(context);
    final tiles = [
      (context.l.pointsEarnedThisMonth, '${stats.integer('earned')}'),
      (context.l.pointsRedeemedThisMonth, '${stats.integer('redeemed')}'),
      (context.l.customersWithAPurchase, '${stats.integer('memberVisitPercent')}%'),
    ];
    final rulesPanel = Panel(
      title: context.l.earningRedemption,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        for (final (key, label) in [
          ('earnPer', context.l.spendPerStep), ('pointsPerRupee', context.l.pointsEarnedPerStep),
          ('redeemMaxPercent', context.l.maxOfBillPayableWithPoints),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(controller: _fields[key], keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: label), onSubmitted: (_) => _saveRules()),
          ),
        Text(context.l.earningRule(rules.integer('earnPer'), rules.integer('pointsPerRupee'),
            rules.integer('redeemMaxPercent')), style: TextStyles.small),
        if (_rulesError != null) Padding(padding: const EdgeInsets.only(top: 8), child: ErrorNote(_rulesError!)),
        gap(context, 10),
        Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: _saveRules,
            child: Text(context.l.saveRules))),
        const Divider(height: 28),
        for (final (key, label) in [
          ('birthday', context.l.birthdayBonusPoints), ('wellness', context.l.wellnessProgrammePoints), ('refill',
              context.l.refillReminderBonus),
        ])
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            subtitle: key == 'refill'
                ? Text(context.l.extraPointsWhenACustomerBuys(refillBonusPoints),
                    style: TextStyles.small)
                : null,
            value: rules.flag(key),
            onChanged: (_) => _call('loyalty.toggleRule', {'key': key}),
          ),
      ]),
    );
    final selected = offers.where((o) => o.str('id') == _selected).firstOrNull;
    final offersPanel = Panel(
      title: context.l.offers,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        SimpleTable(
          shrinkWrap: true,
          columns: [Col(context.l.offer), Col.right(context.l.discount, 100), Col(context.l.validUntil, 110),
              Col(context.l.status, 90)],
          rows: [
            for (final o in offers)
              Cells(o.str('id'), [o.str('name'), offerValue(o), o.str('end'), shown(context, offerState(o))],
                  muted: offerState(o) != 'Active'),
          ],
          selected: _selected,
          empty: context.l.noOffersYet,
          onSelect: (id) => setState(() => _selected = id),
          compact: (row) => ListTile(
            selected: row.id == _selected,
            title: Text(row.cells[0], style: TextStyle(color: row.muted ? Palette.muted : Palette.ink)),
            subtitle: Text(context.l.until(row.cells[2], row.cells[3])),
            trailing: Text(row.cells[1]),
          ),
        ),
        gap(context, 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(
            onPressed: selected == null ? null : () => _call('loyalty.toggleOffer', {'offerId': selected.str('id')}),
            child: Text(selected != null && selected.flag('enabled') ? context.l.turnOff : context.l.turnOn),
          ),
          OutlinedButton(onPressed: selected == null ? null : () => _delete(offers), child: Text(context.l.delete)),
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
