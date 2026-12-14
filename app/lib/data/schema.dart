/// The shop database. Money columns hold whole paise (INTEGER); percentages hold basis points.
/// Raise [schemaVersion] and add a step to [migrations] for every change after the first release.
library;

import 'package:phoebix_sync_protocol/sync_protocol.dart';

const schemaVersion = 7;

/// Every table, index and trigger, created when missing each time a database opens (before [migrations] run).
final schema = '$_tables${syncSchema()}';

const _tables = r'''
CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value_json TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('admin','staff')),
  password_hash TEXT NOT NULL,
  must_change_password INTEGER NOT NULL DEFAULT 0,
  active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS products (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, brand TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT 'Others', hsn TEXT NOT NULL DEFAULT '',
  reorder INTEGER NOT NULL DEFAULT 0, price INTEGER NOT NULL, mrp INTEGER NOT NULL,
  gst INTEGER NOT NULL DEFAULT 0, emoji TEXT NOT NULL DEFAULT '', tone TEXT NOT NULL DEFAULT '',
  units_per_pack INTEGER NOT NULL DEFAULT 1 CHECK (units_per_pack >= 1),
  allow_loose INTEGER NOT NULL DEFAULT 0,
  barcode TEXT NOT NULL DEFAULT '',
  manufacturer TEXT NOT NULL DEFAULT '', composition TEXT NOT NULL DEFAULT '',
  min_stock INTEGER NOT NULL DEFAULT 0, max_stock INTEGER NOT NULL DEFAULT 0,
  max_discount INTEGER NOT NULL DEFAULT 10000,
  central_id TEXT NOT NULL DEFAULT '', local_price INTEGER NOT NULL DEFAULT 0,
  schedule TEXT NOT NULL DEFAULT '', refill_days INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS batches (
  id TEXT PRIMARY KEY, product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  batch TEXT NOT NULL, expiry TEXT NOT NULL, stock INTEGER NOT NULL CHECK (stock >= 0),
  purchase_rate INTEGER NOT NULL DEFAULT 0, distributor_id TEXT
);
CREATE TABLE IF NOT EXISTS customers (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL, email TEXT NOT NULL DEFAULT '—',
  address TEXT NOT NULL DEFAULT '', state TEXT NOT NULL DEFAULT '', gstin TEXT NOT NULL DEFAULT '',
  drug_license TEXT NOT NULL DEFAULT '', points INTEGER NOT NULL DEFAULT 0 CHECK (points >= 0),
  tier TEXT NOT NULL DEFAULT 'Member', spent INTEGER NOT NULL DEFAULT 0, visits INTEGER NOT NULL DEFAULT 0,
  joined TEXT NOT NULL, initials TEXT NOT NULL DEFAULT '',
  whatsapp_opt_in INTEGER NOT NULL DEFAULT 0, language TEXT NOT NULL DEFAULT 'en'
);
CREATE TABLE IF NOT EXISTS offers (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, discount INTEGER NOT NULL, type TEXT NOT NULL,
  "end" TEXT NOT NULL, enabled INTEGER NOT NULL DEFAULT 1
);
CREATE TABLE IF NOT EXISTS sales (
  id TEXT PRIMARY KEY, seq INTEGER NOT NULL, customer_id TEXT, customer_name TEXT NOT NULL,
  date TEXT NOT NULL, total INTEGER NOT NULL, items INTEGER NOT NULL, payment TEXT NOT NULL,
  status TEXT NOT NULL, earned INTEGER NOT NULL DEFAULT 0, redeemed INTEGER NOT NULL DEFAULT 0,
  sold_by_id INTEGER, sold_by_username TEXT, sold_by_name TEXT,
  gateway TEXT, phonepe_order_id TEXT, phonepe_transaction_id TEXT,
  lines_json TEXT, totals_json TEXT,
  doctor_id TEXT, doctor_name TEXT, shift_id INTEGER, cancelled_by TEXT, cancelled_at TEXT, created_at TEXT,
  store_json TEXT, register_json TEXT
);
CREATE TABLE IF NOT EXISTS payments (
  merchant_order_id TEXT PRIMARY KEY, amount INTEGER NOT NULL, status TEXT NOT NULL,
  intent_json TEXT NOT NULL, provider_order_id TEXT, sale_id TEXT,
  created_at TEXT NOT NULL, updated_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS doctors (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '',
  registration TEXT NOT NULL DEFAULT '', specialty TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL,
  address TEXT NOT NULL DEFAULT ''
);
CREATE TABLE IF NOT EXISTS distributors (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '', email TEXT NOT NULL DEFAULT '',
  gstin TEXT NOT NULL DEFAULT '', drug_license TEXT NOT NULL DEFAULT '', address TEXT NOT NULL DEFAULT '',
  state TEXT NOT NULL DEFAULT '', opening_balance INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL,
  drug_license_expiry TEXT NOT NULL DEFAULT ''
);
CREATE TABLE IF NOT EXISTS purchases (
  id TEXT PRIMARY KEY, seq INTEGER NOT NULL, distributor_id TEXT NOT NULL REFERENCES distributors(id),
  distributor_name TEXT NOT NULL, invoice_no TEXT NOT NULL, date TEXT NOT NULL, payment TEXT NOT NULL,
  status TEXT NOT NULL, total INTEGER NOT NULL, credit_used INTEGER NOT NULL DEFAULT 0,
  lines_json TEXT NOT NULL, totals_json TEXT NOT NULL,
  created_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, cancelled_by TEXT
);
CREATE TABLE IF NOT EXISTS purchase_returns (
  id TEXT PRIMARY KEY, seq INTEGER NOT NULL, distributor_id TEXT NOT NULL REFERENCES distributors(id),
  distributor_name TEXT NOT NULL, date TEXT NOT NULL, reason TEXT NOT NULL, total INTEGER NOT NULL,
  lines_json TEXT NOT NULL, created_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS sale_returns (
  id TEXT PRIMARY KEY, seq INTEGER NOT NULL, sale_id TEXT NOT NULL REFERENCES sales(id),
  customer_id TEXT, customer_name TEXT NOT NULL, date TEXT NOT NULL, refund_mode TEXT NOT NULL,
  total INTEGER NOT NULL, lines_json TEXT NOT NULL, shift_id INTEGER,
  created_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS ledger_payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  party_type TEXT NOT NULL CHECK (party_type IN ('customer','distributor')),
  party_id TEXT NOT NULL, party_name TEXT NOT NULL, date TEXT NOT NULL, amount INTEGER NOT NULL CHECK (amount > 0),
  mode TEXT NOT NULL, note TEXT NOT NULL DEFAULT '', shift_id INTEGER,
  created_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS shifts (
  id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, username TEXT NOT NULL, name TEXT NOT NULL,
  opened_at TEXT NOT NULL, closed_at TEXT, opening_cash INTEGER NOT NULL DEFAULT 0,
  closing_cash INTEGER, expected_cash INTEGER, note TEXT NOT NULL DEFAULT ''
);
CREATE TABLE IF NOT EXISTS attachments (
  id INTEGER PRIMARY KEY AUTOINCREMENT, owner_type TEXT NOT NULL, owner_id TEXT NOT NULL,
  filename TEXT NOT NULL, content BLOB NOT NULL, created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS devices (
  id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, token_hash TEXT NOT NULL UNIQUE,
  created_at TEXT NOT NULL, last_seen TEXT, revoked_at TEXT
);
CREATE TABLE IF NOT EXISTS transfers (
  id TEXT PRIMARY KEY, direction TEXT NOT NULL CHECK (direction IN ('in', 'out')),
  from_name TEXT NOT NULL, to_name TEXT NOT NULL, status TEXT NOT NULL, note TEXT NOT NULL DEFAULT '',
  lines_json TEXT NOT NULL DEFAULT '[]', sent_json TEXT NOT NULL DEFAULT '[]', received_json TEXT NOT NULL DEFAULT '[]',
  created_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, dispatched_by TEXT NOT NULL DEFAULT '',
  dispatched_at TEXT, received_by TEXT NOT NULL DEFAULT '', received_at TEXT, updated_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS refills (
  id INTEGER PRIMARY KEY AUTOINCREMENT, customer_id TEXT NOT NULL, product_id TEXT NOT NULL,
  product_name TEXT NOT NULL, sale_id TEXT NOT NULL, due_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'due' CHECK (status IN ('due','sent','skipped','done')),
  sent_at TEXT, sent_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_refills_status ON refills(status, due_date);
CREATE INDEX IF NOT EXISTS idx_refills_customer ON refills(customer_id, product_id);
CREATE UNIQUE INDEX IF NOT EXISTS idx_products_barcode ON products(barcode) WHERE barcode <> '';
CREATE INDEX IF NOT EXISTS idx_batches_product ON batches(product_id);
CREATE INDEX IF NOT EXISTS idx_purchases_distributor ON purchases(distributor_id);
CREATE INDEX IF NOT EXISTS idx_sale_returns_sale ON sale_returns(sale_id);
CREATE INDEX IF NOT EXISTS idx_ledger_party ON ledger_payments(party_type, party_id);
CREATE INDEX IF NOT EXISTS idx_attachments_owner ON attachments(owner_type, owner_id);
''';

