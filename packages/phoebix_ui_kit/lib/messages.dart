/// Error messages in the chosen language. The services, rules and head office make them in English; a screen in
/// Telugu looks each line up in a table of Telugu messages keyed by the English, where {0}, {1}… stand for the
/// parts that change (a name, a number). A line not in the table stays English.
library;

import 'package:flutter/widgets.dart';

import 'l10n/errors_te.dart';

export 'l10n/errors_te.dart' show sharedErrorsTe;

/// [message] in the language of [context]'s screens: in Telugu from [ownTe] (the app's own messages) or
/// [sharedErrorsTe], line by line; as it is otherwise.
String shownMessage(BuildContext context, String message, Map<String, String> ownTe) =>
    Localizations.localeOf(context).languageCode == 'te' ? messageInTelugu(message, ownTe) : message;

/// [message] in Telugu, line by line, from [ownTe] and [sharedErrorsTe].
String messageInTelugu(String message, Map<String, String> ownTe) =>
    message.split('\n').map((line) => _telugu(line, _tableFor(ownTe))).join('\n');

String _telugu(String line, _Table table) {
  final whole = table.whole[line];
  if (whole != null) return whole;
  for (final (pattern, te) in table.patterns) {
    final m = pattern.firstMatch(line);
    if (m == null) continue;
    // the parts that change are put in Telugu too when they are messages ('Something went wrong: …')
    return te.replaceAllMapped(_hole, (h) {
      final i = int.parse(h[0]!.substring(1, h[0]!.length - 1));
      return i < m.groupCount ? _telugu(m[i + 1]!, table) : h[0]!;
    });
  }
  return line;
}

final _hole = RegExp(r'\{\d+\}');

/// An app's table joined with the shared one, its messages with changing parts as patterns: the most fixed words
/// first, so '{0}: GST must be a number.' is tried before '{0} must be a number.'.
class _Table {
  _Table(Map<String, String> own) : whole = {...sharedErrorsTe, ...own} {
    final holed = whole.entries.where((e) => e.key.contains(_hole)).toList()
      ..sort((a, b) => b.key.replaceAll(_hole, '').length.compareTo(a.key.replaceAll(_hole, '').length));
    patterns = [
      for (final e in holed)
        (RegExp('^${e.key.split(_hole).map(RegExp.escape).join('(.+?)')}\$', dotAll: true), e.value),
    ];
  }

  final Map<String, String> whole;
  late final List<(RegExp, String)> patterns;
}

final _tables = Expando<_Table>();

_Table _tableFor(Map<String, String> own) => _tables[own] ??= _Table(own);
