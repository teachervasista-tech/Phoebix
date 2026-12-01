/// Where a phone keeps the PC it is paired with (address, certificate fingerprint, its token), in the app's
/// private storage.
library;

import 'dart:convert';
import 'dart:io';

import '../api/protocol.dart';
import 'paths.dart';

Future<File> _file() async => File('${(await appDir()).path}${Platform.pathSeparator}pc-link.json');

Future<HubLink?> loadLink() async {
  try {
    final file = await _file();
    if (!file.existsSync()) return null;
    final link = HubLink.fromJson((jsonDecode(await file.readAsString()) as Map).cast<String, Object?>());
    return link.token.isEmpty ? null : link;
  } on Object {
    return null; // an unreadable file means pairing again, never a crash
  }
}

Future<void> saveLink(HubLink link) async {
  final file = await _file();
  await file.parent.create(recursive: true);
  await file.writeAsString(jsonEncode(link.toJson()), flush: true);
}

Future<void> forgetLink() async {
  final file = await _file();
  if (file.existsSync()) await file.delete();
}