/// SQL to run when opening a database made at an older version: migrations[n] upgrades version n to n + 1.
const migrations = <int, String>{
  // 1 -> 2: each bill keeps the store details (GSTIN, address, state) it was made under.
  1: 'ALTER TABLE sales ADD COLUMN store_json TEXT;',
  // 2 -> 3: the head-office outbox. Its tables and triggers are new, so [schema] has already made them.
  2: 'SELECT 1;',
  // 3 -> 4: stock transfers between branches. A new table with its triggers, made by [schema].
  3: 'SELECT 1;',
  // 4 -> 5: a product linked to the head office's central list, and whether this branch keeps its own price.
  4: "ALTER TABLE products ADD COLUMN central_id TEXT NOT NULL DEFAULT '';"
      'ALTER TABLE products ADD COLUMN local_price INTEGER NOT NULL DEFAULT 0;',
  // 5 -> 6: the Drugs Rules: a medicine's schedule, the prescriber's address for the H1 and X registers, the
  // patient and prescriber as a register bill recorded them, and when a distributor's drug licence lapses.
  5: "ALTER TABLE products ADD COLUMN schedule TEXT NOT NULL DEFAULT '';"
      'ALTER TABLE sales ADD COLUMN register_json TEXT;'
      "ALTER TABLE doctors ADD COLUMN address TEXT NOT NULL DEFAULT '';"
      "ALTER TABLE distributors ADD COLUMN drug_license_expiry TEXT NOT NULL DEFAULT '';",
  // 6 -> 7: refill reminders: how long a pack lasts, which customers agreed to WhatsApp reminders and in which
  // language. The refills table is new, so [schema] has made it.
  6: 'ALTER TABLE products ADD COLUMN refill_days INTEGER NOT NULL DEFAULT 0;'
      'ALTER TABLE customers ADD COLUMN whatsapp_opt_in INTEGER NOT NULL DEFAULT 0;'
      "ALTER TABLE customers ADD COLUMN language TEXT NOT NULL DEFAULT 'en';",
};

