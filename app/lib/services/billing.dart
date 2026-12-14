/// Point of sale: pricing, checkout, invoices, cancellations, returns, doctors and customer credit.
library;

import '../data/database.dart';
import 'package:phoebix_core/compliance.dart';
import 'package:phoebix_core/reminders.dart';
import 'package:phoebix_core/exact.dart';
import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/money.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/text.dart';
import 'package:phoebix_core/trade.dart' as trade;
import 'catalog.dart';
import 'core.dart';

const maxAttachmentBytes = 10 * 1024 * 1024;
const attachmentTypes = ['.jpg', '.jpeg', '.png', '.gif', '.bmp', '.pdf', '.webp', '.tif', '.tiff'];

String _unitOf(Rec entry, Rec product) {
  final unit = (entry['unit'] as String?)?.isNotEmpty == true ? entry['unit']! as String : 'pack';
  if (!rules.saleUnits.contains(unit)) throw const ServiceError('Unknown sale unit.');
  if (unit == 'loose' && product['allowLoose'] != true) {
    throw ServiceError('${product['name']} can only be sold as a full pack.');
  }
  return unit;
}

/// Priced, checked bill lines from {productId, batchId, qty, unit, disc} requests (disc as typed, in %).
List<Rec> resolveLines(Repos r, Object? requested, {String? on}) {
  final entries = records(requested);
  if (entries.isEmpty) throw const ServiceError('Add at least one item to the bill.');
  final lines = <Rec>[];
  final used = <String, int>{};
  for (final entry in entries) {
    final qty = entry['qty'];
    if (qty is! int || qty < 1) throw const ServiceError('Each line needs a whole quantity of at least 1.');
    final found = r.products.get(entry['productId'] as String?);
    final product = found == null ? null : Product.fromJson(found);
    final batch = product?.batches.where((b) => b.id == entry['batchId']).firstOrNull;
    if (product == null || batch == null) throw const ServiceError('A selected product batch no longer exists.');
    if (rules.isExpired(batch.expiry, on: on)) throw ServiceError('${product.name} batch ${batch.batch} is expired.');
    final unit = _unitOf(entry, found!);
    final units = rules.baseQty(product, unit, qty);
    used[batch.id] = (used[batch.id] ?? 0) + units;
    if (used[batch.id]! > batch.stock) {
      throw ServiceError('Only ${rules.formatStock(batch.stock, product.packSize)} of ${product.name}'
          ' batch ${batch.batch} in stock.');
    }
    final disc = wrap(() => rules.validateLineDiscount(entry['disc'], product.maxDiscount, product.name));
    lines.add({'id': product.id, 'batchId': batch.id, 'name': product.name, 'batch': batch.batch,
        'expiry': batch.expiry, 'hsn': product.hsn, 'price': rules.unitPrice(product, unit), 'gst': product.gst,
        'qty': qty, 'unit': unit, 'unitsPerPack': product.packSize, 'baseQty': units,
        'unitLabel': rules.unitLabel(unit, product.packSize), 'disc': disc, 'costRate': batch.purchaseRate,
        'schedule': product.schedule});
  }
  return lines;
}

List<rules.CartLine> cartLines(Object? lines) => [for (final l in records(lines)) rules.CartLine.fromJson(l)];

/// An enabled offer that has not ended, or null.
Rec? activeOffer(List<Rec> offers, Object? offerId, {String? on}) {
  final day = on ?? today();
  return offers
      .where((o) => o['id'] == offerId && o['enabled'] == true && (o['end']! as String).compareTo(day) >= 0)
      .firstOrNull;
}

rules.BillDiscount? _offerDiscount(Rec? offer) =>
    offer == null ? null : rules.BillDiscount.of(offer['type']! as String, intOf(offer['discount']));

/// A typed bill discount ['percent' | 'fixed', amount as typed], checked.
rules.BillDiscount? _manualDiscount(Object? manual, {bool strict = true}) {
  if (manual is! List || manual.length != 2) return null;
  final kind = manual[0];
  Exact value;
  try {
    value = decimalNumber(manual[1]);
  } on FormatException {
    if (strict) throw const ServiceError('Enter a valid discount.');
    return null;
  }
  if (kind != 'percent' && kind != 'fixed' || value.isNegative || (kind == 'percent' && value > Exact.hundred)) {
    if (strict) throw const ServiceError('Enter a valid discount.');
    return null;
  }
  return rules.BillDiscount.typed(kind! as String, manual[1]);
}

