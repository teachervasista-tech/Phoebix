/// A plain data table for lists of records (bills, distributors, payments), a date-range bar, and a row of
/// figures.
library;

import 'package:flutter/material.dart';
import 'package:phoebix_core/text.dart';

import 'theme.dart';
import 'words.dart';
import 'widgets.dart';

/// A column: heading, fixed width (0 takes the remaining room), and alignment.
class Col {
  const Col(this.heading, [this.width = 0, this.align = TextAlign.left]);

  const Col.right(this.heading, this.width) : align = TextAlign.right;

  final String heading;
  final double width;
  final TextAlign align;
}

/// One row of cells; [warn] colours it coral and [muted] grey (a cancelled bill).
class Cells {
  const Cells(this.id, this.cells, {this.warn = false, this.muted = false});

  final String id;
  final List<String> cells;
  final bool warn;
  final bool muted;
}

/// Rows built only as they scroll into view. On a phone (or when [compact] builds a tile) each row is a tile.
class SimpleTable extends StatelessWidget {
  const SimpleTable({required this.columns, required this.rows, this.selected, this.onSelect, this.onOpen,
      this.empty, this.compact, this.shrinkWrap = false, super.key});

  final List<Col> columns;
  final List<Cells> rows;
  final String? selected;
  final ValueChanged<String>? onSelect;
  final ValueChanged<String>? onOpen;
  /// Null: "Nothing to show."
  final String? empty;

  /// How a row looks on a phone; without it phones get the table too (scrolling sideways).
  final Widget Function(Cells row)? compact;

  /// Size to the rows (inside a scrolling page) instead of filling the space.
  final bool shrinkWrap;

  /// Between columns, so a right-aligned number never runs into the text of the next column.
  static const _gap = 12.0;

  double get _minWidth =>
      columns.fold(0.0, (sum, c) => sum + (c.width == 0 ? 200 : c.width)) + _gap * (columns.length - 1) + 24;

  Widget _line(List<String> cells, TextStyle style) => Row(children: [
        for (var i = 0; i < columns.length; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          if (columns[i].width == 0)
            Expanded(child: Text(i < cells.length ? cells[i] : '', style: style, overflow: TextOverflow.ellipsis))
          else
            SizedBox(width: columns[i].width, child: Text(i < cells.length ? cells[i] : '', style: style,
                textAlign: columns[i].align, overflow: TextOverflow.ellipsis)),
        ],
      ]);

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return EmptyNote(empty ?? context.kit.nothingToShow);
    if (!isWide(context) && compact != null) {
      return ListView.separated(
        shrinkWrap: shrinkWrap,
        physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
        itemCount: rows.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final tile = compact!(rows[i]);
          // A tile that handles its own taps is one focus stop already; wrapping it would add a second, blank one.
          if (tile is ListTile && tile.onTap != null) return tile;
          return InkWell(
            onTap: onOpen == null && onSelect == null ? null : () => (onOpen ?? onSelect)!(rows[i].id),
            child: tile,
          );
        },
      );
    }
    final table = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Container(
        color: const Color(0xFFF1F4F6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: _line([for (final c in columns) c.heading],
            const TextStyle(color: Palette.muted, fontWeight: FontWeight.w600, fontSize: 12)),
      ),
      Flexible(
        fit: shrinkWrap ? FlexFit.loose : FlexFit.tight,
        child: ListView.builder(
          shrinkWrap: shrinkWrap,
          physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
          itemCount: rows.length,
          itemExtent: 36,
          itemBuilder: (context, i) {
            final row = rows[i];
            final colour = row.muted ? Palette.muted : row.warn ? Palette.coral : Palette.ink;
            return Material(
              color: row.id == selected ? Palette.greenLight : (i.isEven ? Palette.card : const Color(0xFFFAFBFC)),
              child: InkWell(
                onTap: onSelect == null ? null : () => onSelect!(row.id),
                onDoubleTap: onOpen == null ? null : () => onOpen!(row.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Align(alignment: Alignment.centerLeft, child: _line(row.cells, TextStyle(color: colour))),
                ),
              ),
            );
          },
        ),
      ),
    ]);
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth >= _minWidth) return table;
      return SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: _minWidth, child: table));
    });
  }
}

/// A date range: from and to (blank for no limit), with quick choices.
class DateRange {
  const DateRange(this.start, this.end);

  DateRange.lastDays(int days) : start = addDays(today(), -days), end = today();

  const DateRange.all() : start = '', end = '';

  final String start;
  final String end;

  Map<String, Object?> get args => {'start': start.isEmpty ? null : start, 'end': end.isEmpty ? null : end};

  @override
  bool operator ==(Object other) => other is DateRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

class DateRangeBar extends StatefulWidget {
  const DateRangeBar({required this.value, required this.onChanged, this.trailing, super.key});

  final DateRange value;
  final ValueChanged<DateRange> onChanged;
  final Widget? trailing;

  @override
  State<DateRangeBar> createState() => _DateRangeBarState();
}

class _DateRangeBarState extends State<DateRangeBar> {
  late final _start = TextEditingController(text: widget.value.start);
  late final _end = TextEditingController(text: widget.value.end);

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  void _apply() => widget.onChanged(DateRange(_start.text.trim(), _end.text.trim()));

  void _quick(DateRange range) {
    _start.text = range.start;
    _end.text = range.end;
    widget.onChanged(range);
  }

  @override
  Widget build(BuildContext context) {
    final from = DateField(controller: _start, label: context.kit.from, onSubmitted: _apply, onPicked: _apply);
    final to = DateField(controller: _end, label: context.kit.to, onSubmitted: _apply, onPicked: _apply);
    final choices = [
      for (final (text, range) in [
        (context.kit.today, DateRange.lastDays(0)), (context.kit.sevenDays, DateRange.lastDays(7)),
        (context.kit.thirtyDays, DateRange.lastDays(30)), (context.kit.thisYear, DateRange.lastDays(365)),
        (context.kit.all, const DateRange.all()),
      ])
        ActionChip(label: Text(text), onPressed: () => _quick(range)),
      ?widget.trailing,
    ];
    if (isCompact(context) && !isWide(context)) {
      // A phone: the two dates side by side and the quick choices in one row that scrolls sideways, instead of
      // three wrapped lines above the list.
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Expanded(child: from), const SizedBox(width: 8), Expanded(child: to)]),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (i, choice) in choices.indexed) ...[if (i > 0) const SizedBox(width: 6), choice],
          ]),
        ),
      ]);
    }
    return Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      SizedBox(width: 170, child: from),
      SizedBox(width: 170, child: to),
      ...choices,
    ]);
  }
}

/// A row of figures (caption, value) that wraps onto more rows on narrow screens.
class StatTiles extends StatelessWidget {
  const StatTiles(this.tiles, {super.key});

  final List<(String, String)> tiles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final fit = (box.maxWidth / 220).floor().clamp(1, tiles.length);
        final width = (box.maxWidth - 12 * (fit - 1)) / fit;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final (caption, value) in tiles)
            SizedBox(
              width: width,
              child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(caption, style: TextStyles.muted, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  FittedBox(child: Text(value, style: TextStyles.stat)),
                ],
              ))),
            ),
        ]);
      });
}
