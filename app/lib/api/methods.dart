/// Every service call the UI can make, by name ('billing.checkout'), with its arguments as a JSON-like map.
///
/// One table serves the PC's own window (LocalApi, IsolateApi) and, from M4, paired phones over the hub. The
/// [Method.remote] flag is the hub's allowlist: methods that read or write files on the PC by path, the
/// licence and the device list itself are never reachable from the network. Devices send file contents
/// instead (purchases.readBillData, a prescription as {name, data}) and receive CSV text (reports.csvText).
///
/// Results are plain values (maps, lists, strings, numbers, bools, bytes) so they can cross an isolate or the
/// network unchanged.
library;

import 'dart:async';

import 'package:phoebix_core/json.dart';
import '../services/catalog.dart';
import '../services/container.dart';
import '../services/purchasing.dart';
import '../services/reports.dart';
import 'protocol.dart';

typedef Handler = FutureOr<Object?> Function(Services s, Json a);

class Method {
  const Method(this.run, {this.remote = true, this.signedOut = false});

  final Handler run;

  /// A paired phone may call it (the hub allowlist).
  final bool remote;

  /// Callable before signing in.
  final bool signedOut;
}

List<Json> _list(Json a, String key) => a.objects(key);

String? _opt(Json a, String key) => a.strOrNull(key);

/// A list of plain values (quantities), each as sent.
List<Object?> _numbers(Json a, String key) => [...?(a[key] as List?)];

