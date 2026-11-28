"""Tests for the features added to match a full pharmacy ERP: purchases, distributors, returns, credit,
doctors, prescriptions, shifts, search, substitutes, barcodes and reports."""
import sqlite3
import tempfile
import unittest
from contextlib import closing
from datetime import date, timedelta
from pathlib import Path

from phx.domain import rules, trade
from phx.services.core import AuthError, ServiceError
from tests.test_layers import SAMPLE, ServiceTestCase

FUTURE = (date.today() + timedelta(days=700)).isoformat()


def products_by_name(svc):
    return {p["name"]: p for p in svc.inventory.products()}


class TradeRuleTests(unittest.TestCase):
    def test_purchase_totals(self):
        lines = [{"qty": 10, "rate": 100.0, "disc": 10, "gst": 12}, {"qty": 5, "rate": 40.0, "disc": 0, "gst": 5}]
        t = trade.purchase_totals(lines, cash_discount_pct=2, extra_discount=10, credit_note=20)
        self.assertEqual(t["gross"], 1200)
        self.assertEqual(t["lineDiscount"], 100)
        # taxable: (900 * 0.98) + (200 * 0.98) = 882 + 196 = 1078
        self.assertAlmostEqual(t["taxable"], 1078, places=2)
        self.assertAlmostEqual(t["tax"], 882 * 0.12 + 196 * 0.05, places=2)
        self.assertAlmostEqual(t["total"], 1078 + 882 * 0.12 + 196 * 0.05 - 30, places=2)
        self.assertEqual(set(t["byRate"]), {"12", "5"})
        with self.assertRaises(ValueError):
            trade.purchase_totals(lines, extra_discount=99999)

    def test_parse_expiry_formats(self):
        self.assertEqual(trade.parse_expiry("12/26"), "2026-12-31")
        self.assertEqual(trade.parse_expiry("02/2028"), "2028-02-29")
        self.assertEqual(trade.parse_expiry("Mar-27"), "2027-03-31")
        self.assertEqual(trade.parse_expiry("2027-06"), "2027-06-30")
        self.assertEqual(trade.parse_expiry("2027-06-15"), "2027-06-15")
        self.assertEqual(trade.parse_expiry("15/06/2027"), "2027-06-15")
        with self.assertRaises(ValueError):
            trade.parse_expiry("13/27")
        with self.assertRaises(ValueError):
            trade.parse_expiry("soon")

    def test_guess_mapping(self):
        headers = ["S.No", "Item Description", "HSN Code", "Batch No", "Exp", "Qty", "Free Qty", "PTR", "MRP", "Disc %",
                   "GST%"]
        m = trade.guess_mapping(headers)
        self.assertEqual((m["name"], m["batch"], m["expiry"], m["qty"], m["free"], m["rate"], m["mrp"], m["gst"]),
                         (1, 3, 4, 5, 6, 7, 8, 10))
        self.assertEqual(m["hsn"], 2)
        self.assertEqual(m["disc"], 9)

    def test_calculator(self):
        self.assertEqual(trade.calculate("120*3+45"), 405)
        self.assertEqual(trade.calculate("(10 + 5) / 4"), 3.75)
        self.assertIsNone(trade.calculate("paracetamol"))
        self.assertIsNone(trade.calculate("650"))  # a plain number is a search, not a sum
        self.assertIsNone(trade.calculate("1/0"))
        self.assertIsNone(trade.calculate("__import__('os')"))

    def test_composition_key(self):
        self.assertEqual(trade.composition_key("Paracetamol 650 mg + Caffeine 25mg"),
                         trade.composition_key("caffeine 25 mg, paracetamol 650mg"))
        self.assertNotEqual(trade.composition_key("Paracetamol 650mg"), trade.composition_key("Paracetamol 500mg"))

    def test_ean13(self):
        code = trade.internal_ean13(7)
        self.assertEqual(len(code), 13)
        self.assertTrue(code.startswith("2"))
        self.assertEqual(trade.ean13_check("400638133393"), "1")
        self.assertEqual(len(trade.ean13_modules("4006381333931")), 95)
        self.assertEqual(len(trade.ean13_modules("04006381333931")), 95)
        with self.assertRaises(ValueError):
            trade.ean13_modules("4006381333932")

    def test_line_discount_in_cart_totals(self):
        lines = [{"qty": 2, "price": 100.0, "gst": 12, "disc": 10}, {"qty": 1, "price": 50.0, "gst": 5, "disc": 0}]
        t = rules.cart_totals(lines, rules.DEFAULT_RULES)
        self.assertEqual(t["lineDiscount"], 20)
        self.assertEqual(t["subtotal"], 230)
        self.assertAlmostEqual(t["tax"], 180 * 0.12 + 50 * 0.05, places=2)
        with self.assertRaises(ValueError):
            rules.validate_line_discount(15, 10, "X")

    def test_bill_date(self):
        today = date.today()
        self.assertEqual(rules.validate_bill_date((today - timedelta(days=3)).isoformat()),
                         (today - timedelta(days=3)).isoformat())
        with self.assertRaises(ValueError):
            rules.validate_bill_date((today + timedelta(days=1)).isoformat())
        with self.assertRaises(ValueError):
            rules.validate_bill_date((today - timedelta(days=400)).isoformat())


