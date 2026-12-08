/// Stock transfers with the other branches of the head office. The owner asks for one in the owner app; it
/// arrives here with the head office's commands (services/hq.dart):
/// * an outgoing one is dispatched: staff confirm what they send (no more than asked for), and the stock leaves
///   its batches, soonest expiry first, expired batches never;
/// * an incoming one is received: staff confirm what arrived (no more than was sent), and it is added as the same
///   batches. A product this branch does not have (by central product, else by barcode, else by name) is created
///   from the sender's details.
/// What this branch did reaches the head office with its next push.
library;

import 'package:phoebix_core/models.dart';
import 'package:phoebix_core/rules.dart' as rules;
import 'package:phoebix_core/text.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart' show TransferStatus;

import '../data/database.dart';
import 'core.dart';

class TransferService {
  TransferService(this.db, this.session, {this.changed});

  final Database db;
  final Session session;

  /// Called after this branch moved a transfer on, so it is sent to the head office now.
  final void Function()? changed;

  /// Whether this PC is connected to a head office (only then are there transfers).
  bool get connected => db.read((r) => r.settings.has('hq') && '${r.settings.get('hq', const {})['token'] ?? ''}'.isNotEmpty);

  /// For the menu: whether there are transfers here at all, and how many wait for this branch.
  Rec summary() {
    session.requireUser();
    final all = db.read((r) => r.transfers.all());
    return {
      'connected': connected || all.isNotEmpty,
      'toDispatch': all.where((t) => t['direction'] == 'out' && t['status'] == TransferStatus.requested).length,
      'toReceive': all.where((t) => t['direction'] == 'in' && t['status'] == TransferStatus.inTransit).length,
    };
  }

  /// Every transfer, newest first.
  List<Rec> list() {
    session.requireUser();
    return db.read((r) => r.transfers.all());
  }

  /// [units][i] base units of requested line i are sent (0: none of it). Gives the transfer.
  Rec dispatch(String id, List<Object?> units) {
    final user = session.requireUser();
    final result = db.write((r) {
      final transfer = r.transfers.get(id);
      if (transfer == null || transfer['direction'] != 'out') throw const ServiceError('Transfer not found.');
      switch (transfer['status']) {
        case TransferStatus.cancelled:
          throw const ServiceError('The owner cancelled this transfer. Nothing needs to be sent.');
        case TransferStatus.inTransit || TransferStatus.received:
          throw const ServiceError('This transfer was already dispatched.');
      }
      final lines = records(transfer['lines']);
      final counts = _counts(units, lines.length);
      final sent = <Rec>[];
      for (final (i, line) in lines.indexed) {
        final want = counts[i];
        if (want == 0) continue;
        final asked = intOf(line['units']);
        final found = r.products.get('${line['productId']}');
        final name = found?['name'] ?? line['name'];
        if (want > asked) {
          throw ServiceError('$name: send at most the ${rules.formatStock(asked, intOf(line['unitsPerPack'], 1))} asked for.');
        }
        if (found == null) throw ServiceError('$name is no longer in this branch\'s products.');
        final product = Product.fromJson(found);
        var left = want;
        final usable = product.batches.where((b) => b.stock > 0 && !rules.isExpired(b.expiry)).toList();
        if (usable.fold(0, (sum, b) => sum + b.stock) < want) {
          throw ServiceError('${product.name}: only ${rules.formatStock(usable.fold(0, (sum, b) => sum + b.stock), product.packSize)} '
              'in stock that has not expired.');
        }
        for (final batch in usable) {
          if (left == 0) break;
          final take = batch.stock < left ? batch.stock : left;
          if (!r.products.decrementBatch(batch.id, take)) throw ServiceError('${product.name}: the stock changed. Try again.');
          left -= take;
          final raw = records(found['batches']).firstWhere((b) => b['id'] == batch.id);
          sent.add({
            'line': i, 'productId': product.id, 'name': product.name, 'brand': found['brand'],
            'category': found['category'], 'hsn': found['hsn'], 'price': found['price'], 'mrp': found['mrp'],
            'gst': found['gst'], 'unitsPerPack': product.packSize, 'allowLoose': found['allowLoose'],
            'barcode': found['barcode'] ?? '', 'manufacturer': found['manufacturer'] ?? '',
            'composition': found['composition'] ?? '', 'batch': batch.batch, 'expiry': batch.expiry, 'units': take,
            'purchaseRate': intOf(raw['purchaseRate']), 'centralId': found['centralId'] ?? '',
          });
        }
      }
      if (sent.isEmpty) throw const ServiceError('Enter what you are sending.');
      r.transfers.dispatched(id, sent, '${user['username']}', nowStamp());
      return r.transfers.get(id)!;
    });
    changed?.call();
    return result;
  }

