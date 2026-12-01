"""Buying stock: distributors, purchase bills (typed or imported), returns to distributors, payments to them,
and barcode labels for what came in."""
import csv
import io
import os
import tempfile
from pathlib import Path

from ..domain import rules, trade
from .billing import now_stamp, wrap
from .core import ServiceError

MAX_IMPORT_BYTES = 5 * 1024 * 1024


class PurchaseService:
    def __init__(self, db, session):
        self.db, self.session = db, session

    # ---- distributors ----------------------------------------------------
    def distributors(self):
        with self.db.unit_of_work() as repos:
            return repos.distributors.all()

    def add_distributor(self, data):
        self.session.require_user()
        with self.db.unit_of_work(write=True) as repos:
            clean = wrap(lambda: trade.validate_distributor(data, [d["name"] for d in repos.distributors.all()]))
            if clean["openingBalance"] and not self.session.is_admin:
                raise ServiceError("Only an administrator can set an opening balance.")
            distributor_id = repos.distributors.add(clean, now_stamp())
            return repos.distributors.get(distributor_id)

    def _summary(self, repos, distributor):
        purchases = [p for p in repos.purchases.all() if p["distributorId"] == distributor["id"]]
        returns = [r for r in repos.purchase_returns.all() if r["distributorId"] == distributor["id"]]
        payments = [p for p in repos.ledger.all("distributor") if p["partyId"] == distributor["id"]]
        live = [p for p in purchases if p["status"] != "Cancelled"]
        return {"distributor": distributor,
                "balance": trade.distributor_balance(distributor["openingBalance"], live, payments),
                "creditNotes": trade.credit_note_balance(returns, purchases),
                "purchases": len(live), "purchased": round(sum(p["total"] for p in live), 2),
                "lastPurchase": max((p["date"] for p in live), default=""),
                "lastPaid": max((p["date"] for p in payments), default="")}

    def distributor_summary(self, distributor_id):
        with self.db.unit_of_work() as repos:
            distributor = repos.distributors.get(distributor_id)
            if not distributor:
                raise ServiceError("Distributor not found.")
            return self._summary(repos, distributor)

    def summaries(self):
        with self.db.unit_of_work() as repos:
            return [self._summary(repos, d) for d in repos.distributors.all()]

    def pay_distributor(self, distributor_id, amount, mode, note=""):
        """Record money paid to a distributor against their bills (administrators)."""
        user = self.session.require_admin()
        amount, mode, note = wrap(lambda: trade.validate_payment(amount, mode, note))
        with self.db.unit_of_work(write=True) as repos:
            distributor = repos.distributors.get(distributor_id)
            if not distributor:
                raise ServiceError("Distributor not found.")
            shift = repos.shifts.open_for(user["id"])
            repos.ledger.add({"partyType": "distributor", "partyId": distributor_id, "partyName": distributor["name"],
                              "date": rules.today(), "amount": amount, "mode": mode, "note": note,
                              "shiftId": shift["id"] if shift else None, "createdBy": user["username"],
                              "createdAt": now_stamp()})
            return self._summary(repos, distributor)

    def distributor_payments(self):
        with self.db.unit_of_work() as repos:
            return repos.ledger.all("distributor")

    # ---- purchase bills --------------------------------------------------
    def preview(self, request):
        """Totals for a purchase being typed; raises ServiceError for a line that is not valid yet."""
        with self.db.unit_of_work() as repos:
            lines = [self._line(repos, raw) for raw in request.get("lines") or []]
        return wrap(lambda: trade.purchase_totals(lines, request.get("cashDiscountPct"), request.get("extraDiscount"),
                                                  request.get("creditNote")))

    @staticmethod
    def _line(repos, raw):
        product = repos.products.get(raw.get("productId"))
        if not product:
            raise ServiceError(f"Choose the shop's product for '{raw.get('name') or 'a line'}'.")
        return wrap(lambda: trade.validate_purchase_line(raw, product))

    def save(self, request):
        """Save a distributor bill: stock is added batch by batch and prices are updated if they changed."""
        user = self.session.require_user()
        invoice_no = wrap(lambda: rules.clean_text(request.get("invoiceNo"), "Invoice number", 40))
        if not invoice_no:
            raise ServiceError("Enter the distributor's invoice number.")
        on = wrap(lambda: rules.validate_bill_date(request.get("date") or rules.today()))
        payment = request.get("payment") or "Credit"
        if payment not in trade.PURCHASE_PAYMENTS:
            raise ServiceError("Payment must be Credit or Cash.")
        if not request.get("lines"):
            raise ServiceError("Add at least one item to the purchase.")
        with self.db.unit_of_work(write=True) as repos:
            distributor = repos.distributors.get(request.get("distributorId"))
            if not distributor:
                raise ServiceError("Choose the distributor.")
            if repos.purchases.find_invoice(distributor["id"], invoice_no):
                raise ServiceError(f"Invoice {invoice_no} from {distributor['name']} is already entered.")
            lines = [self._line(repos, raw) for raw in request["lines"]]
            totals = wrap(lambda: trade.purchase_totals(lines, request.get("cashDiscountPct"),
                                                        request.get("extraDiscount"), request.get("creditNote")))
            if totals["total"] <= 0:
                raise ServiceError("The purchase total must be greater than zero.")
            summary = self._summary(repos, distributor)
            if totals["creditNote"] > summary["creditNotes"] + 0.004:
                raise ServiceError(f"{distributor['name']} has only {summary['creditNotes']:.2f} of credit notes.")
            stored = []
            for line in totals["lines"]:
                product = repos.products.get(line["productId"])
                if (line["price"], line["mrp"]) != (product["price"], product["mrp"]):
                    if user["role"] != "admin":
                        raise ServiceError(f"{product['name']}: price/MRP differ from the shop's "
                                           f"({product['price']:g}/{product['mrp']:g}). Only an administrator can "
                                           "change prices; ask one to save this bill.")
                    repos.products.set_prices(product["id"], line["price"], line["mrp"])
                if line["gst"] != product["gst"]:
                    line["shopGst"] = product["gst"]  # kept for the record; the product's sale GST is unchanged
                per_pack = rules.pack_size(product)
                units = (line["qty"] + line["free"]) * per_pack
                rate = trade.landed_rate(line)
                match = next((b for b in product["batches"] if b["batch"] == line["batch"]), None)
                if match and match["expiry"] != line["expiry"] and match["stock"] > 0:
                    raise ServiceError(f"{product['name']}: batch {line['batch']} is in stock with expiry "
                                       f"{match['expiry']}, not {line['expiry']}.")
                if match and match["expiry"] == line["expiry"]:
                    repos.products.increment_batch(match["id"], units)
                    repos.products.set_batch_source(match["id"], rate, distributor["id"])
                    batch_id = match["id"]
                else:
                    batch_id = repos.products.next_batch_id(product["id"])
                    repos.products.add_batch(batch_id, product["id"], line["batch"], line["expiry"], units, rate,
                                             distributor["id"])
                stored.append({**line, "batchId": batch_id, "units": units, "unitsPerPack": per_pack,
                               "landedRate": rate})
            seq = repos.purchases.next_seq()
            record = {"id": f"PUR-{seq}", "seq": seq, "distributorId": distributor["id"],
                      "distributorName": distributor["name"], "invoiceNo": invoice_no, "date": on,
                      "payment": payment, "status": "Credit" if payment == "Credit" else "Paid",
                      "total": totals["total"], "creditUsed": totals["creditNote"], "lines": stored,
                      "totals": {k: v for k, v in totals.items() if k != "lines"},
                      "createdBy": user["username"], "createdAt": now_stamp()}
            repos.purchases.add(record)
            return repos.purchases.get(record["id"])

    def purchases(self):
        with self.db.unit_of_work() as repos:
            return repos.purchases.all()

    def purchase(self, purchase_id):
        with self.db.unit_of_work() as repos:
            found = repos.purchases.get(purchase_id)
        if not found:
            raise ServiceError("Purchase not found.")
        return found

    def cancel(self, purchase_id):
        """Undo a wrongly entered bill (administrators), if none of its stock has been sold or returned."""
        user = self.session.require_admin()
        with self.db.unit_of_work(write=True) as repos:
            purchase = repos.purchases.get(purchase_id)
            if not purchase:
                raise ServiceError("Purchase not found.")
            if purchase["status"] == "Cancelled":
                raise ServiceError("This purchase is already cancelled.")
            for line in purchase["lines"]:
                if not repos.products.decrement_batch(line["batchId"], line["units"]):
                    raise ServiceError(f"Part of {line['name']} batch {line['batch']} has been sold or returned, so "
                                       "this purchase cannot be cancelled. Use a purchase return instead.")
            repos.purchases.cancel(purchase_id, user["username"])
            return repos.purchases.get(purchase_id)

    # ---- importing a distributor's soft-copy bill ------------------------
    @staticmethod
    def read_bill_file(path):
        """Read a CSV (or Excel, if openpyxl is installed) bill into {headers, rows}."""
        path = Path(path)
        if not path.is_file():
            raise ServiceError("File not found.")
        if path.stat().st_size > MAX_IMPORT_BYTES:
            raise ServiceError("This file is too large to be a bill (over 5 MB).")
        suffix = path.suffix.lower()
        if suffix in (".xlsx", ".xlsm"):
            try:
                import openpyxl  # optional dependency
            except ImportError:
                raise ServiceError("To import Excel files, save the bill as CSV first (File → Save As → CSV).") from None
            sheet = openpyxl.load_workbook(path, read_only=True, data_only=True).active
            table = [["" if c is None else str(c) for c in row] for row in sheet.iter_rows(values_only=True)]
        elif suffix in (".csv", ".txt", ".tsv"):
            raw = path.read_bytes()
            text = next((raw.decode(enc) for enc in ("utf-8-sig", "cp1252", "latin-1") if _decodes(raw, enc)), "")
            try:
                dialect = csv.Sniffer().sniff(text[:4096], delimiters=",;\t|")
            except csv.Error:
                dialect = csv.excel
            table = [row for row in csv.reader(io.StringIO(text), dialect)]
        else:
            raise ServiceError("Choose a CSV file (or Excel .xlsx) exported from the distributor's bill.")
        table = [row for row in table if any(str(c).strip() for c in row)]
        if len(table) < 2:
            raise ServiceError("The file has no item rows.")
        header_at = next((i for i, row in enumerate(table[:15]) if len(trade.guess_mapping(row)) >= 3), 0)
        return {"headers": [str(h).strip() for h in table[header_at]], "rows": table[header_at + 1:]}

    @staticmethod
    def read_bill_data(filename, data):
        """read_bill_file for a file sent by a mobile device: its name (for the type) and its bytes."""
        if not isinstance(data, (bytes, bytearray)):
            raise ServiceError("The bill file could not be read.")
        if len(data) > MAX_IMPORT_BYTES:
            raise ServiceError("This file is too large to be a bill (over 5 MB).")
        suffix = Path(str(filename or "")).suffix.lower()
        handle, temp = tempfile.mkstemp(suffix=suffix, prefix="phoebix-bill-")
        try:
            with os.fdopen(handle, "wb") as stream:
                stream.write(data)
            return PurchaseService.read_bill_file(temp)
        finally:
            os.unlink(temp)

    def import_lines(self, table, mapping):
        """Turn the file's rows into purchase lines, matched to the shop's products where possible."""
        self.session.require_user()
        if "name" not in mapping and "barcode" not in mapping:
            raise ServiceError("Map at least the product name (or barcode) column.")
        with self.db.unit_of_work() as repos:
            products = repos.products.all()
        lines = []
        for raw in trade.rows_from_table(table["rows"], mapping):
            product = trade.match_product(products, raw["name"], raw["barcode"], rules.normalize_barcode)
            raw["productId"] = product["id"] if product else None
            raw["matched"] = product["name"] if product else ""
            if product:
                raw["mrp"] = raw["mrp"] or f"{product['mrp']:g}"
                raw["price"] = f"{product['price']:g}"
                raw["gst"] = raw["gst"] or str(product["gst"])
            lines.append(raw)
        return lines

    # ---- returns to the distributor ---------------------------------------
    def return_candidates(self):
        """Batches with stock that are expired or expiring soon: what is usually sent back."""
        with self.db.unit_of_work() as repos:
            products, distributors = repos.products.all(), {d["id"]: d["name"] for d in repos.distributors.all()}
        rows = []
        for p in products:
            for b in p["batches"]:
                if b["stock"] > 0 and rules.is_near_expiry(b["expiry"]):
                    rows.append({"productId": p["id"], "name": p["name"], "batchId": b["id"], "batch": b["batch"],
                                 "expiry": b["expiry"], "stock": b["stock"], "unitsPerPack": rules.pack_size(p),
                                 "stockText": rules.format_stock(b["stock"], rules.pack_size(p)),
                                 "expired": rules.is_expired(b["expiry"]), "rate": b["purchaseRate"],
                                 "distributorId": b["distributorId"],
                                 "distributor": distributors.get(b["distributorId"], "")})
        return sorted(rows, key=lambda r: r["expiry"])

    def return_to_distributor(self, distributor_id, items, reason="Expiry"):
        """items = [{batchId, units, rate?}] (units are base units; rate per pack defaults to the batch cost)."""
        user = self.session.require_user()
        if reason not in trade.RETURN_REASONS:
            raise ServiceError("Choose a reason for the return.")
        if not items:
            raise ServiceError("Choose at least one batch to return.")
        with self.db.unit_of_work(write=True) as repos:
            distributor = repos.distributors.get(distributor_id)
            if not distributor:
                raise ServiceError("Choose the distributor.")
            lines, total = [], 0.0
            for item in items:
                batch = repos.products.batch(item.get("batchId"))
                if not batch:
                    raise ServiceError("A selected batch no longer exists.")
                product = repos.products.get(batch["productId"])
                try:
                    units = int(item.get("units") or 0)
                    rate = float(item.get("rate") if item.get("rate") not in (None, "") else batch["purchaseRate"])
                except (TypeError, ValueError):
                    raise ServiceError("Quantities and rates must be numbers.") from None
                if units < 1:
                    raise ServiceError(f"{product['name']}: enter a quantity to return.")
                if rate < 0:
                    raise ServiceError(f"{product['name']}: rate cannot be negative.")
                if not repos.products.decrement_batch(batch["id"], units):
                    raise ServiceError(f"Only {rules.format_stock(batch['stock'], rules.pack_size(product))} of "
                                       f"{product['name']} batch {batch['batch']} in stock.")
                taxable, tax = trade.return_value(units, rules.pack_size(product), rate, product["gst"])
                total += taxable + tax
                lines.append({"productId": product["id"], "name": product["name"], "batchId": batch["id"],
                              "batch": batch["batch"], "expiry": batch["expiry"], "units": units,
                              "unitsPerPack": rules.pack_size(product), "rate": rate, "gst": product["gst"],
                              "taxable": taxable, "tax": tax, "hsn": product["hsn"]})
            seq = repos.purchase_returns.next_seq()
            record = {"id": f"PR-{seq}", "seq": seq, "distributorId": distributor_id,
                      "distributorName": distributor["name"], "date": rules.today(), "reason": reason,
                      "total": round(total, 2), "lines": lines, "createdBy": user["username"], "createdAt": now_stamp()}
            repos.purchase_returns.add(record)
            return repos.purchase_returns.get(record["id"])

    def returns(self):
        with self.db.unit_of_work() as repos:
            return repos.purchase_returns.all()

    # ---- barcode labels -----------------------------------------------------
    def labels_for_purchase(self, purchase_id, assign=True):
        """One label per pack received; products without a barcode get an in-store code first."""
        purchase = self.purchase(purchase_id)
        if assign:
            self.assign_barcodes({l["productId"] for l in purchase["lines"]})
        with self.db.unit_of_work() as repos:
            products = {p["id"]: p for p in repos.products.all()}
        return [{"name": l["name"], "barcode": products[l["productId"]]["barcode"], "batch": l["batch"],
                 "expiry": l["expiry"], "mrp": l["mrp"], "copies": l["qty"] + l["free"]}
                for l in purchase["lines"] if l["productId"] in products]

    def labels_for_products(self, product_ids, copies=1):
        self.assign_barcodes(set(product_ids))
        with self.db.unit_of_work() as repos:
            products = [repos.products.get(pid) for pid in product_ids]
        return [{"name": p["name"], "barcode": p["barcode"], "batch": p["batch"], "expiry": p["expiry"],
                 "mrp": p["mrp"], "copies": copies} for p in products if p]

    def assign_barcodes(self, product_ids):
        """Give each listed product without a barcode an in-store EAN-13 (prefix 2). Returns how many were given."""
        self.session.require_user()
        given = 0
        with self.db.unit_of_work(write=True) as repos:
            taken = repos.products.barcodes()
            counter = repos.settings.get("internalBarcode", {"next": 1})
            n = int(counter["next"])
            for product_id in sorted(product_ids):
                product = repos.products.get(product_id)
                if not product or product["barcode"]:
                    continue
                code = rules.normalize_barcode(trade.internal_ean13(n))
                while code in taken:
                    n += 1
                    code = rules.normalize_barcode(trade.internal_ean13(n))
                repos.products.set_barcode(product_id, code)
                taken.add(code)
                n += 1
                given += 1
            repos.settings.put("internalBarcode", {"next": n})
        return given


def _decodes(raw, encoding):
    try:
        raw.decode(encoding)
        return True
    except UnicodeDecodeError:
        return False