class PurchaseTests(ServiceTestCase):
    def setUp(self):
        super().setUp()
        self.admin()
        self.dist = self.svc.purchases.add_distributor({"name": "Sri Sai Pharma", "phone": "9876500000",
                                                        "gstin": "36ABCDE1234F1Z5"})
        self.products = products_by_name(self.svc)

    def bill(self, invoice="INV-77", lines=None, **extra):
        p = self.products["Paracetamol 650 mg"]
        return {"distributorId": self.dist["id"], "invoiceNo": invoice, "payment": "Credit",
                "lines": lines or [{"productId": p["id"], "batch": "NEW1", "expiry": FUTURE, "qty": 10, "free": 2,
                                    "rate": 20, "mrp": p["mrp"], "price": p["price"], "disc": 5, "gst": 5}], **extra}

    def test_purchase_adds_stock_and_owes_distributor(self):
        p = self.products["Paracetamol 650 mg"]
        purchase = self.svc.purchases.save(self.bill(cashDiscountPct=1, extraDiscount=3))
        after = products_by_name(self.svc)["Paracetamol 650 mg"]
        self.assertEqual(after["stock"], p["stock"] + 12 * 15)  # 10 + 2 free strips of 15 tablets
        batch = next(b for b in after["batches"] if b["batch"] == "NEW1")
        expected_taxable = 10 * 20 * 0.95 * 0.99
        self.assertAlmostEqual(batch["purchaseRate"], expected_taxable / 12, places=3)
        self.assertEqual(batch["distributorId"], self.dist["id"])
        self.assertAlmostEqual(purchase["total"], round(expected_taxable * 1.05 - 3, 2), places=2)
        summary = self.svc.purchases.distributor_summary(self.dist["id"])
        self.assertAlmostEqual(summary["balance"], purchase["total"], places=2)
        self.assertEqual(self.svc.reports.dashboard()["payable"], purchase["total"])
        with self.assertRaises(ServiceError):
            self.svc.purchases.save(self.bill())  # same invoice number twice
        info = self.svc.inventory.medicine_info(p["id"])
        self.assertEqual(info["history"][0]["distributor"], "Sri Sai Pharma")

    def test_existing_batch_topped_up_and_batch_expiry_conflict(self):
        p = self.products["Paracetamol 650 mg"]
        batch = p["batches"][0]
        line = {"productId": p["id"], "batch": batch["batch"], "expiry": batch["expiry"], "qty": 1, "rate": 20, "gst": 5}
        self.svc.purchases.save(self.bill("A1", [line]))
        after = products_by_name(self.svc)["Paracetamol 650 mg"]
        self.assertEqual(len(after["batches"]), 1)
        self.assertEqual(after["batches"][0]["stock"], batch["stock"] + 15)
        with self.assertRaises(ServiceError):
            self.svc.purchases.save(self.bill("A2", [{**line, "expiry": FUTURE}]))

    def test_staff_cannot_change_prices_through_a_purchase(self):
        self.svc.auth.logout()
        self.staff()
        p = self.products["Paracetamol 650 mg"]
        with self.assertRaises(ServiceError):
            self.svc.purchases.save(self.bill(lines=[{"productId": p["id"], "batch": "X", "expiry": FUTURE, "qty": 1,
                                                      "rate": 20, "mrp": p["mrp"] + 5, "price": p["price"]}]))
        saved = self.svc.purchases.save(self.bill(lines=[{"productId": p["id"], "batch": "X", "expiry": FUTURE,
                                                          "qty": 1, "rate": 20}]))
        self.assertEqual(saved["createdBy"], "cashier")

    def test_admin_price_update_and_validation(self):
        p = self.products["Paracetamol 650 mg"]
        self.svc.purchases.save(self.bill(lines=[{"productId": p["id"], "batch": "X", "expiry": FUTURE, "qty": 1,
                                                  "rate": 20, "mrp": 40, "price": 35}]))
        after = products_by_name(self.svc)["Paracetamol 650 mg"]
        self.assertEqual((after["price"], after["mrp"]), (35, 40))
        bad = [{"productId": p["id"], "batch": "Y", "expiry": "2000-01-01", "qty": 1, "rate": 20}]
        with self.assertRaises(ServiceError):
            self.svc.purchases.save(self.bill("E1", bad))
        with self.assertRaises(ServiceError):
            self.svc.purchases.save(self.bill("E2", [{**bad[0], "expiry": FUTURE, "rate": 999}]))  # rate above MRP
        with self.assertRaises(ServiceError):
            self.svc.purchases.save({**self.bill("E3"), "distributorId": "nobody"})

    def test_cancel_purchase(self):
        p = self.products["Cough Relief Syrup"]
        purchase = self.svc.purchases.save(self.bill("C1", [{"productId": p["id"], "batch": "S1", "expiry": FUTURE,
                                                             "qty": 3, "rate": 60}]))
        self.svc.purchases.cancel(purchase["id"])
        self.assertEqual(products_by_name(self.svc)["Cough Relief Syrup"]["stock"], p["stock"])
        self.assertEqual(self.svc.purchases.distributor_summary(self.dist["id"])["balance"], 0)
        # Sold stock blocks cancellation.
        purchase = self.svc.purchases.save(self.bill("C2", [{"productId": p["id"], "batch": "S2", "expiry": FUTURE,
                                                             "qty": 1, "rate": 60}]))
        line = purchase["lines"][0]
        self.svc.purchases.return_to_distributor(self.dist["id"], [{"batchId": line["batchId"], "units": 1}], "Damaged")
        with self.assertRaises(ServiceError):
            self.svc.purchases.cancel(purchase["id"])

    def test_returns_payments_and_credit_notes(self):
        p = self.products["Cough Relief Syrup"]  # near expiry in the sample data
        purchase = self.svc.purchases.save(self.bill("R1", [{"productId": p["id"], "batch": "S1", "expiry": FUTURE,
                                                             "qty": 5, "rate": 60}]))
        candidates = self.svc.purchases.return_candidates()
        old_batch = p["batches"][0]
        self.assertIn(old_batch["id"], [c["batchId"] for c in candidates])
        ret = self.svc.purchases.return_to_distributor(self.dist["id"], [{"batchId": old_batch["id"], "units": 2,
                                                                          "rate": 50}], "Near expiry")
        self.assertAlmostEqual(ret["total"], 2 * 50 * 1.12, places=2)
        after = products_by_name(self.svc)["Cough Relief Syrup"]
        self.assertEqual(next(b for b in after["batches"] if b["id"] == old_batch["id"])["stock"], old_batch["stock"] - 2)
        summary = self.svc.purchases.distributor_summary(self.dist["id"])
        self.assertAlmostEqual(summary["creditNotes"], ret["total"], places=2)
        with self.assertRaises(ServiceError):
            self.svc.purchases.return_to_distributor(self.dist["id"], [{"batchId": old_batch["id"], "units": 9999}])
        # Credit note used on the next bill, and no more than is available.
        with self.assertRaises(ServiceError):
            self.svc.purchases.save(self.bill("R2", creditNote=ret["total"] + 1))
        second = self.svc.purchases.save(self.bill("R3", creditNote=ret["total"]))
        self.assertAlmostEqual(self.svc.purchases.distributor_summary(self.dist["id"])["creditNotes"], 0, places=2)
        self.assertAlmostEqual(second["creditUsed"], ret["total"], places=2)
        # Paying the distributor (admin only).
        self.svc.purchases.pay_distributor(self.dist["id"], 100, "Bank transfer", "NEFT 123")
        balance = self.svc.purchases.distributor_summary(self.dist["id"])["balance"]
        self.assertAlmostEqual(balance, purchase["total"] + second["total"] - 100, places=2)
        self.svc.auth.logout()
        self.staff()
        with self.assertRaises(AuthError):
            self.svc.purchases.pay_distributor(self.dist["id"], 10, "Cash")

    def test_csv_import_with_mapping(self):
        csv_path = Path(self.tmp.name) / "bill.csv"
        csv_path.write_text("Sri Sai Pharma,,,,,,\nItem Name,Batch No,Exp,Qty,Free,PTR,MRP,GST%\n"
                            "PARACETAMOL 650 MG,PB1,12/29,10,1,21.50,32,5%\n"
                            "Unknown Medicine X,UX1,Jan-30,4,0,10,15,12\n,,,,,,,\n", encoding="utf-8")
        table = self.svc.purchases.read_bill_file(csv_path)
        self.assertEqual(table["headers"][0], "Item Name")
        lines = self.svc.purchases.import_lines(table, trade.guess_mapping(table["headers"]))
        self.assertEqual(len(lines), 2)
        first, second = lines
        self.assertEqual(first["productId"], self.products["Paracetamol 650 mg"]["id"])
        self.assertEqual((first["batch"], first["expiry"], first["qty"], first["free"], first["rate"], first["gst"]),
                         ("PB1", "2029-12-31", "10", "1", "21.50", "5"))
        self.assertIsNone(second["productId"])
        self.assertEqual(second["expiry"], "2030-01-31")
        saved = self.svc.purchases.save({"distributorId": self.dist["id"], "invoiceNo": "CSV1", "lines": [first]})
        self.assertEqual(saved["lines"][0]["batch"], "PB1")
        with self.assertRaises(ServiceError):
            self.svc.purchases.read_bill_file(Path(self.tmp.name) / "nope.pdf")

    def test_labels_assign_in_store_barcodes(self):
        p = self.products["Cough Relief Syrup"]
        purchase = self.svc.purchases.save(self.bill("L1", [{"productId": p["id"], "batch": "S1", "expiry": FUTURE,
                                                             "qty": 2, "free": 1, "rate": 60}]))
        labels = self.svc.purchases.labels_for_purchase(purchase["id"])
        self.assertEqual(labels[0]["copies"], 3)
        code = labels[0]["barcode"]
        self.assertTrue(code.startswith("02"))
        self.assertEqual(len(trade.ean13_modules(code)), 95)
        self.assertEqual(self.svc.inventory.lookup_scan(code[1:])["product"]["id"], p["id"])  # scanner reads 13 digits
        again = self.svc.purchases.labels_for_products([p["id"]])
        self.assertEqual(again[0]["barcode"], code, "an existing barcode is kept")


