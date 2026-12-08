/// Dialogs the shell opens from anywhere: global search, the list of shortcuts, starting and ending a shift.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/text.dart';
import 'invoice.dart';
import 'state.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'widgets.dart';

const shortcutGroups = [
  ('Anywhere', [
    ('F1', 'New sale (opens another bill tab if already on New Sale)'), ('F2', 'New purchase bill'),
    ('Ctrl+F1', 'Sales report'), ('Ctrl+F2', 'Purchase report'), ('Ctrl+Space', 'Global search · calculator'),
    ('Ctrl+L', 'This list of shortcuts'),
  ]),
  ('New Sale', [
    ('Ctrl+S', 'Save bill'), ('Ctrl+P', 'Save and print bill'), ('Ctrl+T', 'New bill tab'), ('Ctrl+W', 'Close bill tab'),
    ('Ctrl+Tab', 'Next bill tab'), ('Alt+S', 'Substitutes of selected medicine'), ('Ctrl+I', 'Medicine info'),
    ('Alt+E', 'Attach prescription'), ('Alt+F', 'Hide / show bill summary'), ('Alt+C', 'Focus customer'),
    ('Alt+D', 'Focus doctor'), ('F3', 'Focus search / scan box'),
  ]),
  ('Purchases', [('Ctrl+S', 'Save purchase bill'), ('Ctrl+O', 'Import distributor bill (Excel or CSV)'), ('Ctrl+Enter', 'Add line')]),
];

Future<void> showShortcuts(BuildContext context) => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keyboard shortcuts'),
        scrollable: true,
        content: SizedBox(
          width: 460,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (group, keys) in shortcutGroups) ...[
              Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text(group, style: TextStyles.h2)),
              for (final (key, text) in keys)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    SizedBox(width: 110, child: Text(key, style: const TextStyle(fontFamily: 'Consolas'))),
                    Expanded(child: Text(text, style: TextStyles.muted)),
                  ]),
                ),
            ],
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );

// ---- global search ---------------------------------------------------------------------------------------

Future<void> showGlobalSearch(BuildContext context) async {
  final result = await showDialog<Json>(context: context, builder: (_) => const _SearchDialog());
  if (result != null && context.mounted) await openSearchResult(context, result);
}

/// What choosing a search result does.
Future<void> openSearchResult(BuildContext context, Json result) async {
  final state = AppScope.of(context, listen: false);
  final id = result.str('id');
  switch (result.str('kind')) {
    case 'menu':
      state.open(id);
    case 'calc':
      await Clipboard.setData(ClipboardData(text: id));
      if (context.mounted) toast(context, '${result.str('title')} — copied to the clipboard.');
    case 'product':
      state.open(state.page == 'pos' ? 'pos' : 'inventory', action: 'product', value: id);
    case 'customer':
      state.open('customers', action: 'select', value: id);
    case 'doctor':
      state.open('customers', action: 'tab', value: 'doctors');
    case 'distributor':
      state.open('purchases', action: 'tab', value: 'distributors');
    case 'manufacturer':
      state.open('inventory', action: 'search', value: id);
    case 'sale':
      await showInvoice(context, id);
    case 'purchase':
      state.open('purchases', action: 'purchase', value: id);
  }
}

class _SearchDialog extends StatefulWidget {
  const _SearchDialog();

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  final _query = TextEditingController();
  var _results = <Json>[];
  var _selected = 0;
  var _asked = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _update(String text) async {
    final state = AppScope.of(context, listen: false);
    final ask = ++_asked;
    final query = text.trim().toLowerCase();
    final menus = [
      for (final p in pages)
        if (query.isNotEmpty && p.label.toLowerCase().contains(query) && (!p.adminOnly || state.isAdmin))
          <String, Object?>{'kind': 'menu', 'id': p.key, 'title': p.label, 'detail': 'Menu'},
    ];
    List<Json> found;
    try {
      found = await state.api.records('search.search', {'query': text});
    } on ApiError {
      found = const [];
    }
    if (!mounted || ask != _asked) return;
    setState(() {
      _results = [...menus, ...found];
      _selected = 0;
    });
  }

