/// Where Phoebix keeps its database, backups and licence on each platform (ported from phx/platform/paths.py).
///
/// * Windows: %LOCALAPPDATA%\Phoebix.
/// * Android: the app's private storage.
/// * PHOEBIX_DB_PATH (an environment variable, for development) points at another database file.
library;

import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<Directory> appDir() async {
  if (Platform.isWindows) {
    final local = Platform.environment['LOCALAPPDATA'];
    if (local != null && local.isNotEmpty) return Directory('$local${Platform.pathSeparator}Phoebix');
  }
  return getApplicationSupportDirectory();
}

/// Where backups go unless Settings names another folder: next to the data, or next to PHOEBIX_DB_PATH's file.
Future<String> backupPath() async {
  final override = Platform.environment['PHOEBIX_DB_PATH'];
  final base = override != null && override.isNotEmpty ? File(override).parent.path : (await appDir()).path;
  return '$base${Platform.pathSeparator}backups';
}

Future<String> databasePath() async {
  final override = Platform.environment['PHOEBIX_DB_PATH'];
  if (override != null && override.isNotEmpty) return override;
  final data = Directory('${(await appDir()).path}${Platform.pathSeparator}data');
  await data.create(recursive: true);
  // Its own name: data\phoebix.sqlite3 and data\phoebix_desktop.sqlite3 are earlier Phoebix apps' databases,
  // which this app does not open (they are left as they are).
  return '${data.path}${Platform.pathSeparator}shop.sqlite3';
}