class SaleFeatureTests(ServiceTestCase):
    def tabs(self):
        p = products_by_name(self.svc)["Paracetamol 650 mg"]
        return p, p["batches"][0]

    def test_line_discount_and_max_discount(self):
        self.admin()
        p, batch = self.tabs()
        self.svc.inventory.set_limits(p["id"], 5, 2, 50, 10)
        line = {"productId": p["id"], "batchId": batch["id"], "qty": 2, "unit": "pack", "disc": 10}
        sale = self.svc.billing.checkout({"lines": [line]}, "Cash")
        self.assertAlmostEqual(sale["totals"]["subtotal"], 2 * 28 * 0.9, places=2)
        self.assertEqual(sale["lines"][0]["disc"], 10)
        with self.assertRaises(ServiceError):
            self.svc.billing.checkout({"lines": [{**line, "disc": 15}]}, "Cash")
        quote = self.svc.billing.quote({"lines": [{**line, "disc": 50}]})  # quote clamps instead of failing
        self.assertAlmostEqual(quote["subtotal"], 2 * 28 * 0.9, places=2)
        invoice = self.svc.billing.invoice(sale["id"])
        self.assertAlmostEqual(sum(l["taxable"] + l["tax"] for l in invoice["lines"]), sale["total"], places=1)

    def test_doctor_backdate_and_prescription(self):
        self.staff()
        doctor = self.svc.doctors.add({"name": "Kavya Rao", "specialty": "General physician"})
        p, batch = self.tabs()
        rx = Path(self.tmp.name) / "rx.png"
        rx.write_bytes(b"\x89PNG fake image")
        request = {"lines": [{"productId": p["id"], "batchId": batch["id"], "qty": 1}], "doctorId": doctor["id"],
                   "prescription": str(rx)}
        with self.assertRaises(ServiceError):
            self.svc.billing.checkout({**request, "date": (date.today() - timedelta(days=2)).isoformat()}, "Cash")
        sale = self.svc.billing.checkout(request, "Cash")
        self.assertEqual(sale["doctorName"], "Kavya Rao")
        attachments = self.svc.billing.sale(sale["id"])["attachments"]
        self.assertEqual(attachments[0]["filename"], "rx.png")
        self.assertEqual(self.svc.billing.attachment(attachments[0]["id"])[1], b"\x89PNG fake image")
        self.assertEqual(self.svc.doctors.summary()[0]["bills"], 1)
        bad = Path(self.tmp.name) / "rx.exe"
        bad.write_bytes(b"MZ")
        with self.assertRaises(ServiceError):
            self.svc.billing.checkout({**request, "prescription": str(bad)}, "Cash")
        self.svc.auth.logout()
        self.admin()
        past = (date.today() - timedelta(days=2)).isoformat()
        self.assertEqual(self.svc.billing.checkout({**request, "date": past, "prescription": None}, "Cash")["date"], past)

    def test_cancel_restores_stock_and_points(self):
        self.admin()
        customer = self.svc.customers.list()[0]
        p, batch = self.tabs()
        sale = self.svc.billing.checkout({"lines": [{"productId": p["id"], "batchId": batch["id"], "qty": 2}],
                                          "customerId": customer["id"], "redeem": 5}, "Cash")
        result = self.svc.billing.cancel(sale["id"])
        self.assertEqual(result["sale"]["status"], "Cancelled")
        self.assertEqual(products_by_name(self.svc)["Paracetamol 650 mg"]["stock"], p["stock"])
        after = next(c for c in self.svc.customers.list() if c["id"] == customer["id"])
        self.assertEqual((after["points"], after["visits"]), (customer["points"], customer["visits"]))
        with self.assertRaises(ServiceError):
            self.svc.billing.cancel(sale["id"])
        self.assertNotIn(sale["id"], [s["id"] for s in self.svc.reports.dashboard()["recent"]])
        self.svc.auth.logout()
        self.staff()
        other = self.svc.billing.checkout({"lines": [{"productId": p["id"], "batchId": batch["id"], "qty": 1}]}, "Cash")
        with self.assertRaises(AuthError):
            self.svc.billing.cancel(other["id"])

    def test_partial_return_and_credit_collection(self):
        self.staff()
        customer = self.svc.customers.list()[1]
        p, batch = self.tabs()
        before_due = next((b["balance"] for b in self.svc.credit.balances() if b["customer"]["id"] == customer["id"]), 0)
        sale = self.svc.billing.checkout({"lines": [{"productId": p["id"], "batchId": batch["id"], "qty": 3}],
                                          "customerId": customer["id"]}, "Credit")
        ret = self.svc.billing.return_items(sale["id"], [{"index": 0, "qty": 1}], "Adjust in credit")
        self.assertAlmostEqual(ret["total"], sale["total"] / 3, places=2)
        self.assertEqual(products_by_name(self.svc)["Paracetamol 650 mg"]["stock"], p["stock"] - 2 * 15)
        with self.assertRaises(ServiceError):
            self.svc.billing.return_items(sale["id"], [{"index": 0, "qty": 3}])  # only 2 left
        with self.assertRaises(ServiceError):
            self.svc.billing.cancel(sale["id"])  # staff, and the bill has a return
        due = next(b for b in self.svc.credit.balances() if b["customer"]["id"] == customer["id"])["balance"]
        self.assertAlmostEqual(due, before_due + sale["total"] - ret["total"], places=2)
        with self.assertRaises(ServiceError):
            self.svc.credit.collect(customer["id"], due + 100, "Cash")
        left = self.svc.credit.collect(customer["id"], 10, "UPI", "part payment")
        self.assertAlmostEqual(left["balance"], due - 10, places=2)
        self.assertEqual(self.svc.reports.returns_report()["toCustomers"], ret["total"])
        # A paid (cash) bill can only be refunded in cash.
        cash_sale = self.svc.billing.checkout({"lines": [{"productId": p["id"], "batchId": batch["id"], "qty": 1}]}, "Cash")
        with self.assertRaises(ServiceError):
            self.svc.billing.return_items(cash_sale["id"], [{"index": 0, "qty": 1}], "Adjust in credit")

    def test_repeat_request(self):
        self.staff()
        p, batch = self.tabs()
        sale = self.svc.billing.checkout({"lines": [{"productId": p["id"], "batchId": batch["id"], "qty": 2,
                                                     "unit": "loose"}]}, "Cash")
        repeat = self.svc.billing.repeat_request(sale["id"])
        self.assertEqual(repeat["items"], [{"productId": p["id"], "unit": "loose", "qty": 2, "disc": 0}])


