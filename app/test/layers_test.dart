// Layer rules, as tests/test_layers.py enforces them for the Python app:
//   domain   pure Dart business rules: no I/O, no Flutter, no other layer
//   data     database only
//   services use cases over domain + data; no Flutter, so the PC hub and tests run them headless
//   api      the interface the UI talks to (local services or the remote PC)
//   hub      PC-side server over services; no Flutter
//   print    invoices and labels as PDF from plain records; no Flutter, so tests check the bytes
//   ui       talks to api (and may use pure domain helpers such as money formatting)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const forbidden = <String, List<String>>{
  'domain': ['package:flutter', 'dart:io', 'data', 'services', 'api', 'hub', 'platform', 'print', 'ui',
             'package:drift', 'package:sqlite3'],
  'data': ['package:flutter', 'services', 'api', 'hub', 'print', 'ui'],
  'services': ['package:flutter', 'api', 'hub', 'ui'],
  'api': ['ui', 'hub'],
  'hub': ['package:flutter', 'ui'],
  'print': ['package:flutter', 'data', 'services', 'api', 'hub', 'ui', 'package:printing'],
  'ui': ['data', 'services', 'hub', 'package:drift', 'package:sqlite3'],
};

final _import = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);

/// The layer (top folder under lib/) or package an import points at.
String target(String fromFile, String uri) {
  if (uri.startsWith('package:phoebix/')) return uri.substring('package:phoebix/'.length).split('/').first;
  if (uri.startsWith('package:') || uri.startsWith('dart:')) return uri;
  final resolved = p.normalize(p.join(p.dirname(fromFile), uri));
  return p.split(p.relative(resolved, from: 'lib')).first;
}

void main() {
  test('layers only import what they may', () {
    final problems = <String>[];
    for (final entry in forbidden.entries) {
      final dir = Directory(p.join('lib', entry.key));
      if (!dir.existsSync()) continue;
      for (final file in dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        for (final match in _import.allMatches(file.readAsStringSync())) {
          final to = target(file.path, match.group(1)!);
          final bad = entry.value.any((banned) => to == banned || to.startsWith('$banned/') ||
              (banned.contains(':') && to.startsWith(banned)));
          if (bad) problems.add('${file.path} (${entry.key}) must not import ${match.group(1)}');
        }
      }
    }
    expect(problems, isEmpty);
  });
}