class Draft {
  Draft(this.lines, this.totals, this.customer, this.doctor, this.earned);

  final List<Rec> lines;
  final rules.CartTotals totals;
  final Rec? customer;
  final Rec? doctor;
  final int earned;

  int get redeemed => totals.redeem;
}

Draft buildDraft(Repos r, Rec request, {String? on}) {
  final loyalty = LoyaltyRules.fromJson(r.settings.get('rules', defaultRules));
  final customerId = request['customerId'] as String?;
  final customer = customerId == null || customerId.isEmpty ? null : r.customers.get(customerId);
  if (customerId != null && customerId.isNotEmpty && customer == null) {
    throw const ServiceError('Selected customer was not found.');
  }
  final doctorId = request['doctorId'] as String?;
  final doctor = doctorId == null || doctorId.isEmpty ? null : r.doctors.get(doctorId);
  if (doctorId != null && doctorId.isNotEmpty && doctor == null) throw const ServiceError('Selected doctor was not found.');
  final lines = resolveLines(r, request['lines'], on: on);
  final offerId = request['offerId'];
  final offer = offerId == null || offerId == '' ? null : activeOffer(r.offers.all(), offerId, on: on);
  if (offerId != null && offerId != '' && offer == null) throw const ServiceError('The selected offer is not active.');
  final manual = _manualDiscount(request['manual']);
  final redeemWanted = isTruthy(request['redeem']) ? wrap(() => intOf(request['redeem'])) : 0;
  final buyer = customer == null ? null : Customer.fromJson(customer);
  if (buyer != null && redeemWanted > buyer.points) throw const ServiceError('The customer does not have that many points.');
  final totals = rules.cartTotals(cartLines(lines), loyalty, customer: buyer, offer: _offerDiscount(offer), manual: manual,
      redeemInput: redeemWanted);
  if (totals.total <= 0) throw const ServiceError('The bill total must be greater than zero.');
  return Draft(lines, totals, customer, doctor, rules.pointsEarned(totals, loyalty, buyer));
}

/// What the Drugs Rules ask of a bill of [lines] (records with name and schedule) for its doctor and customer.
ScheduleFindings findSchedules(Repos r, Iterable<Rec> lines, {Rec? doctor, Rec? customer, required bool hasPrescription,
    String? on}) => scheduleCheck(
        [for (final l in lines) (name: '${l['name'] ?? ''}', schedule: '${l['schedule'] ?? ''}')],
        doctor: doctor, customer: customer, hasPrescription: hasPrescription,
        store: StoreProfile.fromJson(r.settings.get('store', defaultStore)), on: on);

/// Refuses a bill that the Drugs Rules do not allow (Schedule H1 and X, and H for a strict store).
void checkSchedules(Repos r, Draft draft, {required bool hasPrescription, String? on}) {
  final found = findSchedules(r, draft.lines, doctor: draft.doctor, customer: draft.customer,
      hasPrescription: hasPrescription, on: on);
  if (found.errors.isNotEmpty) throw ServiceError(found.errors.join('\n'));
}

/// Today, or (administrators only) a date in the past year.
String billDate(Session session, Rec request) {
  final wanted = ((request['date'] as String?) ?? '').trim();
  if (wanted.isEmpty || wanted == today()) return today();
  if (!session.isAdmin) throw const ServiceError('Only an administrator can date a bill in the past.');
  return wrap(() => rules.validateBillDate(wanted));
}

/// (filename, bytes) of a prescription sent as {name, data}, checked for type and size.
(String, List<int>)? readAttachment(Object? source) {
  if (source == null || source == '') return null;
  if (source is! Map) throw const ServiceError('Send the prescription file itself, not a file path.');
  final rawName = '${source['name'] ?? ''}'.replaceAll('\\', '/');
  final name = rawName.split('/').last;
  final data = source['data'];
  if (data is! List<int>) throw const ServiceError('The prescription file could not be read.');
  final dot = name.lastIndexOf('.');
  final suffix = dot < 0 ? '' : name.substring(dot).toLowerCase();
  if (!attachmentTypes.contains(suffix)) throw const ServiceError('Attach a prescription image (JPG, PNG…) or PDF.');
  if (data.length > maxAttachmentBytes) {
    throw const ServiceError('Prescription file is larger than 10 MB; scan it at a lower resolution.');
  }
  return (name, data);
}