class ShiftTests(ServiceTestCase):
    def test_shift_expected_cash(self):
        self.staff()
        self.assertIsNone(self.svc.shifts.current())
        shift = self.svc.shifts.open(500)
        with self.assertRaises(ServiceError):
            self.svc.shifts.open(0)
        request, _, _ = self.request()
        sale = self.svc.billing.checkout(request, "Cash")
        self.assertEqual(sale["shiftId"], shift["id"])
        customer = self.svc.customers.list()[2]
        p = self.svc.inventory.products()[0]
        credit_sale = self.svc.billing.checkout({"lines": [{"productId": p["id"], "batchId": p["batches"][0]["id"],
                                                            "qty": 1}], "customerId": customer["id"]}, "Credit")
        self.svc.credit.collect(customer["id"], 20, "Cash")
        refund = self.svc.billing.return_items(sale["id"], [{"index": 0, "qty": 1}], "Cash")
        closed = self.svc.shifts.close(1000, "evening")
        expected = round(500 + sale["total"] + 20 - refund["total"], 2)
        self.assertEqual(closed["expectedCash"], expected)
        self.assertEqual(closed["byMode"], {"Cash": sale["total"], "Credit": credit_sale["total"]})
        self.assertEqual(closed["difference"], round(1000 - expected, 2))
        self.assertIsNone(self.svc.shifts.current())
        self.assertEqual(len(self.svc.shifts.history()), 1)
        self.svc.auth.logout()
        self.admin()
        self.assertEqual(len(self.svc.shifts.history()), 1, "administrators see everyone's shifts")


