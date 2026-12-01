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

Future<String> databasePath() async {
  final override = Platform.environment['PHOEBIX_DB_PATH'];
  if (override != null && override.isNotEmpty) return override;
  final data = Directory('${(await appDir()).path}${Platform.pathSeparator}data');
  await data.create(recursive: true);
  return '${data.path}${Platform.pathSeparator}phoebix.sqlite3';
}
