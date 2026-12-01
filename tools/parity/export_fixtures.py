"""Export parity fixtures: run the Python business rules (the reference spec) over fixed cases and write the
expected results as JSON for the Dart port's tests (app/test/fixtures/domain_parity.json).

Each case is {"fn": name, "args": [...], "out": result} or {"fn", "args", "error": message}. Money is in rupees as
Python computed it; the Dart tests convert to paise and allow a difference of at most 1 paisa.

Run from the repository root:  python tools/parity/export_fixtures.py
"""
import json
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))

from phx.domain import rules, security, trade  # noqa: E402

OUT = ROOT / "app" / "test" / "fixtures" / "domain_parity.json"
ON = "2026-06-15"  # fixed "today" for every date-dependent rule
FUTURE = "2030-12-31"
cases = []


def case(fn, *args, call=None):
    """Record fn(*args): its result, or the message of the ValueError it raises."""
    target = call or _lookup(fn)
    try:
        cases.append({"fn": fn, "args": list(args), "out": _plain(target(*args))})
    except ValueError as error:
        cases.append({"fn": fn, "args": list(args), "error": str(error)})


def _lookup(fn):
    module, name = fn.split(".")
    return getattr({"rules": rules, "trade": trade, "security": security}[module], name)


def _plain(value):
    if isinstance(value, tuple):
        return [_plain(v) for v in value]
    if isinstance(value, list):
        return [_plain(v) for v in value]
    if isinstance(value, dict):
        return {str(k): _plain(v) for k, v in value.items()}
    if isinstance(value, set):
        return sorted(value)
    return value


rng = random.Random(20261201)
PRICES = [1.0, 2.5, 9.99, 12.35, 33.33, 45.5, 99.99, 100.0, 149.75, 333.33, 1234.56, 0.05, 7.1]


def random_line():
    price = rng.choice(PRICES) if rng.random() < 0.6 else round(rng.uniform(0.5, 2500), 2)
    line = {"qty": rng.choice([1, 1, 2, 3, 5, 7, 10, 13]), "price": price, "gst": rng.choice(rules.GST_RATES)}
    if rng.random() < 0.35:
        line["disc"] = rng.choice([2.5, 5, 7.5, 10, 12.5, 15, 33.33])
    return line


RULES = dict(rules.DEFAULT_RULES)

# ---- sales maths ----------------------------------------------------------------
for i in range(400):
    lines = [random_line() for _ in range(rng.randint(1, 6))]
    customer = {"points": rng.choice([0, 10, 55, 500, 5000]), "state": rng.choice(["", "Kerala", "Tamil Nadu"])} \
        if rng.random() < 0.6 else None
    offer = manual = None
    pick = rng.random()
    if pick < 0.2:
        offer = {"type": rng.choice(["percent", "fixed"]), "discount": rng.choice([5, 10, 25, 50, 150])}
    elif pick < 0.45:
        manual = [rng.choice(["percent", "fixed"]), rng.choice([0, 3, 10, 40, 99999])]
    redeem = rng.choice([0, 5, 20, 100, 10000])
    case("rules.cart_totals", lines, RULES, customer, offer, manual, redeem)
    totals = rules.cart_totals(lines, RULES, customer, offer, tuple(manual) if manual else None, redeem)
    case("rules.points_earned", totals, RULES, customer)
    store = {"state": "Kerala"}
    intra = rules.is_intra_state(store, customer)
    case("rules.invoice_lines", lines, totals, intra)

case("rules.cart_totals", [], RULES, None, None, None, 0)
case("rules.cart_totals", [{"qty": 3, "price": 0.1, "gst": 12}], RULES, None, None, None, 0)
case("rules.cart_totals", [{"qty": 1, "price": 0.125, "gst": 5}, {"qty": 1, "price": 0.135, "gst": 5}],
     RULES, None, None, None, 0)
for spent in (0, 4999.99, 5000, 9999, 10000, 25000):
    case("rules.tier_for", spent)
for store_state, customer in (("Kerala", None), ("Kerala", {"state": ""}), ("Kerala", {"state": " kerala "}),
                              ("Kerala", {"state": "Goa"}), ("", {"state": "Goa"})):
    case("rules.is_intra_state", {"state": store_state}, customer)

# ---- units, packs and stock -------------------------------------------------------
for per_pack in (1, 10, 15):
    for units in (0, 1, 9, 10, 11, 25, 150):
        case("rules.format_stock", units, per_pack)
