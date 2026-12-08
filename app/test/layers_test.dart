// Layer rules:
//   phoebix_core    (../packages) pure Dart business rules: no I/O, no Flutter, nothing of an app
//   phoebix_ui_kit  (../packages) shared look and widgets: no app's state, API or database
//   phoebix_sync_protocol (../packages) what a branch and the head office say: pure Dart, nothing of an app
//   phoebix_hq_server (../server) the head office: nothing of the branch app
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
  'data': ['package:flutter', 'services', 'api', 'hub', 'print', 'ui'],
  'services': ['package:flutter', 'api', 'hub', 'ui'],
  'api': ['ui', 'hub'],
  'hub': ['package:flutter', 'ui'],
  'print': ['package:flutter', 'data', 'services', 'api', 'hub', 'ui', 'package:printing'],
  'ui': ['data', 'services', 'hub', 'package:drift', 'package:sqlite3'],
};

/// What each workspace package beside the app (its folder from the repository root) must not import: the shared
/// packages are used by the branch app, the owner app and the HQ server alike; the owner app reads only the head
/// office (and runs on the web, so no dart:io).
const packageForbidden = <String, List<String>>{
  'packages/phoebix_core': ['package:flutter', 'dart:io', 'dart:ui', 'package:sqlite3', 'package:phoebix/',
                            'package:phoebix_ui_kit/', 'package:phoebix_owner/'],
  'packages/phoebix_ui_kit': ['dart:io', 'package:sqlite3', 'package:phoebix/', 'package:phoebix_owner/'],
  'packages/phoebix_sync_protocol': ['package:flutter', 'dart:io', 'dart:ui', 'package:phoebix/',
                                     'package:phoebix_ui_kit/', 'package:phoebix_owner/'],
  'server': ['package:flutter', 'package:phoebix/', 'package:phoebix_ui_kit/', 'package:phoebix_owner/'],
  'owner': ['package:phoebix/', 'package:phoebix_hq_server/', 'package:sqlite3', 'dart:io'],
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

  test('shared packages import nothing of an app', () {
    final problems = <String>[];
    for (final entry in packageForbidden.entries) {
      final dir = Directory(p.joinAll(['..', ...entry.key.split('/'), 'lib']));
      expect(dir.existsSync(), isTrue, reason: '${dir.path} is missing');
      for (final file in dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        for (final match in _import.allMatches(file.readAsStringSync())) {
          final uri = match.group(1)!;
          if (entry.value.any(uri.startsWith)) problems.add('${file.path} must not import $uri');
        }
      }
    }
    expect(problems, isEmpty);
  });
}
