"""Data layer: the only package that touches sqlite3."""
import json
import sqlite3
from contextlib import closing, contextmanager

from .schema import INDEXES, MIGRATIONS, REQUIRED_COLUMNS, SCHEMA


class DataError(Exception):
    """Raised for constraint violations the caller can report."""


def _bool(row, key):
    return bool(row[key])


class UserRepo:
    def __init__(self, conn):
        self.conn = conn

    @staticmethod
    def _map(row):
        if row is None:
            return None
        return {"id": row["id"], "username": row["username"], "name": row["name"], "role": row["role"],
                "passwordHash": row["password_hash"], "mustChangePassword": _bool(row, "must_change_password"),
                "active": _bool(row, "active"), "createdAt": row["created_at"]}

    def count(self):
        return self.conn.execute("SELECT COUNT(*) FROM users").fetchone()[0]

    def active_admin_count(self):
        return self.conn.execute("SELECT COUNT(*) FROM users WHERE role='admin' AND active=1").fetchone()[0]

    def all(self):
        return [self._map(r) for r in self.conn.execute("SELECT * FROM users ORDER BY created_at, username")]

    def get(self, user_id):
        return self._map(self.conn.execute("SELECT * FROM users WHERE id=?", (user_id,)).fetchone())

    def by_username(self, username):
        return self._map(self.conn.execute("SELECT * FROM users WHERE username=?", (username,)).fetchone())

    def add(self, username, name, role, password_hash, must_change, created_at):
        try:
            cursor = self.conn.execute(
                "INSERT INTO users (username,name,role,password_hash,must_change_password,active,created_at)"
                " VALUES (?,?,?,?,?,1,?)", (username, name, role, password_hash, int(must_change), created_at))
        except sqlite3.IntegrityError as error:
            raise DataError("That username is already taken.") from error
        return cursor.lastrowid

    def update(self, user_id, name, role, active, password_hash, must_change):
        self.conn.execute(
            "UPDATE users SET name=?, role=?, active=?, password_hash=?, must_change_password=? WHERE id=?",
            (name, role, int(active), password_hash, int(must_change), user_id))


class SettingsRepo:
    def __init__(self, conn):
        self.conn = conn

    def get(self, key, default):
        row = self.conn.execute("SELECT value_json FROM settings WHERE key=?", (key,)).fetchone()
        return {**default, **json.loads(row[0])} if row else dict(default)

    def has(self, key):
        return self.conn.execute("SELECT 1 FROM settings WHERE key=?", (key,)).fetchone() is not None

    def put(self, key, value):
        self.conn.execute("INSERT INTO settings (key,value_json) VALUES (?,?)"
                          " ON CONFLICT(key) DO UPDATE SET value_json=excluded.value_json",
                          (key, json.dumps(value, ensure_ascii=False)))