for product in ({"price": 35.0, "unitsPerPack": 10}, {"price": 100.0, "unitsPerPack": 3}, {"price": 9.99}):
    for unit in ("pack", "loose"):
        case("rules.unit_price", product, unit)
        case("rules.base_qty", product, unit, 4)
for unit, per in (("loose", 10), ("pack", 10), ("pack", 1)):
    case("rules.unit_label", unit, per)
for value in (None, "", "1", "10", "1000", "1001", "0", "abc", 2.0):
    case("rules.parse_units_per_pack", value)

PRODUCT = {"unitsPerPack": 10, "batches": [
    {"id": "b1", "batch": "A1", "expiry": "2026-06-01", "stock": 100},   # expired on ON
    {"id": "b2", "batch": "B2", "expiry": "2026-09-30", "stock": 25},
    {"id": "b3", "batch": "C3", "expiry": "2027-03-31", "stock": 40},
    {"id": "b4", "batch": "A0", "expiry": "2026-09-30", "stock": 12},
]}
for reserved in ({}, {"b2": 20}, {"b2": 25, "b4": 12}, {"b3": 35}):
    for unit, count in (("pack", 1), ("pack", 3), ("pack", 8), ("loose", 7), ("loose", 70), ("loose", 77)):
        case("rules.allocate", PRODUCT, reserved, unit, count, ON)
    case("rules.free_units", PRODUCT, reserved, ON)
    for need in (1, 10, 30):
        case("rules.available_batch", PRODUCT, reserved, ON, need)
for stock, reorder in ((50, 5), (51, 5), (0, 0)):
    case("rules.is_low_stock", {"stock": stock, "reorder": reorder, "unitsPerPack": 10})

# ---- barcodes and scans -------------------------------------------------------------
SCANS = ["8901234567894", "  8901234567894\r\n", "]E08901234567894", "12345670", "036000291452",
         "0108901234567894172812311OAB123", "01089012345678941728123110AB123\x1d21SERIAL",
         "(01)08901234567894(17)281200(10)LOT 9", "]d20108901234567894172811001OX", "abc-123",
         "0108901234567894", "01ABCDEFGHIJKLMN", "", "   ", "x" * 49, "(01)123(10)B"]
for raw in SCANS:
    case("rules.parse_scan", raw)
for code in ("8901234567894", "036000291452", "12345670", "abc def", "a\x1db", "x" * 49, None, "00000000000000"):
    case("rules.normalize_barcode", code)
for n in (0, 1, 42, 99999999999):
    case("trade.internal_ean13", n)
for code in ("8901234567894", "08901234567894", "2000000000015", "8901234567890", "123"):
    case("trade.ean13_modules", code)
for first12 in ("890123456789", "200000000001", "000000000000"):
    case("trade.ean13_check", first12)

# ---- validation (messages are shown to users, so they are part of the spec) ----------
for data in ({"name": "Asha Nair", "phone": "98470 12345", "state": "Kerala"},
             {"name": "", "phone": "9847012345"}, {"name": "A", "phone": "123"},
             {"name": "B", "phone": "+91 98470 12345", "gstin": "32abcde1234f1z5"},
             {"name": "C", "phone": "9847012345", "gstin": "BAD"}, {"name": "x" * 81, "phone": "9847012345"},
             {"name": "  many   spaces  here ", "phone": "9847012345", "email": ""}):
    case("rules.validate_customer", data, ["+91-98470-12345"] if data.get("name") == "B" else [])
for price, mrp in ((10, 12), ("10.005", "12"), (0, 5), (13, 12), ("x", 1)):
    case("rules.validate_prices", price, mrp)
for data in ({"name": "Para 650", "price": 30, "mrp": 32, "gst": 12, "unitsPerPack": 15, "allowLoose": "yes",
              "barcode": "8901234567894"},
             {"name": "Syrup", "price": 50, "mrp": 60, "gst": 12, "stock": 3, "batch": "S1", "expiry": FUTURE},
             {"name": "Syrup", "price": 50, "mrp": 60, "gst": 12, "stock": 3, "batch": "", "expiry": FUTURE},
             {"name": "Bad GST", "price": 50, "mrp": 60, "gst": 7},
             {"name": "", "price": 1, "mrp": 1, "gst": 0}, {"name": "Neg", "price": 1, "mrp": 1, "gst": 0, "reorder": -1}):
    case("rules.validate_product", data)
