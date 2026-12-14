/// The screens' words in the chosen language: `context.l.save`. The words are in lib/l10n/app_en.arb (English, the
/// template) and app_te.arb (Telugu); `flutter gen-l10n` builds L from them.
library;

import 'package:flutter/widgets.dart';
import 'package:phoebix_ui_kit/messages.dart';

import '../l10n/app_localizations.dart';
import '../l10n/errors_te.dart';

export '../l10n/app_localizations.dart' show L, lookupL;

extension Words on BuildContext {
  L get l => L.of(this);
}

/// An error message from the head office or this app (English, as they make it) in the chosen language: each
/// line from [teluguErrors] or the shared table; a line in neither stays English.
String shownError(BuildContext context, String message) => shownMessage(context, message, teluguErrors);

/// [message] in Telugu, as [shownError] shows it.
String telugu(String message) => messageInTelugu(message, teluguErrors);

/// A stored value (a product category) in the chosen language. The value itself stays English, as the branches
/// read it; unknown values show as they are.
String shown(BuildContext context, String value) {
  final l = context.l;
  return switch (value) {
    'Tablets' => l.tabletsCategory,
    'Capsules' => l.capsules,
    'Syrups' => l.syrups,
    'Injections' => l.injections,
    'Ointments' => l.ointments,
    'Devices' => l.devices,
    'Personal care' => l.personalCare,
    'Wellness' => l.wellness,
    'Others' => l.others,
    _ => value,
  };
}
