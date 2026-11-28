"""Pure rules for purchases, returns, accounts, search helpers and barcodes. No I/O."""
import ast
import calendar
import operator
import re
from datetime import date

from .rules import GST_RATES, GSTIN_PATTERN, clean_text, digits, is_expired, validate_date

PURCHASE_PAYMENTS = ("Credit", "Cash")
LEDGER_MODES = ("Cash", "UPI", "Card", "Bank transfer", "Cheque")
RETURN_REASONS = ("Expiry", "Near expiry", "Damaged", "Wrong item", "Other")
REFUND_MODES = ("Cash", "Adjust in credit")


# ---- parties ---------------------------------------------------------------

def _money(value, label, allow_negative=False):
    try:
        amount = round(float(str(value if value not in (None, "") else 0).replace(",", "").replace("₹", "")), 2)
    except (TypeError, ValueError):
        raise ValueError(f"{label} must be a number.") from None
    if amount < 0 and not allow_negative:
        raise ValueError(f"{label} cannot be negative.")
    return amount


def validate_distributor(data, existing_names=()):
    name = clean_text(data.get("name"), "Distributor name", 100)
    if not name:
        raise ValueError("Enter the distributor's name.")
    if name.lower() in {n.lower() for n in existing_names}:
        raise ValueError("A distributor with this name already exists.")
    gstin = clean_text(data.get("gstin"), "GSTIN", 15).upper()
    if gstin and not GSTIN_PATTERN.match(gstin):
        raise ValueError("Enter a valid 15-character GSTIN or leave it blank.")
    phone = clean_text(data.get("phone"), "Phone", 20)
    if phone and not 10 <= len(digits(phone)) <= 13:
        raise ValueError("Enter a valid phone number (10-13 digits) or leave it blank.")
    return {"name": name, "phone": phone, "email": clean_text(data.get("email"), "Email", 120), "gstin": gstin,
            "drugLicense": clean_text(data.get("drugLicense"), "Drug licence", 40),
            "address": clean_text(data.get("address"), "Address", 200),
            "state": clean_text(data.get("state"), "State", 60),
            "openingBalance": _money(data.get("openingBalance"), "Opening balance", allow_negative=True)}


def validate_doctor(data):
    name = clean_text(data.get("name"), "Doctor's name", 80)
    if not name:
        raise ValueError("Enter the doctor's name.")
    phone = clean_text(data.get("phone"), "Phone", 20)
    if phone and not 10 <= len(digits(phone)) <= 13:
        raise ValueError("Enter a valid phone number (10-13 digits) or leave it blank.")
    return {"name": name, "phone": phone, "registration": clean_text(data.get("registration"), "Registration no.", 40),
            "specialty": clean_text(data.get("specialty"), "Specialty", 60)}


def validate_payment(amount, mode, note=""):
    amount = _money(amount, "Amount")
    if amount <= 0:
        raise ValueError("Enter an amount greater than zero.")
    if mode not in LEDGER_MODES:
        raise ValueError("Choose how the money was paid.")
    return amount, mode, clean_text(note, "Note", 120)


# ---- purchases ---------------------------------------------------------------

def _whole(value, label):
    try:
        number = int(float(str(value if value not in (None, "") else 0)))
    except (TypeError, ValueError):
        raise ValueError(f"{label} must be a whole number.") from None
    if number < 0:
        raise ValueError(f"{label} cannot be negative.")
    return number


def validate_purchase_line(raw, product, on=None):
    """One line of a distributor bill. Quantities are packs (strips); rates are per pack, before GST."""
    name = product["name"]
    batch = clean_text(raw.get("batch"), "Batch", 40)
    if not batch:
        raise ValueError(f"{name}: enter the batch number.")
    expiry = validate_date(raw.get("expiry"), f"{name} expiry")
    if is_expired(expiry, on):
        raise ValueError(f"{name}: batch {batch} is already expired.")
    qty, free = _whole(raw.get("qty"), f"{name} quantity"), _whole(raw.get("free"), f"{name} free quantity")
    if qty + free < 1:
        raise ValueError(f"{name}: quantity must be at least 1.")
    rate = _money(raw.get("rate"), f"{name} purchase rate")
    mrp = _money(raw.get("mrp") or product["mrp"], f"{name} MRP")
    price = _money(raw.get("price") or product["price"], f"{name} selling price")
    if mrp <= 0 or price <= 0:
        raise ValueError(f"{name}: MRP and selling price must be greater than zero.")
    if price > mrp:
        raise ValueError(f"{name}: selling price cannot be higher than MRP.")
    if rate > mrp:
        raise ValueError(f"{name}: purchase rate is higher than MRP; check the bill.")
    disc = _money(raw.get("disc"), f"{name} discount")
    if disc > 100:
        raise ValueError(f"{name}: discount must be 100% or less.")
    try:
        gst = int(float(raw.get("gst") if raw.get("gst") not in (None, "") else product["gst"]))
    except (TypeError, ValueError):
        raise ValueError(f"{name}: GST must be a number.") from None
    if gst not in GST_RATES:
        raise ValueError(f"{name}: GST must be 0, 5, 12, 18 or 28 percent.")
    return {"productId": product["id"], "name": name, "batch": batch, "expiry": expiry, "qty": qty, "free": free,
            "rate": rate, "mrp": mrp, "price": price, "disc": disc, "gst": gst, "hsn": product.get("hsn", "")}