/// Save a sale and apply its stock and loyalty effects. Runs inside a write transaction.
Rec recordSale(Repos r, Draft draft, String payment, String status, Rec? soldBy,
    {Rec extra = const {}, String? on, (String, List<int>)? attachment}) {
  for (final line in draft.lines) {
    if (!r.products.decrementBatch(line['batchId']! as String, intOf(line['baseQty'] ?? line['qty']))) {
      throw ServiceError('Stock for ${line['name']} changed; please review the bill.');
    }
  }
  final customer = draft.customer == null ? null : r.customers.get(draft.customer!['id']! as String);
  final earned = draft.earned + (customer == null ? 0 : _refillsBought(r, customer, draft.lines));
  if (customer != null) {
    final points = intOf(customer['points']);
    if (points < draft.redeemed) throw const ServiceError("The customer's points changed; please review the bill.");
    final spent = intOf(customer['spent']) + draft.totals.total;
    r.customers.updateLoyalty(customer['id']! as String, points - draft.redeemed + earned, spent,
        intOf(customer['visits']) + 1, rules.tierFor(spent));
  }
  final store = r.settings.get('store', defaultStore);
  final seq = r.sales.maxSeq() + 1;
  final userId = soldBy?['userId'];
  final shift = userId is int ? r.shifts.openFor(userId) : null;
  final doctor = draft.doctor;
  final sale = <String, Object?>{
    'id': '${store['invoicePrefix']}-$seq', 'seq': seq, 'customerId': customer?['id'],
    'customerName': customer?['name'] ?? 'Walk-in customer', 'date': on ?? today(), 'total': draft.totals.total,
    'items': draft.lines.fold<int>(0, (sum, l) => sum + intOf(l['qty'])), 'payment': payment, 'status': status,
    'earned': earned, 'redeemed': draft.redeemed, 'soldBy': soldBy, 'lines': draft.lines,
    'totals': draft.totals.toJson(), 'doctorId': doctor?['id'], 'doctorName': doctor?['name'],
    'shiftId': shift?['id'], 'createdAt': nowStamp(), 'store': store,
    if (draft.lines.any((l) => l['schedule'] == 'H1' || l['schedule'] == 'X'))
      'register': {
        'patient': {'name': customer?['name'], 'address': customer?['address'], 'phone': customer?['phone']},
        'prescriber': {'name': doctor?['name'], 'registration': doctor?['registration'], 'address': doctor?['address']},
      },
    ...extra,
  };
  r.sales.add(sale);
  if (attachment != null) r.attachments.add('sale', sale['id']! as String, attachment.$1, attachment.$2, nowStamp());
  if (customer != null) _remindLater(r, customer, draft.lines, sale['id']! as String, sale['date']! as String);
  return r.sales.get(sale['id']! as String)!;
}

/// The customer bought medicines they had reminders for: those reminders are done. Gives the bonus points for
/// each one they had been sent, when the loyalty programme's refill rule is on.
int _refillsBought(Repos r, Rec customer, List<Rec> lines) {
  final rule = LoyaltyRules.fromJson(r.settings.get('rules', defaultRules)).refill;
  var bonus = 0;
  for (final productId in {for (final l in lines) l['id']! as String}) {
    final open = r.refills.open(customer['id']! as String, productId);
    if (rule && open.any((f) => f['status'] == 'sent')) bonus += refillBonusPoints;
    for (final f in open) {
      r.refills.setStatus(f['id']! as int, 'done');
    }
  }
  return bonus;
}

/// A reminder for each regular medicine on the bill (one with days per pack), due when what was bought runs out,
/// for a customer who agreed to WhatsApp reminders on a mobile number.
void _remindLater(Repos r, Rec customer, List<Rec> lines, String saleId, String date) {
  if (customer['whatsappOptIn'] != true || whatsappNumber('${customer['phone'] ?? ''}') == null) return;
  final units = <String, int>{};
  for (final l in lines) {
    units[l['id']! as String] = (units[l['id']] ?? 0) + intOf(l['baseQty'] ?? l['qty']);
  }
  for (final MapEntry(key: productId, value: bought) in units.entries) {
    final product = r.products.get(productId);
    final days = intOf(product?['refillDays']);
    if (product == null || days <= 0) continue;
    r.refills.add({'customerId': customer['id'], 'productId': productId, 'productName': product['name'],
        'saleId': saleId, 'dueDate': addDays(date, daysSupply(days, bought, intOf(product['unitsPerPack']))),
        'createdAt': nowStamp()});
  }
}

