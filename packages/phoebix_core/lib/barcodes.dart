/// Barcodes: what scanners type (EAN/UPC, Code-128, GS1 DataMatrix with batch and expiry) and the shop's own
/// EAN-13 codes for products without one.
library;

import 'errors.dart';
import 'json.dart';
import 'text.dart';

const gs1GroupSeparator = '\x1d';
const maxBarcode = 48;

/// GS1 Application Identifiers seen on medicine packs: fixed length, and variable length (up to a maximum).
const _gs1Fixed = {'00': 18, '01': 14, '02': 14, '11': 6, '13': 6, '15': 6, '16': 6, '17': 6};
const _gs1Variable = {'10': 20, '21': 20, '22': 20, '30': 8, '240': 30, '241': 30};

bool _isDigits(String text) => text.isNotEmpty && RegExp(r'^\d+$').hasMatch(text);

/// Canonical form for storing and matching: numeric EAN-8/UPC-A/EAN-13/GTIN-14 become 14-digit GTINs.
String normalizeBarcode(String? code) {
  final text = (code ?? '').replaceAll(whitespace, '').replaceAll(gs1GroupSeparator, '');
  if (_isDigits(text) && const {8, 12, 13, 14}.contains(text.length)) return text.padLeft(14, '0');
  if (charCount(text) > maxBarcode) throw const RuleError('Barcode must be $maxBarcode characters or fewer.');
  return text.toUpperCase();
}

/// How a stored code is shown: an EAN-13 (stored as a 14-digit GTIN with a leading 0) as the 13 digits printed
/// on the pack. Matching still uses the stored form.
String displayBarcode(String code) =>
    code.length == 14 && code.startsWith('0') && _isDigits(code) ? code.substring(1) : code;

/// GS1 dates are YYMMDD; day 00 means the last day of that month. '' if it is not a date.
String _gs1Date(String yymmdd) {
  if (yymmdd.length < 6 || !_isDigits(yymmdd.substring(0, 6))) return '';
  final year = 2000 + int.parse(yymmdd.substring(0, 2));
  final month = int.parse(yymmdd.substring(2, 4));
  var day = int.parse(yymmdd.substring(4, 6));
  if (month < 1 || month > 12) return '';
  if (day == 0) day = daysInMonth(year, month);
  if (day > daysInMonth(year, month)) return '';
  return isoDate(DateTime.utc(year, month, day));
}

/// Element string ('01…17…10…' with GS separators) or the printed '(01)…(17)…' form -> {AI: value}.
Map<String, String> _parseGs1(String text) {
  final fields = <String, String>{};
  if (text.startsWith('(')) {
    for (final m in RegExp(r'\((\d{2,4})\)([^(]*)').allMatches(text)) {
      fields[m.group(1)!] = m.group(2)!.trim();
    }
    return fields;
  }
  var i = 0;
  while (i < text.length) {
    if (text[i] == gs1GroupSeparator) {
      i += 1;
      continue;
    }
    String? ai;
    for (final size in const [3, 2]) {
      final candidate = text.substring(i, i + size > text.length ? text.length : i + size);
      if (_gs1Fixed.containsKey(candidate) || _gs1Variable.containsKey(candidate)) {
        ai = candidate;
        break;
      }
    }
    if (ai == null) break;
    i += ai.length;
    final fixed = _gs1Fixed[ai];
    if (fixed != null) {
      final end = i + fixed > text.length ? text.length : i + fixed;
      fields[ai] = text.substring(i, end);
      i += fixed;
    } else {
      var end = text.indexOf(gs1GroupSeparator, i);
      if (end < 0) end = text.length;
      final stop = end < i + _gs1Variable[ai]! ? end : i + _gs1Variable[ai]!;
      fields[ai] = text.substring(i, stop > text.length ? text.length : stop);
      i = stop;
    }
  }
  return fields;
}

class ScanResult {
  const ScanResult({this.code = '', this.batch = '', this.expiry = '', this.raw = ''});

  /// Normalised product code (14-digit GTIN for EAN/UPC), batch and expiry (GS1 2D codes only).
  final String code;
  final String batch;
  final String expiry;
  final String raw;

  Json toJson() => {'code': code, 'batch': batch, 'expiry': expiry, 'raw': raw};
}

/// What a barcode scanner typed. Handles plain EAN/UPC/Code-128, GS1 DataMatrix/GS1-128 element strings (with
/// or without the ]d2 / ]C1 symbology prefix) and the bracketed text printed under the code.
ScanResult parseScan(String? raw) {
  var text = (raw ?? '').replaceAll(RegExp(r'^[\s\x1c-\x1f\x85]+|[\s\x1c-\x1f\x85]+$'), '')
      .replaceAll('\r', '').replaceAll('\n', '');
  if (RegExp(r'^\][A-Za-z]\d').hasMatch(text)) text = text.substring(3);
  if (text.isEmpty) return ScanResult(raw: text);
  final isGs1 = text.startsWith('(01)') || text.startsWith('(02)') ||
      (text.length >= 16 && const {'01', '02'}.contains(text.substring(0, 2)) && _isDigits(text.substring(2, 16)));
  if (isGs1) {
    final fields = _parseGs1(text);
    final gtin = (fields['01'] ?? '').isNotEmpty ? fields['01']! : (fields['02'] ?? '');
    if (gtin.length == 14 && _isDigits(gtin)) {
      final expiry = fields['17'] ?? '';
      return ScanResult(code: gtin, batch: cleanText(fields['10'] ?? '', 'Batch', 40),
          expiry: expiry.isEmpty ? '' : _gs1Date(expiry), raw: text);
    }
  }
  return ScanResult(code: normalizeBarcode(text), raw: text);
}

// ---- in-store EAN-13 codes (prefix 2 is reserved by GS1 for internal use) ----

String ean13Check(String first12) {
  var total = 0;
  for (var i = 0; i < first12.length; i++) {
    total += int.parse(first12[i]) * (i.isOdd ? 3 : 1);
  }
  return '${(10 - total % 10) % 10}';
}

/// The n-th in-store code: '2' + an 11-digit counter + check digit.
String internalEan13(int n) {
  final body = '2${n.toString().padLeft(11, '0')}';
  return body + ean13Check(body);
}

const _l = ['0001101', '0011001', '0010011', '0111101', '0100011', '0110001', '0101111', '0111011', '0110111',
    '0001011'];
const _parity = ['LLLLLL', 'LLGLGG', 'LLGGLG', 'LLGGGL', 'LGLLGG', 'LGGLLG', 'LGGGLL', 'LGLGLG', 'LGLGGL',
    'LGGLGL'];

String _invert(String bits) => bits.split('').map((b) => b == '0' ? '1' : '0').join();
String _g(int digit) => _invert(_l[digit]).split('').reversed.join();
String _r(int digit) => _invert(_l[digit]);

/// 95 bars ('0'/'1') for a 13-digit EAN; the 14-digit GTIN form with a leading 0 is accepted.
String ean13Modules(String code) {
  final c = code.length == 14 && code.startsWith('0') ? code.substring(1) : code;
  if (!(c.length == 13 && _isDigits(c)) || ean13Check(c.substring(0, 12)) != c[12]) {
    throw const RuleError('Not a valid EAN-13 code.');
  }
  final parity = _parity[int.parse(c[0])];
  final left = StringBuffer();
  for (var i = 0; i < 6; i++) {
    final digit = int.parse(c[i + 1]);
    left.write(parity[i] == 'L' ? _l[digit] : _g(digit));
  }
  final right = [for (var i = 7; i < 13; i++) _r(int.parse(c[i]))].join();
  return '101${left}01010${right}101';
}