  /// [units][i] base units of sent line i arrived (0: none). Gives the transfer.
  Rec receive(String id, List<Object?> units) {
    final user = session.requireUser();
    final result = db.write((r) {
      final transfer = r.transfers.get(id);
      if (transfer == null || transfer['direction'] != 'in') throw const ServiceError('Transfer not found.');
      if (transfer['status'] == TransferStatus.received) throw const ServiceError('This transfer was already received.');
      if (transfer['status'] != TransferStatus.inTransit) throw const ServiceError('This transfer has not been sent yet.');
      final sent = records(transfer['sent']);
      final counts = _counts(units, sent.length);
      final received = <Rec>[];
      for (final (i, line) in sent.indexed) {
        final got = counts[i];
        final sentUnits = intOf(line['units']);
        final perPack = intOf(line['unitsPerPack'], 1);
        if (got > sentUnits) {
          throw ServiceError('${line['name']}: ${rules.formatStock(sentUnits, perPack)} were sent; enter no more.');
        }
        received.add({'line': i, 'units': got});
        if (got == 0) continue;
        final product = _productFor(r, line);
        final here = intOf(product['unitsPerPack'], 1);
        var units = got;
        if (here != perPack) {
          if (got % perPack != 0) {
            throw ServiceError('${line['name']}: packs of $perPack were sent but this branch keeps packs of $here; '
                'receive whole packs.');
          }
          units = got ~/ perPack * here;
        }
        final batch = records(product['batches'])
            .where((b) => b['batch'] == line['batch'] && b['expiry'] == line['expiry'])
            .firstOrNull;
        final productId = '${product['id']}';
        if (batch != null) {
          r.products.incrementBatch('${batch['id']}', units);
        } else {
          r.products.addBatch(r.products.nextBatchId(productId), productId, '${line['batch']}', '${line['expiry']}', units,
              purchaseRate: intOf(line['purchaseRate']));
        }
      }
      r.transfers.received(id, received, '${user['username']}', nowStamp());
      return r.transfers.get(id)!;
    });
    changed?.call();
    return result;
  }

  /// This branch's product for a sent [line]: by central product, else by barcode, else by name, else a new one
  /// from the sender's details.
  static Rec _productFor(Repos r, Rec line) {
    final barcode = '${line['barcode'] ?? ''}'.trim();
    final central = '${line['centralId'] ?? ''}';
    final found = r.products.byCentral(central) ??
        (barcode.isEmpty ? null : r.products.byBarcode(barcode)) ??
        r.products.byName('${line['name']}');
    if (found != null) return found;
    final id = r.products.newId();
    r.products.add({
      'id': id, 'name': line['name'], 'brand': line['brand'], 'category': line['category'], 'hsn': line['hsn'],
      'price': line['price'], 'mrp': line['mrp'], 'gst': line['gst'], 'unitsPerPack': line['unitsPerPack'],
      'allowLoose': line['allowLoose'], 'barcode': barcode, 'manufacturer': line['manufacturer'],
      'composition': line['composition'], 'centralId': central,
    });
    return r.products.get(id)!;
  }

  /// [units] as [length] whole numbers of at least 0.
  static List<int> _counts(List<Object?> units, int length) {
    if (units.length != length) throw const ServiceError('Enter a quantity for each line.');
    try {
      final counts = [for (final u in units) u == null || u == '' ? 0 : wholeNumber(u)];
      if (counts.any((c) => c < 0)) throw const ServiceError('Quantities cannot be negative.');
      return counts;
    } on FormatException {
      throw const ServiceError('Quantities must be whole numbers.');
    }
  }
}
