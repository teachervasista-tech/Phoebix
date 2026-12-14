/// The screens' words in the chosen language: `context.l.save`. The words are in lib/l10n/app_en.arb (English, the
/// template) and app_te.arb (Telugu); `flutter gen-l10n` builds L from them.
library;

import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';

export '../l10n/app_localizations.dart' show L, lookupL;

extension Words on BuildContext {
  L get l => L.of(this);
}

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
