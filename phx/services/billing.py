"""Point-of-sale: pricing, checkout, invoices, cancellations, returns, doctors and customer credit."""
import math
from datetime import datetime
from pathlib import Path

from ..domain import rules, trade
from .core import ServiceError

MAX_ATTACHMENT_BYTES = 10 * 1024 * 1024
ATTACHMENT_TYPES = (".jpg", ".jpeg", ".png", ".gif", ".bmp", ".pdf", ".webp", ".tif", ".tiff")


def now_stamp():
    return datetime.now().replace(microsecond=0).isoformat()


def wrap(call):
    try:
        return call()
    except ValueError as error:
        raise ServiceError(str(error)) from error


def _line_unit(entry, product):
    """Requests saved before loose sales existed carry no unit; they were always whole packs."""
    unit = entry.get("unit") or "pack"
    if unit not in rules.SALE_UNITS:
        raise ServiceError("Unknown sale unit.")
    if unit == "loose" and not product.get("allowLoose"):
        raise ServiceError(f"{product['name']} can only be sold as a full pack.")
    return unit


def resolve_lines(repos, requested, on=None):
    """Build priced, validated sale lines from {productId, batchId, qty, unit, disc} requests."""
    if not requested:
        raise ServiceError("Add at least one item to the bill.")
    lines, used = [], {}
    for entry in requested:
        qty = entry.get("qty")
        if not isinstance(qty, int) or isinstance(qty, bool) or qty < 1:
            raise ServiceError("Each line needs a whole quantity of at least 1.")
        product = repos.products.get(entry.get("productId"))
        batch = next((b for b in product["batches"] if b["id"] == entry.get("batchId")), None) if product else None
        if not batch:
            raise ServiceError("A selected product batch no longer exists.")
        if rules.is_expired(batch["expiry"], on):
            raise ServiceError(f"{product['name']} batch {batch['batch']} is expired.")
        unit = _line_unit(entry, product)
        per_pack = rules.pack_size(product)
        units = rules.base_qty(product, unit, qty)
        used[batch["id"]] = used.get(batch["id"], 0) + units
        if used[batch["id"]] > batch["stock"]:
            raise ServiceError(f"Only {rules.format_stock(batch['stock'], per_pack)} of {product['name']}"
                               f" batch {batch['batch']} in stock.")
        disc = wrap(lambda: rules.validate_line_discount(entry.get("disc"), product.get("maxDiscount", 100),
                                                         product["name"]))
        lines.append({"id": product["id"], "batchId": batch["id"], "name": product["name"], "batch": batch["batch"],
                      "expiry": batch["expiry"], "hsn": product["hsn"], "price": rules.unit_price(product, unit),
                      "gst": product["gst"], "qty": qty, "unit": unit, "unitsPerPack": per_pack,
                      "baseQty": units, "unitLabel": rules.unit_label(unit, per_pack), "disc": disc,
                      "costRate": batch.get("purchaseRate") or 0})
    return lines


def build_draft(repos, request, on=None):
    store_rules = repos.settings.get("rules", rules.DEFAULT_RULES)
    customer = repos.customers.get(request.get("customerId")) if request.get("customerId") else None
    if request.get("customerId") and not customer:
        raise ServiceError("Selected customer was not found.")
    doctor = repos.doctors.get(request.get("doctorId")) if request.get("doctorId") else None
    if request.get("doctorId") and not doctor:
        raise ServiceError("Selected doctor was not found.")
    lines = resolve_lines(repos, request.get("lines"), on)
    offer = rules.active_offer(repos.offers.all(), request.get("offerId"), on) if request.get("offerId") else None
    if request.get("offerId") and not offer:
        raise ServiceError("The selected offer is not active.")
    manual = request.get("manual")
    if manual and (manual[0] not in ("percent", "fixed") or manual[1] < 0 or (manual[0] == "percent" and manual[1] > 100)):
        raise ServiceError("Enter a valid discount.")
    redeem_wanted = int(request.get("redeem") or 0)
    if customer and redeem_wanted > customer["points"]:
        raise ServiceError("The customer does not have that many points.")
    totals = rules.cart_totals(lines, store_rules, customer, offer, manual, redeem_wanted)
    if totals["total"] <= 0:
        raise ServiceError("The bill total must be greater than zero.")
    return {"lines": lines, "totals": totals, "customer": customer, "doctor": doctor, "rules": store_rules,
            "earned": rules.points_earned(totals, store_rules, customer), "redeemed": totals["redeem"]}