/// {line index: quantity already returned} over a sale's earlier returns.
Map<int, int> returnedQuantities(List<Rec> returns) {
  final done = <int, int>{};
  for (final ret in returns) {
    for (final line in records(ret['lines'])) {
      final index = intOf(line['index']);
      done[index] = (done[index] ?? 0) + intOf(line['qty']);
    }
  }
  return done;
}

class BillingService {
  BillingService(this.db, this.session);

  final Database db;
  final Session session;

  /// Totals for the cart as it stands. Unlike checkout it tolerates an empty cart and out-of-range line
  /// discounts, so the screen can show figures while the bill is being made.
  Rec quote(Rec request) => db.read((r) {
        final loyalty = LoyaltyRules.fromJson(r.settings.get('rules', defaultRules));
        final customerId = request['customerId'] as String?;
        final found = customerId == null || customerId.isEmpty ? null : r.customers.get(customerId);
        final lines = <rules.CartLine>[];
        for (final entry in records(request['lines'])) {
          final row = r.products.get(entry['productId'] as String?);
          if (row == null) continue;
          final product = Product.fromJson(row);
          final unit = entry['unit'] == 'loose' && product.allowLoose ? 'loose' : 'pack';
          int disc;
          try {
            disc = isTruthy(entry['disc']) ? decimalNumber(entry['disc']).times(100).roundHalfUp() : 0;
          } on FormatException {
            disc = 0;
          }
          disc = disc.clamp(0, product.maxDiscount.clamp(0, 10000));
          lines.add(rules.CartLine(qty: intOf(entry['qty']), price: rules.unitPrice(product, unit), gst: product.gst,
              disc: disc));
        }
        final offerId = request['offerId'];
        final offer = offerId == null || offerId == '' ? null : activeOffer(r.offers.all(), offerId);
        return rules.cartTotals(lines, loyalty, customer: found == null ? null : Customer.fromJson(found),
                offer: _offerDiscount(offer), manual: _manualDiscount(request['manual'], strict: false),
                redeemInput: intOf(request['redeem']))
            .toJson();
      });

  /// A Cash or Credit bill. Card and UPI go through [PaymentService].
  Rec checkout(Rec request, String payment) {
    final stamp = session.soldBy();
    if (payment != 'Cash' && payment != 'Credit') {
      throw const ServiceError('Card and UPI payments are completed through PhonePe.');
    }
    final on = billDate(session, request);
    final attachment = readAttachment(request['prescription']);
    return db.write((r) {
      final draft = buildDraft(r, request);
      if (payment == 'Credit' && draft.customer == null) throw const ServiceError('Select a customer for a credit sale.');
      checkSchedules(r, draft, hasPrescription: attachment != null, on: on);
      return recordSale(r, draft, payment, payment == 'Credit' ? 'Credit' : 'Paid', stamp, on: on, attachment: attachment);
    });
  }

  /// For the counter before checkout: {errors, warnings} under the Drugs Rules for the cart as it stands
  /// ({lines: [{productId}], doctorId, customerId, hasPrescription}). Unknown products are skipped.
  Rec scheduleCheck(Rec request) => db.read((r) {
        final lines = [for (final entry in records(request['lines'])) ?r.products.get(entry['productId'] as String?)];
        return findSchedules(r, lines, doctor: r.doctors.get(request['doctorId'] as String?),
            customer: r.customers.get(request['customerId'] as String?),
            hasPrescription: isTruthy(request['hasPrescription'])).toJson();
      });

  List<Rec> sales() => db.read((r) => r.sales.all());

  Rec sale(String saleId) => db.read((r) {
        final sale = r.sales.get(saleId);
        if (sale == null) throw const ServiceError('Invoice not found.');
        return {...sale, 'returns': r.saleReturns.forSale(saleId), 'attachments': r.attachments.forOwner('sale', saleId)};
      });

