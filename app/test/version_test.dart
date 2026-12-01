// The version phones see from the PC (/ping) is the app's version.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/api/protocol.dart';

void main() {
  test('appVersion matches pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(line.substring('version:'.length).trim().split('+').first, appVersion);
  });
}
