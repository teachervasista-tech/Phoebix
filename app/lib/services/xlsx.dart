/// Reading the first worksheet of an Excel .xlsx file as rows of text, for importing a distributor's bill.
///
/// The Python app used openpyxl. Only what a bill needs is read: shared and inline text, numbers, and cells
/// formatted as dates (given as YYYY-MM-DD, which the expiry rules accept).
library;

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import 'core.dart';

/// Unpacked parts above this size are refused (a bill is small; a crafted zip could be huge).
const _maxPart = 40 * 1024 * 1024;

/// The first worksheet's rows; empty cells are ''.
List<List<String>> readXlsx(List<int> bytes) {
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
  } on Object {
    throw const ServiceError('This Excel file could not be opened. Save it again in Excel, or as CSV.');
  }
  XmlDocument? part(String name) {
    final file = zip.findFile(name);
    if (file == null) return null;
    if (file.size > _maxPart) throw const ServiceError('This Excel file is too large to be a bill.');
    final data = file.readBytes();
    if (data == null) return null;
    try {
      final text = utf8.decode(data, allowMalformed: true);
      return XmlDocument.parse(text.startsWith('﻿') ? text.substring(1) : text);
    } on XmlException {
      throw const ServiceError('This Excel file is damaged. Save it again in Excel, or as CSV.');
    }
  }

  final workbook = part('xl/workbook.xml');
  if (workbook == null) throw const ServiceError('This is not an Excel .xlsx file. Save the bill as .xlsx or CSV.');
  final sheetPath = _firstSheetPath(workbook, part('xl/_rels/workbook.xml.rels'));
  final sheet = part(sheetPath);
  if (sheet == null) throw const ServiceError('The Excel file has no worksheet.');
  final shared = _sharedStrings(part('xl/sharedStrings.xml'));
  final dateStyles = _dateStyles(part('xl/styles.xml'));
  final date1904 = workbook.findAllElements('workbookPr').any((e) => e.getAttribute('date1904') == '1' ||
      e.getAttribute('date1904') == 'true');

  final rows = <List<String>>[];
  for (final row in sheet.findAllElements('row')) {
    final rowIndex = int.tryParse(row.getAttribute('r') ?? '') ?? rows.length + 1;
    while (rows.length < rowIndex - 1) {
      rows.add([]);
    }
    final cells = <String>[];
    for (final cell in row.findElements('c')) {
      final column = _column(cell.getAttribute('r')) ?? cells.length;
      while (cells.length < column) {
        cells.add('');
      }
      cells.add(_value(cell, shared, dateStyles, date1904));
    }
    rows.add(cells);
  }
  return rows;
}

String _firstSheetPath(XmlDocument workbook, XmlDocument? rels) {
  final first = workbook.findAllElements('sheet').firstOrNull;
  final id = first?.attributes.where((a) => a.name.local == 'id').firstOrNull?.value;
  if (id != null && rels != null) {
    final target = rels.findAllElements('Relationship').where((r) => r.getAttribute('Id') == id).firstOrNull
        ?.getAttribute('Target');
    if (target != null) return target.startsWith('/') ? target.substring(1) : 'xl/$target';
  }
  return 'xl/worksheets/sheet1.xml';
}

List<String> _sharedStrings(XmlDocument? doc) => doc == null
    ? const []
    : [for (final si in doc.findAllElements('si')) si.findAllElements('t').map((t) => t.innerText).join()];

/// Which cell styles (by index) show a date.
Set<int> _dateStyles(XmlDocument? styles) {
  if (styles == null) return const {};
  final custom = {
    for (final f in styles.findAllElements('numFmt'))
      int.tryParse(f.getAttribute('numFmtId') ?? '') ?? -1: f.getAttribute('formatCode') ?? '',
  };
  bool isDate(int id) {
    if ((id >= 14 && id <= 22) || (id >= 27 && id <= 36) || (id >= 45 && id <= 47) || (id >= 50 && id <= 58)) return true;
    final code = custom[id];
    if (code == null) return false;
    // Ignore quoted text, colours and other [..] parts, then look for day, month or year letters.
    final bare = code.replaceAll(RegExp(r'"[^"]*"|\[[^\]]*\]|\\.'), '').toLowerCase();
    return RegExp('[dmy]').hasMatch(bare) && !bare.contains('general');
  }

  final xfs = styles.findAllElements('cellXfs').firstOrNull?.findElements('xf').toList() ?? const [];
  return {
    for (final (i, xf) in xfs.indexed)
      if (isDate(int.tryParse(xf.getAttribute('numFmtId') ?? '') ?? 0)) i,
  };
}

/// 'C12' → 2 (columns from 0).
int? _column(String? ref) {
  final letters = RegExp('^[A-Z]+').firstMatch(ref ?? '')?.group(0);
  if (letters == null) return null;
  var n = 0;
  for (final unit in letters.codeUnits) {
    n = n * 26 + unit - 64;
  }
  return n - 1;
}

String _number(String raw) {
  final value = double.tryParse(raw);
  if (value == null) return raw;
  if (value == value.roundToDouble() && value.abs() < 1e15) return value.toInt().toString();
  return raw;
}

String _date(String raw, bool date1904) {
  final serial = double.tryParse(raw);
  if (serial == null) return raw;
  final base = date1904 ? DateTime.utc(1904) : DateTime.utc(1899, 12, 30);
  final day = base.add(Duration(days: serial.floor()));
  String two(int n) => n.toString().padLeft(2, '0');
  return '${day.year}-${two(day.month)}-${two(day.day)}';
}

String _value(XmlElement cell, List<String> shared, Set<int> dateStyles, bool date1904) {
  final type = cell.getAttribute('t') ?? 'n';
  final v = cell.getElement('v')?.innerText ?? '';
  switch (type) {
    case 's':
      final index = int.tryParse(v);
      return index != null && index >= 0 && index < shared.length ? shared[index] : '';
    case 'inlineStr':
      return cell.findAllElements('t').map((t) => t.innerText).join();
    case 'str' || 'e':
      return v;
    case 'b':
      return v == '1' ? 'TRUE' : 'FALSE';
    default:
      if (v.isEmpty) return '';
      final style = int.tryParse(cell.getAttribute('s') ?? '');
      return style != null && dateStyles.contains(style) ? _date(v, date1904) : _number(v);
  }
}