  /// Everything a printed invoice shows, with the GST split per line.
  Rec invoice(String saleId) {
    final (sale, store, bank, customer, attachments, returns) = db.read((r) {
      final sale = r.sales.get(saleId);
      if (sale == null) throw const ServiceError('Invoice not found.');
      // A bill prints the store details it was made under; bills from before version 2 use today's.
      final store = sale['store'] is Map ? recordOf(sale['store']) : r.settings.get('store', defaultStore);
      return (sale, store, r.settings.get('bank', defaultBank),
          r.customers.get(sale['customerId'] as String?), r.attachments.forOwner('sale', saleId), r.saleReturns.forSale(saleId));
    });
    if (records(sale['lines']).isEmpty || sale['totals'] == null) {
      throw const ServiceError('This is a sample transaction without line items, so it cannot be reprinted.');
    }
    final profile = StoreProfile.fromJson(store);
    final intra = rules.isIntraState(profile, customer == null ? null : Customer.fromJson(customer));
    var title = profile.gstin.isNotEmpty ? 'TAX INVOICE' : 'DEMO BILL · GSTIN NOT SET';
    if (sale['status'] == 'Cancelled') title = 'CANCELLED · $title';
    final totals = rules.CartTotals.fromJson(recordOf(sale['totals']));
    return {'sale': sale, 'store': store, 'bank': bank, 'customer': customer, 'intra': intra, 'title': title,
        'lines': [for (final l in rules.invoiceLines(cartLines(sale['lines']), totals, intra: intra)) l.toJson()],
        'hasBank': BankDetails.fromJson(bank).canReceive, 'attachments': attachments, 'returns': returns};
  }

  (String, List<int>) attachment(int attachmentId) {
    final found = db.read((r) => r.attachments.content(attachmentId));
    if (found == null) throw const ServiceError('Attachment not found.');
    return found;
  }

  Set<String> salesWithPrescription() => db.read((r) => r.attachments.owners('sale'));

  /// Cart lines for billing the same items again (current batches, earliest expiry first).
  Rec repeatRequest(String saleId) {
    final found = sale(saleId);
    final lines = records(found['lines']);
    if (lines.isEmpty) throw const ServiceError('This sample bill has no line items to repeat.');
    return {'customerId': found['customerId'], 'doctorId': found['doctorId'], 'items': [
      for (final l in lines) {'productId': l['id'], 'unit': l['unit'] ?? 'pack', 'qty': l['qty'], 'disc': l['disc'] ?? 0},
    ]};
  }

  // ---- cancellation and returns ----------------------------------------------

  /// Cancel a whole bill (administrators): stock goes back to its batches and loyalty is reversed.
  Rec cancel(String saleId) {
    final user = session.requireAdmin();
    final cancelled = db.write((r) {
      final sale = r.sales.get(saleId);
      if (sale == null) throw const ServiceError('Invoice not found.');
      if (sale['status'] == 'Cancelled') throw ServiceError('$saleId is already cancelled.');
      final lines = records(sale['lines']);
      if (lines.isEmpty) throw const ServiceError('Sample bills without line items cannot be cancelled.');
      if (r.saleReturns.forSale(saleId).isNotEmpty) {
        throw const ServiceError('Items from this bill were already returned; return the rest instead of cancelling.');
      }
      for (final line in lines) {
        if (!r.products.incrementBatch(line['batchId']! as String, intOf(line['baseQty'] ?? line['qty']))) {
          throw ServiceError('Batch ${line['batch']} of ${line['name']} no longer exists.');
        }
      }
      final customer = r.customers.get(sale['customerId'] as String?);
      if (customer != null) {
        final spent = intOf(customer['spent']) - intOf(sale['total']);
        final points = intOf(customer['points']) - intOf(sale['earned']) + intOf(sale['redeemed']);
        r.customers.updateLoyalty(customer['id']! as String, points < 0 ? 0 : points, spent < 0 ? 0 : spent,
            intOf(customer['visits']) - 1 < 0 ? 0 : intOf(customer['visits']) - 1, rules.tierFor(spent < 0 ? 0 : spent));
      }
      r.sales.cancel(saleId, user['username']! as String, nowStamp());
      r.refills.removeForSale(saleId);
      return r.sales.get(saleId)!;
    });
    String? note;
    if (cancelled['gateway'] == 'PhonePe') {
      note = 'This bill was paid through PhonePe: refund the customer from the PhonePe dashboard.';
    } else if (cancelled['payment'] == 'Cash') {
      note = 'Return ${inr(intOf(cancelled['total']))} in cash to the customer.';
    }
    return {'sale': cancelled, 'note': note};
  }