def purchase_totals(lines, cash_discount_pct=0, extra_discount=0, credit_note=0):
    """Distributor-bill maths. Per line: qty x rate less line discount; the cash discount (%) applies to the
    whole bill before GST; the extra discount and any credit note (Rs) come off the bill total."""
    cash_discount_pct = _money(cash_discount_pct, "Cash discount")
    if cash_discount_pct > 100:
        raise ValueError("Cash discount must be 100% or less.")
    extra_discount = _money(extra_discount, "Extra discount")
    credit_note = _money(credit_note, "Credit note")
    gross = sum(l["qty"] * l["rate"] for l in lines)
    line_discount = sum(l["qty"] * l["rate"] * l["disc"] / 100 for l in lines)
    by_rate, computed = {}, []
    for l in lines:
        taxable = l["qty"] * l["rate"] * (1 - l["disc"] / 100) * (1 - cash_discount_pct / 100)
        tax = taxable * l["gst"] / 100
        computed.append({**l, "taxable": round(taxable, 2), "tax": round(tax, 2),
                         "amount": round(taxable + tax, 2)})
        slab = by_rate.setdefault(str(l["gst"]), {"taxable": 0.0, "tax": 0.0})
        slab["taxable"] += taxable
        slab["tax"] += tax
    taxable = sum(c["taxable"] for c in computed)
    tax = sum(c["tax"] for c in computed)
    before = taxable + tax
    if extra_discount + credit_note > before + 0.005:
        raise ValueError("Extra discount and credit note are more than the bill amount.")
    total = round(before - extra_discount - credit_note, 2)
    return {"lines": computed, "gross": round(gross, 2), "lineDiscount": round(line_discount, 2),
            "cashDiscountPct": cash_discount_pct, "cashDiscount": round(gross - line_discount - taxable, 2),
            "taxable": round(taxable, 2), "tax": round(tax, 2), "extraDiscount": extra_discount,
            "creditNote": credit_note, "total": total,
            "byRate": {k: {"taxable": round(v["taxable"], 2), "tax": round(v["tax"], 2)} for k, v in by_rate.items()}}


def landed_rate(line):
    """Cost per pack after line and cash discount (GST excluded), counting free packs: used for margins."""
    packs = line["qty"] + line["free"]
    return round(line["taxable"] / packs, 4) if packs else 0


def return_value(units, per_pack, rate, gst):
    """Credit-note value of returning `units` base units at `rate` per pack (+GST)."""
    taxable = units / max(1, per_pack) * rate
    return round(taxable, 2), round(taxable * gst / 100, 2)


def distributor_balance(opening, purchases, payments):
    """What the shop owes a distributor: opening + credit bills - payments made."""
    owed = opening + sum(p["total"] for p in purchases if p["status"] == "Credit")
    return round(owed - sum(p["amount"] for p in payments), 2)


def credit_note_balance(returns, purchases):
    """Unused credit from returns to a distributor."""
    used = sum(p["creditUsed"] for p in purchases if p["status"] != "Cancelled")
    return round(sum(r["total"] for r in returns) - used, 2)


def customer_balance(sales, returns, payments):
    """What a customer owes: credit bills - goods returned against them - payments received."""
    credit_ids = {s["id"] for s in sales if s["status"] == "Credit"}
    owed = sum(s["total"] for s in sales if s["status"] == "Credit")
    owed -= sum(r["total"] for r in returns if r["saleId"] in credit_ids and r["refundMode"] == "Adjust in credit")
    return round(owed - sum(p["amount"] for p in payments), 2)


# ---- distributor bill import (CSV) -------------------------------------------

