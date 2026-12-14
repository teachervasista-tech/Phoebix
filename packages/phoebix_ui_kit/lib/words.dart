/// The kit's words in the app's language: `context.kit.today`. Where no app has loaded them (a test with a bare
/// MaterialApp), they are the English ones. OK and Cancel come from Flutter's own MaterialLocalizations.
library;

import 'package:flutter/widgets.dart';

import 'l10n/kit_localizations.dart';

export 'l10n/kit_localizations.dart' show KitL;

extension KitWords on BuildContext {
  KitL get kit => Localizations.of<KitL>(this, KitL) ?? lookupKitL(const Locale('en'));
}
