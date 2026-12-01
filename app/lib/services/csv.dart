/// CSV in and out: distributors' bills come in as CSV exports, reports go out as CSV.
library;

import 'dart:convert';

/// Text of a CSV file in whatever encoding a distributor's software used: UTF-8 (with or without a BOM), or
/// the Windows code page those programs often write, read as Latin-1.
String decodeText(List<int> bytes) {
  var data = bytes;
  if (data.length >= 3 && data[0] == 0xEF && data[1] == 0xBB && data[2] == 0xBF) data = data.sublist(3);
  try {
    return utf8.decode(data);
  } on FormatException {
    return latin1.decode(data);
  }
}

/// The delimiter a CSV file uses: whichever of , ; tab | splits the first lines most consistently.
String sniffDelimiter(String text) {
  final lines = const LineSplitter().convert(text.length > 4096 ? text.substring(0, 4096) : text)
      .where((l) => l.trim().isNotEmpty)
      .take(10)
      .toList();
  var best = ',';
  var bestScore = 0;
  for (final candidate in const [',', ';', '\t', '|']) {
    final counts = lines.map((l) => _split(l, candidate).length - 1).toList();
    if (counts.isEmpty || counts.first == 0) continue;
    final consistent = counts.where((c) => c == counts.first).length;
    final score = consistent * 100 + counts.first;
    if (score > bestScore) {
      best = candidate;
      bestScore = score;
    }
  }
  return best;
}

List<String> _split(String line, String delimiter) => parseCsv(line, delimiter: delimiter).firstOrNull ?? const [''];

/// Rows of a CSV text (quotes, doubled quotes and line breaks inside quotes are handled).
List<List<String>> parseCsv(String text, {String? delimiter}) {
  final sep = delimiter ?? sniffDelimiter(text);
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  var i = 0;
  void endCell() {
    row.add(cell.toString());
    cell.clear();
  }

  void endRow() {
    endCell();
    rows.add(row);
    row = <String>[];
  }

  while (i < text.length) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        cell.write(c);
      }
    } else if (c == '"' && cell.isEmpty) {
      quoted = true;
    } else if (c == sep) {
      endCell();
    } else if (c == '\r' || c == '\n') {
      if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      endRow();
    } else {
      cell.write(c);
    }
    i++;
  }
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

String _quote(Object? value) {
  final text = value == null ? '' : '$value';
  return RegExp(r'[",\r\n]').hasMatch(text) ? '"${text.replaceAll('"', '""')}"' : text;
}

/// CSV text for [rows], with Windows line endings so Excel opens it cleanly.
String toCsv(List<List<Object?>> rows) => '${rows.map((r) => r.map(_quote).join(',')).join('\r\n')}\r\n';
