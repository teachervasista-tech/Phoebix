/// What a Phoebix branch and the head-office (HQ) server say to each other.
///
/// * Enrolment: the owner gets a one-time code from Vasista Tech (later from the owner app). The branch sends it
///   once with [EnrolRequest] and gets a branch id and a token ([EnrolReply]); the token goes with every push.
/// * Pushing: the branch sends what changed since its last push as [Change]s, each the row's state at the time of
///   sending, oldest first. The server answers how far it has stored ([PushReply.ackedThrough]); the branch then
///   forgets those changes. Sending the same changes again is harmless: the server keeps a row's latest state.
/// * A push with [PushRequest.reset] replaces everything the server holds for the branch: the branch sends it
///   first when it starts over (on enrolment, after a restore from a backup).
/// * Commands: after each push the branch fetches what the head office asks of it ([Command]s, such as a stock
///   transfer to dispatch or receive) and confirms each once it has stored it. The branch acts on a command through
///   its own services, and what it did reaches the head office in its next push, like any other change.
///
/// Every request carries [protocolHeader]. The server accepts this version and the one before it, so branches,
/// server and owner app can be updated in any order; an older branch is told to update and keeps billing.
library;

/// Raise when a message changes shape; keep the server accepting the version before it.
const protocolVersion = 1;
const protocolHeader = 'x-phoebix-protocol';

const enrolPath = '/v1/enrol';
const pushPath = '/v1/sync/push';

/// GET with the branch's token: up to [maxCommandsPerPull] [Command]s not yet confirmed, oldest first, as
/// {commands: [...]}. POST [commandsAckPath] {ids: [...]} confirms them; they are not sent again.
const commandsPath = '/v1/sync/commands';
const commandsAckPath = '/v1/sync/commands/ack';
const maxCommandsPerPull = 100;

/// DELETE with the branch's token: the branch disconnects and its token stops working.
const branchPath = '/v1/branch';
const healthPath = '/v1/health';

/// The owner app's routes, all JSON, all but login with `Authorization: Bearer` and the session token:
///     POST login {username, password} -> {token, user}       POST logout
///     POST password {current, next} -> {user}                 GET me -> {user, branches}
///     GET dashboard?day=YYYY-MM-DD                            GET branches/ID?day=YYYY-MM-DD
///     GET stock?q=&filter=low|expiring                        GET sales?start=YYYY-MM-DD&end=YYYY-MM-DD
///     GET transfers?status=                                   POST transfers {from, to, note, lines: [{productId, units}]}
///     GET transfers/ID                                        POST transfers/ID/cancel
///     GET transfer-stock?from=BRANCH&q= (what the branch can send)
///     GET products?q= (the central list)                       POST products {product form} (a new one)
///     GET products/ID (with each branch's price)               POST products/ID {product form}
///     POST products/import {branch} (the central list from a branch's products)
///     GET users (each branch's staff)                          POST users {branch, username, name, role} -> {password}
///     POST users/BRANCH/USERNAME/active {active}               POST users/BRANCH/USERNAME/password -> {password}
/// The day is the owner's own date, so 'today' is theirs and not the server's.
const ownerPath = '/v1/owner';

/// [text] as a head-office address ('https://hq.example.com'), or throws [ProtocolError] with a message for the
/// person typing it. Plain http is allowed only on this computer, for trying a server out. The branch app and the
/// owner app both check addresses with this.
String headOfficeAddress(String? text) {
  final trimmed = (text ?? '').trim().replaceFirst(RegExp(r'/+$'), '');
  final uri = Uri.tryParse(trimmed);
  if (trimmed.isEmpty || uri == null || uri.host.isEmpty || uri.hasQuery || uri.hasFragment) {
    throw const ProtocolError('Enter the head-office address, such as https://hq.example.com.');
  }
  final local = const {'localhost', '127.0.0.1', '::1'}.contains(uri.host);
  if (uri.scheme != 'https' && !(uri.scheme == 'http' && local)) {
    throw const ProtocolError('The head-office address must start with https://.');
  }
  return trimmed;
}

/// The most changes one push may carry.
const maxChangesPerPush = 500;

/// The Keygen entitlement a licence needs before its PC may connect to a head office.
const multiBranchEntitlement = 'MULTI_BRANCH';

/// What a branch sends. These names are part of the protocol: add new ones, never rename.
abstract final class Entity {
  static const user = 'user';
  static const product = 'product';
  static const batch = 'batch';
  static const customer = 'customer';
  static const offer = 'offer';
  static const doctor = 'doctor';
  static const distributor = 'distributor';
  static const sale = 'sale';
  static const saleReturn = 'sale_return';
  static const purchase = 'purchase';
  static const purchaseReturn = 'purchase_return';
  static const ledgerPayment = 'ledger_payment';
  static const shift = 'shift';

  /// The store profile (name, branch, address, GSTIN, drug licence): one record, id 'store'.
  static const store = 'store';

