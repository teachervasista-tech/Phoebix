// Stock transfers: the owner asks the head office (the real server, in memory) to move stock from Main to KPHB;
// Main fetches it, dispatches it and its stock goes down; KPHB fetches it, receives it and its stock goes up.
import 'package:flutter_test/flutter_test.dart';
import 'package:phoebix/services/container.dart';
import 'package:phoebix/services/core.dart';
import 'package:phoebix_core/json.dart';
import 'package:phoebix_core/rules.dart' show isExpired;
import 'package:phoebix_hq_server/store.dart';
import 'package:phoebix_sync_protocol/sync_protocol.dart';

import 'hq_test.dart' show branch;
import 'hq_support.dart';

/// Two branches of one pharmacy, connected, and its owner signed in at the head office.
class Chain {
  Chain._(this.hq, this.main, this.kphb, this.owner);

  static Future<Chain> make() async {
    final hq = Hq();
    final main = await branch(hq);
    await main.hq.enrol(server, hq.code(branch: 'Main'));
    final kphb = await branch(hq);
    await kphb.hq.enrol(server, hq.code(branch: 'KPHB'));
    final temporary = await hq.store.addOwner(hq.org, 'ravi', 'Ravi Kumar');
    final (_, owner) = await hq.store.login('ravi', temporary);
    return Chain._(hq, main, kphb, owner);
  }

  final Hq hq;
  final Services main;
  final Services kphb;
  final Owner owner;

  String id(String name) => hq.store.branches(hq.org).firstWhere((b) => b['name'] == name)['id']! as String;

  /// The owner asks for [units] base units of [productId] to go from Main to KPHB.
  Json ask(String productId, int units) => hq.store.createTransfer(owner, from: id('Main'), to: id('KPHB'),
      lines: [{'productId': productId, 'units': units}]);

  /// What the owner sees of [transfer] now.
  Json atHq(Json transfer) => hq.store.transferFor(owner, transfer['id']! as String);
}

/// [svc]'s stock of the product called [name], in base units (both branches start from the same sample shop).
int stockOf(Services svc, String name) =>
    svc.inventory.products().firstWhere((p) => p['name'] == name)['stock']! as int;

void main() {
  test('Main dispatches what the owner asked for, KPHB receives it, and everyone sees how it went', () async {
    final chain = await Chain.make();
    int sendable(Json p) => [
          for (final b in p.objects('batches')) if (!isExpired(b.str('expiry'))) b.integer('stock'),
        ].fold(0, (a, b) => a + b);
    final product = chain.main.inventory.products().firstWhere((p) => sendable(p) >= 6);
    final name = product['name']! as String;
    final (mainBefore, kphbBefore) = (stockOf(chain.main, name), stockOf(chain.kphb, name));
    final transfer = chain.ask(product['id']! as String, 6);

    expect(chain.main.transfers.summary(), containsPair('toDispatch', 0), reason: 'not fetched yet');
    await chain.main.hq.pushPending();
    expect(chain.main.transfers.summary(), containsPair('toDispatch', 1));
    await chain.kphb.hq.pushPending();
    expect(chain.kphb.transfers.list(), isEmpty, reason: 'KPHB hears of it once it is on its way');

    final id = transfer['id']! as String;
    expect(() => chain.main.transfers.dispatch(id, [7]), throwsA(isA<ServiceError>()), reason: 'more than asked for');
    final sent = chain.main.transfers.dispatch(id, [5]);
    expect(sent['status'], TransferStatus.inTransit);
    expect(stockOf(chain.main, name), mainBefore - 5);
    expect(() => chain.main.transfers.dispatch(id, [5]), throwsA(isA<ServiceError>()), reason: 'only once');
    await chain.main.hq.pushPending();
    expect(chain.atHq(transfer), containsPair('status', TransferStatus.inTransit));
    expect(chain.atHq(transfer), containsPair('dispatchedBy', 'admin'));

    await chain.kphb.hq.pushPending();
    final incoming = chain.kphb.transfers.list().single;
    expect((incoming['direction'], incoming['status'], incoming['fromName']), ('in', TransferStatus.inTransit, 'Main'));
    // One unit short: all of every batch sent but the first, which arrives one less.
    final arrived = [for (final line in incoming.objects('sent')) line.integer('units')];
    arrived[0] -= 1;
    final got = arrived.fold(0, (a, b) => a + b);
    expect(got, 4);
    chain.kphb.transfers.receive(id, arrived);
    expect(stockOf(chain.kphb, name), kphbBefore + got);
    expect(() => chain.kphb.transfers.receive(id, arrived), throwsA(isA<ServiceError>()), reason: 'only once');
    await chain.kphb.hq.pushPending();
    expect(chain.atHq(transfer), containsPair('status', TransferStatus.received));
    expect(chain.atHq(transfer)['received'], [for (final (i, u) in arrived.indexed) {'line': i, 'units': u}]);

    await chain.main.hq.pushPending();
    expect(chain.main.transfers.list().single, containsPair('status', TransferStatus.received),
        reason: 'Main sees it arrived');
    expect(chain.main.transfers.summary(), containsPair('toDispatch', 0));
  });

  test('a product KPHB does not stock is created there, in the same batch', () async {
    final chain = await Chain.make();
    final added = chain.main.inventory.addProduct({
      'name': 'Rare Syrup 100ml', 'category': 'Syrups', 'price': 120, 'mrp': 150, 'gst': 12, 'barcode': '8909999000011',
      'stock': 4, 'batch': 'RS01', 'expiry': '2030-03-01',
    });
    await chain.main.hq.pushPending(); // the owner sees only what a branch has sent
    final transfer = chain.ask(added['id']! as String, 3);
    await chain.main.hq.pushPending();
    chain.main.transfers.dispatch(transfer['id']! as String, [3]);
    await chain.main.hq.pushPending();
    await chain.kphb.hq.pushPending();
    chain.kphb.transfers.receive(transfer['id']! as String, [3]);

    final arrived = chain.kphb.inventory.products().firstWhere((p) => p['barcode'] == added['barcode']);
    expect((arrived['name'], arrived['stock'], arrived['batch'], arrived['expiry']), ('Rare Syrup 100ml', 3, 'RS01', '2030-03-01'));
  });

  test('a cancelled transfer cannot be dispatched; a single shop has no transfers', () async {
    final chain = await Chain.make();
    final product = chain.main.inventory.products().firstWhere((p) => (p['stock']! as int) > 0);
    final transfer = chain.ask(product['id']! as String, 1);
    await chain.main.hq.pushPending();
    chain.hq.store.cancelTransfer(chain.owner, transfer['id']! as String);
    await chain.main.hq.pushPending();
    expect(chain.main.transfers.list().single, containsPair('status', TransferStatus.cancelled));
    expect(() => chain.main.transfers.dispatch(transfer['id']! as String, [1]),
        throwsA(isA<ServiceError>().having((e) => e.message, 'message', contains('cancelled'))));

    final single = await branch(Hq());
    expect(single.transfers.summary(), containsPair('connected', false));
    expect(chain.kphb.transfers.summary(), containsPair('connected', true));
  });
}