class SearchAndSubstituteTests(ServiceTestCase):
    def test_search_and_substitutes(self):
        self.admin()
        products = products_by_name(self.svc)
        pcm = products["Paracetamol 650 mg"]
        self.svc.inventory.update_product(pcm["id"], {**pcm, "composition": "Paracetamol 650 mg",
                                                      "manufacturer": "MediCare Labs"})
        generic = self.svc.inventory.add_product({"name": "Dolo-type 650", "composition": "paracetamol 650mg",
                                                  "manufacturer": "Other Pharma", "price": 20, "mrp": 25, "gst": 5,
                                                  "unitsPerPack": 15, "stock": 4, "batch": "G1", "expiry": FUTURE})
        subs = self.svc.inventory.substitutes(pcm["id"])
        self.assertEqual([s["id"] for s in subs], [generic["id"]])
        with self.assertRaises(ServiceError):
            self.svc.inventory.substitutes(products["Cough Relief Syrup"]["id"])  # no composition set
        kinds = {r["kind"] for r in self.svc.search.search("paracetamol")}
        self.assertIn("product", kinds)
        self.assertIn("manufacturer", {r["kind"] for r in self.svc.search.search("medicare labs")})
        self.assertEqual(self.svc.search.search("12*12")[0]["kind"], "calc")
        self.assertEqual(self.svc.search.search("INV-1048")[0]["id"], "INV-1048")
        self.svc.doctors.add({"name": "Meera Shah"})
        self.assertIn(("doctor", "Meera Shah"), [(r["kind"], r["title"]) for r in self.svc.search.search("meera shah")])