  /// A stock transfer as the branch knows it ([TransferStatus]): only branches of a head office that sends
  /// transfers have any, so an older server never receives one.
  static const transfer = 'transfer';

  static const all = {
    user, product, batch, customer, offer, doctor, distributor, sale, saleReturn, purchase, purchaseReturn,
    ledgerPayment, shift, store, transfer,
  };
}

/// What a [Command] asks. A branch leaves a kind it does not know unconfirmed, so an update can still act on it.
abstract final class CommandKind {
  /// data: the transfer as the head office holds it (see [TransferStatus]). The sending branch dispatches a
  /// requested one; the receiving branch receives one in transit; either one notes a cancelled or received one.
  static const transfer = 'transfer';

  /// data: a product of the head office's central list, as [CentralProduct] gives it. The branch links it to its
  /// own product (the one already linked, else [CentralProduct.productId], else by barcode, else by name) or adds
  /// it with no stock, and takes its details. It keeps its own price when it chose to.
  static const product = 'product';

  /// data: a change to one of the branch's staff accounts, as [BranchUser] describes it.
  static const user = 'user';

  static const all = {transfer, product, user};
}

/// The fields of a [CommandKind.user] command. The account is named by its username, which is unique at a branch.
abstract final class BranchUser {
  static const action = 'action';
  static const username = 'username';

  /// A new account: [username], 'name', 'role' (admin or staff) and [passwordHash]. A username the branch already
  /// has is left alone.
  static const add = 'add';

  /// Switched off or on: 'active' (true or false). The branch keeps at least one active administrator.
  static const setActive = 'active';

  /// A new temporary password: [passwordHash].
  static const resetPassword = 'password';

  /// A hash of the temporary password the head office gave the owner (phoebix_core's hashPassword). The person must
  /// choose their own at their first sign-in. The head office forgets it once the branch confirms the command.
  static const passwordHash = 'passwordHash';

  static const actions = {add, setActive, resetPassword};
}

/// The fields of a central product in a [CommandKind.product] command. Prices are paise per pack.
abstract final class CentralProduct {
  /// The head office's id for the product ('CP-0001'); the branch keeps it on its product.
  static const id = 'centralId';

  /// The branch's own product the head office matched it to when it sent the command, or absent.
  static const productId = 'productId';

  static const details = [
    'name', 'brand', 'category', 'hsn', 'gst', 'price', 'mrp', 'unitsPerPack', 'allowLoose', 'barcode',
    'manufacturer', 'composition',
  ];
}

/// Where a stock transfer stands. It only moves forward: requested → in transit → received, or requested →
/// cancelled. What left the shelf wins: a transfer dispatched before the branch heard it was cancelled goes on.
abstract final class TransferStatus {
  /// Created in the owner app; the sending branch has not dispatched it yet.
  static const requested = 'requested';

  /// Dispatched: the stock left the sending branch.
  static const inTransit = 'in_transit';

  /// Received: the stock was added at the receiving branch, perhaps less than was sent.
  static const received = 'received';
  static const cancelled = 'cancelled';

  static const all = [requested, inTransit, received, cancelled];

  /// How far along [status] is; a branch never moves a transfer back.
  static int rank(String status) => switch (status) {
        requested => 0,
        cancelled => 1,
        inTransit => 2,
        received => 3,
        _ => -1,
      };
}

/// A message that does not follow the protocol.
class ProtocolError implements Exception {
  const ProtocolError(this.message);

  final String message;

  @override
  String toString() => message;
}

Map<String, Object?> _map(Object? value, String what) {
  if (value is Map) return value.cast<String, Object?>();
  throw ProtocolError('$what must be an object.');
}

String _text(Map<String, Object?> json, String key, {int max = 200}) {
  final value = json[key];
  if (value is! String || value.isEmpty) throw ProtocolError('$key is missing.');
  if (value.length > max) throw ProtocolError('$key is too long.');
  return value;
}

int _int(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is int) return value;
  throw ProtocolError('$key must be a whole number.');
}

/// One changed record: its state now ([data]), or that it was deleted ([deleted]).
class Change {
  const Change({required this.seq, required this.entity, required this.id, required this.at, this.data});

  /// A deleted record.
  const Change.deleted({required this.seq, required this.entity, required this.id, required this.at}) : data = null;

  factory Change.fromJson(Object? value) {
    final json = _map(value, 'A change');
    final entity = _text(json, 'entity', max: 40);
    if (!Entity.all.contains(entity)) throw ProtocolError("Unknown entity '$entity'.");
    final op = json['op'];
    if (op != 'upsert' && op != 'delete') throw const ProtocolError("op must be 'upsert' or 'delete'.");
    return Change(
      seq: _int(json, 'seq'),
      entity: entity,
      id: _text(json, 'id'),
      at: _text(json, 'at', max: 40),
      data: op == 'delete' ? null : _map(json['data'], 'data'),
    );
  }

  /// The branch's own order for its changes; only increases.
  final int seq;
  final String entity;
  final String id;

  /// When the branch recorded the change (UTC, ISO 8601).
  final String at;

