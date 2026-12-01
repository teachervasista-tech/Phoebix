// Backups and restore over a real database file (ported from BackupTests in tests/test_layers.py).
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/data/database.dart';
import 'package:phoebix/services/backup.dart';
import 'package:phoebix/services/bootstrap.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/core.dart';

import 'support.dart';

void main() {
  late Directory tmp;
  late Services svc;
  String at(String name) => '${tmp.path}${Platform.pathSeparator}$name';

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('phoebix-backup');
    final db = Database.open(at('shop.sqlite3'));
    await bootstrap(db, sample: sampleData(), hasher: fastHash);
    svc = Services(db, backupDir: at('backups'), gateway: FakeGateway(), hasher: fastHash);
  });
  tearDown(() {
    svc.db.close();
    tmp.deleteSync(recursive: true);
  });

  List<File> zipsIn(String folder) => Directory(folder).listSync().whereType<File>()
      .where((f) => backupName.hasMatch(f.uri.pathSegments.last)).toList();

  test('backs up to the local and cloud folders and keeps only the newest', () async {
    await svc.admin();
    Directory(at('cloud')).createSync();
    final cloud = at('cloud${Platform.pathSeparator}Phoebix Backups');
    svc.backup.saveSettings({'localDir': at('local'), 'cloudDir': cloud, 'keep': 3});
    final results = [for (var i = 0; i < 5; i++) await svc.backup.backupNow()];
    expect(results.every((r) => r['cloudFile'] != null), isTrue);
    expect(zipsIn(at('local')), hasLength(3));
    expect(zipsIn(cloud), hasLength(3));
    final zip = ZipDecoder().decodeBytes(File(results.last['file']! as String).readAsBytesSync());
    expect([for (final f in zip.files) f.name], ['phoebix.sqlite3']);
    expect(svc.backup.warning(), isNull);
    expect(svc.reports.dashboard()['backupWarning'], isNull);
    expect(svc.backup.listBackups(), hasLength(6));
  });

  test('a missing cloud folder still backs up locally and warns', () async {
    await svc.admin();
    final nowhere = Platform.isWindows ? r'Z:\nowhere\Phoebix Backups' : '/nowhere/at/all/Phoebix Backups';
    svc.backup.saveSettings({'localDir': at('local'), 'cloudDir': nowhere, 'keep': 5});
    final result = await svc.backup.backupNow();
    expect(File(result['file']! as String).existsSync(), isTrue);
    expect(result['cloudFile'], isNull);
    expect(result['cloudError'], isNotEmpty);
    expect(svc.backup.warning(), contains('Cloud'));
  });

  test('restore brings back the data as it was, after a safety backup', () async {
    await svc.admin();
    final before = svc.billing.sales().length;
    final snapshot = (await svc.backup.backupNow())['file']! as String;
    final product = svc.inventory.products().first;
    final batch = batchesOf(product).firstWhere((b) => (b['stock']! as int) > 5);
    svc.billing.checkout({'lines': [{'productId': product['id'], 'batchId': batch['id'], 'qty': 2}]}, 'Cash');
    expect(svc.billing.sales(), hasLength(before + 1));

    final result = await svc.backup.restore(snapshot);
    expect(File(result['safetyBackup']! as String).existsSync(), isTrue);
    expect(svc.session.user, isNull, reason: 'everyone signs in again after a restore');
    await svc.admin();
    expect(svc.billing.sales(), hasLength(before));
    expect(svc.db.integrityOk(), isTrue);
  });

  test('restore refuses files that are not backups, and cashiers', () async {
    await svc.admin();
    final bogus = File(at('bogus.zip'))..writeAsStringSync('not a zip');
    await expectLater(svc.backup.restore(bogus.path), throwsA(isA<ServiceError>()));
    final empty = File(at('empty.zip'))
      ..writeAsBytesSync(ZipEncoder().encodeBytes(Archive()..addFile(ArchiveFile.string('notes.txt', 'hi'))));
    await expectLater(svc.backup.restore(empty.path),
        throwsA(isA<ServiceError>().having((e) => e.message, 'message', contains('not a Phoebix backup'))));
    svc.auth.logout();
    await svc.staff();
    await expectLater(() => svc.backup.restore(bogus.path), throwsA(isA<AuthError>()));
    await expectLater(() => svc.backup.backupNow(), throwsA(isA<AuthError>()));
  });

  test('automatic backups run once a day, and always on closing when asked', () async {
    expect(await svc.backup.autoBackup('startup'), isNotNull);
    expect(await svc.backup.autoBackup('startup'), isNull);
    expect(await svc.backup.autoBackup('close', force: true), isNotNull);
    expect(svc.backup.settings()['lastStatus'], 'OK');
  });

  test('settings are checked', () async {
    await svc.admin();
    expect(() => svc.backup.saveSettings({'keep': 2}), throwsA(isA<ServiceError>()));
    expect(() => svc.backup.saveSettings({'keep': 'many'}), throwsA(isA<ServiceError>()));
    expect(() => svc.backup.saveSettings({'localDir': 'relative/folder'}), throwsA(isA<ServiceError>()));
    expect(() => svc.backup.saveSettings({'localDir': at('same'), 'cloudDir': at('same')}),
        throwsA(isA<ServiceError>()));
    expect(svc.backup.saveSettings({'keep': '10', 'auto': false})['auto'], isFalse);
  });

  test('the dashboard warns while no backup has been taken', () {
    expect(backupWarningFor(defaultBackupSettings, DateTime(2026, 12, 1)), 'No backup has been taken yet');
    expect(backupWarningFor({'lastOk': '2026-11-20T10:00:00'}, DateTime(2026, 12, 1)), 'Last backup 10 days ago');
    expect(svc.reports.dashboard()['backupWarning'], 'No backup has been taken yet');
  });
}