def bill_date(session, request):
    """Today, or (administrators only) a date in the past year."""
    wanted = (request.get("date") or "").strip()
    if not wanted or wanted == rules.today():
        return rules.today()
    if not session.is_admin:
        raise ServiceError("Only an administrator can date a bill in the past.")
    return wrap(lambda: rules.validate_bill_date(wanted))


def read_attachment(source):
    """(filename, bytes) of a prescription, checked for type and size.

    source is a file path on this computer (desktop), or {"name": ..., "data": bytes} sent by a mobile device."""
    if not source:
        return None
    if isinstance(source, dict):
        name, data = Path(str(source.get("name") or "")).name, source.get("data")
        if not isinstance(data, (bytes, bytearray)):
            raise ServiceError("The prescription file could not be read.")
        size = len(data)
    else:
        path = Path(source)
        if not path.is_file():
            raise ServiceError(f"Prescription file not found: {path}")
        name, data, size = path.name, None, path.stat().st_size
    if Path(name).suffix.lower() not in ATTACHMENT_TYPES:
        raise ServiceError("Attach a prescription image (JPG, PNG…) or PDF.")
    if size > MAX_ATTACHMENT_BYTES:
        raise ServiceError("Prescription file is larger than 10 MB; scan it at a lower resolution.")
    return name, bytes(data) if data is not None else path.read_bytes()


def record_sale(repos, draft, payment, status, sold_by, extra=None, on=None, attachment=None):
    """Persist a sale and apply its stock and loyalty effects. Runs inside a write unit of work."""
    for line in draft["lines"]:
        if not repos.products.decrement_batch(line["batchId"], line.get("baseQty", line["qty"])):
            raise ServiceError(f"Stock for {line['name']} changed; please review the bill.")
    customer = repos.customers.get(draft["customer"]["id"]) if draft["customer"] else None
    if customer:
        if customer["points"] < draft["redeemed"]:
            raise ServiceError("The customer's points changed; please review the bill.")
        spent = customer["spent"] + draft["totals"]["total"]
        repos.customers.update_loyalty(customer["id"], customer["points"] - draft["redeemed"] + draft["earned"],
                                       spent, customer["visits"] + 1, rules.tier_for(spent))
    store = repos.settings.get("store", rules.DEFAULT_STORE)
    seq = repos.sales.max_seq() + 1
    shift = repos.shifts.open_for(sold_by["userId"]) if sold_by and sold_by.get("userId") else None
    doctor = draft.get("doctor")
    sale = {"id": f"{store['invoicePrefix']}-{seq}", "seq": seq,
            "customerId": customer["id"] if customer else None,
            "customerName": customer["name"] if customer else "Walk-in customer",
            "date": on or rules.today(), "total": draft["totals"]["total"],
            "items": sum(l["qty"] for l in draft["lines"]), "payment": payment, "status": status,
            "earned": draft["earned"], "redeemed": draft["redeemed"], "soldBy": sold_by,
            "lines": draft["lines"], "totals": draft["totals"],
            "doctorId": doctor["id"] if doctor else None, "doctorName": doctor["name"] if doctor else None,
            "shiftId": shift["id"] if shift else None, "createdAt": now_stamp(), **(extra or {})}
    repos.sales.add(sale)
    if attachment:
        repos.attachments.add("sale", sale["id"], attachment[0], attachment[1], now_stamp())
    return repos.sales.get(sale["id"])


def returned_quantities(returns):
    """{line index: qty already returned} over a sale's earlier returns."""
    done = {}
    for r in returns:
        for line in r["lines"]:
            done[line["index"]] = done.get(line["index"], 0) + line["qty"]
    return done