class ReportTests(ServiceTestCase):
    def test_gst_profit_stock_reports(self):
        self.admin()
        dist = self.svc.purchases.add_distributor({"name": "Alpha Distributors"})
        p = products_by_name(self.svc)["Antiseptic Cream"]
        purchase = self.svc.purchases.save({"distributorId": dist["id"], "invoiceNo": "G1", "lines": [
            {"productId": p["id"], "batch": "AC9", "expiry": FUTURE, "qty": 10, "rate": 40}]})
        batch = next(b for b in products_by_name(self.svc)["Antiseptic Cream"]["batches"] if b["batch"] == "AC9")
        sale = self.svc.billing.checkout({"lines": [{"productId": p["id"], "batchId": batch["id"], "qty": 2}]}, "Cash")
        gst = self.svc.reports.gst_report(rules.today(), rules.today())
        row = next(r for r in gst["rows"] if r["rate"] == "12")
        self.assertAlmostEqual(row["outTax"], sale["totals"]["tax"], places=2)
        self.assertAlmostEqual(row["inTax"], purchase["totals"]["tax"], places=2)
        self.assertAlmostEqual(gst["net"], gst["outputTax"] - gst["inputTax"], places=2)
        profit = self.svc.reports.profit_report(rules.today(), rules.today())
        self.assertAlmostEqual(profit["cost"], 2 * 40, places=2)
        self.assertAlmostEqual(profit["revenue"], 2 * p["price"], places=2)
        stock = self.svc.reports.stock_report()
        cream = next(r for r in stock["rows"] if r["id"] == p["id"])
        self.assertAlmostEqual(cream["cost"], 8 * 40, places=2)
        self.assertEqual(self.svc.reports.purchases_report()["count"], 1)
        self.assertGreater(self.svc.reports.sales_report()["count"], 0)
        path = Path(self.tmp.name) / "rows.csv"
        self.svc.reports.export_rows(path, ["A", "B"], [[1, 2]])
        self.assertIn("A,B", path.read_text(encoding="utf-8-sig"))

    def test_medicine_limits_admin_only(self):
        self.staff()
        p = self.svc.inventory.products()[0]
        with self.assertRaises(AuthError):
            self.svc.inventory.set_limits(p["id"], 1, 1, 5, 10)
        self.svc.auth.logout()
        self.admin()
        with self.assertRaises(ServiceError):
            self.svc.inventory.set_limits(p["id"], 1, 9, 5, 10)  # min above max
        updated = self.svc.inventory.set_limits(p["id"], 3, 2, 20, 12.5)
        self.assertEqual((updated["reorder"], updated["minStock"], updated["maxStock"], updated["maxDiscount"]),
                         (3, 2, 20, 12.5))