  /// Take back some items of a bill. [items] = [{index, qty}], qty in the bill's own unit.
  Rec returnItems(String saleId, List<Rec> items, {String refundMode = 'Cash'}) {
    final user = session.requireUser();
    if (!trade.refundModes.contains(refundMode)) throw const ServiceError('Choose how the refund is given.');
    final wanted = [
      for (final i in items)
        if (intOf(i['qty']) > 0) (intOf(i['index']), intOf(i['qty'])),
    ];
    if (wanted.isEmpty) throw const ServiceError('Enter a quantity to return for at least one item.');
    return db.write((r) {
      final sale = r.sales.get(saleId);
      if (sale == null || records(sale['lines']).isEmpty) throw const ServiceError('Invoice not found or has no line items.');
      if (sale['status'] == 'Cancelled') throw const ServiceError('This bill is cancelled.');
      if (refundMode == 'Adjust in credit' && sale['status'] != 'Credit') {
        throw const ServiceError("Only a credit bill can be adjusted against the customer's dues.");
      }
      // The GST split of the bill being returned: the store details it was made under.
      final store = StoreProfile.fromJson(
          sale['store'] is Map ? recordOf(sale['store']) : r.settings.get('store', defaultStore));
      final customer = r.customers.get(sale['customerId'] as String?);
      final totals = rules.CartTotals.fromJson(recordOf(sale['totals']));
      final priced = rules.invoiceLines(cartLines(sale['lines']), totals,
          intra: rules.isIntraState(store, customer == null ? null : Customer.fromJson(customer)));
      final done = returnedQuantities(r.saleReturns.forSale(saleId));
      // Points redeemed reduced what was actually paid, so refunds are scaled by total / gross.
      final scale = totals.gross == 0 ? Exact.one : Exact.integer(totals.total) / Exact.integer(totals.gross);
      final lines = <Rec>[];
      var refund = 0;
      for (final (index, qty) in wanted) {
        if (index < 0 || index >= priced.length) throw const ServiceError('Unknown bill line.');
        final line = priced[index];
        final details = line.line.details;
        final left = line.line.qty - (done[index] ?? 0);
        if (qty > left) throw ServiceError('Only $left of ${details['name']} can still be returned.');
        final amount = (Exact.integer(line.taxable + line.tax).times(qty).over(line.line.qty) * scale).roundHalfUp();
        final units = qty * (intOf(details['baseQty'] ?? line.line.qty) ~/ line.line.qty);
        if (!r.products.incrementBatch(details['batchId']! as String, units)) {
          throw ServiceError('Batch ${details['batch']} of ${details['name']} no longer exists.');
        }
        refund += amount;
        lines.add({'index': index, 'name': details['name'], 'batch': details['batch'], 'qty': qty,
            'unitLabel': details['unitLabel'] ?? '', 'amount': amount, 'batchId': details['batchId'], 'baseQty': units});
      }
      if (customer != null) {
        final spent = intOf(customer['spent']) - refund;
        final total = intOf(sale['total']);
        final lost = total == 0 ? 0 : (intOf(sale['earned']) * refund / total).floor();
        final points = intOf(customer['points']) - lost;
        r.customers.updateLoyalty(customer['id']! as String, points < 0 ? 0 : points, spent < 0 ? 0 : spent,
            intOf(customer['visits']), rules.tierFor(spent < 0 ? 0 : spent));
      }
      final seq = r.saleReturns.nextSeq();
      final shift = r.shifts.openFor(user['id']! as int);
      final record = <String, Object?>{'id': 'SR-$seq', 'seq': seq, 'saleId': saleId, 'customerId': sale['customerId'],
          'customerName': sale['customerName'], 'date': today(), 'refundMode': refundMode, 'total': refund,
          'lines': lines, 'shiftId': shift?['id'], 'createdBy': user['username'], 'createdAt': nowStamp()};
      r.saleReturns.add(record);
      return record;
    });
  }