class BillingService:
    def __init__(self, db, session):
        self.db, self.session = db, session

    def quote(self, request):
        """Totals for the cart as it stands; tolerant of an empty cart and of out-of-range line discounts."""
        with self.db.unit_of_work() as repos:
            store_rules = repos.settings.get("rules", rules.DEFAULT_RULES)
            customer = repos.customers.get(request.get("customerId")) if request.get("customerId") else None
            lines = []
            for entry in request.get("lines") or []:
                product = repos.products.get(entry["productId"])
                if product:
                    unit = entry.get("unit") or "pack"
                    if unit == "loose" and not product.get("allowLoose"):
                        unit = "pack"
                    try:
                        disc = min(max(float(entry.get("disc") or 0), 0), product.get("maxDiscount", 100), 100)
                    except (TypeError, ValueError):
                        disc = 0
                    lines.append({"qty": entry["qty"], "price": rules.unit_price(product, unit), "gst": product["gst"],
                                  "disc": disc})
            offer = rules.active_offer(repos.offers.all(), request.get("offerId")) if request.get("offerId") else None
            return rules.cart_totals(lines, store_rules, customer, offer, request.get("manual"), request.get("redeem") or 0)

    def checkout(self, request, payment):
        user_stamp = self.session.sold_by()
        if payment not in ("Cash", "Credit"):
            raise ServiceError("Card and UPI payments are completed through PhonePe.")
        on = bill_date(self.session, request)
        attachment = read_attachment(request.get("prescription"))
        with self.db.unit_of_work(write=True) as repos:
            draft = build_draft(repos, request)
            if payment == "Credit" and not draft["customer"]:
                raise ServiceError("Select a customer for a credit sale.")
            return record_sale(repos, draft, payment, "Credit" if payment == "Credit" else "Paid", user_stamp,
                               on=on, attachment=attachment)

    def sales(self):
        with self.db.unit_of_work() as repos:
            return repos.sales.all()

    def sale(self, sale_id):
        with self.db.unit_of_work() as repos:
            sale = repos.sales.get(sale_id)
            if not sale:
                raise ServiceError("Invoice not found.")
            sale["returns"] = repos.sale_returns.for_sale(sale_id)
            sale["attachments"] = repos.attachments.for_owner("sale", sale_id)
            return sale

    def invoice(self, sale_id):
        with self.db.unit_of_work() as repos:
            sale = repos.sales.get(sale_id)
            if not sale:
                raise ServiceError("Invoice not found.")
            store = repos.settings.get("store", rules.DEFAULT_STORE)
            bank = repos.settings.get("bank", rules.DEFAULT_BANK)
            customer = repos.customers.get(sale["customerId"]) if sale["customerId"] else None
            attachments = repos.attachments.for_owner("sale", sale_id)
            returns = repos.sale_returns.for_sale(sale_id)
        if not sale["lines"] or not sale["totals"]:
            raise ServiceError("This is a sample transaction without line items, so it cannot be reprinted.")
        intra = rules.is_intra_state(store, customer)
        title = "TAX INVOICE" if store["gstin"] else "DEMO BILL · GSTIN NOT SET"
        if sale["status"] == "Cancelled":
            title = "CANCELLED · " + title
        return {"sale": sale, "store": store, "bank": bank, "customer": customer, "intra": intra,
                "title": title, "lines": rules.invoice_lines(sale["lines"], sale["totals"], intra),
                "hasBank": bool(bank["accountNumber"] or bank["upiId"]), "attachments": attachments,
                "returns": returns}

    def attachment(self, attachment_id):
        with self.db.unit_of_work() as repos:
            found = repos.attachments.content(attachment_id)
        if not found:
            raise ServiceError("Attachment not found.")
        return found

    def sales_with_prescription(self):
        with self.db.unit_of_work() as repos:
            return repos.attachments.owners("sale")

    def repeat_request(self, sale_id):
        """Cart lines for billing the same items again (current batches, earliest expiry first)."""
        sale = self.sale(sale_id)
        if not sale["lines"]:
            raise ServiceError("This sample bill has no line items to repeat.")
        return {"customerId": sale["customerId"], "doctorId": sale.get("doctorId"),
                "items": [{"productId": l["id"], "unit": l.get("unit", "pack"), "qty": l["qty"], "disc": l.get("disc", 0)}
                          for l in sale["lines"]]}

    # ---- cancellation and returns ----------------------------------------
    def cancel(self, sale_id):
        """Cancel a whole bill (administrators): stock goes back to its batches and loyalty is reversed."""
        user = self.session.require_admin()
        with self.db.unit_of_work(write=True) as repos:
            sale = repos.sales.get(sale_id)
            if not sale:
                raise ServiceError("Invoice not found.")
            if sale["status"] == "Cancelled":
                raise ServiceError(f"{sale_id} is already cancelled.")
            if not sale["lines"]:
                raise ServiceError("Sample bills without line items cannot be cancelled.")
            if repos.sale_returns.for_sale(sale_id):
                raise ServiceError("Items from this bill were already returned; return the rest instead of cancelling.")
            for line in sale["lines"]:
                if not repos.products.increment_batch(line["batchId"], line.get("baseQty", line["qty"])):
                    raise ServiceError(f"Batch {line['batch']} of {line['name']} no longer exists.")
            customer = repos.customers.get(sale["customerId"]) if sale["customerId"] else None
            if customer:
                spent = max(0.0, customer["spent"] - sale["total"])
                points = max(0, customer["points"] - sale["earned"] + sale["redeemed"])
                repos.customers.update_loyalty(customer["id"], points, spent, max(0, customer["visits"] - 1),
                                               rules.tier_for(spent))
            repos.sales.cancel(sale_id, user["username"], now_stamp())
            cancelled = repos.sales.get(sale_id)
        note = None
        if cancelled.get("gateway") == "PhonePe":
            note = "This bill was paid through PhonePe: refund the customer from the PhonePe dashboard."
        elif cancelled["payment"] == "Cash":
            note = f"Return {cancelled['total']:.2f} in cash to the customer."
        return {"sale": cancelled, "note": note}

    def return_items(self, sale_id, items, refund_mode="Cash"):
        """Take back some items of a bill. items = [{index, qty}] (qty in the bill's own unit)."""
        user = self.session.require_user()
        if refund_mode not in trade.REFUND_MODES:
            raise ServiceError("Choose how the refund is given.")
        wanted = [(int(i["index"]), int(i["qty"])) for i in items if int(i.get("qty") or 0) > 0]
        if not wanted:
            raise ServiceError("Enter a quantity to return for at least one item.")
        with self.db.unit_of_work(write=True) as repos:
            sale = repos.sales.get(sale_id)
            if not sale or not sale["lines"]:
                raise ServiceError("Invoice not found or has no line items.")
            if sale["status"] == "Cancelled":
                raise ServiceError("This bill is cancelled.")
            if refund_mode == "Adjust in credit" and sale["status"] != "Credit":
                raise ServiceError("Only a credit bill can be adjusted against the customer's dues.")
            store = repos.settings.get("store", rules.DEFAULT_STORE)
            customer = repos.customers.get(sale["customerId"]) if sale["customerId"] else None
            priced = rules.invoice_lines(sale["lines"], sale["totals"], rules.is_intra_state(store, customer))
            done = returned_quantities(repos.sale_returns.for_sale(sale_id))
            gross = sale["totals"]["gross"] or 1
            scale = sale["totals"]["total"] / gross  # points redeemed reduce what was actually paid
            lines, refund = [], 0.0
            for index, qty in wanted:
                if not 0 <= index < len(priced):
                    raise ServiceError("Unknown bill line.")
                line = priced[index]
                left = line["qty"] - done.get(index, 0)
                if qty > left:
                    raise ServiceError(f"Only {left} of {line['name']} can still be returned.")
                per_unit = (line["taxable"] + line["tax"]) / line["qty"] * scale
                amount = round(per_unit * qty, 2)
                units = qty * (line.get("baseQty", line["qty"]) // line["qty"])
                if not repos.products.increment_batch(line["batchId"], units):
                    raise ServiceError(f"Batch {line['batch']} of {line['name']} no longer exists.")
                refund += amount
                lines.append({"index": index, "name": line["name"], "batch": line["batch"], "qty": qty,
                              "unitLabel": line.get("unitLabel", ""), "amount": amount, "batchId": line["batchId"],
                              "baseQty": units})
            refund = round(refund, 2)
            if customer:
                spent = max(0.0, customer["spent"] - refund)
                lost = math.floor(sale["earned"] * refund / sale["total"]) if sale["total"] else 0
                repos.customers.update_loyalty(customer["id"], max(0, customer["points"] - lost), spent,
                                               customer["visits"], rules.tier_for(spent))
            seq = repos.sale_returns.next_seq()
            shift = repos.shifts.open_for(user["id"])
            record = {"id": f"SR-{seq}", "seq": seq, "saleId": sale_id, "customerId": sale["customerId"],
                      "customerName": sale["customerName"], "date": rules.today(), "refundMode": refund_mode,
                      "total": refund, "lines": lines, "shiftId": shift["id"] if shift else None,
                      "createdBy": user["username"], "createdAt": now_stamp()}
            repos.sale_returns.add(record)
            return record

    def returns(self):
        with self.db.unit_of_work() as repos:
            return repos.sale_returns.all()

    def returnable(self, sale_id):
        """The bill's lines with how many of each can still be returned."""
        sale = self.sale(sale_id)
        if not sale["lines"]:
            raise ServiceError("This sample bill has no line items.")
        done = returned_quantities(sale["returns"])
        return sale, [{**l, "index": i, "left": l["qty"] - done.get(i, 0)} for i, l in enumerate(sale["lines"])]


class DoctorService:
    def __init__(self, db, session):
        self.db, self.session = db, session

    def list(self):
        with self.db.unit_of_work() as repos:
            return repos.doctors.all()

    def add(self, data):
        self.session.require_user()
        clean = wrap(lambda: trade.validate_doctor(data))
        with self.db.unit_of_work(write=True) as repos:
            doctor_id = repos.doctors.add(clean, now_stamp())
            return repos.doctors.get(doctor_id)

    def summary(self):
        """Doctors with the number of bills and value written against their prescriptions."""
        with self.db.unit_of_work() as repos:
            doctors, sales = repos.doctors.all(), repos.sales.all()
        for d in doctors:
            mine = [s for s in sales if s.get("doctorId") == d["id"] and s["status"] != "Cancelled"]
            d.update(bills=len(mine), value=round(sum(s["total"] for s in mine), 2))
        return doctors


class CreditService:
    """Customers who buy on credit: what they owe, and money received from them."""

    def __init__(self, db, session):
        self.db, self.session = db, session

    def _balances(self, repos):
        sales, returns, payments = repos.sales.all(), repos.sale_returns.all(), repos.ledger.all("customer")
        result = {}
        for c in repos.customers.all():
            mine = [s for s in sales if s["customerId"] == c["id"]]
            balance = trade.customer_balance(mine, [r for r in returns if r["customerId"] == c["id"]],
                                             [p for p in payments if p["partyId"] == c["id"]])
            credit_bills = [s for s in mine if s["status"] == "Credit"]
            result[c["id"]] = {"customer": c, "balance": balance, "creditBills": len(credit_bills),
                               "oldest": min((s["date"] for s in credit_bills), default="")}
        return result

    def balances(self):
        with self.db.unit_of_work() as repos:
            return [b for b in self._balances(repos).values() if b["balance"] > 0.004 or b["creditBills"]]

    def total_due(self):
        with self.db.unit_of_work() as repos:
            return round(sum(max(0, b["balance"]) for b in self._balances(repos).values()), 2)

    def collect(self, customer_id, amount, mode, note=""):
        user = self.session.require_user()
        amount, mode, note = wrap(lambda: trade.validate_payment(amount, mode, note))
        with self.db.unit_of_work(write=True) as repos:
            entry = self._balances(repos).get(customer_id)
            if not entry:
                raise ServiceError("Customer not found.")
            if amount > entry["balance"] + 0.004:
                raise ServiceError(f"{entry['customer']['name']} owes only {entry['balance']:.2f}.")
            shift = repos.shifts.open_for(user["id"])
            repos.ledger.add({"partyType": "customer", "partyId": customer_id, "partyName": entry["customer"]["name"],
                              "date": rules.today(), "amount": amount, "mode": mode, "note": note,
                              "shiftId": shift["id"] if shift else None, "createdBy": user["username"],
                              "createdAt": now_stamp()})
            return self._balances(repos)[customer_id]

    def payments(self):
        with self.db.unit_of_work() as repos:
            return repos.ledger.all("customer")
