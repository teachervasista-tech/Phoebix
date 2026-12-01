import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api/api.dart';
import 'platform/paths.dart';
import 'ui/app.dart';

/// Build with --dart-define=PHOEBIX_DEMO=true to start a new database with demo products, customers and bills
/// (for demos and screenshots). A real shop starts empty.
const demo = bool.fromEnvironment('PHOEBIX_DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Map<String, Object?>? sample;
  if (demo) {
    sample = (jsonDecode(await rootBundle.loadString('assets/demo/sample_state.json')) as Map).cast<String, Object?>();
  }
  PhoebixApi api;
  try {
    api = await IsolateApi.spawn(await databasePath(), sample: sample);
  } on ApiError catch (error) {
    runApp(StartupFailed(error.message));
    return;
  }
  runApp(PhoebixApp(api: api));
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