final Map<String, Method> methods = {
  // ---- accounts -----------------------------------------------------------------------------------
  'auth.login': Method((s, a) => s.auth.login(_opt(a, 'username'), _opt(a, 'password')), signedOut: true),
  'auth.logout': Method((s, a) => s.auth.logout()),
  'auth.changePassword': Method((s, a) => s.auth.changePassword(_opt(a, 'current'), _opt(a, 'next'))),
  'auth.currentUser': Method((s, a) => s.session.user, signedOut: true),
  'users.list': Method((s, a) => s.users.list()),
  'users.create': Method((s, a) => s.users.create(_opt(a, 'username'), _opt(a, 'name'), _opt(a, 'role'), _opt(a, 'password'))),
  'users.update': Method((s, a) => s.users.update(a.integer('userId'), _opt(a, 'name'), _opt(a, 'role'),
      a.flag('active', true), newPassword: _opt(a, 'newPassword'))),

  // ---- settings and catalogue -----------------------------------------------------------------------
  'settings.store': Method((s, a) => s.settings.store()),
  'settings.bank': Method((s, a) => s.settings.bank()),
  'settings.rules': Method((s, a) => s.settings.loyaltyRules()),
  'settings.saveStore': Method((s, a) => s.settings.saveStore(a.obj('data'))),
  'settings.saveBank': Method((s, a) => s.settings.saveBank(a.obj('data'))),
  'inventory.products': Method((s, a) => s.inventory.products()),
  'inventory.addProduct': Method((s, a) => s.inventory.addProduct(a.obj('data'))),
  'inventory.updateProduct': Method((s, a) => s.inventory.updateProduct(a.str('productId'), a.obj('data'))),
  'inventory.receiveStock': Method((s, a) => s.inventory.receiveStock(a.str('productId'), a['batch'], a['expiry'],
      a['quantity'], loose: a['loose'] ?? 0, price: a['price'], mrp: a['mrp'])),
  'inventory.lookupScan': Method((s, a) => s.inventory.lookupScan(_opt(a, 'raw'))),
  'inventory.linkBarcode': Method((s, a) => s.inventory.linkBarcode(a.str('productId'), _opt(a, 'barcode'))),
  'inventory.setPack': Method((s, a) => s.inventory.setPack(a.str('productId'), a['unitsPerPack'], a['allowLoose'])),
  'inventory.medicineInfo': Method((s, a) => s.inventory.medicineInfo(a.str('productId'))),
  'inventory.setLimits': Method((s, a) => s.inventory.setLimits(a.str('productId'), a['reorder'], a['minStock'],
      a['maxStock'], a['maxDiscount'])),
  'inventory.substitutes': Method((s, a) => s.inventory.substitutes(a.str('productId'))),
  'inventory.manufacturers': Method((s, a) => s.inventory.manufacturers()),
  'inventory.alerts': Method((s, a) => InventoryService.alerts(s.inventory.products())),
  'customers.list': Method((s, a) => s.customers.list()),
  'customers.add': Method((s, a) => s.customers.add(a.obj('data'))),
  'customers.update': Method((s, a) => s.customers.update(a.str('customerId'), a.obj('data'))),
  'customers.adjustPoints': Method((s, a) => s.customers.adjustPoints(a.str('customerId'), a.integer('delta'))),
  'loyalty.rules': Method((s, a) => s.loyalty.loyaltyRules()),
  'loyalty.saveRules': Method((s, a) => s.loyalty.saveRules(a.obj('data'))),
  'loyalty.toggleRule': Method((s, a) => s.loyalty.toggleRule(a.str('key'))),
  'loyalty.offers': Method((s, a) => s.loyalty.offers()),
  'loyalty.usableOffers': Method((s, a) => s.loyalty.usableOffers()),
  'loyalty.addOffer': Method((s, a) => s.loyalty.addOffer(a['name'], a['discount'], a['kind'], a['end'])),
  'loyalty.toggleOffer': Method((s, a) => s.loyalty.toggleOffer(a.str('offerId'))),
  'loyalty.deleteOffer': Method((s, a) => s.loyalty.deleteOffer(a.str('offerId'))),
  'loyalty.stats': Method((s, a) => s.loyalty.stats()),

  // ---- billing ------------------------------------------------------------------------------------------
  'billing.quote': Method((s, a) => s.billing.quote(a.obj('request'))),
  'billing.scheduleCheck': Method((s, a) => s.billing.scheduleCheck(a.obj('request'))),
  'billing.checkout': Method((s, a) => s.billing.checkout(a.obj('request'), a.str('payment'))),
  'billing.sales': Method((s, a) => s.billing.sales()),
  'billing.sale': Method((s, a) => s.billing.sale(a.str('saleId'))),
  'billing.invoice': Method((s, a) => s.billing.invoice(a.str('saleId'))),
  'billing.attachment': Method((s, a) {
    final (name, data) = s.billing.attachment(a.integer('attachmentId'));
    return {'name': name, 'data': data};
  }),
  'billing.salesWithPrescription': Method((s, a) => s.billing.salesWithPrescription().toList()),
  'billing.repeatRequest': Method((s, a) => s.billing.repeatRequest(a.str('saleId'))),
  'billing.cancel': Method((s, a) => s.billing.cancel(a.str('saleId'))),
  'billing.returnItems': Method((s, a) => s.billing.returnItems(a.str('saleId'), _list(a, 'items'),
      refundMode: a.str('refundMode', 'Cash'))),
  'billing.returns': Method((s, a) => s.billing.returns()),
  'billing.returnable': Method((s, a) {
    final (sale, lines) = s.billing.returnable(a.str('saleId'));
    return {'sale': sale, 'lines': lines};
  }),
  'doctors.list': Method((s, a) => s.doctors.list()),
  'doctors.add': Method((s, a) => s.doctors.add(a.obj('data'))),
  'doctors.update': Method((s, a) => s.doctors.update(a.str('doctorId'), a.obj('data'))),
  'doctors.summary': Method((s, a) => s.doctors.summary()),
  'refills.due': Method((s, a) => s.refills.due(on: _opt(a, 'on'))),
  'refills.message': Method((s, a) => s.refills.message(a.integer('id'))),
  'refills.markSent': Method((s, a) => s.refills.markSent(a.integer('id'))),
  'refills.skip': Method((s, a) => s.refills.skip(a.integer('id'))),
  'refills.templates': Method((s, a) => s.refills.templates()),
  'refills.saveTemplates': Method((s, a) => s.refills.saveTemplates(a.obj('data'))),
  'credit.balances': Method((s, a) => s.credit.balances()),
  'credit.totalDue': Method((s, a) => s.credit.totalDue()),
  'credit.collect': Method((s, a) => s.credit.collect(a.str('customerId'), a['amount'], a['mode'], a['note'] ?? '')),
  'credit.payments': Method((s, a) => s.credit.payments()),
  'payments.isConfigured': Method((s, a) => s.payments.isConfigured()),
  'payments.start': Method((s, a) => s.payments.start(a.obj('request'), a.str('method'))),
  'payments.check': Method((s, a) => s.payments.check(a.str('orderId'))),
  'payments.settings': Method((s, a) => s.payments.settings(), remote: false),
  'payments.saveSettings': Method((s, a) => s.payments.saveSettings(a.obj('data')), remote: false),

  // ---- purchases ----------------------------------------------------------------------------------------
  'purchases.distributors': Method((s, a) => s.purchases.distributors()),
  'purchases.addDistributor': Method((s, a) => s.purchases.addDistributor(a.obj('data'))),
  'purchases.distributorSummary': Method((s, a) => s.purchases.distributorSummary(a.str('distributorId'))),
  'purchases.summaries': Method((s, a) => s.purchases.summaries()),
  'purchases.payDistributor': Method((s, a) =>
      s.purchases.payDistributor(a.str('distributorId'), a['amount'], a['mode'], a['note'] ?? '')),
  'purchases.distributorPayments': Method((s, a) => s.purchases.distributorPayments()),
  'purchases.preview': Method((s, a) => s.purchases.preview(a.obj('request'))),
  'purchases.save': Method((s, a) => s.purchases.save(a.obj('request'))),
  'purchases.purchases': Method((s, a) => s.purchases.purchases()),
  'purchases.purchase': Method((s, a) => s.purchases.purchase(a.str('purchaseId'))),
  'purchases.cancel': Method((s, a) => s.purchases.cancel(a.str('purchaseId'))),
  'purchases.readBillData': Method((s, a) {
    s.session.requireUser();
    final data = a['data'];
    return PurchaseService.readBillData(_opt(a, 'filename'), data is List ? data.cast<int>() : null);
  }),
  'purchases.importLines': Method((s, a) => s.purchases.importLines(a.obj('table'),
      {for (final e in a.obj('mapping').entries) e.key: (e.value is int ? e.value! as int : int.parse('${e.value}'))})),
  'purchases.returnCandidates': Method((s, a) => s.purchases.returnCandidates()),
  'purchases.returnToDistributor': Method((s, a) => s.purchases.returnToDistributor(a.str('distributorId'),
      _list(a, 'items'), reason: a.str('reason', 'Expiry'))),
  'purchases.returns': Method((s, a) => s.purchases.returns()),
  'purchases.labelsForPurchase': Method((s, a) =>
      s.purchases.labelsForPurchase(a.str('purchaseId'), assign: a.flag('assign', true))),
  'purchases.labelsForProducts': Method((s, a) => s.purchases.labelsForProducts(
      [for (final id in (a['productIds'] as List? ?? const [])) '$id'], copies: a.integer('copies', 1))),

  // ---- stock transfers with other branches (head office) ---------------------------------------------------
  'transfer.summary': Method((s, a) => s.transfers.summary()),
  'transfer.list': Method((s, a) => s.transfers.list()),
  'transfer.dispatch': Method((s, a) => s.transfers.dispatch(a.str('transferId'), _numbers(a, 'units'))),
  'transfer.receive': Method((s, a) => s.transfers.receive(a.str('transferId'), _numbers(a, 'units'))),

  // ---- shifts, search, reports ---------------------------------------------------------------------------
  'shifts.current': Method((s, a) => s.shifts.current()),
  'shifts.open': Method((s, a) => s.shifts.open(a['openingCash'] ?? 0)),
  'shifts.summary': Method((s, a) => s.shifts.summary(a['shiftId'] as int?)),
  'shifts.close': Method((s, a) => s.shifts.close(a['countedCash'], a['note'] ?? '')),
  'shifts.history': Method((s, a) => s.shifts.history()),
  'search.search': Method((s, a) => s.search.search(_opt(a, 'query'))),
  'reports.dashboard': Method((s, a) => s.reports.dashboard()),
  'reports.reports': Method((s, a) => s.reports.reports()),
  'reports.salesReport': Method((s, a) => s.reports.salesReport(start: _opt(a, 'start'), end: _opt(a, 'end'))),
  'reports.purchasesReport': Method((s, a) => s.reports.purchasesReport(start: _opt(a, 'start'), end: _opt(a, 'end'))),
  'reports.returnsReport': Method((s, a) => s.reports.returnsReport(start: _opt(a, 'start'), end: _opt(a, 'end'))),
  'reports.stockReport': Method((s, a) => s.reports.stockReport()),
  'reports.registerReport': Method(
      (s, a) => s.reports.registerReport(a.str('schedule'), start: _opt(a, 'start'), end: _opt(a, 'end'))),
  'reports.gstReport': Method((s, a) => s.reports.gstReport(start: _opt(a, 'start'), end: _opt(a, 'end'))),
  'reports.profitReport': Method((s, a) => s.reports.profitReport(start: _opt(a, 'start'), end: _opt(a, 'end'))),
  'reports.paymentsReport': Method((s, a) => s.reports.paymentsReport(start: _opt(a, 'start'), end: _opt(a, 'end'))),
  'reports.csvText': Method((s, a) => s.reports.csvText(a.str('kind'))),
  'reports.rowsCsv': Method((s, a) => ReportService.rowsCsv([for (final h in (a['headers'] as List? ?? const [])) '$h'],
      [for (final row in (a['rows'] as List? ?? const [])) if (row is List) row.cast<Object?>()])),

  // ---- this PC only: the device list and pairing --------------------------------------------------------
  'devices.hubSettings': Method((s, a) => s.devices.hubSettings(), remote: false),
  'devices.saveHubSettings': Method((s, a) => s.devices.saveHubSettings(a.obj('data')), remote: false),
  'devices.startPairing': Method((s, a) => s.devices.startPairing(), remote: false),
  'devices.cancelPairing': Method((s, a) => s.devices.cancelPairing(), remote: false),
  'devices.list': Method((s, a) => s.devices.list(), remote: false),
  'devices.revoke': Method((s, a) => s.devices.revoke(a.integer('deviceId')), remote: false),

  // ---- this PC only: backups, which read and write folders on the PC ---------------------------------------
  'backup.settings': Method((s, a) => s.backup.settings(), remote: false),
  'backup.saveSettings': Method((s, a) => s.backup.saveSettings(a.obj('data')), remote: false),
  'backup.now': Method((s, a) => s.backup.backupNow(), remote: false),
  'backup.list': Method((s, a) => s.backup.listBackups(), remote: false),
  'backup.cloudSuggestions': Method((s, a) => s.backup.cloudSuggestions(), remote: false),
  'backup.restore': Method((s, a) async {
    final result = await s.backup.restore(a.str('path'));
    s.hq.afterRestore();
    return result;
  }, remote: false),
  // The closing backup runs whoever is signed in (or nobody), as the Python app's did.
  'backup.auto': Method((s, a) => s.backup.autoBackup(a.str('reason', 'close'), force: a.flag('force')),
      remote: false, signedOut: true),

  // ---- this PC only: its licence (phones are covered by the PC's) -------------------------------------------
  // ---- first run on a PC: register the shop, then activate --------------------------------------------
  // ---- head office (this PC only) ------------------------------------------------------------------------
  'hq.status': Method((s, a) => s.hq.status(), remote: false),
  'hq.enrol': Method((s, a) => s.hq.enrol(_opt(a, 'server'), _opt(a, 'code')), remote: false),
  'hq.syncNow': Method((s, a) => s.hq.syncNow(), remote: false),
  'hq.disconnect': Method((s, a) => s.hq.disconnect(), remote: false),
  'registration.status': Method((s, a) => s.registration.status(), remote: false, signedOut: true),
  'registration.submit': Method((s, a) => s.registration.submit(a.obj('data'), version: appVersion),
      remote: false, signedOut: true),
  'registration.send': Method((s, a) => s.registration.send(), remote: false, signedOut: true),
  'license.status': Method((s, a) => s.license?.status() ?? _unlicensed, remote: false, signedOut: true),
  'license.check': Method((s, a) => s.license?.check() ?? _unlicensed, remote: false, signedOut: true),
  'license.activate': Method((s, a) => s.license?.activate(_opt(a, 'key')) ?? _unlicensed, remote: false, signedOut: true),
  'license.deactivate': Method((s, a) {
    s.session.requireAdmin();
    return s.license?.deactivate() ?? _unlicensed;
  }, remote: false),
};

/// The licence status where none is needed (development builds and tests).
const _unlicensed = {'ok': true, 'required': false, 'message': 'No licence needed for this build.'};
