part of 'store.dart';

/// The most lines one transfer may carry.
const maxTransferLines = 100;

/// Stock transfers between the branches of one pharmacy, and the commands that carry them to the branches.
///
/// The owner app creates a transfer (requested) and the sending branch gets a command. When that branch's push
/// shows it dispatched (in transit, with the batches that left), the receiving branch gets a command with them;
/// when the receiving branch's push shows it received, the sending branch is told. A transfer only moves forward
/// (TransferStatus.rank), and a push decides over a cancel: what left the shelf left.
extension Transfers on HqStore {
  /// A new transfer from the branch [from] to [to] of [owner]'s pharmacy: [lines] are {productId, units}, the
  /// product as the sending branch knows it and base units. Checked against the sending branch's stock at its
  /// last push. Gives the transfer.
  Map<String, Object?> createTransfer(Owner owner, {required Object? from, required Object? to, required Object? lines,
      Object? note}) {
    final visible = {for (final b in branchesFor(owner)) b['id']: b};
    if (from is! String || !visible.containsKey(from)) throw const Refusal(400, 'Choose the branch to send from.');
    if (to is! String || !visible.containsKey(to)) throw const Refusal(400, 'Choose the branch to send to.');
    if (from == to) throw const Refusal(400, 'Send to a different branch.');
    final text = note is String ? note.trim() : '';
    if (text.length > 200) throw const Refusal(400, 'Keep the note under 200 characters.');
    if (lines is! List || lines.isEmpty) throw const Refusal(400, 'Add at least one product.');
    if (lines.length > maxTransferLines) throw const Refusal(400, 'A transfer can carry at most $maxTransferLines products.');
    final wanted = <Map<String, Object?>>[];
    for (final line in lines) {
      final productId = line is Map ? line['productId'] : null;
      final units = line is Map ? line['units'] : null;
      if (productId is! String || units is! int || units < 1) {
        throw const Refusal(400, 'Each product needs a quantity of at least one unit.');
      }
      if (wanted.any((w) => w['productId'] == productId)) throw const Refusal(400, 'A product is listed twice.');
      final product = _row(from, Entity.product, productId);
      if (product == null) throw const Refusal(400, 'A product is no longer at the sending branch.');
      final perPack = product['units_per_pack'] is int && (product['units_per_pack']! as int) > 0
          ? product['units_per_pack']! as int
          : 1;
      final stock = _stockOf(from, productId);
      if (units > stock) {
        throw Refusal(400, '${product['name']}: only ${rules.formatStock(stock, perPack)} at '
            '${visible[from]!['name']} (as it last sent).');
      }
      wanted.add({'productId': productId, 'name': product['name'], 'barcode': product['barcode'] ?? '',
          'unitsPerPack': perPack, 'units': units});
    }
    return _transaction(() {
      final seq = (_db.select('SELECT COALESCE(MAX(seq), 0) AS top FROM transfers WHERE org_id = ?', [owner.orgId])
              .first['top'] as int) + 1;
      final id = 'TR-${'$seq'.padLeft(4, '0')}';
      _db.execute('INSERT INTO transfers (org_id, id, seq, from_branch, to_branch, status, note, lines, created_by, '
          'created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [owner.orgId, id, seq, from, to, TransferStatus.requested, text, jsonEncode(wanted), owner.username, _now,
              _now]);
      final transfer = _transfer(owner.orgId, id)!;
      _command(from, transfer);
      return transfer;
    });
  }

  /// Cancels a transfer the sending branch has not dispatched; it is told. Gives the transfer.
  Map<String, Object?> cancelTransfer(Owner owner, String id) => _transaction(() {
        final transfer = transferFor(owner, id);
        if (transfer['status'] != TransferStatus.requested) {
          throw const Refusal(409, 'Only a transfer that has not been dispatched can be cancelled.');
        }
        _db.execute('UPDATE transfers SET status = ?, cancelled_by = ?, cancelled_at = ?, updated_at = ? '
            'WHERE org_id = ? AND id = ?',
            [TransferStatus.cancelled, owner.username, _now, _now, owner.orgId, id]);
        final cancelled = _transfer(owner.orgId, id)!;
        _command((cancelled['from']! as Map)['id']! as String, cancelled);
        return cancelled;
      });

  /// The transfers to or from the branches [owner] sees, newest first; only [status] ones when given.
  List<Map<String, Object?>> transfersFor(Owner owner, {String status = ''}) {
    final visible = {for (final b in branchesFor(owner)) b['id']};
    return [
      for (final r in _db.select('SELECT id FROM transfers WHERE org_id = ? AND (? = \'\' OR status = ?) '
          'ORDER BY seq DESC LIMIT 200', [owner.orgId, status, status]))
        if (_transfer(owner.orgId, r['id'] as String) case final t?
            when visible.contains((t['from']! as Map)['id']) || visible.contains((t['to']! as Map)['id']))
          t,
    ];
  }

  /// One transfer to or from a branch [owner] sees, or throws [Refusal].
  Map<String, Object?> transferFor(Owner owner, String id) {
    final transfer = _transfer(owner.orgId, id);
    final visible = {for (final b in branchesFor(owner)) b['id']};
    if (transfer == null ||
        !(visible.contains((transfer['from']! as Map)['id']) || visible.contains((transfer['to']! as Map)['id']))) {
      throw const Refusal(404, 'No such transfer.');
    }
    return transfer;
  }

  /// What waits for [branch], oldest first.
  List<Command> commandsFor(Branch branch) => [
        for (final r in _db.select('SELECT id, kind, data FROM commands WHERE branch_id = ? AND acked_at IS NULL '
            'ORDER BY id LIMIT $maxCommandsPerPull', [branch.id]))
          Command(id: r['id'] as int, kind: r['kind'] as String,
              data: (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()),
      ];

  /// [branch] stored these commands; they are not sent again, and a temporary password's hash is forgotten.
  void ackCommands(Branch branch, List<int> ids) {
    if (ids.isEmpty) return;
    _db.execute("UPDATE commands SET acked_at = ?, data = CASE WHEN kind = ? THEN json_remove(data, '\$.passwordHash') "
        'ELSE data END WHERE branch_id = ? AND acked_at IS NULL AND id IN '
        '(${List.filled(ids.length, '?').join(', ')})', [_now, CommandKind.user, branch.id, ...ids]);
  }

  /// A transfer row [branch] pushed ([data]: its transfers table's columns): moves the head office's transfer on
  /// when the branch moved it (dispatched it, or received it) and tells the other branch. Runs inside the push's
  /// transaction.
  void _transferFromBranch(Branch branch, Map<String, Object?> data) {
    final id = data['id'];
    if (id is! String) return;
    final rows = _db.select('SELECT from_branch, to_branch, status FROM transfers WHERE org_id = ? AND id = ?',
        [branch.orgId, id]);
    if (rows.isEmpty) return;
    final row = rows.first;
    final status = data['status'];
    final now = _now;
    if (branch.id == row['from_branch'] && status == TransferStatus.inTransit &&
        TransferStatus.rank(row['status'] as String) < TransferStatus.rank(TransferStatus.inTransit)) {
      _db.execute('UPDATE transfers SET status = ?, sent = ?, dispatched_by = ?, dispatched_at = ?, updated_at = ? '
          'WHERE org_id = ? AND id = ?',
          [TransferStatus.inTransit, _list(data['sent_json']), '${data['dispatched_by'] ?? ''}',
              '${data['dispatched_at'] ?? now}', now, branch.orgId, id]);
      _command(row['to_branch'] as String, _transfer(branch.orgId, id)!);
    } else if (branch.id == row['to_branch'] && status == TransferStatus.received &&
        row['status'] == TransferStatus.inTransit) {
      _db.execute('UPDATE transfers SET status = ?, received = ?, received_by = ?, received_at = ?, updated_at = ? '
          'WHERE org_id = ? AND id = ?',
          [TransferStatus.received, _list(data['received_json']), '${data['received_by'] ?? ''}',
              '${data['received_at'] ?? now}', now, branch.orgId, id]);
      _command(row['from_branch'] as String, _transfer(branch.orgId, id)!);
    }
  }

  /// [text] when it is a JSON list, else an empty list.
  static String _list(Object? text) {
    try {
      return text is String && jsonDecode(text) is List ? text : '[]';
    } on FormatException {
      return '[]';
    }
  }

  void _command(String branchId, Map<String, Object?> transfer) => _db.execute(
      'INSERT INTO commands (branch_id, kind, data, created_at) VALUES (?, ?, ?, ?)',
      [branchId, CommandKind.transfer, jsonEncode(transfer), _now]);

  /// One pushed row of [branchId], as the branch sent it.
  Map<String, Object?>? _row(String branchId, String entity, String id) {
    final rows = _db.select('SELECT data FROM branch_rows WHERE branch_id = ? AND entity = ? AND entity_id = ? '
        'AND deleted = 0', [branchId, entity, id]);
    return rows.isEmpty ? null : (jsonDecode(rows.first['data'] as String) as Map).cast<String, Object?>();
  }

  /// [productId]'s stock at [branchId] in base units, from its pushed batches.
  int _stockOf(String branchId, String productId) => _db.select(
          "SELECT COALESCE(SUM(json_extract(data, '\$.stock')), 0) AS units FROM branch_rows WHERE branch_id = ? "
          "AND entity = ? AND deleted = 0 AND json_extract(data, '\$.product_id') = ?",
          [branchId, Entity.batch, productId]).first['units'] as int;

  Map<String, Object?>? _transfer(String orgId, String id) {
    final rows = _db.select('SELECT t.*, f.name AS from_name, d.name AS to_name FROM transfers t '
        'JOIN branches f ON f.id = t.from_branch JOIN branches d ON d.id = t.to_branch '
        'WHERE t.org_id = ? AND t.id = ?', [orgId, id]);
    if (rows.isEmpty) return null;
    final t = rows.first;
    return {
      'id': t['id'], 'status': t['status'], 'note': t['note'],
      'from': {'id': t['from_branch'], 'name': t['from_name']}, 'to': {'id': t['to_branch'], 'name': t['to_name']},
      'lines': jsonDecode(t['lines'] as String), 'sent': jsonDecode(t['sent'] as String),
      'received': jsonDecode(t['received'] as String),
      'createdBy': t['created_by'], 'createdAt': t['created_at'], 'dispatchedBy': t['dispatched_by'],
      'dispatchedAt': t['dispatched_at'], 'receivedBy': t['received_by'], 'receivedAt': t['received_at'],
      'cancelledBy': t['cancelled_by'], 'cancelledAt': t['cancelled_at'],
    };
  }
}