  List<Rec> returns() => db.read((r) => r.saleReturns.all());

  /// The bill and its lines, each with how many can still be returned.
  (Rec, List<Rec>) returnable(String saleId) {
    final found = sale(saleId);
    final lines = records(found['lines']);
    if (lines.isEmpty) throw const ServiceError('This sample bill has no line items.');
    final done = returnedQuantities(records(found['returns']));
    return (found, [for (var i = 0; i < lines.length; i++) {...lines[i], 'index': i, 'left': intOf(lines[i]['qty']) - (done[i] ?? 0)}]);
  }
}

class DoctorService {
  DoctorService(this.db, this.session);

  final Database db;
  final Session session;

  List<Rec> list() => db.read((r) => r.doctors.all());

  Rec add(Rec data) {
    session.requireUser();
    final clean = wrap(() => trade.validateDoctor(data));
    return db.write((r) => r.doctors.get(r.doctors.add(clean.toJson(), nowStamp()))!);
  }

  /// Corrects a doctor's details, such as the registration and address the H1 register needs.
  Rec update(String doctorId, Rec data) {
    session.requireUser();
    final clean = wrap(() => trade.validateDoctor(data));
    return db.write((r) {
      if (r.doctors.get(doctorId) == null) throw const ServiceError('Doctor not found.');
      r.doctors.update(doctorId, clean.toJson());
      return r.doctors.get(doctorId)!;
    });
  }

  /// Doctors with the number of bills and the value written against their prescriptions.
  List<Rec> summary() {
    final (doctors, sales) = db.read((r) => (r.doctors.all(), r.sales.all()));
    return [
      for (final d in doctors)
        () {
          final mine = sales.where((s) => s['doctorId'] == d['id'] && s['status'] != 'Cancelled');
          return {...d, 'bills': mine.length, 'value': mine.fold<int>(0, (sum, s) => sum + intOf(s['total']))};
        }(),
    ];
  }
}

/// Customers who buy on credit: what they owe, and money received from them.
class CreditService {
  CreditService(this.db, this.session);

  final Database db;
  final Session session;

  Map<String, Rec> _balances(Repos r) {
    final sales = r.sales.all();
    final returns = r.saleReturns.all();
    final payments = r.ledger.all('customer');
    final result = <String, Rec>{};
    for (final c in r.customers.all()) {
      final id = c['id'];
      final mine = sales.where((s) => s['customerId'] == id).toList();
      final balance = trade.customerBalance(mine, returns.where((x) => x['customerId'] == id).toList(),
          payments.where((p) => p['partyId'] == id).toList());
      final creditBills = mine.where((s) => s['status'] == 'Credit').toList();
      final dates = creditBills.map((s) => s['date']! as String).toList()..sort();
      result[id! as String] = {'customer': c, 'balance': balance, 'creditBills': creditBills.length,
          'oldest': dates.isEmpty ? '' : dates.first};
    }
    return result;
  }

  List<Rec> balances() => db.read((r) =>
      _balances(r).values.where((b) => intOf(b['balance']) > 0 || intOf(b['creditBills']) > 0).toList());

  int totalDue() => db.read((r) => _balances(r).values.fold<int>(0, (sum, b) {
        final balance = intOf(b['balance']);
        return sum + (balance > 0 ? balance : 0);
      }));

  Rec collect(String customerId, Object? amount, Object? mode, [Object? note = '']) {
    final user = session.requireUser();
    final (paise, how, text) = wrap(() => trade.validatePayment(amount, mode, note));
    return db.write((r) {
      final entry = _balances(r)[customerId];
      if (entry == null) throw const ServiceError('Customer not found.');
      final balance = intOf(entry['balance']);
      final name = recordOf(entry['customer'])['name'];
      if (paise > balance) throw ServiceError('$name owes only ${inr(balance)}.');
      final shift = r.shifts.openFor(user['id']! as int);
      r.ledger.add({'partyType': 'customer', 'partyId': customerId, 'partyName': name, 'date': today(),
          'amount': paise, 'mode': how, 'note': text, 'shiftId': shift?['id'], 'createdBy': user['username'],
          'createdAt': nowStamp()});
      return _balances(r)[customerId]!;
    });
  }

  List<Rec> payments() => db.read((r) => r.ledger.all('customer'));
}
