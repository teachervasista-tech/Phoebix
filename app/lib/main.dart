import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api/api.dart';
import 'package:phoebix_core/json.dart';
import 'hub/server.dart';
import 'platform/paths.dart';
import 'platform/prefs.dart';
import 'ui/app.dart';
import 'ui/phone.dart';

/// Build with --dart-define=PHOEBIX_DEMO=true to start a new database with demo products, customers and bills
/// (for demos and screenshots). A real shop starts empty.
const demo = bool.fromEnvironment('PHOEBIX_DEMO');

/// 'pc' keeps the shop's data and serves phones; 'phone' works on a paired PC's data. Android is a phone and
/// Windows a PC unless --dart-define=PHOEBIX_MODE says otherwise (a second window on one PC, for trying it out).
const _mode = String.fromEnvironment('PHOEBIX_MODE');

/// Release builds need this PC's Keygen licence; debug builds only with --dart-define=PHOEBIX_ENFORCE_LICENSE=true.
const licensed = kReleaseMode || bool.fromEnvironment('PHOEBIX_ENFORCE_LICENSE');

bool get phoneMode => _mode.isEmpty ? (Platform.isAndroid || Platform.isIOS) : _mode == 'phone';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (phoneMode) {
    runApp(const PhoneRoot());
    return;
  }
  Map<String, Object?>? sample;
  if (demo) {
    sample = (jsonDecode(await rootBundle.loadString('assets/demo/sample_state.json')) as Map).cast<String, Object?>();
  }
  PhoebixApi api;
  try {
    api = await IsolateApi.spawn(await databasePath(), sample: sample, hub: HubController.create,
        folder: (await appDir()).path, backups: await backupPath(), licensed: licensed);
  } on ApiError catch (error) {
    runApp(StartupFailed(error.message));
    return;
  }
  Json? licence;
  try {
    licence = await api.record('license.status');
  } on ApiError catch (error) {
    licence = {'ok': false, 'required': true, 'message': error.message};
  }
  Json? registration;
  try {
    registration = await api.record('registration.status');
  } on ApiError {
    registration = null; // the activation screen still works; registering is not required to activate
  }
  runApp(PhoebixApp(api: api, licence: licence, registration: registration, language: await loadLanguage(),
      saveLanguage: saveLanguage));
}

/// Shown instead of the app when the database cannot be opened (a locked or damaged file, a full disk).
class StartupFailed extends StatelessWidget {
  const StartupFailed(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Phoebix could not start', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                SelectableText(message, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                const Text('Your data has not been changed. Close other copies of Phoebix and try again.'),
              ]),
            ),
          ),
        ),
      );
}
