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

/// A stored value (a category, a stock filter, a status, Yes/No) in the chosen language. The value itself stays
/// English, as the services and other screens read it; unknown values show as they are.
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
    'All' => l.all,
    'Low stock' => l.lowStock,
    'Near expiry' => l.nearExpiry,
    'Expired' => l.expired,
    'Yes' => l.yes,
    'No' => l.no,
    'Off' => l.off,
    'Active' => l.active,
    'Disabled' => l.disabled,
    _ => value,
  };
}

/// Labels for a choice of stored [values], for FieldSpec.optionLabels.
Map<String, String> shownAll(BuildContext context, Iterable<String> values) =>
    {for (final v in values) v: shown(context, v)};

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
