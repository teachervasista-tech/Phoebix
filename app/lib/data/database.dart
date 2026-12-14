/// Data layer: the only code that talks to SQLite. Repositories turn rows into records: maps with camelCase
/// keys, money in paise. Every change runs inside [Database.write], which commits all of it or none of it.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:phoebix_core/records.dart' as records;
import 'package:phoebix_sync_protocol/sync_protocol.dart' show TransferStatus;
import 'package:sqlite3/sqlite3.dart' as sql;

import 'schema.dart';

/// A record as services see it: camelCase keys, money in paise.
typedef Rec = Map<String, Object?>;

/// A constraint the caller can report to the user (a username already taken, loose units left…).
class DataError implements Exception {
  const DataError(this.message);

  final String message;

  @override
  String toString() => message;
}

class Database {
  Database._(this._db, this.path) {
    _refuseForeign();
    _db.execute('PRAGMA foreign_keys=ON');
    if (path != ':memory:') _db.execute('PRAGMA journal_mode=WAL');
    _db.execute('PRAGMA busy_timeout=15000');
    _migrate();
  }

  /// The shop database at [path], created on first use.
  factory Database.open(String path) => _guarded(sql.sqlite3.open(path), path);

  /// A throwaway database for tests.
  factory Database.memory() => _guarded(sql.sqlite3.openInMemory(), ':memory:');

  /// Closes the connection again if the database cannot be used, so the file is not left locked.
  static Database _guarded(sql.Database connection, String path) {
    try {
      return Database._(connection, path);
    } on sql.SqliteException catch (error) {
      connection.close();
      // Its own text includes the whole failing statement; the message is what the user can act on.
      throw DataError('The database could not be opened: ${error.message}');
    } catch (_) {
      connection.close();
      rethrow;
    }
  }

  final sql.Database _db;
  final String path;
  int _depth = 0;

  /// Before changing anything (even the journal mode): a file with tables but no version belongs to an earlier
  /// Phoebix (the Python app), whose data this version does not convert. A new database has no tables yet.
  void _refuseForeign() {
    final version = _db.select('PRAGMA user_version').first.columnAt(0) as int;
    if (version == 0 && _db.select("SELECT 1 FROM sqlite_master WHERE type='table' LIMIT 1").isNotEmpty) {
      throw const DataError('This database file was made by an earlier version of Phoebix and cannot be opened '
          'by Phoebix 2. It has not been changed.');
    }
  }

