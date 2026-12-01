// Opening database files that are not this app's: an earlier Phoebix's file is refused with one clear sentence
// and left exactly as it was.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/data/database.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('phoebix-db'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test("an earlier Phoebix's database is refused and not changed", () {
    final path = '${tmp.path}${Platform.pathSeparator}old.sqlite3';
    sql.sqlite3.open(path)
      ..execute('CREATE TABLE app_state (id INTEGER PRIMARY KEY, payload TEXT)')
      ..execute('CREATE TABLE products (id TEXT PRIMARY KEY, position INTEGER, payload_json TEXT)')
      ..close();
    final before = File(path).readAsBytesSync();
    expect(() => Database.open(path), throwsA(isA<DataError>().having((e) => e.message, 'message',
        'This database file was made by an earlier version of Phoebix and cannot be opened by Phoebix 2. '
            'It has not been changed.')));
    expect(File(path).readAsBytesSync(), before);
  });

  test("an earlier Phoebix's backup is not restored", () {
    final path = '${tmp.path}${Platform.pathSeparator}python.sqlite3';
    final old = sql.sqlite3.open(path);
    for (final table in ['products', 'batches', 'sales', 'settings', 'users']) {
      old.execute('CREATE TABLE $table (id TEXT)');
    }
    old.close();
    expect(() => Database.inspectFile(path),
        throwsA(isA<DataError>().having((e) => e.message, 'message', contains('earlier version of Phoebix'))));
  });

  test('a new file becomes a Phoebix database and opens again', () {
    final path = '${tmp.path}${Platform.pathSeparator}shop.sqlite3';
    Database.open(path).close();
    final again = Database.open(path);
    expect(again.integrityOk(), isTrue);
    again.close();
  });
}
