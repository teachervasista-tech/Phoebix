/// Small input helpers shared by the rules: cleaning typed text, reading numbers and dates the way the
/// forms send them (numbers or text).
library;

import 'errors.dart';
import 'exact.dart';

/// Whitespace as people type it, including the ASCII separator characters scanners may send.
final whitespace = RegExp(r'[\s\x1c-\x1f\x85]+');

/// A count with its noun: '1 bill', '3 bills'; [many] for other plurals ('1 batch', '2 batches').
String counted(int n, String one, [String? many]) => '$n ${n == 1 ? one : many ?? '${one}s'}';

/// Words of a text, split on any whitespace, with empty parts dropped.
List<String> words(String text) => text.split(whitespace).where((w) => w.isNotEmpty).toList();

/// Length in characters as people count them (a Hindi or emoji character counts once).
int charCount(String text) => text.runes.length;

/// Trimmed text with inner runs of whitespace made single, or '' when missing. Text over [limit]
/// characters, or a value that is not text, is refused with a message naming [label].
String cleanText(Object? value, String label, int limit) {
  if (value == null) return '';
  if (value is! String) throw RuleError('$label must be text.');
  final text = words(value).join(' ');
  if (charCount(text) > limit) throw RuleError('$label must be $limit characters or fewer.');
  return text;
}

String digitsOf(String? value) => (value ?? '').replaceAll(RegExp(r'\D'), '');

/// A whole number from a form value: ints, whole-number text (spaces and _ allowed), or a decimal number
/// cut down to its whole part (12.9 -> 12). Anything else throws FormatException.
int wholeNumber(Object? value) {
  if (value is bool) return value ? 1 : 0;
  if (value is int) return value;
  if (value is double) {
    if (!value.isFinite) throw const FormatException('Not a whole number');
    return value.truncate();
  }
  if (value is String) {
    final text = value.trim().replaceAll('_', '');
    if (RegExp(r'^[+-]?\d+$').hasMatch(text)) return int.parse(text);
  }
  throw const FormatException('Not a whole number');
}

/// A decimal number from a form value (number or numeric text). Throws FormatException otherwise.
Exact decimalNumber(Object? value) {
  if (value is bool) return Exact.integer(value ? 1 : 0);
  if (value is num) return Exact.of(value);
  if (value is String) return Exact.parse(value.trim().replaceAll('_', ''));
  throw const FormatException('Not a number');
}

/// Python-style truthiness for a form value.
bool isTruthy(Object? value) {
  if (value == null || value == false || value == 0 || value == '') return false;
  if (value is Iterable && value.isEmpty) return false;
  if (value is Map && value.isEmpty) return false;
  return true;
}

/// Ticked or not, for checkbox values that may arrive as text ('yes', '1', 'on').
bool truthy(Object? value) {
  if (value is String) return const {'1', 'true', 'yes', 'y', 'on'}.contains(value.trim().toLowerCase());
  return isTruthy(value);
}

// ---- dates (held as ISO text, 'YYYY-MM-DD', which also sorts correctly) ----

String isoDate(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

String today() => isoDate(DateTime.now());

/// The calendar date of an ISO date text ('2026-06-15' or '20260615'), or null if it is not a real date.
DateTime? parseIsoDate(Object? value) {
  if (value is! String) return null;
  final match = RegExp(r'^(\d{4})-?(\d{2})-?(\d{2})$').firstMatch(value);
  if (match == null || (value.length == 10) != value.contains('-')) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (year < 1 || month < 1 || month > 12 || day < 1 || day > daysInMonth(year, month)) return null;
  return DateTime.utc(year, month, day);
}

int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

String addDays(String iso, int days) => isoDate(parseIsoDate(iso)!.add(Duration(days: days)));

/// '2026-06-15' for a valid date, or the error 'Expiry must be a date in YYYY-MM-DD format.'
String validateDate(Object? value, String label) {
  final day = parseIsoDate(value);
  if (day == null) throw RuleError('$label must be a date in YYYY-MM-DD format.');
  return isoDate(day);
}