for item in (("B1", FUTURE, 2, [], 10, 5), ("", FUTURE, 1, [], 1, 0), ("B1", "2030-13-01", 1, [], 1, 0),
             ("B1", FUTURE, 0, [], 10, 0), ("B1", FUTURE, 1, [{"batch": "B1", "expiry": "2031-01-31", "stock": 4}], 1, 0)):
    case("rules.validate_receive", *item)
for data in ({"pointsPerRupee": 1, "earnPer": 100, "redeemMaxPercent": 20}, {"pointsPerRupee": 11, "earnPer": 1,
             "redeemMaxPercent": 5}, {"pointsPerRupee": "x"}, {"pointsPerRupee": 1, "earnPer": 0, "redeemMaxPercent": 5}):
    case("rules.validate_rules", data)
for item in (("Diwali", 10, "percent", FUTURE), ("", 10, "percent", FUTURE), ("Big", 101, "percent", FUTURE),
             ("Flat", 50, "fixed", FUTURE), ("X", 5, "bogo", FUTURE), ("Y", 5, "fixed", "31/12/2030")):
    case("rules.validate_offer", *item)
for data in ({"name": "Phoebix", "invoicePrefix": "INV", "gstin": "32abcde1234f1z5", "state": "Kerala"},
             {"name": "", "invoicePrefix": "INV"}, {"name": "S", "invoicePrefix": "I", "gstin": "nope"}):
    case("rules.validate_store", data)
for data in ({"accountHolder": "Asha", "bankName": "HDFC", "accountNumber": "1234 5678 9012", "ifsc": "hdfc0001234",
              "upiId": "shop@hdfc"}, {"accountNumber": "123"}, {"upiId": "bad"}, {"bankName": "HDFC"}, {},
             {"accountType": "Fixed"}):
    case("rules.validate_bank", data)
for value in ("0", "5", "12.345", "101", "x", None):
    case("rules.validate_line_discount", value, 10, "Para")
for value in (ON, "2026-06-16", "2025-06-14", "2025-06-15", "15-06-2026"):
    case("rules.validate_bill_date", value, ON)
for value in ("short", "longenough", "x" * 129):
    case("rules.validate_password", value)
for name in ("Asha Nair", "asha", "", "  a  b  c "):
    case("rules.initials_for", name)
for expiry in ("2026-06-14", "2026-06-15", "2026-09-13", "2026-09-14"):
    case("rules.is_expired", expiry, ON)
    case("rules.is_near_expiry", expiry, ON)

# ---- purchases, returns and balances -----------------------------------------------
PURCHASE_PRODUCT = {"id": "p1", "name": "Para 650", "mrp": 32.0, "price": 30.0, "gst": 12, "hsn": "3004"}
for raw in ({"batch": "P1", "expiry": FUTURE, "qty": "10", "free": "1", "rate": "21.5", "disc": "5"},
            {"batch": "", "expiry": FUTURE, "qty": 1, "rate": 1}, {"batch": "P1", "expiry": "2026-01-01", "qty": 1, "rate": 1},
            {"batch": "P1", "expiry": FUTURE, "qty": 0, "free": 0, "rate": 1},
            {"batch": "P1", "expiry": FUTURE, "qty": 1, "rate": 40}, {"batch": "P1", "expiry": FUTURE, "qty": 1, "rate": 1, "gst": 7},
            {"batch": "P1", "expiry": FUTURE, "qty": "2.0", "rate": "₹1,000", "mrp": "2000", "price": "1500"}):
    case("trade.validate_purchase_line", raw, PURCHASE_PRODUCT, ON)
for i in range(150):
    lines = [{"qty": rng.choice([1, 2, 10, 24, 100]), "rate": round(rng.uniform(1, 900), 2),
              "disc": rng.choice([0, 0, 2, 5, 7.5, 10]), "gst": rng.choice(rules.GST_RATES), "free": rng.choice([0, 1, 2])}
             for _ in range(rng.randint(1, 8))]
    cash = rng.choice([0, 0, 1, 2.5, 3])
    extra = rng.choice([0, 0, 5, 50])
    credit = rng.choice([0, 0, 10])
    case("trade.purchase_totals", lines, cash, extra, credit)
case("trade.purchase_totals", [{"qty": 1, "rate": 10, "disc": 0, "gst": 0}], 101, 0, 0)
case("trade.purchase_totals", [{"qty": 1, "rate": 10, "disc": 0, "gst": 0}], 0, 8, 3)
for line in ({"qty": 10, "free": 2, "taxable": 215.0}, {"qty": 0, "free": 0, "taxable": 0}, {"qty": 3, "free": 0, "taxable": 100}):
    case("trade.landed_rate", line)
