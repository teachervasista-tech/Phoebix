/// The screens' words in the chosen language: `context.l.save`. The words are in lib/l10n/app_en.arb (English, the
/// template) and app_te.arb (Telugu); `flutter gen-l10n` builds L from them.
library;

import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../l10n/errors_te.dart';
import 'state.dart' show PageInfo;

export '../l10n/app_localizations.dart' show L;

extension Words on BuildContext {
  L get l => L.of(this);

  /// '3 bills' in the chosen language, for the nouns the screens count.
  String count(int n, String noun) => switch (noun) {
        'bill' => l.countBills(n),
        'item' => l.countItems(n),
        'line' => l.countLines(n),
        'distributor' => l.countDistributors(n),
        'earlier bill' => l.countEarlierBills(n),
        'row' => l.countRows(n),
        _ => throw ArgumentError.value(noun, 'noun', 'no words for counting it'),
      };
}

/// An error message from the services or rules (English, as they make it) in the chosen language. Each line is
/// looked up in [teluguErrors], whole or with its changing parts; a line not there stays English.
String shownError(BuildContext context, String message) =>
    Localizations.localeOf(context).languageCode == 'te' ? message.split('\n').map(telugu).join('\n') : message;

/// [line] in Telugu, from [teluguErrors]; the parts that change are put in Telugu too when they are messages.
String telugu(String line) {
  final whole = teluguErrors[line];
  if (whole != null) return whole;
  for (final (pattern, te) in _patterns) {
    final m = pattern.firstMatch(line);
    if (m == null) continue;
    return te.replaceAllMapped(RegExp(r'\{(\d+)\}'), (h) {
      final i = int.parse(h[1]!);
      return i < m.groupCount ? telugu(m[i + 1]!) : h[0]!;
    });
  }
  return line;
}

/// The messages with changing parts as patterns, the most fixed words first, so '{0}: GST must be a number.'
/// is tried before '{0} must be a number.'.
final _patterns = [
  for (final e in teluguErrors.entries.where((e) => e.key.contains(_hole)).toList()
    ..sort((a, b) => b.key.replaceAll(_hole, '').length.compareTo(a.key.replaceAll(_hole, '').length)))
    (RegExp('^${e.key.split(_hole).map(RegExp.escape).join('(.+?)')}\$', dotAll: true), e.value),
];

final _hole = RegExp(r'\{\d+\}');

/// A stored value (a category, a stock filter, a status, Yes/No) or a form label kept in English in a constant,
/// in the chosen language. The value itself stays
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
    'Expiry' => l.expiry,
    'Damaged' => l.damaged,
    'Wrong item' => l.wrongItem,
    'Other' => l.other,
    'Low' => l.low,
    'Out of stock' => l.outOfStock,
    'Store name' => l.storeName,
    'Branch' => l.branch,
    'City' => l.city,
    'PIN code' => l.pinCode,
    'Invoice prefix' => l.invoicePrefix,
    'Registered pharmacist' => l.registeredPharmacist,
    'Pharmacy Council reg. no.' => l.pharmacyCouncilRegNo,
    'Account holder' => l.accountHolder,
    'Bank name' => l.bankName,
    'Account number' => l.accountNumber,
    'IFSC' => l.ifsc,
    'UPI ID' => l.upiId,
    'Business name *' => l.businessNameRequired,
    'As registered, for example Sri Lakshmi Medicals' => l.asRegisteredForExampleSriLakshmi,
    'Owner name *' => l.ownerNameRequired,
    'Mobile *' => l.mobileRequired,
    'Email *' => l.emailRequired,
    'Your licence key is sent here' => l.yourLicenceKeyIsSentHere,
    'PAN' => l.pan,
    'Store name *' => l.storeNameRequired,
    'Printed on bills' => l.printedOnBills,
    'Address *' => l.addressRequired,
    'City *' => l.cityRequired,
    'State *' => l.stateRequired,
    'PIN code *' => l.pinCodeRequired,
    'Store phone' => l.storePhone,
    'Drug licence no. (Form 20) *' => l.drugLicenceNoForm20Required,
    'YYYY-MM-DD, as on the licence' => l.yyyyMmDdAsOnThe,
    'For customers to pay by UPI, for example store@okbank' => l.forCustomersToPayByUpi,
    'Business' => l.business,
    'Store' => l.store,
    'Bank account' => l.bankAccount,
    'Review' => l.review,
    'Removed' => l.removed,
    'Address' => l.address,
    'State' => l.state,
    'Phone' => l.phone,
    'GSTIN' => l.gstin,
    'Drug licence valid up to' => l.drugLicenceValidUpTo,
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
