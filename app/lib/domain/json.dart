/// Reading typed values out of JSON maps (database rows, hub messages, parity fixtures).
library;

import 'money.dart';

typedef Json = Map<String, Object?>;

extension JsonRead on Json {
  String str(String key, [String fallback = '']) {
    final value = this[key];
    return value == null ? fallback : '$value';
  }

  String? strOrNull(String key) {
    final value = this[key];
    return value == null ? null : '$value';
  }

  int integer(String key, [int fallback = 0]) {
    final value = this[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    if (value is bool) return value ? 1 : 0;
    return fallback;
  }

  bool flag(String key, [bool fallback = false]) {
    final value = this[key];
    if (value is bool) return value;
    if (value is num) return value != 0;
    return fallback;
  }

  /// A rupee amount stored in JSON, as paise.
  int paise(String key, [int fallback = 0]) {
    final value = this[key];
    return value == null || value == '' ? fallback : paiseFromRupees(value);
  }

  /// A percentage stored in JSON, as basis points.
  int bp(String key, [int fallback = 0]) {
    final value = this[key];
    return value == null || value == '' ? fallback : basisPoints(value);
  }

  Json obj(String key) {
    final value = this[key];
    return value is Map ? value.cast<String, Object?>() : <String, Object?>{};
  }

  List<Json> objects(String key) {
    final value = this[key];
    if (value is! List) return const [];
    return [for (final item in value) if (item is Map) item.cast<String, Object?>()];
  }
}

/// A percentage from basis points, for JSON and display (1250 -> 12.5).
double percent(int basisPoints) => basisPoints / 100;
