"""Dashboard, reports (sales, purchases, returns, stock, GST, payments, profit) and CSV exports."""
import csv
import io
from datetime import date, timedelta

from ..domain import rules, trade
from .catalog import InventoryService
from .core import ServiceError


def _in_range(day, start, end):
    return (not start or day >= start) and (not end or day <= end)


def _live(sales):
    return [s for s in sales if s["status"] != "Cancelled"]


class ReportService:
    def __init__(self, db, session, backup=None):
        self.db, self.session, self.backup = db, session, backup

    def _load(self):
        with self.db.unit_of_work() as repos:
            return repos.products.all(), repos.customers.all(), repos.sales.all()

    def _dues(self, repos):
        """(customers owe the shop, shop owes distributors, [(distributor, balance)])"""
        sales, returns = repos.sales.all(), repos.sale_returns.all()
        payments = repos.ledger.all()
        receivable = 0.0
        for c in repos.customers.all():
            receivable += max(0.0, trade.customer_balance(
                [s for s in sales if s["customerId"] == c["id"]],
                [r for r in returns if r["customerId"] == c["id"]],
                [p for p in payments if p["partyType"] == "customer" and p["partyId"] == c["id"]]))
        purchases = repos.purchases.all()
        owed = []
        for d in repos.distributors.all():
            balance = trade.distributor_balance(
                d["openingBalance"], [p for p in purchases if p["distributorId"] == d["id"] and p["status"] != "Cancelled"],
                [p for p in payments if p["partyType"] == "distributor" and p["partyId"] == d["id"]])
            if balance > 0.004:
                owed.append((d, balance))
        return round(receivable, 2), round(sum(b for _d, b in owed), 2), owed

    def dashboard(self):
        with self.db.unit_of_work() as repos:
            products, customers, sales = repos.products.all(), repos.customers.all(), _live(repos.sales.all())
            receivable, payable, owed = self._dues(repos)
        today = rules.today()
        todays = [s for s in sales if s["date"] == today]
        days = [(date.today() - timedelta(days=i)).isoformat() for i in range(6, -1, -1)]
        alerts = InventoryService.alerts(products)
        return {
            "todayTotal": sum(s["total"] for s in todays), "todayCount": len(todays),
            "todayItems": sum(s["items"] for s in todays),
            "week": [(d, sum(s["total"] for s in sales if s["date"] == d)) for d in days],
            "alerts": alerts, "alertNotes": {p["id"]: InventoryService.alert_note(p) for p in alerts},
            "recent": sales[:5],
            "customerCount": len(customers), "productCount": len(products),
            "creditDue": receivable, "payable": payable,
            "paymentAlerts": [{"name": d["name"], "balance": b} for d, b in sorted(owed, key=lambda x: -x[1])],
            "backupWarning": self.backup.warning() if self.backup else None,
        }

    def reports(self):
        with self.db.unit_of_work() as repos:
            products, sales = repos.products.all(), _live(repos.sales.all())
            returns = repos.sale_returns.all()
        by_category, mix = {}, {m: 0.0 for m in rules.PAYMENT_METHODS}
        for p in products:
            value = p["stock"] * p["price"] / rules.pack_size(p)  # stock is in base units, price per pack
            by_category[p["category"]] = by_category.get(p["category"], 0) + value
        for s in sales:
            mix[s["payment"]] = mix.get(s["payment"], 0) + s["total"]
        refunded = sum(r["total"] for r in returns)
        revenue = sum(s["total"] for s in sales) - refunded
        return {"revenue": revenue, "invoices": len(sales), "average": revenue / len(sales) if sales else 0,
                "refunded": refunded,
                "inventoryValue": sum(by_category.values()), "byCategory": by_category, "paymentMix": mix,
                "expiredStock": sum(b["stock"] for p in products for b in p["batches"] if rules.is_expired(b["expiry"]))}

    # ---- detailed reports -------------------------------------------------
    def sales_report(self, start=None, end=None):
        with self.db.unit_of_work() as repos:
            sales = [s for s in repos.sales.all() if _in_range(s["date"], start, end)]
            returned = {}
            for r in repos.sale_returns.all():
                returned[r["saleId"]] = returned.get(r["saleId"], 0) + r["total"]
            rx = repos.attachments.owners("sale")
        for s in sales:
            s["returned"] = round(returned.get(s["id"], 0), 2)
            s["hasPrescription"] = s["id"] in rx
        live = _live(sales)
        return {"rows": sales, "count": len(live), "total": round(sum(s["total"] for s in live), 2),
                "returned": round(sum(s["returned"] for s in live), 2)}

    def purchases_report(self, start=None, end=None):
        with self.db.unit_of_work() as repos:
            rows = [p for p in repos.purchases.all() if _in_range(p["date"], start, end)]
        live = [p for p in rows if p["status"] != "Cancelled"]
        return {"rows": rows, "count": len(live), "total": round(sum(p["total"] for p in live), 2),
                "tax": round(sum(p["totals"]["tax"] for p in live), 2)}

    def returns_report(self, start=None, end=None):
        with self.db.unit_of_work() as repos:
            sale_returns = [r for r in repos.sale_returns.all() if _in_range(r["date"], start, end)]
            purchase_returns = [r for r in repos.purchase_returns.all() if _in_range(r["date"], start, end)]
        rows = [{"kind": "Customer return", "id": r["id"], "date": r["date"], "party": r["customerName"],
                 "reference": r["saleId"], "detail": r["refundMode"], "total": r["total"], "by": r["createdBy"]}
                for r in sale_returns]
        rows += [{"kind": "Return to distributor", "id": r["id"], "date": r["date"], "party": r["distributorName"],
                  "reference": "", "detail": r["reason"], "total": r["total"], "by": r["createdBy"]}
                 for r in purchase_returns]
        rows.sort(key=lambda r: (r["date"], r["id"]), reverse=True)
        return {"rows": rows, "toCustomers": round(sum(r["total"] for r in sale_returns), 2),
                "toDistributors": round(sum(r["total"] for r in purchase_returns), 2)}

    def stock_report(self):
        """Per product: stock, value at cost (last purchase rate of each batch), at selling price and at MRP."""
        with self.db.unit_of_work() as repos:
            products = repos.products.all()
        rows, totals = [], {"cost": 0.0, "sale": 0.0, "mrp": 0.0}
        for p in products:
            per_pack = rules.pack_size(p)
            packs = p["stock"] / per_pack
            cost = sum(b["stock"] / per_pack * (b["purchaseRate"] or 0) for b in p["batches"])
            row = {"id": p["id"], "name": p["name"], "manufacturer": p["manufacturer"], "category": p["category"],
                   "stockText": rules.format_stock(p["stock"], per_pack), "packs": round(packs, 2),
                   "cost": round(cost, 2), "sale": round(packs * p["price"], 2), "mrp": round(packs * p["mrp"], 2),
                   "status": ("Out of stock" if p["stock"] <= 0 else "Low" if rules.is_low_stock(p) else
                              "Over max" if p["maxStock"] and p["stock"] > p["maxStock"] * per_pack else "OK"),
                   "unknownCost": any(b["stock"] > 0 and not b["purchaseRate"] for b in p["batches"])}
            rows.append(row)
            for key in totals:
                totals[key] += row[key]
        return {"rows": rows, "totals": {k: round(v, 2) for k, v in totals.items()}}

    def gst_report(self, start=None, end=None):
        """GST collected on sales (output) and paid on purchases (input), by rate, net of returns."""
        with self.db.unit_of_work() as repos:
            store = repos.settings.get("store", rules.DEFAULT_STORE)
            sales = [s for s in _live(repos.sales.all()) if _in_range(s["date"], start, end) and s["lines"]]
            customers = {c["id"]: c for c in repos.customers.all()}
            sale_returns = [r for r in repos.sale_returns.all() if _in_range(r["date"], start, end)]
            sales_by_id = {s["id"]: s for s in repos.sales.all()}
            purchases = [p for p in repos.purchases.all() if p["status"] != "Cancelled" and _in_range(p["date"], start, end)]
            purchase_returns = [r for r in repos.purchase_returns.all() if _in_range(r["date"], start, end)]

        def slab(table, rate):
            return table.setdefault(str(rate), {"taxable": 0.0, "tax": 0.0})
        output, inputs = {}, {}
        for s in sales:
            for line in rules.invoice_lines(s["lines"], s["totals"], rules.is_intra_state(store, customers.get(s["customerId"]))):
                row = slab(output, line["gst"])
                row["taxable"] += line["taxable"]
                row["tax"] += line["tax"]
        for r in sale_returns:
            sale = sales_by_id.get(r["saleId"])
            for line in r["lines"]:
                gst = next((l["gst"] for i, l in enumerate(sale["lines"] or []) if i == line["index"]), 0) if sale else 0
                taxable = line["amount"] / (1 + gst / 100)
                row = slab(output, gst)
                row["taxable"] -= taxable
                row["tax"] -= line["amount"] - taxable
        for p in purchases:
            for rate, values in p["totals"]["byRate"].items():
                row = slab(inputs, rate)
                row["taxable"] += values["taxable"]
                row["tax"] += values["tax"]
        for r in purchase_returns:
            for line in r["lines"]:
                row = slab(inputs, line["gst"])
                row["taxable"] -= line["taxable"]
                row["tax"] -= line["tax"]
        rates = sorted({*output, *inputs}, key=float)
        rows = [{"rate": rate, "outTaxable": round(output.get(rate, {}).get("taxable", 0), 2),
                 "outTax": round(output.get(rate, {}).get("tax", 0), 2),
                 "inTaxable": round(inputs.get(rate, {}).get("taxable", 0), 2),
                 "inTax": round(inputs.get(rate, {}).get("tax", 0), 2)} for rate in rates]
        out_tax, in_tax = sum(r["outTax"] for r in rows), sum(r["inTax"] for r in rows)
        return {"rows": rows, "outputTax": round(out_tax, 2), "inputTax": round(in_tax, 2),
                "net": round(out_tax - in_tax, 2)}

    def profit_report(self, start=None, end=None):
        """Sales (before GST) less what the goods cost, for lines whose batch has a purchase rate."""
        with self.db.unit_of_work() as repos:
            sales = [s for s in _live(repos.sales.all()) if _in_range(s["date"], start, end) and s["lines"]]
            store = repos.settings.get("store", rules.DEFAULT_STORE)
        revenue = cost = unknown = 0.0
        for s in sales:
            for line in rules.invoice_lines(s["lines"], s["totals"], rules.is_intra_state(store, None)):
                rate = line.get("costRate") or 0
                if not rate:
                    unknown += line["taxable"]
                    continue
                revenue += line["taxable"]
                cost += line.get("baseQty", line["qty"]) / (line.get("unitsPerPack") or 1) * rate
        return {"revenue": round(revenue, 2), "cost": round(cost, 2), "profit": round(revenue - cost, 2),
                "margin": round((revenue - cost) / revenue * 100, 1) if revenue else 0,
                "unknownCostSales": round(unknown, 2)}

    def payments_report(self, start=None, end=None):
        with self.db.unit_of_work() as repos:
            ledger = [p for p in repos.ledger.all() if _in_range(p["date"], start, end)]
            sales = [s for s in _live(repos.sales.all()) if _in_range(s["date"], start, end)]
            receivable, payable, _owed = self._dues(repos)
        mix = {}
        for s in sales:
            mix[s["payment"]] = round(mix.get(s["payment"], 0) + s["total"], 2)
        return {"rows": ledger, "salesMix": mix, "receivable": receivable, "payable": payable,
                "received": round(sum(p["amount"] for p in ledger if p["partyType"] == "customer"), 2),
                "paid": round(sum(p["amount"] for p in ledger if p["partyType"] == "distributor"), 2)}

    # ---- CSV --------------------------------------------------------------
    def csv_text(self, kind):
        """An export as CSV text instead of a file, for devices that save or share it themselves."""
        exports = {"inventory": self.export_inventory, "customers": self.export_customers, "sales": self.export_sales}
        if kind not in exports:
            raise ServiceError("Unknown export.")
        return exports[kind](None)

    def export_inventory(self, path):
        products, _, _ = self._load()
        rows = [["Product", "Barcode", "Manufacturer", "Composition", "Category", "HSN", "GST %", "Batch", "Expiry",
                 "Units per pack", "Stock (units)", "Stock", "Reorder level (packs)", "Purchase rate per pack",
                 "Price per pack", "MRP per pack", "Loose sale"]]
        for p in products:
            per_pack = rules.pack_size(p)
            for b in p["batches"] or [{"batch": "", "expiry": "", "stock": 0, "purchaseRate": 0}]:
                rows.append([p["name"], p["barcode"], p["manufacturer"], p["composition"], p["category"], p["hsn"],
                             p["gst"], b["batch"], b["expiry"], per_pack, b["stock"], rules.format_stock(b["stock"], per_pack),
                             p["reorder"], b["purchaseRate"], p["price"], p["mrp"], "Yes" if p.get("allowLoose") else "No"])
        return self._write(path, rows)

    def export_customers(self, path):
        _, customers, _ = self._load()
        return self._write(path, [["Name", "Phone", "Email", "Tier", "Points", "Spent INR", "Visits", "Joined"]] + [
            [c["name"], c["phone"], c["email"], c["tier"], c["points"], c["spent"], c["visits"], c["joined"]]
            for c in customers])

    def export_sales(self, path):
        _, _, sales = self._load()
        return self._write(path, [["Invoice", "Date", "Customer", "Doctor", "Items", "Payment", "Status", "Total INR",
                            "Sold by (login ID)"]] + [
            [s["id"], s["date"], s["customerName"], s.get("doctorName") or "", s["items"], s["payment"], s["status"],
             s["total"], (s["soldBy"] or {}).get("username", "")] for s in sales])

    def export_rows(self, path, headers, rows):
        """Any on-screen report table as CSV."""
        self._write(path, [list(headers)] + [list(r) for r in rows])

    @staticmethod
    def _write(path, rows):
        """Write rows to a CSV file, or return them as CSV text when path is None."""
        if path is None:
            buffer = io.StringIO()
            csv.writer(buffer).writerows(rows)
            return buffer.getvalue()
        with open(path, "w", newline="", encoding="utf-8-sig") as handle:
            csv.writer(handle).writerows(rows)
