/// Backups: zipped snapshots in a local folder, plus an optional copy into a cloud-synced folder (ported
/// from phx/services/backup.py).
///
/// Cloud upload is left to the Google Drive or OneDrive desktop app: Phoebix copies each backup into a folder
/// that app syncs, so no cloud credentials are kept here.
library;

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';

import '../data/database.dart';
import 'core.dart';

const backupPrefix = 'Phoebix-';
final backupName = RegExp(r'^Phoebix-\d{8}-\d{6}-[a-z0-9-]+\.zip$');
const dbMember = 'phoebix.sqlite3';
const defaultKeep = 30;
const autoInterval = Duration(hours: 24);
const warnAfter = Duration(days: 3);
const defaultBackupSettings = <String, Object?>{
  'localDir': '', 'cloudDir': '', 'keep': defaultKeep, 'auto': true,
  'lastRun': '', 'lastOk': '', 'lastStatus': '', 'lastFile': '',
};

String get _sep => Platform.pathSeparator;

String _join(String folder, String name) => folder.endsWith(_sep) ? '$folder$name' : '$folder$_sep$name';

String _cleanReason(String reason) {
  final cleaned = reason.toLowerCase().replaceAll(RegExp(r'[^a-z0-9-]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return cleaned.isEmpty ? 'manual' : (cleaned.length > 24 ? cleaned.substring(0, 24) : cleaned);
}

String _stamp(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}';
}

bool _isAbsolute(String path) => File(path).isAbsolute;

/// Zips the snapshot at [raw] into [target] (through a .part file, so a half-written zip never looks like a
/// backup). Runs in its own isolate: compressing a large shop's data takes a moment.
Future<void> _zip(String raw, String target) => Isolate.run(() {
      final archive = Archive()..addFile(ArchiveFile.bytes(dbMember, File(raw).readAsBytesSync()));
      final partial = File('$target.part')..writeAsBytesSync(ZipEncoder().encodeBytes(archive));
      partial.renameSync(target);
    });

/// The database file inside a backup zip (or a bare .sqlite3 file), written to [raw].
Future<void> _unzip(String path, String raw) => Isolate.run(() {
      final bytes = File(path).readAsBytesSync();
      if (!path.toLowerCase().endsWith('.zip')) {
        File(raw).writeAsBytesSync(bytes);
        return;
      }
      final Archive archive;
      try {
        archive = ZipDecoder().decodeBytes(bytes);
      } on Object {
        throw const ServiceError('The backup zip is damaged.');
      }
      final member = archive.findFile(dbMember)?.readBytes();
      if (member == null) throw const ServiceError('This zip is not a Phoebix backup.');
      File(raw).writeAsBytesSync(member);
    });

/// Deletes the oldest Phoebix backups in [folder] beyond [keep]; other files are never touched.
List<String> prune(String folder, int keep) {
  final dir = Directory(folder);
  if (!dir.existsSync()) return [];
  final ours = dir.listSync().whereType<File>().where((f) => backupName.hasMatch(f.uri.pathSegments.last)).toList()
    ..sort((a, b) {
      final byTime = a.lastModifiedSync().compareTo(b.lastModifiedSync());
      return byTime != 0 ? byTime : a.path.compareTo(b.path);
    });
  final doomed = keep > 0 && ours.length > keep ? ours.sublist(0, ours.length - keep) : <File>[];
  for (final file in doomed) {
    try {
      file.deleteSync();
    } on FileSystemException {
      // Locked by a sync app for a moment: it goes at the next backup.
    }
  }
  return [for (final f in doomed) f.path];
}

/// Likely cloud-synced folders on this PC (OneDrive, Google Drive for desktop).
List<String> cloudFolderSuggestions([Map<String, String>? environment]) {
  final env = environment ?? Platform.environment;
  final home = env['USERPROFILE'] ?? env['HOME'] ?? '';
  final candidates = [
    for (final key in const ['OneDrive', 'OneDriveConsumer', 'OneDriveCommercial']) env[key],
    if (home.isNotEmpty) ...[_join(home, 'Google Drive'), _join(home, 'My Drive')],
    if (Platform.isWindows) r'G:\My Drive',
  ];
  final result = <String>[];
  for (final c in candidates) {
    if (c == null || c.isEmpty || !Directory(c).existsSync()) continue;
    final suggestion = _join(c, 'Phoebix Backups');
    if (!result.contains(suggestion)) result.add(suggestion);
  }
  return result;
}

/// Dashboard text when backups look neglected, else null.
String? backupWarningFor(Rec settings, DateTime now) {
  final lastOk = '${settings['lastOk'] ?? ''}';
  if (lastOk.isEmpty) return 'No backup has been taken yet';
  final at = DateTime.tryParse(lastOk);
  if (at == null) return null;
  final age = now.difference(at);
  if (age > warnAfter) return 'Last backup ${age.inDays} days ago';
  if ('${settings['lastStatus'] ?? ''}'.startsWith('Cloud copy failed')) return 'Cloud backup copy failing';
  return null;
}

class BackupService {
  BackupService(this.db, this.session, this.defaultDir, {DateTime Function()? clock}) : clock = clock ?? DateTime.now;

  final Database db;
  final Session session;

  /// Where backups go unless Settings names another folder; empty when this database has none (tests).
  final String defaultDir;
  final DateTime Function() clock;

  /// One backup or restore at a time for each database file.
  static final _queues = <String, Future<void>>{};

  Future<T> _exclusive<T>(Future<T> Function() work) {
    final previous = _queues[db.path] ?? Future<void>.value();
    final result = previous.then((_) => work());
    _queues[db.path] = result.then((_) {}, onError: (_) {});
    return result;
  }

  String _now() => nowStamp(clock());

  // ---- settings ------------------------------------------------------------------------------------------

  Rec settings() {
    final s = db.read((r) => r.settings.get('backup', defaultBackupSettings));
    final local = '${s['localDir'] ?? ''}';
    return {...s, 'effectiveLocalDir': local.isEmpty ? defaultDir : local};
  }

  Rec saveSettings(Rec data) {
    session.requireAdmin();
    final localDir = '${data['localDir'] ?? ''}'.trim();
    final cloudDir = '${data['cloudDir'] ?? ''}'.trim();
    final keepText = '${data['keep'] ?? ''}'.trim();
    final keep = keepText.isEmpty ? defaultKeep : int.tryParse(keepText);
    if (keep == null) throw const ServiceError('Number of backups to keep must be a whole number.');
    if (keep < 3 || keep > 365) throw const ServiceError('Keep between 3 and 365 backups.');
    for (final (label, folder) in [('Backup folder', localDir), ('Cloud folder', cloudDir)]) {
      if (folder.isNotEmpty && !_isAbsolute(folder)) {
        throw ServiceError('$label must be a full path, e.g. D:\\Backups.');
      }
    }
    if (localDir.isNotEmpty && cloudDir.isNotEmpty &&
        Directory(localDir).absolute.path.toLowerCase() == Directory(cloudDir).absolute.path.toLowerCase()) {
      throw const ServiceError('Choose a different cloud folder from the local backup folder.');
    }
    final auto = data['auto'];
    db.write((r) => r.settings.put('backup', {
          ...r.settings.get('backup', defaultBackupSettings),
          'localDir': localDir, 'cloudDir': cloudDir, 'keep': keep,
          'auto': auto is bool ? auto : const ['1', 'true', 'yes', 'on'].contains('$auto'.toLowerCase()),
        }));
    return settings();
  }

  void _record(Rec fields) =>
      db.write((r) => r.settings.put('backup', {...r.settings.get('backup', defaultBackupSettings), ...fields}));

  // ---- backup --------------------------------------------------------------------------------------------

  /// A backup from Settings (administrators only).
  Future<Rec> backupNow([String reason = 'manual']) {
    session.requireAdmin();
    return run(reason);
  }

  /// Takes a backup. A local failure throws; a failed cloud copy is reported in the result.
  Future<Rec> run(String reason) => _exclusive(() async {
        final s = settings();
        final localDir = s['effectiveLocalDir']! as String;
        if (localDir.isEmpty) throw const ServiceError('Choose a backup folder in Settings first.');
        final started = _now();
        final String path;
        try {
          path = await _write(localDir, reason);
        } on Object catch (error) {
          final message = error is ServiceError ? error.message : '$error';
          _record({'lastRun': started, 'lastStatus': 'Failed: $message'});
          throw ServiceError('Backup failed: $message');
        }
        final keep = intOf(s['keep'], defaultKeep);
        final cloudDir = '${s['cloudDir'] ?? ''}';
        String? cloudPath;
        String? cloudError;
        if (cloudDir.isNotEmpty) {
          try {
            final cloud = Directory(cloudDir);
            if (!cloud.parent.existsSync()) {
              throw FileSystemException('${cloud.parent.path} is not available (is the Drive or OneDrive app running?)');
            }
            cloud.createSync();
            cloudPath = File(path).copySync(_join(cloudDir, File(path).uri.pathSegments.last)).path;
            prune(cloudDir, keep);
          } on FileSystemException catch (error) {
            cloudError = error.osError == null ? error.message : '${error.message}: ${error.osError!.message}';
          }
        }
        prune(localDir, keep);
        final status = cloudDir.isEmpty
            ? 'OK'
            : cloudPath != null
                ? 'OK · copied to cloud folder'
                : 'Cloud copy failed: $cloudError';
        _record({'lastRun': started, 'lastOk': started, 'lastStatus': status, 'lastFile': path});
        return {'file': path, 'cloudFile': cloudPath, 'cloudError': cloudError, 'status': status};
      });

  /// Snapshots the database into [folder] as a checked zip; returns the zip's path.
  Future<String> _write(String folder, String reason) async {
    final dir = Directory(folder)..createSync(recursive: true);
    final base = '$backupPrefix${_stamp(clock())}-${_cleanReason(reason)}';
    var target = _join(dir.path, '$base.zip');
    for (var n = 2; File(target).existsSync(); n++) {
      target = _join(dir.path, '$base-$n.zip');
    }
    final tmp = dir.createTempSync('.phoebix-');
    try {
      final raw = _join(tmp.path, dbMember);
      db.copyTo(raw);
      Database.inspectFile(raw);
      await _zip(raw, target);
      return target;
    } on DataError catch (error) {
      throw ServiceError(error.message);
    } finally {
      tmp.deleteSync(recursive: true);
    }
  }

  /// At start-up and on closing: back up when automatic backups are on and one is due. Never throws; the
  /// outcome is in the backup status.
  Future<Rec?> autoBackup(String reason, {bool force = false}) async {
    try {
      final s = settings();
      if (s['auto'] == false || '${s['effectiveLocalDir']}'.isEmpty) return null;
      final lastOk = DateTime.tryParse('${s['lastOk'] ?? ''}');
      if (!force && lastOk != null && clock().difference(lastOk) < autoInterval) return null;
      return await run(reason);
    } on Object {
      return null;
    }
  }

  List<Rec> listBackups() {
    final s = settings();
    final found = <Rec>[];
    for (final (where, folder) in [('Local', '${s['effectiveLocalDir']}'), ('Cloud', '${s['cloudDir'] ?? ''}')]) {
      if (folder.isEmpty || !Directory(folder).existsSync()) continue;
      for (final file in Directory(folder).listSync().whereType<File>()) {
        final name = file.uri.pathSegments.last;
        if (!backupName.hasMatch(name)) continue;
        final stat = file.statSync();
        found.add({'name': name, 'path': file.path, 'where': where, 'size': stat.size,
            'modified': nowStamp(stat.modified)});
      }
    }
    found.sort((a, b) {
      final byTime = '${b['modified']}'.compareTo('${a['modified']}');
      return byTime != 0 ? byTime : '${b['name']}'.compareTo('${a['name']}');
    });
    return found;
  }

  List<String> cloudSuggestions() => cloudFolderSuggestions();

  /// Shown on the dashboard when backups look neglected; null when fine or when this database has no
  /// backup folder at all.
  String? warning() {
    final s = settings();
    if ('${s['effectiveLocalDir']}'.isEmpty) return null;
    return backupWarningFor(s, clock());
  }

  // ---- restore -------------------------------------------------------------------------------------------

  /// Replaces all data with a backup, after a safety backup of the current data. Everyone has to sign in
  /// again afterwards (the restored data has its own users).
  Future<Rec> restore(String path) {
    session.requireAdmin();
    if (!File(path).existsSync()) throw const ServiceError('Backup file not found.');
    return _exclusive(() async {
      final tmp = Directory.systemTemp.createTempSync('phoebix-restore-');
      try {
        final raw = _join(tmp.path, dbMember);
        await _unzip(path, raw);
        try {
          Database.inspectFile(raw);
        } on DataError catch (error) {
          throw ServiceError(error.message);
        }
        final local = settings()['effectiveLocalDir']! as String;
        if (local.isEmpty) throw const ServiceError('Choose a backup folder in Settings first.');
        final String safety;
        try {
          safety = await _write(local, 'pre-restore');
        } on Object catch (error) {
          throw ServiceError('Could not back up the current data before restoring: $error');
        }
        await db.restoreFrom(raw);
        session.user = null;
        return {'safetyBackup': safety};
      } finally {
        try {
          tmp.deleteSync(recursive: true);
        } on FileSystemException {
          // A temporary folder Windows still holds open; it is cleaned up with the others.
        }
      }
    });
  }
}