class ProductRepo:
    def __init__(self, conn):
        self.conn = conn

    def _hydrate(self, row):
        batches = [dict(id=b["id"], batch=b["batch"], expiry=b["expiry"], stock=b["stock"],
                        purchaseRate=b["purchase_rate"], distributorId=b["distributor_id"]) for b in
                   self.conn.execute("SELECT * FROM batches WHERE product_id=? ORDER BY expiry, batch", (row["id"],))]
        product = {k: row[k] for k in row.keys()}
        product["unitsPerPack"] = product.pop("units_per_pack", 1) or 1
        product["allowLoose"] = bool(product.pop("allow_loose", 0))
        product["minStock"] = product.pop("min_stock", 0)
        product["maxStock"] = product.pop("max_stock", 0)
        product["maxDiscount"] = product.pop("max_discount", 100)
        product.update(batches=batches, stock=sum(b["stock"] for b in batches),
                       batch=batches[0]["batch"] if batches else "", expiry=batches[0]["expiry"] if batches else "")
        return product

    def all(self):
        return [self._hydrate(r) for r in self.conn.execute("SELECT * FROM products ORDER BY name")]

    def get(self, product_id):
        row = self.conn.execute("SELECT * FROM products WHERE id=?", (product_id,)).fetchone()
        return self._hydrate(row) if row else None

    def count(self):
        return self.conn.execute("SELECT COUNT(*) FROM products").fetchone()[0]

    DETAIL_DEFAULTS = {"manufacturer": "", "composition": "", "minStock": 0, "maxStock": 0, "maxDiscount": 100}

    def add(self, p):
        self.conn.execute(
            "INSERT INTO products (id,name,brand,category,hsn,reorder,price,mrp,gst,emoji,tone,units_per_pack,allow_loose,"
            "barcode,manufacturer,composition,min_stock,max_stock,max_discount) VALUES (:id,:name,:brand,:category,"
            ":hsn,:reorder,:price,:mrp,:gst,:emoji,:tone,:unitsPerPack,:allowLoose,:barcode,:manufacturer,:composition,"
            ":minStock,:maxStock,:maxDiscount)",
            {"unitsPerPack": 1, "barcode": "", **self.DETAIL_DEFAULTS, **p,
             "allowLoose": int(bool(p.get("allowLoose", False)))})

    def set_limits(self, product_id, reorder, min_stock, max_stock, max_discount):
        self.conn.execute("UPDATE products SET reorder=?, min_stock=?, max_stock=?, max_discount=? WHERE id=?",
                          (reorder, min_stock, max_stock, max_discount, product_id))

    def manufacturers(self):
        return [r[0] for r in self.conn.execute(
            "SELECT DISTINCT manufacturer FROM products WHERE manufacturer <> '' ORDER BY manufacturer")]

    def barcodes(self):
        return {r[0] for r in self.conn.execute("SELECT barcode FROM products WHERE barcode <> ''")}

    def by_barcode(self, barcode):
        if not barcode:
            return None
        row = self.conn.execute("SELECT * FROM products WHERE barcode=?", (barcode,)).fetchone()
        return self._hydrate(row) if row else None

    def update_details(self, product_id, p):
        """Edit the descriptive and price fields (pack size changes go through set_pack)."""
        self.conn.execute(
            "UPDATE products SET name=:name, brand=:brand, category=:category, hsn=:hsn, reorder=:reorder,"
            " price=:price, mrp=:mrp, gst=:gst, barcode=:barcode, manufacturer=:manufacturer,"
            " composition=:composition WHERE id=:id",
            {"manufacturer": "", "composition": "", **p, "id": product_id})

    def set_prices(self, product_id, price, mrp):
        self.conn.execute("UPDATE products SET price=?, mrp=? WHERE id=?", (price, mrp, product_id))

    def set_barcode(self, product_id, barcode):
        self.conn.execute("UPDATE products SET barcode=? WHERE id=?", (barcode, product_id))

    def set_pack(self, product_id, units_per_pack, allow_loose):
        """Change pack size, rescaling stock so the number of packs on hand is preserved.

        Raises DataError if any batch holds a part-pack (loose units), which cannot be rescaled exactly."""
        row = self.conn.execute("SELECT units_per_pack FROM products WHERE id=?", (product_id,)).fetchone()
        if row is None:
            raise DataError("Product not found.")
        old = row[0] or 1
        if old != units_per_pack:
            batches = self.conn.execute("SELECT id, stock FROM batches WHERE product_id=?", (product_id,)).fetchall()
            if any(b["stock"] % old for b in batches):
                raise DataError("Some batches have loose units left; sell or adjust them before changing pack size.")
            for b in batches:
                self.conn.execute("UPDATE batches SET stock=? WHERE id=?",
                                  (b["stock"] // old * units_per_pack, b["id"]))
        self.conn.execute("UPDATE products SET units_per_pack=?, allow_loose=? WHERE id=?",
                          (units_per_pack, int(bool(allow_loose)), product_id))

    def add_batch(self, batch_id, product_id, batch, expiry, stock, purchase_rate=0, distributor_id=None):
        self.conn.execute("INSERT INTO batches (id,product_id,batch,expiry,stock,purchase_rate,distributor_id)"
                          " VALUES (?,?,?,?,?,?,?)",
                          (batch_id, product_id, batch, expiry, stock, purchase_rate, distributor_id))

    def set_batch_stock(self, batch_id, stock):
        self.conn.execute("UPDATE batches SET stock=? WHERE id=?", (stock, batch_id))

    def set_batch_source(self, batch_id, purchase_rate, distributor_id):
        self.conn.execute("UPDATE batches SET purchase_rate=?, distributor_id=? WHERE id=?",
                          (purchase_rate, distributor_id, batch_id))

    def increment_batch(self, batch_id, qty):
        cursor = self.conn.execute("UPDATE batches SET stock = stock + ? WHERE id=?", (qty, batch_id))
        return cursor.rowcount == 1

    def batch(self, batch_id):
        row = self.conn.execute("SELECT * FROM batches WHERE id=?", (batch_id,)).fetchone()
        if not row:
            return None
        return {"id": row["id"], "productId": row["product_id"], "batch": row["batch"], "expiry": row["expiry"],
                "stock": row["stock"], "purchaseRate": row["purchase_rate"], "distributorId": row["distributor_id"]}

    def decrement_batch(self, batch_id, qty):
        """Atomically reduce stock; returns False when stock is insufficient."""
        cursor = self.conn.execute("UPDATE batches SET stock = stock - ? WHERE id=? AND stock >= ?",
                                   (qty, batch_id, qty))
        return cursor.rowcount == 1

    def next_batch_id(self, product_id):
        n = self.conn.execute("SELECT COUNT(*) FROM batches WHERE product_id=?", (product_id,)).fetchone()[0]
        existing = {r[0] for r in self.conn.execute("SELECT id FROM batches WHERE product_id=?", (product_id,))}
        while f"{product_id}-batch-{n + 1}" in existing:
            n += 1
        return f"{product_id}-batch-{n + 1}"

    def new_id(self):
        n = self.count() + 1
        while self.get(f"p{n}"):
            n += 1
        return f"p{n}"


class CustomerRepo:
    def __init__(self, conn):
        self.conn = conn

    @staticmethod
    def _map(row):
        if row is None:
            return None
        c = {k: row[k] for k in row.keys()}
        c["drugLicense"] = c.pop("drug_license")
        return c

    def all(self):
        return [self._map(r) for r in self.conn.execute("SELECT * FROM customers ORDER BY name")]

    def get(self, customer_id):
        return self._map(self.conn.execute("SELECT * FROM customers WHERE id=?", (customer_id,)).fetchone())

    def phones(self):
        return [r[0] for r in self.conn.execute("SELECT phone FROM customers")]

    def new_id(self):
        n = self.conn.execute("SELECT COUNT(*) FROM customers").fetchone()[0] + 1
        while self.get(f"c{n}"):
            n += 1
        return f"c{n}"

    def add(self, c):
        self.conn.execute(
            "INSERT INTO customers (id,name,phone,email,address,state,gstin,drug_license,points,tier,spent,visits,joined,initials)"
            " VALUES (:id,:name,:phone,:email,:address,:state,:gstin,:drugLicense,:points,:tier,:spent,:visits,:joined,:initials)",
            {"address": "", "state": "", "gstin": "", "drugLicense": "", "email": "—", **c})

    def update_loyalty(self, customer_id, points, spent, visits, tier):
        self.conn.execute("UPDATE customers SET points=?, spent=?, visits=?, tier=? WHERE id=?",
                          (points, spent, visits, tier, customer_id))


class OfferRepo:
    def __init__(self, conn):
        self.conn = conn

    def all(self):
        return [{**{k: r[k] for k in r.keys()}, "enabled": bool(r["enabled"])}
                for r in self.conn.execute("SELECT * FROM offers ORDER BY rowid DESC")]

    def get(self, offer_id):
        return next((o for o in self.all() if o["id"] == offer_id), None)

    def add(self, offer_id, name, discount, kind, end):
        self.conn.execute("INSERT INTO offers (id,name,discount,type,end,enabled) VALUES (?,?,?,?,?,1)",
                          (offer_id, name, discount, kind, end))

    def set_enabled(self, offer_id, enabled):
        self.conn.execute("UPDATE offers SET enabled=? WHERE id=?", (int(enabled), offer_id))

    def delete(self, offer_id):
        self.conn.execute("DELETE FROM offers WHERE id=?", (offer_id,))


class SaleRepo:
    def __init__(self, conn):
        self.conn = conn

    @staticmethod
    def _map(row):
        sold = ({"userId": row["sold_by_id"], "username": row["sold_by_username"], "name": row["sold_by_name"]}
                if row["sold_by_username"] else None)
        return {"id": row["id"], "customerId": row["customer_id"], "customerName": row["customer_name"],
                "date": row["date"], "total": row["total"], "items": row["items"], "payment": row["payment"],
                "status": row["status"], "earned": row["earned"], "redeemed": row["redeemed"], "soldBy": sold,
                "gateway": row["gateway"], "phonepeOrderId": row["phonepe_order_id"],
                "phonepeTransactionId": row["phonepe_transaction_id"],
                "lines": json.loads(row["lines_json"]) if row["lines_json"] else None,
                "totals": json.loads(row["totals_json"]) if row["totals_json"] else None,
                "doctorId": row["doctor_id"], "doctorName": row["doctor_name"], "shiftId": row["shift_id"],
                "cancelledBy": row["cancelled_by"], "cancelledAt": row["cancelled_at"],
                "createdAt": row["created_at"]}

    def all(self):
        return [self._map(r) for r in self.conn.execute("SELECT * FROM sales ORDER BY seq DESC")]

    def cancel(self, sale_id, by, at):
        self.conn.execute("UPDATE sales SET status='Cancelled', cancelled_by=?, cancelled_at=? WHERE id=?",
                          (by, at, sale_id))

    def get(self, sale_id):
        row = self.conn.execute("SELECT * FROM sales WHERE id=?", (sale_id,)).fetchone()
        return self._map(row) if row else None

    def by_phonepe_order(self, order_id):
        row = self.conn.execute("SELECT * FROM sales WHERE phonepe_order_id=?", (order_id,)).fetchone()
        return self._map(row) if row else None

    def max_seq(self):
        return self.conn.execute("SELECT COALESCE(MAX(seq), 1048) FROM sales").fetchone()[0]

    def add(self, s):
        sold = s.get("soldBy") or {}
        self.conn.execute(
            "INSERT INTO sales (id,seq,customer_id,customer_name,date,total,items,payment,status,earned,redeemed,"
            "sold_by_id,sold_by_username,sold_by_name,gateway,phonepe_order_id,phonepe_transaction_id,lines_json,"
            "totals_json,doctor_id,doctor_name,shift_id,created_at)"
            " VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
            (s["id"], s["seq"], s.get("customerId"), s["customerName"], s["date"], s["total"], s["items"],
             s["payment"], s["status"], s.get("earned", 0), s.get("redeemed", 0), sold.get("userId"),
             sold.get("username"), sold.get("name"), s.get("gateway"), s.get("phonepeOrderId"),
             s.get("phonepeTransactionId"),
             json.dumps(s["lines"], ensure_ascii=False) if s.get("lines") else None,
             json.dumps(s["totals"]) if s.get("totals") else None,
             s.get("doctorId"), s.get("doctorName"), s.get("shiftId"), s.get("createdAt")))


class PaymentRepo:
    def __init__(self, conn):
        self.conn = conn

    def get(self, order_id):
        row = self.conn.execute("SELECT * FROM payments WHERE merchant_order_id=?", (order_id,)).fetchone()
        if not row:
            return None
        return {"merchantOrderId": row["merchant_order_id"], "amount": row["amount"], "status": row["status"],
                "intent": json.loads(row["intent_json"]), "providerOrderId": row["provider_order_id"],
                "saleId": row["sale_id"]}

    def add(self, order_id, amount, intent, provider_order_id, now):
        self.conn.execute(
            "INSERT INTO payments (merchant_order_id,amount,status,intent_json,provider_order_id,created_at,updated_at)"
            " VALUES (?,?,'PENDING',?,?,?,?)",
            (order_id, amount, json.dumps(intent, ensure_ascii=False), provider_order_id, now, now))

    def set_status(self, order_id, status, now, sale_id=None):
        self.conn.execute("UPDATE payments SET status=?, updated_at=?, sale_id=COALESCE(?, sale_id)"
                          " WHERE merchant_order_id=?", (status, now, sale_id, order_id))


def _row_dict(row, renames=(), json_fields=()):
    if row is None:
        return None
    out = {k: row[k] for k in row.keys()}
    for key in json_fields:
        out[key.removesuffix("_json")] = json.loads(out.pop(key)) if out.get(key) else []
    for old, new in renames:
        out[new] = out.pop(old)
    return out


def _next_seq(conn, table, start):
    return conn.execute(f"SELECT COALESCE(MAX(seq), ?) FROM {table}", (start,)).fetchone()[0] + 1


def _next_text_id(conn, table, prefix):
    n = conn.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0] + 1
    while conn.execute(f"SELECT 1 FROM {table} WHERE id=?", (f"{prefix}{n}",)).fetchone():
        n += 1
    return f"{prefix}{n}"


class DoctorRepo:
    def __init__(self, conn):
        self.conn = conn

    def all(self):
        return [_row_dict(r, (("created_at", "createdAt"),))
                for r in self.conn.execute("SELECT * FROM doctors ORDER BY name")]

    def get(self, doctor_id):
        return _row_dict(self.conn.execute("SELECT * FROM doctors WHERE id=?", (doctor_id,)).fetchone(),
                         (("created_at", "createdAt"),))

    def add(self, d, created_at):
        doctor_id = _next_text_id(self.conn, "doctors", "d")
        self.conn.execute("INSERT INTO doctors (id,name,phone,registration,specialty,created_at) VALUES (?,?,?,?,?,?)",
                          (doctor_id, d["name"], d["phone"], d["registration"], d["specialty"], created_at))
        return doctor_id


DISTRIBUTOR_RENAMES = (("drug_license", "drugLicense"), ("opening_balance", "openingBalance"),
                       ("created_at", "createdAt"))


class DistributorRepo:
    def __init__(self, conn):
        self.conn = conn

    def all(self):
        return [_row_dict(r, DISTRIBUTOR_RENAMES) for r in self.conn.execute("SELECT * FROM distributors ORDER BY name")]

    def get(self, distributor_id):
        return _row_dict(self.conn.execute("SELECT * FROM distributors WHERE id=?", (distributor_id,)).fetchone(),
                         DISTRIBUTOR_RENAMES)

    def by_name(self, name):
        return _row_dict(self.conn.execute("SELECT * FROM distributors WHERE lower(name)=lower(?)", (name,)).fetchone(),
                         DISTRIBUTOR_RENAMES)

    def add(self, d, created_at):
        distributor_id = _next_text_id(self.conn, "distributors", "s")
        self.conn.execute(
            "INSERT INTO distributors (id,name,phone,email,gstin,drug_license,address,state,opening_balance,created_at)"
            " VALUES (?,?,?,?,?,?,?,?,?,?)",
            (distributor_id, d["name"], d["phone"], d["email"], d["gstin"], d["drugLicense"], d["address"], d["state"],
             d["openingBalance"], created_at))
        return distributor_id


PURCHASE_RENAMES = (("distributor_id", "distributorId"), ("distributor_name", "distributorName"),
                    ("invoice_no", "invoiceNo"), ("credit_used", "creditUsed"), ("created_by", "createdBy"),
                    ("created_at", "createdAt"), ("cancelled_by", "cancelledBy"))


class PurchaseRepo:
    def __init__(self, conn):
        self.conn = conn

    def _map(self, row):
        return _row_dict(row, PURCHASE_RENAMES, ("lines_json", "totals_json"))

    def all(self):
        return [self._map(r) for r in self.conn.execute("SELECT * FROM purchases ORDER BY date DESC, seq DESC")]

    def get(self, purchase_id):
        return self._map(self.conn.execute("SELECT * FROM purchases WHERE id=?", (purchase_id,)).fetchone())

    def find_invoice(self, distributor_id, invoice_no):
        row = self.conn.execute("SELECT id FROM purchases WHERE distributor_id=? AND lower(invoice_no)=lower(?)"
                                " AND status <> 'Cancelled'", (distributor_id, invoice_no)).fetchone()
        return row[0] if row else None

    def next_seq(self):
        return _next_seq(self.conn, "purchases", 0)

    def add(self, p):
        self.conn.execute(
            "INSERT INTO purchases (id,seq,distributor_id,distributor_name,invoice_no,date,payment,status,total,"
            "credit_used,lines_json,totals_json,created_by,created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
            (p["id"], p["seq"], p["distributorId"], p["distributorName"], p["invoiceNo"], p["date"], p["payment"],
             p["status"], p["total"], p["creditUsed"], json.dumps(p["lines"], ensure_ascii=False),
             json.dumps(p["totals"]), p["createdBy"], p["createdAt"]))

    def cancel(self, purchase_id, by):
        self.conn.execute("UPDATE purchases SET status='Cancelled', cancelled_by=? WHERE id=?", (by, purchase_id))


RETURN_RENAMES = (("distributor_id", "distributorId"), ("distributor_name", "distributorName"),
                  ("created_by", "createdBy"), ("created_at", "createdAt"))


class PurchaseReturnRepo:
    def __init__(self, conn):
        self.conn = conn

    def all(self):
        return [_row_dict(r, RETURN_RENAMES, ("lines_json",))
                for r in self.conn.execute("SELECT * FROM purchase_returns ORDER BY date DESC, seq DESC")]

    def get(self, return_id):
        return _row_dict(self.conn.execute("SELECT * FROM purchase_returns WHERE id=?", (return_id,)).fetchone(),
                         RETURN_RENAMES, ("lines_json",))

    def next_seq(self):
        return _next_seq(self.conn, "purchase_returns", 0)

    def add(self, r):
        self.conn.execute(
            "INSERT INTO purchase_returns (id,seq,distributor_id,distributor_name,date,reason,total,lines_json,"
            "created_by,created_at) VALUES (?,?,?,?,?,?,?,?,?,?)",
            (r["id"], r["seq"], r["distributorId"], r["distributorName"], r["date"], r["reason"], r["total"],
             json.dumps(r["lines"], ensure_ascii=False), r["createdBy"], r["createdAt"]))


SALE_RETURN_RENAMES = (("sale_id", "saleId"), ("customer_id", "customerId"), ("customer_name", "customerName"),
                       ("refund_mode", "refundMode"), ("shift_id", "shiftId"), ("created_by", "createdBy"),
                       ("created_at", "createdAt"))


class SaleReturnRepo:
    def __init__(self, conn):
        self.conn = conn

    def all(self):
        return [_row_dict(r, SALE_RETURN_RENAMES, ("lines_json",))
                for r in self.conn.execute("SELECT * FROM sale_returns ORDER BY date DESC, seq DESC")]

    def for_sale(self, sale_id):
        return [_row_dict(r, SALE_RETURN_RENAMES, ("lines_json",))
                for r in self.conn.execute("SELECT * FROM sale_returns WHERE sale_id=? ORDER BY seq", (sale_id,))]

    def next_seq(self):
        return _next_seq(self.conn, "sale_returns", 0)

    def add(self, r):
        self.conn.execute(
            "INSERT INTO sale_returns (id,seq,sale_id,customer_id,customer_name,date,refund_mode,total,lines_json,"
            "shift_id,created_by,created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
            (r["id"], r["seq"], r["saleId"], r.get("customerId"), r["customerName"], r["date"], r["refundMode"],
             r["total"], json.dumps(r["lines"], ensure_ascii=False), r.get("shiftId"), r["createdBy"], r["createdAt"]))


LEDGER_RENAMES = (("party_type", "partyType"), ("party_id", "partyId"), ("party_name", "partyName"),
                  ("shift_id", "shiftId"), ("created_by", "createdBy"), ("created_at", "createdAt"))


class LedgerRepo:
    """Money received from credit customers and paid to distributors."""

    def __init__(self, conn):
        self.conn = conn

    def all(self, party_type=None):
        if party_type:
            rows = self.conn.execute("SELECT * FROM ledger_payments WHERE party_type=? ORDER BY date DESC, id DESC",
                                     (party_type,))
        else:
            rows = self.conn.execute("SELECT * FROM ledger_payments ORDER BY date DESC, id DESC")
        return [_row_dict(r, LEDGER_RENAMES) for r in rows]

    def add(self, p):
        cursor = self.conn.execute(
            "INSERT INTO ledger_payments (party_type,party_id,party_name,date,amount,mode,note,shift_id,created_by,"
            "created_at) VALUES (?,?,?,?,?,?,?,?,?,?)",
            (p["partyType"], p["partyId"], p["partyName"], p["date"], p["amount"], p["mode"], p["note"],
             p.get("shiftId"), p["createdBy"], p["createdAt"]))
        return cursor.lastrowid


SHIFT_RENAMES = (("user_id", "userId"), ("opened_at", "openedAt"), ("closed_at", "closedAt"),
                 ("opening_cash", "openingCash"), ("closing_cash", "closingCash"), ("expected_cash", "expectedCash"))


class ShiftRepo:
    def __init__(self, conn):
        self.conn = conn

    def all(self):
        return [_row_dict(r, SHIFT_RENAMES) for r in self.conn.execute("SELECT * FROM shifts ORDER BY id DESC")]

    def get(self, shift_id):
        return _row_dict(self.conn.execute("SELECT * FROM shifts WHERE id=?", (shift_id,)).fetchone(), SHIFT_RENAMES)

    def open_for(self, user_id):
        return _row_dict(self.conn.execute("SELECT * FROM shifts WHERE user_id=? AND closed_at IS NULL"
                                           " ORDER BY id DESC LIMIT 1", (user_id,)).fetchone(), SHIFT_RENAMES)

    def open(self, user, opened_at, opening_cash):
        cursor = self.conn.execute("INSERT INTO shifts (user_id,username,name,opened_at,opening_cash) VALUES (?,?,?,?,?)",
                                   (user["id"], user["username"], user["name"], opened_at, opening_cash))
        return cursor.lastrowid

    def close(self, shift_id, closed_at, closing_cash, expected_cash, note):
        self.conn.execute("UPDATE shifts SET closed_at=?, closing_cash=?, expected_cash=?, note=? WHERE id=?",
                          (closed_at, closing_cash, expected_cash, note, shift_id))


class AttachmentRepo:
    def __init__(self, conn):
        self.conn = conn

    def add(self, owner_type, owner_id, filename, content, created_at):
        cursor = self.conn.execute(
            "INSERT INTO attachments (owner_type,owner_id,filename,content,created_at) VALUES (?,?,?,?,?)",
            (owner_type, owner_id, filename, sqlite3.Binary(content), created_at))
        return cursor.lastrowid

    def for_owner(self, owner_type, owner_id):
        return [{"id": r["id"], "filename": r["filename"], "createdAt": r["created_at"]} for r in self.conn.execute(
            "SELECT id, filename, created_at FROM attachments WHERE owner_type=? AND owner_id=? ORDER BY id",
            (owner_type, owner_id))]

    def content(self, attachment_id):
        row = self.conn.execute("SELECT filename, content FROM attachments WHERE id=?", (attachment_id,)).fetchone()
        return (row["filename"], bytes(row["content"])) if row else None

    def owners(self, owner_type):
        return {r[0] for r in self.conn.execute("SELECT DISTINCT owner_id FROM attachments WHERE owner_type=?",
                                                (owner_type,))}


class DeviceRepo:
    """Mobile devices paired with this PC's hub. Only a hash of each device's token is stored."""

    def __init__(self, conn):
        self.conn = conn

    @staticmethod
    def _dict(row):
        return {"id": row["id"], "name": row["name"], "createdAt": row["created_at"], "lastSeen": row["last_seen"],
                "revokedAt": row["revoked_at"]} if row else None

    def add(self, name, token_hash, created_at):
        cursor = self.conn.execute("INSERT INTO devices (name,token_hash,created_at) VALUES (?,?,?)",
                                   (name, token_hash, created_at))
        return cursor.lastrowid

    def active_by_token_hash(self, token_hash):
        return self._dict(self.conn.execute("SELECT * FROM devices WHERE token_hash=? AND revoked_at IS NULL",
                                            (token_hash,)).fetchone())

    def all(self):
        return [self._dict(r) for r in self.conn.execute("SELECT * FROM devices ORDER BY revoked_at IS NOT NULL, id DESC")]

    def touch(self, device_id, seen_at):
        self.conn.execute("UPDATE devices SET last_seen=? WHERE id=?", (seen_at, device_id))

    def revoke(self, device_id, revoked_at):
        return self.conn.execute("UPDATE devices SET revoked_at=? WHERE id=? AND revoked_at IS NULL",
                                 (revoked_at, device_id)).rowcount


class Repositories:
    """Repositories bound to one connection, i.e. one unit of work."""

    def __init__(self, conn):
        self.users, self.settings = UserRepo(conn), SettingsRepo(conn)
        self.products, self.customers = ProductRepo(conn), CustomerRepo(conn)
        self.offers, self.sales, self.payments = OfferRepo(conn), SaleRepo(conn), PaymentRepo(conn)
        self.doctors, self.distributors = DoctorRepo(conn), DistributorRepo(conn)
        self.purchases, self.purchase_returns = PurchaseRepo(conn), PurchaseReturnRepo(conn)
        self.sale_returns, self.ledger = SaleReturnRepo(conn), LedgerRepo(conn)
        self.shifts, self.attachments = ShiftRepo(conn), AttachmentRepo(conn)
        self.devices = DeviceRepo(conn)


class Database:
    def __init__(self, path):
        from pathlib import Path
        path_obj = Path(path)
        self.path = str(path_obj)

        try:
            with closing(self._connect()) as conn:
                conn.executescript(SCHEMA)
                missing = [f"{table}.{column}" for table, columns in REQUIRED_COLUMNS.items()
                           for column in columns
                           if column not in {r[1] for r in conn.execute(f"PRAGMA table_info({table})")}]
            if missing:
                raise DataError(
                    f"The database at '{self.path}' was created by an older development build and is missing "
                    f"{', '.join(missing)}. Back it up, then reset it (rebuild_fresh.bat or PHOEBIX_RESET_DB=1).")
            with closing(self._connect()) as conn:
                for table, columns in MIGRATIONS.items():
                    have = {r[1] for r in conn.execute(f"PRAGMA table_info({table})")}
                    for column, ddl in columns:
                        if column not in have:
                            conn.execute(f"ALTER TABLE {table} ADD COLUMN {column} {ddl}")
                conn.executescript(INDEXES)
        except sqlite3.OperationalError as e:
            raise sqlite3.OperationalError(
                f"Could not open database at '{self.path}'. "
                f"Ensure the directory exists and you have write permissions. "
                f"Original error: {e}"
            ) from e

    def _connect(self):
        try:
            conn = sqlite3.connect(self.path, timeout=15, isolation_level=None)
            conn.row_factory = sqlite3.Row
            conn.execute("PRAGMA foreign_keys=ON")
            conn.execute("PRAGMA journal_mode=WAL")
            return conn
        except sqlite3.OperationalError as e:
            raise sqlite3.OperationalError(
                f"Could not open database at '{self.path}'. "
                f"Error: {e}"
            ) from e

    @contextmanager
    def unit_of_work(self, write=False):
        """Yield repositories; commit on success, roll back on any error."""
        conn = self._connect()
        try:
            conn.execute("BEGIN IMMEDIATE" if write else "BEGIN")
            yield Repositories(conn)
            conn.execute("COMMIT")
        except BaseException:
            if conn.in_transaction:
                conn.execute("ROLLBACK")
            raise
        finally:
            conn.close()

    def integrity_ok(self):
        with closing(self._connect()) as conn:
            return conn.execute("PRAGMA integrity_check").fetchone()[0] == "ok"