IMPORT_FIELDS = (("name", "Product name"), ("barcode", "Barcode"), ("batch", "Batch"), ("expiry", "Expiry"),
                 ("qty", "Quantity"), ("free", "Free"), ("rate", "Rate (per pack)"), ("mrp", "MRP"),
                 ("disc", "Discount %"), ("gst", "GST %"), ("hsn", "HSN"), ("pack", "Pack"))
_SYNONYMS = {
    "name": ("product", "item", "itemname", "productname", "description", "medicine", "particulars", "name"),
    "barcode": ("barcode", "ean", "gtin", "itemcode", "code"),
    "batch": ("batch", "batchno", "batchnumber", "lot"),
    "expiry": ("expiry", "exp", "expdate", "expirydate", "expiry date"),
    "qty": ("qty", "quantity", "billedqty", "billqty", "qnty"),
    "free": ("free", "freeqty", "scheme", "bonus", "fqty"),
    "rate": ("rate", "ptr", "purchaserate", "purrate", "cost", "netrate", "price"),
    "mrp": ("mrp", "maxretailprice"),
    "disc": ("disc", "discount", "disc%", "discpercent", "td", "tradediscount"),
    "gst": ("gst", "gst%", "tax", "taxrate", "igst", "gstrate"),
    "hsn": ("hsn", "hsncode", "hsnsac"),
    "pack": ("pack", "packing", "packsize", "unit"),
}


def _key(header):
    return re.sub(r"[^a-z0-9%]", "", (header or "").lower())


def guess_mapping(headers):
    """{field: column index} from a bill's header row; exact synonym match wins over a partial one."""
    keys = [_key(h) for h in headers]
    mapping = {}
    for field, words in _SYNONYMS.items():
        exact = next((i for i, k in enumerate(keys) if k in words and i not in mapping.values()), None)
        if exact is None:
            exact = next((i for i, k in enumerate(keys) if k and i not in mapping.values()
                          and any(k.startswith(w) for w in words if len(w) > 2)), None)
        if exact is not None:
            mapping[field] = exact
    return mapping


_MONTHS = {m.lower(): i for i, m in enumerate(calendar.month_abbr) if m}


def parse_expiry(text):
    """Bill expiry -> ISO date. Accepts MM/YY, MM/YYYY, MMM-YY, YYYY-MM(-DD), DD/MM/YYYY. Month-only dates
    mean the last day of that month (how medicine expiry is printed)."""
    text = (text or "").strip()
    if not text:
        return ""
    if re.fullmatch(r"\d{4}-\d{2}-\d{2}", text):
        return validate_date(text, "Expiry")
    match = re.fullmatch(r"(\d{1,2})[./-](\d{1,2})[./-](\d{2,4})", text)
    if match:
        day, month, year = (int(g) for g in match.groups())
        year += 2000 if year < 100 else 0
        try:
            return date(year, month, day).isoformat()
        except ValueError:
            raise ValueError(f"Expiry '{text}' is not a valid date.") from None
    match = re.fullmatch(r"(\d{4})[./-](\d{1,2})", text) or None
    if match:
        year, month = int(match.group(1)), int(match.group(2))
    else:
        match = re.fullmatch(r"(\d{1,2}|[A-Za-z]{3})[\s./-]*(\d{2}|\d{4})", text)
        if not match:
            raise ValueError(f"Expiry '{text}' is not a date (use MM/YY or YYYY-MM-DD).")
        month_text, year = match.group(1), int(match.group(2))
        month = _MONTHS.get(month_text.lower()) if month_text.isalpha() else int(month_text)
        year += 2000 if year < 100 else 0
    if not month or not 1 <= month <= 12:
        raise ValueError(f"Expiry '{text}' has no valid month.")
    return date(year, month, calendar.monthrange(year, month)[1]).isoformat()


def rows_from_table(rows, mapping):
    """Turn spreadsheet rows into raw purchase lines using the column mapping. Blank rows are skipped."""
    out = []
    for number, row in enumerate(rows, start=2):
        def cell(field):
            index = mapping.get(field)
            return str(row[index]).strip() if index is not None and index < len(row) and row[index] is not None else ""
        if not cell("name") and not cell("barcode"):
            continue
        line = {field: cell(field) for field, _label in IMPORT_FIELDS}
        line["row"] = number
        try:
            line["expiry"] = parse_expiry(line["expiry"]) if line["expiry"] else ""
            line["expiryError"] = ""
        except ValueError as error:
            line["expiryError"] = str(error)
        for field in ("gst", "disc"):
            line[field] = line[field].replace("%", "").strip()
        out.append(line)
    return out