// ---- head office ---------------------------------------------------------------------------------------------

/// The tables a branch sends to its head office: table -> (entity, key column). Payments in progress, attached
/// prescriptions, paired devices and refill reminders stay on the PC; so do all settings except the store profile.
const syncedTables = <String, (String, String)>{
  'users': (Entity.user, 'id'),
  'products': (Entity.product, 'id'),
  'batches': (Entity.batch, 'id'),
  'customers': (Entity.customer, 'id'),
  'offers': (Entity.offer, 'id'),
  'doctors': (Entity.doctor, 'id'),
  'distributors': (Entity.distributor, 'id'),
  'sales': (Entity.sale, 'id'),
  'sale_returns': (Entity.saleReturn, 'id'),
  'purchases': (Entity.purchase, 'id'),
  'purchase_returns': (Entity.purchaseReturn, 'id'),
  'ledger_payments': (Entity.ledgerPayment, 'id'),
  'shifts': (Entity.shift, 'id'),
  'transfers': (Entity.transfer, 'id'),
  'settings': (Entity.store, 'key'),
};

/// Columns never sent: a user's password hash stays on the PC.
const unsyncedColumns = <String, Set<String>>{'users': {'password_hash'}};

/// The one settings row that is sent.
const syncedSettingsKey = 'store';

/// The outbox: which records changed, in order. Triggers fill it in the same transaction as the change, so no
/// write path can be missed, but only while [sync_state] is on (the shop is enrolled with a head office): a
/// single shop records nothing. What a record holds is read when it is sent, so a record changed many times
/// is sent once. A 'reset' row asks the head office to forget the branch's records before the rows after it.
String syncSchema() {
  final buffer = StringBuffer(r'''
CREATE TABLE IF NOT EXISTS sync_outbox (
  seq INTEGER PRIMARY KEY AUTOINCREMENT, entity TEXT NOT NULL, entity_id TEXT NOT NULL,
  op TEXT NOT NULL CHECK (op IN ('upsert','delete','reset')), at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS sync_state (id INTEGER PRIMARY KEY CHECK (id = 1), enabled INTEGER NOT NULL DEFAULT 0);
INSERT OR IGNORE INTO sync_state (id, enabled) VALUES (1, 0);
''');
  for (final MapEntry(key: table, value: (entity, key)) in syncedTables.entries) {
    for (final (event, row, op) in [('INSERT', 'NEW', 'upsert'), ('UPDATE', 'NEW', 'upsert'), ('DELETE', 'OLD', 'delete')]) {
      final only = table == 'settings' ? " AND $row.key = '$syncedSettingsKey'" : '';
      buffer.writeln('CREATE TRIGGER IF NOT EXISTS sync_${table}_${event.toLowerCase()} AFTER $event ON $table '
          'WHEN (SELECT enabled FROM sync_state WHERE id = 1) = 1$only BEGIN '
          "INSERT INTO sync_outbox (entity, entity_id, op, at) VALUES ('$entity', $row.$key, '$op', "
          "strftime('%Y-%m-%dT%H:%M:%fZ', 'now')); END;");
    }
  }
  return buffer.toString();
}
