SCHEMA = """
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
  reorder INTEGER NOT NULL DEFAULT 0, price REAL NOT NULL, mrp REAL NOT NULL,
  gst INTEGER NOT NULL DEFAULT 0, emoji TEXT NOT NULL DEFAULT '', tone TEXT NOT NULL DEFAULT '',
  units_per_pack INTEGER NOT NULL DEFAULT 1 CHECK (units_per_pack >= 1),
  allow_loose INTEGER NOT NULL DEFAULT 0,
  barcode TEXT NOT NULL DEFAULT ''
);
CREATE TABLE IF NOT EXISTS batches (
  id TEXT PRIMARY KEY, product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  batch TEXT NOT NULL, expiry TEXT NOT NULL, stock INTEGER NOT NULL CHECK (stock >= 0)
);
CREATE TABLE IF NOT EXISTS customers (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL, email TEXT NOT NULL DEFAULT '—',
  address TEXT NOT NULL DEFAULT '', state TEXT NOT NULL DEFAULT '', gstin TEXT NOT NULL DEFAULT '',
  drug_license TEXT NOT NULL DEFAULT '', points INTEGER NOT NULL DEFAULT 0 CHECK (points >= 0),
  tier TEXT NOT NULL DEFAULT 'Member', spent REAL NOT NULL DEFAULT 0, visits INTEGER NOT NULL DEFAULT 0,
  joined TEXT NOT NULL, initials TEXT NOT NULL DEFAULT ''
);
CREATE TABLE IF NOT EXISTS offers (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, discount REAL NOT NULL, type TEXT NOT NULL,
  end TEXT NOT NULL, enabled INTEGER NOT NULL DEFAULT 1
);
CREATE TABLE IF NOT EXISTS sales (
  id TEXT PRIMARY KEY, seq INTEGER NOT NULL, customer_id TEXT, customer_name TEXT NOT NULL,
  date TEXT NOT NULL, total REAL NOT NULL, items INTEGER NOT NULL, payment TEXT NOT NULL,
  status TEXT NOT NULL, earned INTEGER NOT NULL DEFAULT 0, redeemed INTEGER NOT NULL DEFAULT 0,
  sold_by_id INTEGER, sold_by_username TEXT, sold_by_name TEXT,
  gateway TEXT, phonepe_order_id TEXT, phonepe_transaction_id TEXT,
  lines_json TEXT, totals_json TEXT
);
CREATE TABLE IF NOT EXISTS payments (
  merchant_order_id TEXT PRIMARY KEY, amount INTEGER NOT NULL, status TEXT NOT NULL,
  intent_json TEXT NOT NULL, provider_order_id TEXT, sale_id TEXT,
  created_at TEXT NOT NULL, updated_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS doctors (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '',
  registration TEXT NOT NULL DEFAULT '', specialty TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS distributors (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '', email TEXT NOT NULL DEFAULT '',
  gstin TEXT NOT NULL DEFAULT '', drug_license TEXT NOT NULL DEFAULT '', address TEXT NOT NULL DEFAULT '',
  state TEXT NOT NULL DEFAULT '', opening_balance REAL NOT NULL DEFAULT 0, created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS purchases (
  id TEXT PRIMARY KEY, seq INTEGER NOT NULL, distributor_id TEXT NOT NULL REFERENCES distributors(id),
  distributor_name TEXT NOT NULL, invoice_no TEXT NOT NULL, date TEXT NOT NULL, payment TEXT NOT NULL,
  status TEXT NOT NULL, total REAL NOT NULL, credit_used REAL NOT NULL DEFAULT 0,
  lines_json TEXT NOT NULL, totals_json TEXT NOT NULL,
  created_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, cancelled_by TEXT
);
CREATE TABLE IF NOT EXISTS purchase_returns (
  id TEXT PRIMARY KEY, seq INTEGER NOT NULL, distributor_id TEXT NOT NULL REFERENCES distributors(id),
  distributor_name TEXT NOT NULL, date TEXT NOT NULL, reason TEXT NOT NULL, total REAL NOT NULL,
  lines_json TEXT NOT NULL, created_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS sale_returns (
  id TEXT PRIMARY KEY, seq INTEGER NOT NULL, sale_id TEXT NOT NULL REFERENCES sales(id),
  customer_id TEXT, customer_name TEXT NOT NULL, date TEXT NOT NULL, refund_mode TEXT NOT NULL,
  total REAL NOT NULL, lines_json TEXT NOT NULL, shift_id INTEGER,
  created_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS ledger_payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  party_type TEXT NOT NULL CHECK (party_type IN ('customer','distributor')),
  party_id TEXT NOT NULL, party_name TEXT NOT NULL, date TEXT NOT NULL, amount REAL NOT NULL CHECK (amount > 0),
  mode TEXT NOT NULL, note TEXT NOT NULL DEFAULT '', shift_id INTEGER,
  created_by TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS shifts (
  id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, username TEXT NOT NULL, name TEXT NOT NULL,
  opened_at TEXT NOT NULL, closed_at TEXT, opening_cash REAL NOT NULL DEFAULT 0,
  closing_cash REAL, expected_cash REAL, note TEXT NOT NULL DEFAULT ''
);
CREATE TABLE IF NOT EXISTS attachments (
  id INTEGER PRIMARY KEY AUTOINCREMENT, owner_type TEXT NOT NULL, owner_id TEXT NOT NULL,
  filename TEXT NOT NULL, content BLOB NOT NULL, created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS devices (
  id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, token_hash TEXT NOT NULL UNIQUE,
  created_at TEXT NOT NULL, last_seen TEXT, revoked_at TEXT
);
"""

# Columns a database must have. CREATE TABLE IF NOT EXISTS never adds columns to an existing table, so a
# database made by a development build before these existed is reported instead of failing later.
REQUIRED_COLUMNS = {"products": ("units_per_pack", "allow_loose", "barcode")}

# Columns added after the first release. Missing ones are added in place (ALTER TABLE), so a shop's existing
# database keeps its data when Phoebix is upgraded.
MIGRATIONS = {
    "products": (
        ("manufacturer", "TEXT NOT NULL DEFAULT ''"),
        ("composition", "TEXT NOT NULL DEFAULT ''"),
        ("min_stock", "INTEGER NOT NULL DEFAULT 0"),
        ("max_stock", "INTEGER NOT NULL DEFAULT 0"),
        ("max_discount", "REAL NOT NULL DEFAULT 100"),
    ),
    "batches": (
        ("purchase_rate", "REAL NOT NULL DEFAULT 0"),
        ("distributor_id", "TEXT"),
    ),
    "sales": (
        ("doctor_id", "TEXT"),
        ("doctor_name", "TEXT"),
        ("shift_id", "INTEGER"),
        ("cancelled_by", "TEXT"),
        ("cancelled_at", "TEXT"),
        ("created_at", "TEXT"),
    ),
}

# Created after the column check above, because they reference those columns.
INDEXES = """
CREATE UNIQUE INDEX IF NOT EXISTS idx_products_barcode ON products(barcode) WHERE barcode <> '';
CREATE INDEX IF NOT EXISTS idx_purchases_distributor ON purchases(distributor_id);
CREATE INDEX IF NOT EXISTS idx_sale_returns_sale ON sale_returns(sale_id);
CREATE INDEX IF NOT EXISTS idx_ledger_party ON ledger_payments(party_type, party_id);
CREATE INDEX IF NOT EXISTS idx_attachments_owner ON attachments(owner_type, owner_id);
"""