class EmptyStartTests(unittest.TestCase):
    """A new install starts with logins and default settings but no products, customers, offers or bills."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.path = Path(tmp.name) / "shop.sqlite3"

    def test_new_database_is_empty_and_never_gets_demo_data_later(self):
        from phx.data.database import Database
        from phx.services.bootstrap import bootstrap
        from phx.services.container import Services
        db = Database(self.path)
        bootstrap(db)
        svc = Services(db)
        self.assertEqual((svc.inventory.products(), svc.customers.list(), svc.billing.sales(), svc.loyalty.offers()),
                         ([], [], [], []))
        self.assertEqual(svc.settings.store()["gstin"], "")
        svc.auth.login("admin", "admin123")
        self.assertTrue(svc.session.user["mustChangePassword"])
        svc.auth.logout()
        svc.auth.login("cashier", "cashier123")
        bootstrap(db, SAMPLE)  # e.g. PHOEBIX_DEMO_DATA turned on later: must not touch a shop's database
        self.assertEqual(svc.inventory.products(), [])
        self.assertEqual(svc.reports.dashboard()["todayTotal"], 0)
        self.assertEqual(svc.reports.reports()["invoices"], 0)

    def test_first_bill_in_an_empty_shop(self):
        from phx.services.container import Services
        svc = Services(self.path)  # no sample path: same as a customer's first start
        from phx.services.bootstrap import bootstrap
        bootstrap(svc.db)
        svc.auth.login("admin", "admin123")
        product = svc.inventory.add_product({"name": "First Tabs", "price": 20, "mrp": 25, "gst": 12,
                                             "unitsPerPack": 10, "stock": 5, "batch": "F1", "expiry": FUTURE})
        sale = svc.billing.checkout({"lines": [{"productId": product["id"], "batchId": product["batches"][0]["id"],
                                                "qty": 1}]}, "Cash")
        self.assertEqual(sale["id"], "INV-1049")
        self.assertEqual(svc.reports.reports()["invoices"], 1)

    def test_main_uses_demo_data_only_when_asked(self):
        import importlib
        import os
        from unittest import mock
        main = importlib.import_module("main")
        with mock.patch.dict(os.environ, {"PHOEBIX_DEMO_DATA": ""}):
            self.assertIsNone(main.demo_data_path())
        with mock.patch.dict(os.environ, {"PHOEBIX_DEMO_DATA": "1"}):
            self.assertEqual(main.demo_data_path().name, "sample_state.json")


class MigrationTests(unittest.TestCase):
    def test_existing_database_gets_new_columns_and_keeps_data(self):
        from phx.data.database import Database
        from phx.services.container import Services
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "shop.sqlite3"
            with closing(sqlite3.connect(path)) as conn:  # the shape of the previous release
                conn.executescript("""
                CREATE TABLE products (id TEXT PRIMARY KEY, name TEXT NOT NULL, brand TEXT NOT NULL DEFAULT '',
                  category TEXT NOT NULL DEFAULT 'Others', hsn TEXT NOT NULL DEFAULT '', reorder INTEGER NOT NULL DEFAULT 0,
                  price REAL NOT NULL, mrp REAL NOT NULL, gst INTEGER NOT NULL DEFAULT 0, emoji TEXT NOT NULL DEFAULT '',
                  tone TEXT NOT NULL DEFAULT '', units_per_pack INTEGER NOT NULL DEFAULT 1, allow_loose INTEGER NOT NULL
                  DEFAULT 0, barcode TEXT NOT NULL DEFAULT '');
                CREATE TABLE batches (id TEXT PRIMARY KEY, product_id TEXT NOT NULL, batch TEXT NOT NULL,
                  expiry TEXT NOT NULL, stock INTEGER NOT NULL);
                CREATE TABLE sales (id TEXT PRIMARY KEY, seq INTEGER NOT NULL, customer_id TEXT, customer_name TEXT NOT NULL,
                  date TEXT NOT NULL, total REAL NOT NULL, items INTEGER NOT NULL, payment TEXT NOT NULL,
                  status TEXT NOT NULL, earned INTEGER NOT NULL DEFAULT 0, redeemed INTEGER NOT NULL DEFAULT 0,
                  sold_by_id INTEGER, sold_by_username TEXT, sold_by_name TEXT, gateway TEXT, phonepe_order_id TEXT,
                  phonepe_transaction_id TEXT, lines_json TEXT, totals_json TEXT);
                INSERT INTO products (id,name,price,mrp) VALUES ('p1','Old Tabs',10,12);
                INSERT INTO batches VALUES ('p1-batch-1','p1','B1','2099-01-01',30);
                """)
                conn.commit()
            Database(path)
            svc = Services(path)
            product = next(p for p in svc.inventory.products() if p["id"] == "p1")
            self.assertEqual((product["name"], product["stock"], product["composition"], product["maxDiscount"]),
                             ("Old Tabs", 30, "", 100))
            self.assertEqual(product["batches"][0]["purchaseRate"], 0)


if __name__ == "__main__":
    unittest.main()
