/// Stock across branches: each product with its stock at every branch, matched by barcode (else by name) until
/// there is a central product list. Search, and show only low or expiring stock.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/rules.dart' show formatStock;
import 'package:phoebix_core/text.dart';
import 'package:phoebix_ui_kit/tables.dart';
import 'package:phoebix_ui_kit/theme.dart';
import 'package:phoebix_ui_kit/widgets.dart';

import '../state.dart';
import 'common.dart';
import 'words.dart';

class StockPage extends StatefulWidget {
  const StockPage({super.key});

  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> {
  final _search = TextEditingController();
  var _query = '';
  var _filter = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = OwnerScope.of(context, listen: false);
    final controls = Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      SizedBox(
        width: 280,
        child: TextField(
          controller: _search,
          decoration: InputDecoration(labelText: context.l.searchNameBrandBarcode, prefixIcon: Icon(Icons.search)),
          textInputAction: TextInputAction.search,
          onSubmitted: (text) => setState(() => _query = text.trim()),
        ),
      ),
      for (final (value, label) in [('', context.l.all), ('low', context.l.lowStock), ('expiring', context.l.expiringSoon)])
        ChoiceChip(label: Text(label), selected: _filter == value, onSelected: (_) => setState(() => _filter = value)),
    ]);
    return PageFrame(
      title: context.l.stockAcrossBranches,
      subtitle: context.l.asEachBranchLastSentIt2,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        controls,
        gap(context, 12),
        Expanded(
          child: Loader(
            reloadKey: (_query, _filter),
            load: () => state.api.stock(search: _query, filter: _filter, day: today()),
            builder: (context, data, reload) => _Table(data),
          ),
        ),
      ]),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table(this.data);

  final Json data;

  @override
  Widget build(BuildContext context) {
    final branches = data.objects('branches');
    final products = data.objects('products');
    String at(Json product, Json branch) {
      final s = product.obj('branches').obj(branch.str('id'));
      if (s.isEmpty) return '—';
      final text = formatStock(s.integer('stock'), product.integer('unitsPerPack', 1));
      return s.flag('low') ? '$text ↓' : s.flag('expiring') ? '$text ⌛' : text;
    }

    final rows = [
      for (final p in products)
        Cells(p.str('name'), [
          p.str('name'),
          for (final b in branches) at(p, b),
          formatStock(p.integer('total'), p.integer('unitsPerPack', 1)),
        ], warn: p.obj('branches').values.any((s) => s is Map && (s['low'] == true || s['expiring'] == true))),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(
        child: Panel(
          padding: EdgeInsets.zero,
          child: SimpleTable(
            columns: [Col(context.l.product), for (final b in branches) Col.right(b.str('name'), 110),
                Col.right(context.l.total, 110)],
            rows: rows,
            empty: context.l.noProductsMatch,
            compact: (row) => ListTile(
              title: Text(row.cells.first, style: row.warn ? const TextStyle(color: Palette.coral) : null),
              subtitle: Text([for (final (i, b) in branches.indexed) '${b.str('name')}: ${row.cells[i + 1]}'].join(' · ')),
              trailing: Text(row.cells.last, style: TextStyles.h2),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          [
            context.l.lowStockExpiringSoon,
            if (data.flag('more')) context.l.onlyTheFirstAreShownSearch(products.length),
          ].join('   · '),
          style: TextStyles.small,
        ),
      ),
    ]);
  }
}
