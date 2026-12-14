/// The screens' words in the chosen language: `context.l.save`. The words are in lib/l10n/app_en.arb (English, the
/// template) and app_te.arb (Telugu); `flutter gen-l10n` builds L from them.
library;

import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import 'state.dart' show PageInfo;

export '../l10n/app_localizations.dart' show L;

extension Words on BuildContext {
  L get l => L.of(this);
}

/// A menu page's title in the chosen language ([PageInfo.label] is the English).
extension PageTitle on PageInfo {
  String title(BuildContext context) {
    final l = context.l;
    return switch (key) {
      'dashboard' => l.dashboard,
      'pos' => l.newSaleTitle,
      'purchases' => l.purchases,
      'inventory' => l.inventory,
      'transfers' => l.transfers,
      'customers' => l.customers,
      'rewards' => l.rewardsOffers,
      'reports' => l.reports,
      'users' => l.users,
      'settings' => l.settings,
      _ => label,
    };
  }
}