  /// The record's columns; null for a deleted record.
  final Map<String, Object?>? data;

  bool get deleted => data == null;

  Map<String, Object?> toJson() => {
        'seq': seq, 'entity': entity, 'id': id, 'op': deleted ? 'delete' : 'upsert', 'at': at,
        if (!deleted) 'data': data,
      };
}

class PushRequest {
  const PushRequest(this.changes, {this.reset = false});

  factory PushRequest.fromJson(Object? value) {
    final json = _map(value, 'The request');
    final list = json['changes'];
    if (list is! List) throw const ProtocolError('changes must be a list.');
    if (list.length > maxChangesPerPush) throw const ProtocolError('Too many changes in one push.');
    return PushRequest([for (final c in list) Change.fromJson(c)], reset: json['reset'] == true);
  }

  final List<Change> changes;

  /// Forget everything held for this branch before storing [changes].
  final bool reset;

  /// The highest [Change.seq] sent; 0 for none.
  int get lastSeq => changes.fold(0, (top, c) => c.seq > top ? c.seq : top);

  Map<String, Object?> toJson() => {'reset': reset, 'changes': [for (final c in changes) c.toJson()]};
}

class PushReply {
  const PushReply(this.ackedThrough);

  factory PushReply.fromJson(Object? value) => PushReply(_int(_map(value, 'The reply'), 'ackedThrough'));

  /// Every change up to this seq is stored.
  final int ackedThrough;

  Map<String, Object?> toJson() => {'ackedThrough': ackedThrough};
}

/// Something the head office asks of one branch.
class Command {
  const Command({required this.id, required this.kind, required this.data});

  factory Command.fromJson(Object? value) {
    final json = _map(value, 'A command');
    return Command(id: _int(json, 'id'), kind: _text(json, 'kind', max: 40), data: _map(json['data'], 'data'));
  }

  /// The server's number for it, to confirm it with.
  final int id;
  final String kind;
  final Map<String, Object?> data;

  Map<String, Object?> toJson() => {'id': id, 'kind': kind, 'data': data};
}

/// The commands in a reply to GET [commandsPath].
List<Command> commandsFromJson(Object? value) {
  final list = _map(value, 'The reply')['commands'];
  if (list is! List) throw const ProtocolError('commands must be a list.');
  return [for (final c in list) Command.fromJson(c)];
}

/// The ids in a POST to [commandsAckPath].
List<int> ackedFromJson(Object? value) {
  final list = _map(value, 'The request')['ids'];
  if (list is! List || list.any((id) => id is! int)) throw const ProtocolError('ids must be a list of numbers.');
  if (list.length > maxCommandsPerPull) throw const ProtocolError('Too many ids.');
  return list.cast<int>();
}

class EnrolRequest {
  const EnrolRequest({required this.code, required this.branchName, required this.appVersion});

  factory EnrolRequest.fromJson(Object? value) {
    final json = _map(value, 'The request');
    return EnrolRequest(code: _text(json, 'code', max: 40), branchName: _text(json, 'branchName'),
        appVersion: _text(json, 'appVersion', max: 40));
  }

  final String code;

  /// The branch's own name for itself (its store profile); the code may name it instead.
  final String branchName;
  final String appVersion;

  Map<String, Object?> toJson() => {'code': code, 'branchName': branchName, 'appVersion': appVersion};
}

class EnrolReply {
  const EnrolReply({required this.orgId, required this.orgName, required this.branchId, required this.branchName,
      required this.token});

  factory EnrolReply.fromJson(Object? value) {
    final json = _map(value, 'The reply');
    return EnrolReply(orgId: _text(json, 'orgId'), orgName: _text(json, 'orgName'), branchId: _text(json, 'branchId'),
        branchName: _text(json, 'branchName'), token: _text(json, 'token'));
  }

  final String orgId;
  final String orgName;
  final String branchId;
  final String branchName;

  /// Sent as `Authorization: Bearer TOKEN` with every push. The server keeps only its hash.
  final String token;

  Map<String, Object?> toJson() =>
      {'orgId': orgId, 'orgName': orgName, 'branchId': branchId, 'branchName': branchName, 'token': token};
}

// ---- enrolment codes ----------------------------------------------------------------------------------------

/// Letters and digits that cannot be mistaken for each other when read out or typed (no 0/O, 1/I/L).
const enrolCodeAlphabet = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
const enrolCodeLength = 9;

/// [code] as typed (any case, spaces or dashes) in its stored form, or null when it cannot be a code.
String? normaliseEnrolCode(String code) {
  final plain = code.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
  if (plain.length != enrolCodeLength) return null;
  for (final c in plain.split('')) {
    if (!enrolCodeAlphabet.contains(c)) return null;
  }
  return plain;
}

/// '7K4Q2M95X' → '7K4-Q2M-95X', to read out.
String formatEnrolCode(String code) =>
    [for (var i = 0; i < code.length; i += 3) code.substring(i, i + 3 > code.length ? code.length : i + 3)].join('-');