  void _move(int step) {
    if (_results.isEmpty) return;
    setState(() => _selected = (_selected + step).clamp(0, _results.length - 1));
  }

  void _open([int? index]) {
    final at = index ?? _selected;
    if (at < _results.length) Navigator.pop(context, _results[at]);
  }

  @override
  Widget build(BuildContext context) => Dialog(
        alignment: const Alignment(0, -0.6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 520),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
                  const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
                },
                child: TextField(
                  controller: _query,
                  autofocus: true,
                  style: const TextStyle(fontSize: 16),
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search Phoebix'),
                  onChanged: _update,
                  onSubmitted: (_) => _open(),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('Medicines, compositions, customers, doctors, distributors, manufacturers, bills, menus '
                    '— or type a sum like 120*3+45', style: TextStyles.small),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  itemBuilder: (context, i) {
                    final r = _results[i];
                    return ListTile(
                      dense: true,
                      selected: i == _selected,
                      selectedTileColor: Palette.greenLight,
                      title: Text(r.str('title'),
                          style: TextStyle(color: r.str('kind') == 'calc' ? Palette.green : Palette.ink)),
                      subtitle: r.str('detail').isEmpty ? null : Text(r.str('detail')),
                      onTap: () => _open(i),
                    );
                  },
                ),
              ),
            ]),
          ),
        ),
      );
}

// ---- shifts ------------------------------------------------------------------------------------------------

Future<void> startShift(BuildContext context) async {
  final state = AppScope.of(context, listen: false);
  final done = await showForm(context,
      title: 'Start shift',
      note: 'Count the cash in the drawer before you start billing.',
      fields: const [FieldSpec('amount', 'Cash in drawer now (₹)', initial: '0')],
      submitText: 'Start',
      onSubmit: (v) => state.api.call('shifts.open', {'openingCash': v['amount']}));
  if (done == null || !context.mounted) return;
  await state.reloadShift();
  if (context.mounted) toast(context, 'Shift started. Bills you make are tracked against it.');
}

Future<void> endShift(BuildContext context) async {
  final state = AppScope.of(context, listen: false);
  final figures = await guard(context, () => state.api.record('shifts.summary'));
  if (figures == null || !context.mounted) return;
  final byMode = figures.obj('byMode').entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  final modes = byMode.isEmpty ? 'no sales' : byMode.map((e) => '${e.key} ${inr(e.value! as int)}').join(', ');
  Json? closed;
  await showForm(context,
      title: 'End shift',
      note: '${counted(figures.integer('bills'), 'bill')} ($modes). Opening cash ${inr(figures.obj('shift').money('openingCash'))}, '
          'cash refunds ${inr(figures.money('cashRefunds'))}, dues collected in cash ${inr(figures.money('collected'))}, '
          'cash paid to distributors ${inr(figures.money('paidOut'))}.\n'
          'Expected in drawer: ${inr(figures.money('expectedCash'))}',
      fields: const [FieldSpec('amount', 'Cash counted in drawer (₹)'), FieldSpec('note', 'Note')],
      submitText: 'End shift',
      onSubmit: (v) async => closed = await state.api.record('shifts.close', {'countedCash': v['amount'], 'note': v['note']}));
  final result = closed;
  if (result == null || !context.mounted) return;
  await state.reloadShift();
  final diff = result.money('difference');
  final verdict = diff == 0 ? 'Cash matches.' : 'Cash is ${diff > 0 ? 'over' : 'short'} by ${inr(diff.abs())}.';
  if (!context.mounted) return;
  await showMessage(context, 'Shift closed',
      '${counted(result.integer('bills'), 'bill')} · ${inr(result.money('sales'))}\n'
      'Expected cash ${inr(result.money('expectedCash'))} · counted ${inr(result.obj('shift').money('closingCash'))}\n\n$verdict');
}