  void _migrate() {
    final version = _db.select('PRAGMA user_version').first.columnAt(0) as int;
    if (version > schemaVersion) {
      throw DataError('This database was made by a newer Phoebix (version $version). Update Phoebix to open it.');
    }
    _db.execute('BEGIN IMMEDIATE');
    try {
      _db.execute(schema);
      for (var v = version == 0 ? schemaVersion : version; v < schemaVersion; v++) {
        _db.execute(migrations[v]!);
      }
      _db.execute('PRAGMA user_version = $schemaVersion');
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  /// Run [work] against the repositories in one transaction. A nested call joins the outer transaction.
  T write<T>(T Function(Repos repos) work) => _unit(work, 'BEGIN IMMEDIATE');

  /// Run [work] with a consistent view of the data.
  T read<T>(T Function(Repos repos) work) => _unit(work, 'BEGIN');

  T _unit<T>(T Function(Repos repos) work, String begin) {
    if (_depth > 0) {
      _depth++;
      try {
        return work(Repos(_db));
      } finally {
        _depth--;
      }
    }
    _db.execute(begin);
    _depth = 1;
    try {
      final result = work(Repos(_db));
      _db.execute('COMMIT');
      return result;
    } catch (_) {
      if (!_db.autocommit) _db.execute('ROLLBACK');
      rethrow;
    } finally {
      _depth = 0;
    }
  }

  bool integrityOk() => _db.select('PRAGMA integrity_check').first.columnAt(0) == 'ok';

  /// A consistent copy of the whole database in a new file (for backups); safe while Phoebix is in use.
  void copyTo(String target) => _db.execute('VACUUM INTO ?', [target]);

  /// Throws [DataError] unless the file at [path] is an intact Phoebix database.
  static void inspectFile(String path) {
    final sql.Database file;
    try {
      file = sql.sqlite3.open(path, mode: sql.OpenMode.readOnly);
    } on sql.SqliteException catch (error) {
      throw DataError('This file is not a readable database: ${error.message}');
    }
    try {
      if (file.select('PRAGMA integrity_check').first.columnAt(0) != 'ok') {
        throw const DataError('The backup file is damaged (integrity check failed).');
      }
      final tables = {for (final row in file.select("SELECT name FROM sqlite_master WHERE type='table'")) row['name']};
      if (!const {'products', 'batches', 'sales', 'settings', 'users'}.every(tables.contains)) {
        throw const DataError('This file is not a Phoebix database backup.');
      }
      final version = file.select('PRAGMA user_version').first.columnAt(0) as int;
      if (version == 0) {
        throw const DataError('This backup was made by an earlier version of Phoebix and cannot be restored by '
            'Phoebix 2.');
      }
      if (version > schemaVersion) {
        throw DataError('This backup was made by a newer Phoebix (version $version). Update Phoebix to restore it.');
      }
    } on sql.SqliteException catch (error) {
      throw DataError('This file is not a readable database: ${error.message}');
    } finally {
      file.close();
    }
  }

  /// Replaces every row of this database with the database file at [path] (checked with [inspectFile]
  /// first), then brings its tables up to this version of Phoebix.
  Future<void> restoreFrom(String path) async {
    final source = sql.sqlite3.open(path, mode: sql.OpenMode.readOnly);
    try {
      await source.backup(_db, nPage: -1).drain<void>();
    } finally {
      source.close();
    }
    _db.execute('PRAGMA foreign_keys=ON');
    _migrate();
  }

  void close() => _db.close();
}

// ---- helpers -------------------------------------------------------------------

Rec _row(sql.Row row) => {for (final key in row.keys) key: row[key]};

Rec? _first(sql.ResultSet rows) => rows.isEmpty ? null : _row(rows.first);

int _int(Object? value) => value is int ? value : (value as num?)?.toInt() ?? 0;

bool _bool(Object? value) => value == 1 || value == true;

Object? _decode(Object? text) => text is String && text.isNotEmpty ? jsonDecode(text) : null;

String _encode(Object? value) => jsonEncode(value);

/// Rename snake_case columns to the record's camelCase keys and parse JSON columns ('lines_json' -> 'lines').
Rec? _record(Rec? row, Map<String, String> renames, {List<String> json = const []}) =>
    records.renamed(row, renames, json: json);

int _nextSeq(sql.Database db, String table, int start) =>
    _int(db.select('SELECT COALESCE(MAX(seq), ?) FROM $table', [start]).first.columnAt(0)) + 1;

String _nextTextId(sql.Database db, String table, String prefix) {
  var n = _int(db.select('SELECT COUNT(*) FROM $table').first.columnAt(0)) + 1;
  while (db.select('SELECT 1 FROM $table WHERE id=?', ['$prefix$n']).isNotEmpty) {
    n++;
  }
  return '$prefix$n';
}

/// The repositories of one transaction.
class Repos {
  Repos(sql.Database db)
      : users = UserRepo(db),
        settings = SettingsRepo(db),
        products = ProductRepo(db),
        customers = CustomerRepo(db),
        offers = OfferRepo(db),
        sales = SaleRepo(db),
        payments = PaymentRepo(db),
        doctors = DoctorRepo(db),
        distributors = DistributorRepo(db),
        purchases = PurchaseRepo(db),
        purchaseReturns = PurchaseReturnRepo(db),
        saleReturns = SaleReturnRepo(db),
        ledger = LedgerRepo(db),
        shifts = ShiftRepo(db),
        attachments = AttachmentRepo(db),
        devices = DeviceRepo(db),
        transfers = TransferRepo(db),
        refills = RefillRepo(db),
        sync = SyncRepo(db);

  final UserRepo users;
  final SettingsRepo settings;
  final ProductRepo products;
  final CustomerRepo customers;
  final OfferRepo offers;
  final SaleRepo sales;
  final PaymentRepo payments;
  final DoctorRepo doctors;
  final DistributorRepo distributors;
  final PurchaseRepo purchases;
  final PurchaseReturnRepo purchaseReturns;
  final SaleReturnRepo saleReturns;
  final LedgerRepo ledger;
  final ShiftRepo shifts;
  final AttachmentRepo attachments;
  final DeviceRepo devices;
  final TransferRepo transfers;
  final RefillRepo refills;
  final SyncRepo sync;
}

// ---- repositories ------------------------------------------------------------------

/// Refill reminders: a regular medicine a customer bought, and the day it runs out. 'due' until the counter sends
/// the WhatsApp message ('sent') or skips it ('skipped'); 'done' once the customer buys it again.
class RefillRepo {
  RefillRepo(this._db);

  final sql.Database _db;

  static Rec _map(sql.Row r) => {
        'id': r['id'], 'customerId': r['customer_id'], 'productId': r['product_id'], 'productName': r['product_name'],
        'saleId': r['sale_id'], 'dueDate': r['due_date'], 'status': r['status'], 'sentAt': r['sent_at'],
        'sentBy': r['sent_by'], 'createdAt': r['created_at'],
        if (r.containsKey('customer_name')) ...{
          'customerName': r['customer_name'], 'phone': r['phone'], 'language': r['language'],
          'whatsappOptIn': _bool(r['whatsapp_opt_in']),
        },
      };

  static const _withCustomer = 'SELECT f.*, c.name AS customer_name, c.phone, c.language, c.whatsapp_opt_in '
      'FROM refills f JOIN customers c ON c.id = f.customer_id';

  void add(Rec f) => _db.execute(
      'INSERT INTO refills (customer_id,product_id,product_name,sale_id,due_date,created_at) VALUES (?,?,?,?,?,?)',
      [f['customerId'], f['productId'], f['productName'], f['saleId'], f['dueDate'], f['createdAt']]);

  Rec? get(int id) {
    final rows = _db.select('$_withCustomer WHERE f.id = ?', [id]);
    return rows.isEmpty ? null : _map(rows.first);
  }

  /// The reminders not yet finished ('due' or 'sent') for [customerId] and [productId].
  List<Rec> open(String customerId, String productId) => [
        for (final r in _db.select('SELECT * FROM refills WHERE customer_id = ? AND product_id = ? '
            "AND status IN ('due','sent')", [customerId, productId]))
          _map(r),
      ];

  /// Reminders still to send that fall due on or before [day], soonest first, for customers who still agree.
  List<Rec> due(String day) => [
        for (final r in _db.select("$_withCustomer WHERE f.status = 'due' AND f.due_date <= ? AND c.whatsapp_opt_in = 1 "
            'ORDER BY f.due_date, f.id', [day]))
          _map(r),
      ];

  void setStatus(int id, String status, {String? at, String by = ''}) =>
      _db.execute('UPDATE refills SET status = ?, sent_at = COALESCE(?, sent_at), sent_by = CASE WHEN ? = \'\' '
          'THEN sent_by ELSE ? END WHERE id = ?', [status, at, by, by, id]);

  /// A cancelled bill's reminders go with it.
  void removeForSale(String saleId) => _db.execute('DELETE FROM refills WHERE sale_id = ?', [saleId]);
}

class UserRepo {
  UserRepo(this._db);

  final sql.Database _db;

  static Rec? _map(Rec? r) => records.userRecord(r);

  int count() => _int(_db.select('SELECT COUNT(*) FROM users').first.columnAt(0));

  int activeAdminCount() =>
      _int(_db.select("SELECT COUNT(*) FROM users WHERE role='admin' AND active=1").first.columnAt(0));

  List<Rec> all() =>
      [for (final r in _db.select('SELECT * FROM users ORDER BY created_at, username')) _map(_row(r))!];

  Rec? get(int id) => _map(_first(_db.select('SELECT * FROM users WHERE id=?', [id])));

  Rec? byUsername(String username) => _map(_first(_db.select('SELECT * FROM users WHERE username=?', [username])));

  int add(String username, String name, String role, String passwordHash, bool mustChange, String createdAt) {
    try {
      _db.execute('INSERT INTO users (username,name,role,password_hash,must_change_password,active,created_at)'
          ' VALUES (?,?,?,?,?,1,?)', [username, name, role, passwordHash, mustChange ? 1 : 0, createdAt]);
    } on sql.SqliteException catch (error) {
      if (error.extendedResultCode == 2067 || error.resultCode == 19) {
        throw const DataError('That username is already taken.');
      }
      rethrow;
    }
    return _db.lastInsertRowId;
  }

  void update(int id, String name, String role, bool active, String passwordHash, bool mustChange) => _db.execute(
      'UPDATE users SET name=?, role=?, active=?, password_hash=?, must_change_password=? WHERE id=?',
      [name, role, active ? 1 : 0, passwordHash, mustChange ? 1 : 0, id]);
}

class SettingsRepo {
  SettingsRepo(this._db);

  final sql.Database _db;

  /// The stored value merged over [fallback] (so new keys get their defaults).
  Rec get(String key, Rec fallback) {
    final rows = _db.select('SELECT value_json FROM settings WHERE key=?', [key]);
    if (rows.isEmpty) return Map.of(fallback);
    final stored = jsonDecode(rows.first.columnAt(0) as String);
    return {...fallback, if (stored is Map) ...stored.cast<String, Object?>()};
  }

  bool has(String key) => _db.select('SELECT 1 FROM settings WHERE key=?', [key]).isNotEmpty;

  void put(String key, Object? value) => _db.execute(
      'INSERT INTO settings (key,value_json) VALUES (?,?) ON CONFLICT(key) DO UPDATE SET value_json=excluded.value_json',
      [key, _encode(value)]);

  void remove(String key) => _db.execute('DELETE FROM settings WHERE key=?', [key]);
}

/// The head-office outbox (see [syncSchema]): what changed since the last push, and the records as they are now.
class SyncRepo {
  SyncRepo(this._db);

  final sql.Database _db;

  bool get enabled => _int(_db.select('SELECT enabled FROM sync_state WHERE id=1').first.columnAt(0)) == 1;

  /// Turns the triggers on or off. Off also empties the outbox.
  void setEnabled(bool on) {
    _db.execute('UPDATE sync_state SET enabled=? WHERE id=1', [on ? 1 : 0]);
    if (!on) _db.execute('DELETE FROM sync_outbox');
  }

  /// Queues a fresh start: a reset row, then every record of every synced table.
  void queueEverything() {
    const at = "strftime('%Y-%m-%dT%H:%M:%fZ', 'now')";
    _db.execute("INSERT INTO sync_outbox (entity, entity_id, op, at) VALUES ('', '', 'reset', $at)");
    for (final MapEntry(key: table, value: (entity, key)) in syncedTables.entries) {
      final only = table == 'settings' ? " WHERE key = '$syncedSettingsKey'" : '';
      _db.execute("INSERT INTO sync_outbox (entity, entity_id, op, at) SELECT '$entity', $key, 'upsert', $at "
          'FROM $table$only ORDER BY $key');
    }
  }

  /// The oldest [limit] outbox rows: {seq, entity, id, op, at}.
  List<Rec> pending(int limit) => [
        for (final r in _db.select('SELECT seq, entity, entity_id, op, at FROM sync_outbox ORDER BY seq LIMIT ?', [limit]))
          {'seq': r['seq'], 'entity': r['entity'], 'id': r['entity_id'], 'op': r['op'], 'at': r['at']},
      ];

  int pendingCount() => _int(_db.select('SELECT COUNT(*) FROM sync_outbox').first.columnAt(0));

  /// The head office has stored everything up to [seq].
  void forget(int seq) => _db.execute('DELETE FROM sync_outbox WHERE seq <= ?', [seq]);

  /// What [entity] [id] holds now, column by column as stored (password hashes left out), or null when it is
  /// gone.
  Rec? current(String entity, String id) {
    final MapEntry(key: table, value: (_, key)) = syncedTables.entries.firstWhere((e) => e.value.$1 == entity);
    final rows = _db.select('SELECT * FROM $table WHERE $key = ?', [id]);
    if (rows.isEmpty) return null;
    if (table == 'settings') {
      final value = jsonDecode(rows.first['value_json'] as String);
      return value is Map ? value.cast<String, Object?>() : {'value': value};
    }
    final hidden = unsyncedColumns[table] ?? const <String>{};
    final row = rows.first;
    return {for (final k in row.keys) if (!hidden.contains(k)) k: row[k]};
  }
}

/// Stock transfers with other branches of the head office: 'out' ones this branch dispatches, 'in' ones it
/// receives. The head office sends them (services/hq.dart); this branch moves them on (services/transfers.dart).
class TransferRepo {
  TransferRepo(this._db);

  final sql.Database _db;

  static Rec _map(Rec row) => records.renamed(row, const {'from_name': 'fromName', 'to_name': 'toName',
      'created_by': 'createdBy', 'created_at': 'createdAt', 'dispatched_by': 'dispatchedBy',
      'dispatched_at': 'dispatchedAt', 'received_by': 'receivedBy', 'received_at': 'receivedAt',
      'updated_at': 'updatedAt'}, json: const ['lines_json', 'sent_json', 'received_json'])!;

  /// Newest first.
  List<Rec> all() => [for (final r in _db.select('SELECT * FROM transfers ORDER BY created_at DESC, id DESC')) _map(_row(r))];

  Rec? get(String? id) {
    final row = _first(_db.select('SELECT * FROM transfers WHERE id=?', [id]));
    return row == null ? null : _map(row);
  }

  /// Stores [transfer] as the head office sent it ({id, status, from, to, note, lines, sent, received, ...}),
  /// unless this branch already has it as far along or further. True when it changed.
  bool apply(Rec transfer, String direction, String now) {
    final id = transfer['id'];
    final status = '${transfer['status']}';
    if (id is! String || TransferStatus.rank(status) < 0) return false;
    final existing = get(id);
    if (existing != null && TransferStatus.rank(status) <= TransferStatus.rank('${existing['status']}')) return false;
    String name(Object? branch) => branch is Map ? '${branch['name'] ?? ''}' : '';
    String list(Object? value) => jsonEncode(value is List ? value : const <Object?>[]);
    _db.execute('INSERT INTO transfers (id, direction, from_name, to_name, status, note, lines_json, sent_json, '
        'received_json, created_by, created_at, dispatched_by, dispatched_at, received_by, received_at, updated_at) '
        'VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?) ON CONFLICT (id) DO UPDATE SET status=excluded.status, '
        'sent_json=excluded.sent_json, received_json=excluded.received_json, dispatched_by=excluded.dispatched_by, '
        'dispatched_at=excluded.dispatched_at, received_by=excluded.received_by, received_at=excluded.received_at, '
        'updated_at=excluded.updated_at',
        [id, direction, name(transfer['from']), name(transfer['to']), status, '${transfer['note'] ?? ''}',
            list(transfer['lines']), list(transfer['sent']), list(transfer['received']),
            '${transfer['createdBy'] ?? ''}', '${transfer['createdAt'] ?? now}', '${transfer['dispatchedBy'] ?? ''}',
            transfer['dispatchedAt'], '${transfer['receivedBy'] ?? ''}', transfer['receivedAt'], now]);
    return true;
  }

  void dispatched(String id, List<Rec> sent, String by, String at) => _db.execute(
      'UPDATE transfers SET status=?, sent_json=?, dispatched_by=?, dispatched_at=?, updated_at=? WHERE id=?',
      [TransferStatus.inTransit, jsonEncode(sent), by, at, at, id]);

  void received(String id, List<Rec> received, String by, String at) => _db.execute(
      'UPDATE transfers SET status=?, received_json=?, received_by=?, received_at=?, updated_at=? WHERE id=?',
      [TransferStatus.received, jsonEncode(received), by, at, at, id]);
}

class ProductRepo {
  ProductRepo(this._db);

  final sql.Database _db;

  static Rec _batch(Rec b) => records.batchRecord(b);

  static Rec _hydrate(Rec row, List<Rec> batches) => records.productRecord(row, batches);

  List<Rec> _batchesOf(String productId) => [
        for (final b in _db.select('SELECT * FROM batches WHERE product_id=? ORDER BY expiry, batch', [productId]))
          _batch(_row(b)),
      ];

  List<Rec> all() {
    final byProduct = <String, List<Rec>>{};
    for (final b in _db.select('SELECT * FROM batches ORDER BY expiry, batch')) {
      byProduct.putIfAbsent(b['product_id'] as String, () => []).add(_batch(_row(b)));
    }
    return [
      for (final r in _db.select('SELECT * FROM products ORDER BY name'))
        _hydrate(_row(r), byProduct[r['id']] ?? []),
    ];
  }

  Rec? get(String? id) {
    if (id == null) return null;
    final row = _first(_db.select('SELECT * FROM products WHERE id=?', [id]));
    return row == null ? null : _hydrate(row, _batchesOf(id));
  }

  int count() => _int(_db.select('SELECT COUNT(*) FROM products').first.columnAt(0));

  void add(Rec p) => _db.execute(
      'INSERT INTO products (id,name,brand,category,hsn,reorder,price,mrp,gst,emoji,tone,units_per_pack,allow_loose,'
      'barcode,manufacturer,composition,min_stock,max_stock,max_discount,central_id,schedule,refill_days) '
      'VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
      [p['id'], p['name'], p['brand'] ?? '', p['category'] ?? 'Others', p['hsn'] ?? '', p['reorder'] ?? 0, p['price'],
          p['mrp'], p['gst'] ?? 0, p['emoji'] ?? '', p['tone'] ?? '', p['unitsPerPack'] ?? 1,
          _bool(p['allowLoose']) ? 1 : 0, p['barcode'] ?? '', p['manufacturer'] ?? '', p['composition'] ?? '',
          p['minStock'] ?? 0, p['maxStock'] ?? 0, p['maxDiscount'] ?? 10000, p['centralId'] ?? '', p['schedule'] ?? '',
          p['refillDays'] ?? 0]);

  void setLimits(String id, int reorder, int minStock, int maxStock, int maxDiscount) => _db.execute(
      'UPDATE products SET reorder=?, min_stock=?, max_stock=?, max_discount=? WHERE id=?',
      [reorder, minStock, maxStock, maxDiscount, id]);

  List<String> manufacturers() => [
        for (final r in _db.select(
            "SELECT DISTINCT manufacturer FROM products WHERE manufacturer <> '' ORDER BY manufacturer"))
          r.columnAt(0) as String,
      ];

  Set<String> barcodes() =>
      {for (final r in _db.select("SELECT barcode FROM products WHERE barcode <> ''")) r.columnAt(0) as String};

  /// The product called [name] (any case), the first by id when several are.
  Rec? byName(String name) {
    final row = _first(_db.select('SELECT * FROM products WHERE lower(name) = lower(?) ORDER BY id LIMIT 1', [name.trim()]));
    return row == null ? null : _hydrate(row, _batchesOf(row['id']! as String));
  }

  Rec? byBarcode(String barcode) {
    if (barcode.isEmpty) return null;
    final row = _first(_db.select('SELECT * FROM products WHERE barcode=?', [barcode]));
    return row == null ? null : _hydrate(row, _batchesOf(row['id']! as String));
  }

  /// The product linked to the head office's central product [centralId].
  Rec? byCentral(String centralId) {
    if (centralId.isEmpty) return null;
    final row = _first(_db.select('SELECT * FROM products WHERE central_id=? ORDER BY id LIMIT 1', [centralId]));
    return row == null ? null : _hydrate(row, _batchesOf(row['id']! as String));
  }

  /// The product not yet linked to a central product that one would be: [productId] when given and unlinked,
  /// else the one with [barcode], else the one called [name] (any case).
  String? linkable({String? productId, required String barcode, required String name}) {
    for (final (where, value) in [('id=?', productId), ('barcode=?', barcode), ('lower(name)=lower(?)', name.trim())]) {
      if (value == null || value.isEmpty) continue;
      final row = _first(_db.select("SELECT id FROM products WHERE $where AND central_id='' ORDER BY id LIMIT 1", [value]));
      if (row != null) return row['id']! as String;
    }
    return null;
  }

  /// Links [id] to the central product [centralId] and takes its details; its price and MRP only when this branch
  /// does not keep its own price.
  void applyCentral(String id, String centralId, Rec p) => _db.execute(
      'UPDATE products SET central_id=?, name=?, brand=?, category=?, hsn=?, gst=?, manufacturer=?, composition=?, '
      'price=CASE WHEN local_price=1 THEN price ELSE ? END, mrp=CASE WHEN local_price=1 THEN mrp ELSE ? END WHERE id=?',
      [centralId, p['name'], p['brand'] ?? '', p['category'] ?? 'Others', p['hsn'] ?? '', p['gst'] ?? 0,
          p['manufacturer'] ?? '', p['composition'] ?? '', p['price'], p['mrp'], id]);

  /// Whether this branch keeps its own price for [id] instead of the head office's.
  void setLocalPrice(String id, bool local) =>
      _db.execute('UPDATE products SET local_price=? WHERE id=?', [local ? 1 : 0, id]);

  /// Edit the descriptive and price fields (pack size changes go through [setPack]).
  void updateDetails(String id, Rec p) => _db.execute(
      'UPDATE products SET name=?, brand=?, category=?, hsn=?, reorder=?, price=?, mrp=?, gst=?, barcode=?,'
      ' manufacturer=?, composition=?, schedule=?, refill_days=? WHERE id=?',
      [p['name'], p['brand'] ?? '', p['category'] ?? 'Others', p['hsn'] ?? '', p['reorder'] ?? 0, p['price'],
          p['mrp'], p['gst'] ?? 0, p['barcode'] ?? '', p['manufacturer'] ?? '', p['composition'] ?? '',
          p['schedule'] ?? '', p['refillDays'] ?? 0, id]);

  void setPrices(String id, int price, int mrp) =>
      _db.execute('UPDATE products SET price=?, mrp=? WHERE id=?', [price, mrp, id]);

  void setBarcode(String id, String barcode) =>
      _db.execute('UPDATE products SET barcode=? WHERE id=?', [barcode, id]);

  /// Change the pack size, rescaling stock so the number of packs on hand stays the same. Refused while a
  /// batch holds part of a pack (loose units), which cannot be rescaled exactly.
  void setPack(String id, int unitsPerPack, bool allowLoose) {
    final row = _first(_db.select('SELECT units_per_pack FROM products WHERE id=?', [id]));
    if (row == null) throw const DataError('Product not found.');
    final old = _int(row['units_per_pack']) < 1 ? 1 : _int(row['units_per_pack']);
    if (old != unitsPerPack) {
      final batches = _db.select('SELECT id, stock FROM batches WHERE product_id=?', [id]);
      if (batches.any((b) => _int(b['stock']) % old != 0)) {
        throw const DataError('Some batches have loose units left; sell or adjust them before changing pack size.');
      }
      for (final b in batches) {
        _db.execute('UPDATE batches SET stock=? WHERE id=?', [_int(b['stock']) ~/ old * unitsPerPack, b['id']]);
      }
    }
    _db.execute('UPDATE products SET units_per_pack=?, allow_loose=? WHERE id=?', [unitsPerPack, allowLoose ? 1 : 0, id]);
  }

  void addBatch(String batchId, String productId, String batch, String expiry, int stock,
          {int purchaseRate = 0, String? distributorId}) =>
      _db.execute('INSERT INTO batches (id,product_id,batch,expiry,stock,purchase_rate,distributor_id) VALUES (?,?,?,?,?,?,?)',
          [batchId, productId, batch, expiry, stock, purchaseRate, distributorId]);

  void setBatchStock(String batchId, int stock) =>
      _db.execute('UPDATE batches SET stock=? WHERE id=?', [stock, batchId]);

  void setBatchSource(String batchId, int purchaseRate, String distributorId) => _db.execute(
      'UPDATE batches SET purchase_rate=?, distributor_id=? WHERE id=?', [purchaseRate, distributorId, batchId]);

  bool incrementBatch(String batchId, int qty) {
    _db.execute('UPDATE batches SET stock = stock + ? WHERE id=?', [qty, batchId]);
    return _db.updatedRows == 1;
  }

  /// Reduce stock only if enough is left; false when it is not.
  bool decrementBatch(String batchId, int qty) {
    _db.execute('UPDATE batches SET stock = stock - ? WHERE id=? AND stock >= ?', [qty, batchId, qty]);
    return _db.updatedRows == 1;
  }

  Rec? batch(String? batchId) {
    final b = _first(_db.select('SELECT * FROM batches WHERE id=?', [batchId]));
    return b == null
        ? null
        : {'id': b['id'], 'productId': b['product_id'], 'batch': b['batch'], 'expiry': b['expiry'],
            'stock': b['stock'], 'purchaseRate': b['purchase_rate'], 'distributorId': b['distributor_id']};
  }

  String nextBatchId(String productId) {
    var n = _int(_db.select('SELECT COUNT(*) FROM batches WHERE product_id=?', [productId]).first.columnAt(0));
    final existing = {for (final r in _db.select('SELECT id FROM batches WHERE product_id=?', [productId])) r['id']};
    while (existing.contains('$productId-batch-${n + 1}')) {
      n++;
    }
    return '$productId-batch-${n + 1}';
  }

  String newId() {
    var n = count() + 1;
    while (_db.select('SELECT 1 FROM products WHERE id=?', ['p$n']).isNotEmpty) {
      n++;
    }
    return 'p$n';
  }
}

class CustomerRepo {
  CustomerRepo(this._db);

  final sql.Database _db;

  static Rec? _map(Rec? r) => records.customerRecord(r);

  List<Rec> all() => [for (final r in _db.select('SELECT * FROM customers ORDER BY name')) _map(_row(r))!];

  Rec? get(String? id) => id == null ? null : _map(_first(_db.select('SELECT * FROM customers WHERE id=?', [id])));

  List<String> phones() => [for (final r in _db.select('SELECT phone FROM customers')) r.columnAt(0) as String];

  String newId() => _nextTextId(_db, 'customers', 'c');

  void add(Rec c) => _db.execute(
      'INSERT INTO customers (id,name,phone,email,address,state,gstin,drug_license,points,tier,spent,visits,joined,initials,'
      'whatsapp_opt_in,language) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
      [c['id'], c['name'], c['phone'], c['email'] ?? '—', c['address'] ?? '', c['state'] ?? '', c['gstin'] ?? '',
          c['drugLicense'] ?? '', c['points'] ?? 0, c['tier'] ?? 'Member', c['spent'] ?? 0, c['visits'] ?? 0,
          c['joined'], c['initials'] ?? '', _bool(c['whatsappOptIn']) ? 1 : 0, c['language'] ?? 'en']);

  /// The contact details (not loyalty or credit).
  void updateDetails(String id, Rec c) => _db.execute(
      'UPDATE customers SET name=?, phone=?, email=?, address=?, state=?, gstin=?, drug_license=?, initials=?, '
      'whatsapp_opt_in=?, language=? WHERE id=?',
      [c['name'], c['phone'], c['email'] ?? '—', c['address'] ?? '', c['state'] ?? '', c['gstin'] ?? '',
          c['drugLicense'] ?? '', c['initials'] ?? '', _bool(c['whatsappOptIn']) ? 1 : 0, c['language'] ?? 'en', id]);

  void updateLoyalty(String id, int points, int spent, int visits, String tier) => _db.execute(
      'UPDATE customers SET points=?, spent=?, visits=?, tier=? WHERE id=?', [points, spent, visits, tier, id]);
}

class OfferRepo {
  OfferRepo(this._db);

  final sql.Database _db;

  List<Rec> all() => [
        for (final r in _db.select('SELECT * FROM offers ORDER BY rowid DESC'))
          {..._row(r), 'enabled': _bool(r['enabled'])},
      ];

  Rec? get(String id) => all().where((o) => o['id'] == id).firstOrNull;

  void add(String id, String name, int discount, String kind, String end) => _db.execute(
      'INSERT INTO offers (id,name,discount,type,"end",enabled) VALUES (?,?,?,?,?,1)', [id, name, discount, kind, end]);

  void setEnabled(String id, bool enabled) =>
      _db.execute('UPDATE offers SET enabled=? WHERE id=?', [enabled ? 1 : 0, id]);

  void delete(String id) => _db.execute('DELETE FROM offers WHERE id=?', [id]);
}

class SaleRepo {
  SaleRepo(this._db);

  final sql.Database _db;

  static Rec _map(Rec r) => records.saleRecord(r);

  List<Rec> all() => [for (final r in _db.select('SELECT * FROM sales ORDER BY seq DESC')) _map(_row(r))];

  Rec? get(String? id) {
    final row = _first(_db.select('SELECT * FROM sales WHERE id=?', [id]));
    return row == null ? null : _map(row);
  }

  void cancel(String id, String by, String at) =>
      _db.execute("UPDATE sales SET status='Cancelled', cancelled_by=?, cancelled_at=? WHERE id=?", [by, at, id]);

  int maxSeq() => _int(_db.select('SELECT COALESCE(MAX(seq), 1048) FROM sales').first.columnAt(0));

  void add(Rec s) {
    final sold = (s['soldBy'] as Map?)?.cast<String, Object?>() ?? const {};
    final lines = s['lines'];
    final totals = s['totals'];
    final store = s['store'];
    final register = s['register'];
    _db.execute(
        'INSERT INTO sales (id,seq,customer_id,customer_name,date,total,items,payment,status,earned,redeemed,'
        'sold_by_id,sold_by_username,sold_by_name,gateway,phonepe_order_id,phonepe_transaction_id,lines_json,'
        'totals_json,doctor_id,doctor_name,shift_id,created_at,store_json,register_json) '
        'VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
        [s['id'], s['seq'], s['customerId'], s['customerName'], s['date'], s['total'], s['items'], s['payment'],
            s['status'], s['earned'] ?? 0, s['redeemed'] ?? 0, sold['userId'], sold['username'], sold['name'],
            s['gateway'], s['phonepeOrderId'], s['phonepeTransactionId'],
            lines is List && lines.isNotEmpty ? _encode(lines) : null, totals is Map ? _encode(totals) : null,
            s['doctorId'], s['doctorName'], s['shiftId'], s['createdAt'], store is Map ? _encode(store) : null,
            register is Map ? _encode(register) : null]);
  }
}

class PaymentRepo {
  PaymentRepo(this._db);

  final sql.Database _db;

  Rec? get(String orderId) {
    final r = _first(_db.select('SELECT * FROM payments WHERE merchant_order_id=?', [orderId]));
    return r == null
        ? null
        : {'merchantOrderId': r['merchant_order_id'], 'amount': r['amount'], 'status': r['status'],
            'intent': _decode(r['intent_json']), 'providerOrderId': r['provider_order_id'], 'saleId': r['sale_id']};
  }

  void add(String orderId, int amount, Rec intent, String? providerOrderId, String now) => _db.execute(
      'INSERT INTO payments (merchant_order_id,amount,status,intent_json,provider_order_id,created_at,updated_at)'
      " VALUES (?,?,'PENDING',?,?,?,?)", [orderId, amount, _encode(intent), providerOrderId, now, now]);

  void setStatus(String orderId, String status, String now, {String? saleId}) => _db.execute(
      'UPDATE payments SET status=?, updated_at=?, sale_id=COALESCE(?, sale_id) WHERE merchant_order_id=?',
      [status, now, saleId, orderId]);
}

class DoctorRepo {
  DoctorRepo(this._db);

  final sql.Database _db;
  static const _renames = {'created_at': 'createdAt'};

  List<Rec> all() => [for (final r in _db.select('SELECT * FROM doctors ORDER BY name')) _record(_row(r), _renames)!];

  Rec? get(String? id) => _record(_first(_db.select('SELECT * FROM doctors WHERE id=?', [id])), _renames);

  String add(Rec d, String createdAt) {
    final id = _nextTextId(_db, 'doctors', 'd');
    _db.execute('INSERT INTO doctors (id,name,phone,registration,specialty,address,created_at) VALUES (?,?,?,?,?,?,?)',
        [id, d['name'], d['phone'] ?? '', d['registration'] ?? '', d['specialty'] ?? '', d['address'] ?? '', createdAt]);
    return id;
  }

  void update(String id, Rec d) => _db.execute(
      'UPDATE doctors SET name=?, phone=?, registration=?, specialty=?, address=? WHERE id=?',
      [d['name'], d['phone'] ?? '', d['registration'] ?? '', d['specialty'] ?? '', d['address'] ?? '', id]);
}

class DistributorRepo {
  DistributorRepo(this._db);

  final sql.Database _db;
  List<Rec> all() =>
      [for (final r in _db.select('SELECT * FROM distributors ORDER BY name')) records.distributorRecord(_row(r))!];

  Rec? get(String? id) => records.distributorRecord(_first(_db.select('SELECT * FROM distributors WHERE id=?', [id])));

  String add(Rec d, String createdAt) {
    final id = _nextTextId(_db, 'distributors', 's');
    _db.execute(
        'INSERT INTO distributors (id,name,phone,email,gstin,drug_license,drug_license_expiry,address,state,'
        'opening_balance,created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?)',
        [id, d['name'], d['phone'] ?? '', d['email'] ?? '', d['gstin'] ?? '', d['drugLicense'] ?? '',
            d['drugLicenseExpiry'] ?? '', d['address'] ?? '', d['state'] ?? '', d['openingBalance'] ?? 0, createdAt]);
    return id;
  }
}

class PurchaseRepo {
  PurchaseRepo(this._db);

  final sql.Database _db;
  Rec? _map(Rec? row) => records.purchaseRecord(row);

  List<Rec> all() =>
      [for (final r in _db.select('SELECT * FROM purchases ORDER BY date DESC, seq DESC')) _map(_row(r))!];

  Rec? get(String? id) => _map(_first(_db.select('SELECT * FROM purchases WHERE id=?', [id])));

  String? findInvoice(String distributorId, String invoiceNo) => _first(_db.select(
      "SELECT id FROM purchases WHERE distributor_id=? AND lower(invoice_no)=lower(?) AND status <> 'Cancelled'",
      [distributorId, invoiceNo]))?['id'] as String?;

  int nextSeq() => _nextSeq(_db, 'purchases', 0);

  void add(Rec p) => _db.execute(
      'INSERT INTO purchases (id,seq,distributor_id,distributor_name,invoice_no,date,payment,status,total,'
      'credit_used,lines_json,totals_json,created_by,created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
      [p['id'], p['seq'], p['distributorId'], p['distributorName'], p['invoiceNo'], p['date'], p['payment'],
          p['status'], p['total'], p['creditUsed'] ?? 0, _encode(p['lines']), _encode(p['totals']), p['createdBy'],
          p['createdAt']]);

  void cancel(String id, String by) =>
      _db.execute("UPDATE purchases SET status='Cancelled', cancelled_by=? WHERE id=?", [by, id]);
}

class PurchaseReturnRepo {
  PurchaseReturnRepo(this._db);

  final sql.Database _db;

  List<Rec> all() => [
        for (final r in _db.select('SELECT * FROM purchase_returns ORDER BY date DESC, seq DESC'))
          records.purchaseReturnRecord(_row(r))!,
      ];

  Rec? get(String id) =>
      records.purchaseReturnRecord(_first(_db.select('SELECT * FROM purchase_returns WHERE id=?', [id])));

  int nextSeq() => _nextSeq(_db, 'purchase_returns', 0);

  void add(Rec r) => _db.execute(
      'INSERT INTO purchase_returns (id,seq,distributor_id,distributor_name,date,reason,total,lines_json,created_by,'
      'created_at) VALUES (?,?,?,?,?,?,?,?,?,?)',
      [r['id'], r['seq'], r['distributorId'], r['distributorName'], r['date'], r['reason'], r['total'],
          _encode(r['lines']), r['createdBy'], r['createdAt']]);
}

class SaleReturnRepo {
  SaleReturnRepo(this._db);

  final sql.Database _db;

  List<Rec> all() => [
        for (final r in _db.select('SELECT * FROM sale_returns ORDER BY date DESC, seq DESC'))
          records.saleReturnRecord(_row(r))!,
      ];

  List<Rec> forSale(String saleId) => [
        for (final r in _db.select('SELECT * FROM sale_returns WHERE sale_id=? ORDER BY seq', [saleId]))
          records.saleReturnRecord(_row(r))!,
      ];

  int nextSeq() => _nextSeq(_db, 'sale_returns', 0);

  void add(Rec r) => _db.execute(
      'INSERT INTO sale_returns (id,seq,sale_id,customer_id,customer_name,date,refund_mode,total,lines_json,shift_id,'
      'created_by,created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)',
      [r['id'], r['seq'], r['saleId'], r['customerId'], r['customerName'], r['date'], r['refundMode'], r['total'],
          _encode(r['lines']), r['shiftId'], r['createdBy'], r['createdAt']]);
}

/// Money received from credit customers and paid to distributors.
class LedgerRepo {
  LedgerRepo(this._db);

  final sql.Database _db;

  List<Rec> all([String? partyType]) {
    final rows = partyType == null
        ? _db.select('SELECT * FROM ledger_payments ORDER BY date DESC, id DESC')
        : _db.select('SELECT * FROM ledger_payments WHERE party_type=? ORDER BY date DESC, id DESC', [partyType]);
    return [for (final r in rows) records.ledgerRecord(_row(r))!];
  }

  int add(Rec p) {
    _db.execute(
        'INSERT INTO ledger_payments (party_type,party_id,party_name,date,amount,mode,note,shift_id,created_by,created_at)'
        ' VALUES (?,?,?,?,?,?,?,?,?,?)',
        [p['partyType'], p['partyId'], p['partyName'], p['date'], p['amount'], p['mode'], p['note'] ?? '',
            p['shiftId'], p['createdBy'], p['createdAt']]);
    return _db.lastInsertRowId;
  }
}

class ShiftRepo {
  ShiftRepo(this._db);

  final sql.Database _db;

  List<Rec> all() => [for (final r in _db.select('SELECT * FROM shifts ORDER BY id DESC')) records.shiftRecord(_row(r))!];

  Rec? get(int id) => records.shiftRecord(_first(_db.select('SELECT * FROM shifts WHERE id=?', [id])));

  Rec? openFor(int userId) => records.shiftRecord(_first(_db.select(
      'SELECT * FROM shifts WHERE user_id=? AND closed_at IS NULL ORDER BY id DESC LIMIT 1', [userId])));

  int open(Rec user, String openedAt, int openingCash) {
    _db.execute('INSERT INTO shifts (user_id,username,name,opened_at,opening_cash) VALUES (?,?,?,?,?)',
        [user['id'], user['username'], user['name'], openedAt, openingCash]);
    return _db.lastInsertRowId;
  }

  void close(int id, String closedAt, int closingCash, int expectedCash, String note) => _db.execute(
      'UPDATE shifts SET closed_at=?, closing_cash=?, expected_cash=?, note=? WHERE id=?',
      [closedAt, closingCash, expectedCash, note, id]);
}

class AttachmentRepo {
  AttachmentRepo(this._db);

  final sql.Database _db;

  int add(String ownerType, String ownerId, String filename, List<int> content, String createdAt) {
    _db.execute('INSERT INTO attachments (owner_type,owner_id,filename,content,created_at) VALUES (?,?,?,?,?)',
        [ownerType, ownerId, filename, Uint8List.fromList(content), createdAt]);
    return _db.lastInsertRowId;
  }

  List<Rec> forOwner(String ownerType, String ownerId) => [
        for (final r in _db.select('SELECT id, filename, created_at FROM attachments WHERE owner_type=? AND owner_id=?'
            ' ORDER BY id', [ownerType, ownerId]))
          {'id': r['id'], 'filename': r['filename'], 'createdAt': r['created_at']},
      ];

  (String, Uint8List)? content(int id) {
    final r = _first(_db.select('SELECT filename, content FROM attachments WHERE id=?', [id]));
    return r == null ? null : (r['filename']! as String, r['content']! as Uint8List);
  }

  Set<String> owners(String ownerType) => {
        for (final r in _db.select('SELECT DISTINCT owner_id FROM attachments WHERE owner_type=?', [ownerType]))
          r.columnAt(0) as String,
      };
}

/// Phones and tablets paired with this PC. Only a hash of each device's token is stored.
class DeviceRepo {
  DeviceRepo(this._db);

  final sql.Database _db;

  static Rec? _map(Rec? r) => r == null
      ? null
      : {'id': r['id'], 'name': r['name'], 'createdAt': r['created_at'], 'lastSeen': r['last_seen'],
          'revokedAt': r['revoked_at']};

  int add(String name, String tokenHash, String createdAt) {
    _db.execute('INSERT INTO devices (name,token_hash,created_at) VALUES (?,?,?)', [name, tokenHash, createdAt]);
    return _db.lastInsertRowId;
  }

  Rec? activeByTokenHash(String tokenHash) =>
      _map(_first(_db.select('SELECT * FROM devices WHERE token_hash=? AND revoked_at IS NULL', [tokenHash])));

  List<Rec> all() => [
        for (final r in _db.select('SELECT * FROM devices ORDER BY revoked_at IS NOT NULL, id DESC')) _map(_row(r))!,
      ];

  void touch(int id, String seenAt) => _db.execute('UPDATE devices SET last_seen=? WHERE id=?', [seenAt, id]);

  bool revoke(int id, String revokedAt) {
    _db.execute('UPDATE devices SET revoked_at=? WHERE id=? AND revoked_at IS NULL', [revokedAt, id]);
    return _db.updatedRows == 1;
  }
}
