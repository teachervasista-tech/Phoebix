/// Phoebix Owner: every branch of the pharmacy in one place, read from the head-office server. Android, Windows
/// and the web (served by the head office at /owner/).
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'state.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final state = OwnerState(OwnerApi(http.Client()), prefs);
  runApp(OwnerApp(state: state, compact: !kIsWeb && defaultTargetPlatform == TargetPlatform.android));
}
