/// Opening files and folders with the device's own apps (ported from phx/platform/files.py): a backup folder in
/// Explorer, a prescription in the photo or PDF viewer.
library;

import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// Opens [path] (a file or, on the PC, a folder). Null when it opened, else why not.
Future<String?> openPath(String path) async {
  final result = await OpenFilex.open(path);
  return result.type == ResultType.done ? null : result.message;
}

/// Saves [bytes] as a temporary file named [name] and opens it. Null when it opened, else why not.
Future<String?> openBytes(String name, List<int> bytes) async {
  final folder = Directory('${(await getTemporaryDirectory()).path}${Platform.pathSeparator}phoebix-open');
  await folder.create(recursive: true);
  final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_');
  final file = File('${folder.path}${Platform.pathSeparator}${safe.isEmpty ? 'file' : safe}');
  await file.writeAsBytes(bytes, flush: true);
  return openPath(file.path);
}
