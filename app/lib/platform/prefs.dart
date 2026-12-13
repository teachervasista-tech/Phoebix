/// This device's own choices, kept in the app's folder beside the data: for now the screens' language. Each
/// PC and phone keeps its own, so one counter can work in Telugu while another works in English.
library;

import 'dart:convert';
import 'dart:io';

import 'paths.dart';

/// The languages the screens come in.
const languages = ['en', 'te'];

Future<File> _file() async => File('${(await appDir()).path}${Platform.pathSeparator}device.json');

/// 'en' or 'te'; English when nothing was chosen or the file cannot be read.
Future<String> loadLanguage() async {
  try {
    final file = await _file();
    if (!file.existsSync()) return 'en';
    final saved = (jsonDecode(await file.readAsString()) as Map)['language'];
    return languages.contains(saved) ? saved as String : 'en';
  } on Object {
    return 'en';
  }
}

Future<void> saveLanguage(String language) async {
  final file = await _file();
  await file.parent.create(recursive: true);
  await file.writeAsString(jsonEncode({'language': language}), flush: true);
}