for item in ((7, 10, 21.5, 12), (10, 10, 21.5, 12), (1, 1, 99.99, 18), (3, 15, 33.33, 5)):
    case("trade.return_value", *item)
case("trade.distributor_balance", 1000.5, [{"total": 200, "status": "Credit"}, {"total": 300, "status": "Cash"},
                                          {"total": 50.25, "status": "Credit"}], [{"amount": 100}])
case("trade.credit_note_balance", [{"total": 120.5}, {"total": 30}], [{"creditUsed": 50, "status": "Credit"},
                                                                    {"creditUsed": 70, "status": "Cancelled"}])
case("trade.customer_balance", [{"id": "S1", "total": 500, "status": "Credit"}, {"id": "S2", "total": 90, "status": "Paid"}],
     [{"saleId": "S1", "total": 100, "refundMode": "Adjust in credit"}, {"saleId": "S2", "total": 90, "refundMode": "Cash"}],
     [{"amount": 150}])
for item in ((100, "Cash", "ok"), ("1,250.50", "UPI", ""), (0, "Cash", ""), (10, "Barter", ""), ("x", "Cash", "")):
    case("trade.validate_payment", *item)
for data in ({"name": "Kerala Pharma", "gstin": "32abcde1234f1z5", "phone": "0484 2345678", "openingBalance": "-500"},
             {"name": "kerala pharma"}, {"name": ""}, {"name": "X", "phone": "12"}):
    case("trade.validate_distributor", data, ["Kerala Pharma"] if data.get("name") == "kerala pharma" else [])
for data in ({"name": "Dr Rao", "specialty": "GP"}, {"name": ""}, {"name": "X", "phone": "1"}):
    case("trade.validate_doctor", data)

# ---- bill import, search helpers ----------------------------------------------------
for text in ("", "12/27", "12/2027", "Dec-27", "dec 2027", "2027-12", "2027-12-15", "15/12/2027", "31/02/2027",
             "13/27", "Foo-27", "next year", "1.5.28", "2027/2"):
    case("trade.parse_expiry", text)
for headers in (["Item Name", "Batch No", "Exp", "Qty", "Free", "PTR", "MRP", "Disc%", "GST%", "HSN", "Pack"],
                ["Product", "Batch", "Expiry Date", "Quantity", "Rate", "Tax"], ["Description", "Lot", "Exp Date",
                "Billed Qty", "Scheme", "Net Rate", "Max Retail Price", "Trade Discount", "IGST", "HSN/SAC", "Packing"],
                ["", "Something", "Code"]):
    case("trade.guess_mapping", headers)
case("trade.rows_from_table", [["Para", "B1", "12/27", "10", "1", "21.5", "32", "5%", "12 %"], ["", "", "", ""],
                               ["Cough", "C1", "bad", "2", "", "50", "60", "", "12"]],
     {"name": 0, "batch": 1, "expiry": 2, "qty": 3, "free": 4, "rate": 5, "mrp": 6, "disc": 7, "gst": 8})
for text in ("Paracetamol 650mg + Caffeine", "caffeine, paracetamol 650 mg", "Amoxicillin 500 MG and Clavulanate 125mg",
             "", "  ", "Vitamin D3 60000 IU / Calcium"):
    case("trade.composition_key", text)
for text in ("120*3-15", "120 x 3", "10/4", "10/0", "2**10", "abc", "12", "(1+2)*3", "7 % 3", "-5+2", "1e5*2",
             "99999999*99999999", "1,000 + 1", "3 ÷ 4", "4 × 2.5", ""):
    case("trade.calculate", text)

# ---- passwords: the Dart port must verify hashes made by Python and vice versa --------
security.secrets.token_bytes = rng.randbytes  # fixed salts, so re-running gives the same file
for password in ("admin123", "correct horse battery staple", "ünïcödé-pässwörd"):
    stored = security.hash_password(password)
    cases.append({"fn": "security.verify_password", "args": [password, stored], "out": True})
    cases.append({"fn": "security.verify_password", "args": [password + "x", stored], "out": False})

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(json.dumps({"on": ON, "cases": cases}, ensure_ascii=False, indent=1), encoding="utf-8")
print(f"{len(cases)} cases -> {OUT.relative_to(ROOT)}")