def match_product(products, name, barcode, normalize):
    """Find the shop's product for an imported line: barcode first, then exact name, then a unique prefix."""
    if barcode:
        try:
            code = normalize(barcode)
        except ValueError:
            code = ""
        found = next((p for p in products if code and p.get("barcode") == code), None)
        if found:
            return found
    wanted = " ".join((name or "").lower().split())
    if not wanted:
        return None
    exact = [p for p in products if p["name"].lower() == wanted]
    if len(exact) == 1:
        return exact[0]
    loose = [p for p in products if p["name"].lower().startswith(wanted) or wanted.startswith(p["name"].lower())]
    return loose[0] if len(loose) == 1 else None


# ---- substitutes -------------------------------------------------------------

def composition_key(text):
    """'Paracetamol 650mg + Caffeine' and 'caffeine, paracetamol 650 mg' compare equal."""
    parts = re.split(r"[+,;/&]| and ", (text or "").lower())
    cleaned = sorted(" ".join(re.sub(r"(\d)\s*(mg|mcg|g|ml|iu|%)", r"\1\2", p).split()) for p in parts)
    return "|".join(p for p in cleaned if p)


# ---- calculator for the global search box ------------------------------------

_OPS = {ast.Add: operator.add, ast.Sub: operator.sub, ast.Mult: operator.mul, ast.Div: operator.truediv,
        ast.Mod: operator.mod, ast.USub: operator.neg, ast.UAdd: operator.pos}


def calculate(text):
    """Evaluate simple arithmetic ('120*3 - 15%' is not supported, '120*3-15' is). None if not a sum."""
    text = (text or "").replace("x", "*").replace("×", "*").replace("÷", "/").replace(",", "").strip()
    if not text or not re.fullmatch(r"[\d\s.+\-*/%()]+", text) or not re.search(r"\d\s*[-+*/%]", text):
        return None
    try:
        tree = ast.parse(text, mode="eval")
    except SyntaxError:
        return None

    def walk(node):
        if isinstance(node, ast.Expression):
            return walk(node.body)
        if isinstance(node, ast.Constant) and isinstance(node.value, (int, float)):
            return node.value
        if isinstance(node, ast.BinOp) and type(node.op) in _OPS:
            left, right = walk(node.left), walk(node.right)
            if isinstance(node.op, ast.Mult) and abs(left) * abs(right) > 1e15:
                raise ValueError
            return _OPS[type(node.op)](left, right)
        if isinstance(node, ast.UnaryOp) and type(node.op) in _OPS:
            return _OPS[type(node.op)](walk(node.operand))
        raise ValueError
    try:
        value = walk(tree)
    except (ValueError, ZeroDivisionError, OverflowError):
        return None
    return round(value, 4)


# ---- in-store barcodes (EAN-13, prefix 2 = for internal use) -------------------

def ean13_check(first12):
    total = sum(int(d) * (3 if i % 2 else 1) for i, d in enumerate(first12))
    return str((10 - total % 10) % 10)


def internal_ean13(n):
    """The n-th in-store code: '2' + 11-digit counter + check digit. GS1 reserves prefix 2x for this."""
    body = f"2{n:011d}"
    return body + ean13_check(body)


_L = ("0001101", "0011001", "0010011", "0111101", "0100011", "0110001", "0101111", "0111011", "0110111", "0001011")
_G = tuple(code[::-1].translate(str.maketrans("01", "10")) for code in _L)
_R = tuple(code.translate(str.maketrans("01", "10")) for code in _L)
_PARITY = ("LLLLLL", "LLGLGG", "LLGGLG", "LLGGGL", "LGLLGG", "LGGLLG", "LGGGLL", "LGLGLG", "LGLGGL", "LGGLGL")


def ean13_modules(code):
    """95-character '0'/'1' bar pattern for a 13-digit EAN (accepts the 14-digit GTIN form with a leading 0)."""
    code = code[1:] if len(code) == 14 and code.startswith("0") else code
    if not (len(code) == 13 and code.isdigit()) or ean13_check(code[:12]) != code[12]:
        raise ValueError("Not a valid EAN-13 code.")
    parity = _PARITY[int(code[0])]
    left = "".join((_L if parity[i] == "L" else _G)[int(d)] for i, d in enumerate(code[1:7]))
    right = "".join(_R[int(d)] for d in code[7:])
    return "101" + left + "01010" + right + "101"
