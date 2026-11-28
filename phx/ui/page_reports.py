"""Reports: overview, sales (with print / return / repeat / cancel), returns, stock, GST, payments, shifts."""
from tkinter import filedialog, messagebox, ttk

from .dialogs import SaleReturnDialog, open_attachment
from .page_purchases import date_range_bar, export_table
from .theme import DataTable, card, inr, inr0
from .widgets import Page, guarded


class ReportsPage(Page):
    title = "Reports"
    subtitle = "Sales, returns, stock, GST, payments and shifts · Ctrl+F1 sales report"

    def build(self):
        self.header([("Export sales CSV", self.export, False)])
        self.notebook = ttk.Notebook(self)
        self.notebook.pack(fill="both", expand=True)
        self.tabs = {}
        for key, text, cls in (("overview", "Overview", OverviewTab), ("sales", "Sales bills", SalesTab),
                               ("returns", "Returns", ReturnsReportTab), ("stock", "Stock", StockTab),
                               ("gst", "GST", GstTab), ("payments", "Payments & dues", PaymentsTab),
                               ("shifts", "Shifts", ShiftsTab)):
            self.tabs[key] = cls(self.notebook, self)
            self.notebook.add(self.tabs[key], text=f"  {text}  ")
        self.notebook.bind("<<NotebookTabChanged>>", lambda _e: self.current_tab().reload())

    def current_tab(self):
        return self.notebook.nametowidget(self.notebook.select())

    def refresh(self):
        self.current_tab().reload()

    def show_tab(self, key):
        self.notebook.select(self.tabs[key])
        self.tabs[key].reload()

    def export(self):
        path = filedialog.asksaveasfilename(parent=self, defaultextension=".csv", initialfile="phoebix-sales.csv",
                                            filetypes=[("CSV", "*.csv")])
        if path:
            self.svc.reports.export_sales(path)
            self.app.toast(f"Saved {path}")


class Tab(ttk.Frame):
    def __init__(self, parent, page):
        super().__init__(parent, padding=(0, 12, 0, 0))
        self.page, self.svc, self.app = page, page.svc, page.app
        self.build()

    def tiles(self, captions):
        row = ttk.Frame(self)
        row.pack(fill="x", pady=(0, 10))
        labels = {}
        for index, (key, caption) in enumerate(captions):
            tile = card(row)
            tile.grid(row=0, column=index, sticky="nsew", padx=(0 if index == 0 else 12, 0))
            row.columnconfigure(index, weight=1, uniform="t")
            ttk.Label(tile, text=caption, style="CardMuted.TLabel").pack(anchor="w")
            labels[key] = ttk.Label(tile, text="—", style="Stat.TLabel")
            labels[key].pack(anchor="w")
        return labels


class OverviewTab(Tab):
    def build(self):
        self.labels = self.tiles([("revenue", "Net sales (after returns)"), ("invoices", "Invoices"),
                                  ("average", "Average basket"), ("stock", "Inventory value (sale price)")])
        self.labels2 = self.tiles([("profit", "Gross profit (known cost)"), ("margin", "Margin"),
                                   ("receivable", "Customers owe you"), ("payable", "You owe distributors")])
        lower = ttk.Frame(self)
        lower.pack(fill="both", expand=True)
        for column in (0, 1):
            lower.columnconfigure(column, weight=1, uniform="z")
        lower.rowconfigure(0, weight=1)
        left = card(lower)
        left.grid(row=0, column=0, sticky="nsew", padx=(0, 12))
        ttk.Label(left, text="Payment mix", style="CardH2.TLabel").pack(anchor="w")
        self.mix = DataTable(left, [("method", "Method", 120, "w"), ("amount", "Amount", 120, "e"),
                                    ("share", "Share", 80, "e")], height=5)
        self.mix.pack(fill="x", pady=(8, 0))
        right = card(lower)
        right.grid(row=0, column=1, sticky="nsew")
        ttk.Label(right, text="Inventory value by category", style="CardH2.TLabel").pack(anchor="w")
        self.categories = DataTable(right, [("category", "Category", 160, "w"), ("value", "Value", 120, "e")], height=5)
        self.categories.pack(fill="both", expand=True, pady=(8, 0))
        self.note = ttk.Label(self, text="", style="Muted.TLabel")
        self.note.pack(anchor="w", pady=(6, 0))

    def reload(self):
        data = self.svc.reports.reports()
        profit = self.svc.reports.profit_report()
        dues = self.svc.reports.payments_report()
        self.labels["revenue"].configure(text=inr0(data["revenue"]))
        self.labels["invoices"].configure(text=str(data["invoices"]))
        self.labels["average"].configure(text=inr0(data["average"]))
        self.labels["stock"].configure(text=inr0(data["inventoryValue"]))
        self.labels2["profit"].configure(text=inr0(profit["profit"]))
        self.labels2["margin"].configure(text=f"{profit['margin']}%")
        self.labels2["receivable"].configure(text=inr0(dues["receivable"]))
        self.labels2["payable"].configure(text=inr0(dues["payable"]))
        total = sum(data["paymentMix"].values()) or 1
        self.mix.set_rows([(m, (m, inr(v), f"{100 * v / total:.0f}%"), None) for m, v in data["paymentMix"].items()])
        self.categories.set_rows([(c, (c, inr0(v)), None) for c, v in sorted(data["byCategory"].items())])
        self.note.configure(text=(f"Profit counts only items whose batch has a purchase rate (entered through Purchases); "
                                  f"{inr0(profit['unknownCostSales'])} of sales had no known cost.")
                            if profit["unknownCostSales"] else "")


class SalesTab(Tab):
    def build(self):
        self.start, self.end, bar = date_range_bar(self, self.reload)
        self.summary = ttk.Label(bar, text="", style="Muted.TLabel")
        self.summary.pack(side="right")
        self.table = DataTable(self, [("id", "Invoice", 85, "w"), ("date", "Date", 90, "w"),
                                      ("customer", "Customer", 160, "w"), ("doctor", "Doctor", 120, "w"),
                                      ("items", "Items", 50, "e"), ("pay", "Pay", 60, "w"), ("status", "Status", 80, "w"),
                                      ("total", "Total", 90, "e"), ("returned", "Returned", 80, "e"),
                                      ("rx", "Rx", 30, "center"), ("by", "Sold by", 80, "w")], height=16,
                               on_double=lambda sale_id: sale_id and self.app.open_invoice(sale_id))
        self.table.pack(fill="both", expand=True)
        buttons = ttk.Frame(self)
        buttons.pack(fill="x", pady=(8, 0))
        for text, command in (("Open / print", self.open), ("Return items", self.return_items),
                              ("Repeat bill", self.repeat), ("Prescription", self.prescription),
                              ("Cancel bill (admin)", self.cancel)):
            ttk.Button(buttons, text=text, command=command).pack(side="left", padx=(0, 6))
        ttk.Label(buttons, text="To edit a bill: cancel it, then Repeat bill and change it.",
                  style="Muted.TLabel").pack(side="left", padx=8)
        ttk.Button(buttons, text="Export CSV", command=lambda: export_table(self, self.table, "phoebix-sales-report.csv")).pack(
            side="right")

    def reload(self):
        data = self.svc.reports.sales_report(self.start.get() or None, self.end.get() or None)
        self.table.set_rows([(s["id"], (s["id"], s["date"], s["customerName"], s.get("doctorName") or "—", s["items"],
                                        s["payment"], s["status"], inr(s["total"]),
                                        inr(s["returned"]) if s["returned"] else "", "📎" if s["hasPrescription"] else "",
                                        (s["soldBy"] or {}).get("username", "—")),
                              "muted" if s["status"] == "Cancelled" else "warn" if s["status"] == "Credit" else None)
                             for s in data["rows"]])
        self.summary.configure(text=f"{data['count']} bills · {inr(data['total'])} · returned {inr(data['returned'])}")

    def selected(self):
        sale_id = self.table.selected()
        if not sale_id:
            self.app.toast("Select a bill first.")
        return sale_id

    def open(self):
        sale_id = self.selected()
        if sale_id:
            self.app.open_invoice(sale_id)

    def return_items(self):
        sale_id = self.selected()
        if sale_id:
            try:
                SaleReturnDialog(self, self.app, sale_id, on_done=lambda _r: self.reload())
            except Exception as error:  # noqa: BLE001 - e.g. a sample bill without lines
                messagebox.showerror("Phoebix", str(error), parent=self.winfo_toplevel())

    def repeat(self):
        sale_id = self.selected()
        if sale_id:
            ok, repeat = guarded(self, lambda: self.svc.billing.repeat_request(sale_id))
            if ok:
                self.app.repeat_bill(repeat)

    def prescription(self):
        sale_id = self.selected()
        if not sale_id:
            return
        attachments = self.svc.billing.sale(sale_id)["attachments"]
        if not attachments:
            self.app.toast("No prescription was attached to this bill.")
            return
        for a in attachments:
            open_attachment(self, self.svc, a["id"])

    def cancel(self):
        sale_id = self.selected()
        if not sale_id:
            return
        if not self.svc.session.is_admin:
            self.app.toast("Only an administrator can cancel a bill.")
            return
        if not messagebox.askyesno("Cancel bill", f"Cancel {sale_id}? The stock goes back to inventory and the "
                                                  "customer's points are reversed.", parent=self.winfo_toplevel()):
            return
        ok, result = guarded(self, lambda: self.svc.billing.cancel(sale_id))
        if ok:
            if result["note"]:
                messagebox.showinfo("Phoebix", f"{sale_id} cancelled.\n\n{result['note']}", parent=self.winfo_toplevel())
            self.reload()


class ReturnsReportTab(Tab):
    def build(self):
        self.start, self.end, bar = date_range_bar(self, self.reload)
        self.summary = ttk.Label(bar, text="", style="Muted.TLabel")
        self.summary.pack(side="right")
        self.table = DataTable(self, [("date", "Date", 90, "w"), ("kind", "Type", 150, "w"), ("id", "No.", 70, "w"),
                                      ("party", "Customer / distributor", 200, "w"), ("ref", "Bill", 85, "w"),
                                      ("detail", "Refund / reason", 120, "w"), ("total", "Value", 100, "e"),
                                      ("by", "By", 80, "w")], height=18)
        self.table.pack(fill="both", expand=True)
        ttk.Button(self, text="Export CSV", command=lambda: export_table(self, self.table, "phoebix-returns.csv")).pack(
            anchor="e", pady=(8, 0))

    def reload(self):
        data = self.svc.reports.returns_report(self.start.get() or None, self.end.get() or None)
        self.table.set_rows([(f"{r['kind']}|{r['id']}", (r["date"], r["kind"], r["id"], r["party"], r["reference"] or "—",
                                                        r["detail"], inr(r["total"]), r["by"]), None) for r in data["rows"]])
        self.summary.configure(text=f"From customers {inr(data['toCustomers'])} · to distributors {inr(data['toDistributors'])}")


class StockTab(Tab):
    def build(self):
        self.labels = self.tiles([("cost", "Stock at cost"), ("sale", "At selling price"), ("mrp", "At MRP")])
        self.table = DataTable(self, [("name", "Product", 200, "w"), ("maker", "Manufacturer", 130, "w"),
                                      ("category", "Category", 90, "w"), ("stock", "Stock", 120, "e"),
                                      ("cost", "Value at cost", 100, "e"), ("sale", "At price", 100, "e"),
                                      ("mrp", "At MRP", 100, "e"), ("status", "Status", 90, "w")], height=16)
        self.table.pack(fill="both", expand=True)
        ttk.Button(self, text="Export CSV", command=lambda: export_table(self, self.table, "phoebix-stock.csv")).pack(
            anchor="e", pady=(8, 0))

    def reload(self):
        data = self.svc.reports.stock_report()
        for key in ("cost", "sale", "mrp"):
            self.labels[key].configure(text=inr0(data["totals"][key]))
        self.table.set_rows([(r["id"], (r["name"], r["manufacturer"] or "—", r["category"], r["stockText"],
                                        inr(r["cost"]) + (" *" if r["unknownCost"] else ""), inr(r["sale"]), inr(r["mrp"]),
                                        r["status"]), "warn" if r["status"] in ("Low", "Out of stock") else None)
                             for r in data["rows"]])


class GstTab(Tab):
    def build(self):
        self.start, self.end, _bar = date_range_bar(self, self.reload)
        self.labels = self.tiles([("out", "GST on sales (output)"), ("in", "GST on purchases (input)"),
                                  ("net", "Net GST payable")])
        self.table = DataTable(self, [("rate", "GST rate", 80, "w"), ("outTaxable", "Sales taxable", 120, "e"),
                                      ("outTax", "Output GST", 110, "e"), ("inTaxable", "Purchases taxable", 130, "e"),
                                      ("inTax", "Input GST", 110, "e"), ("net", "Net", 110, "e")], height=8)
        self.table.pack(fill="x")
        ttk.Label(self, text="Sales are net of customer returns; purchases net of returns to distributors. Use this as a "
                             "summary for your GST return — your accountant files GSTR-1 / GSTR-3B.",
                  style="Muted.TLabel", wraplength=900).pack(anchor="w", pady=(8, 0))
        ttk.Button(self, text="Export CSV", command=lambda: export_table(self, self.table, "phoebix-gst.csv")).pack(
            anchor="e", pady=(8, 0))

    def reload(self):
        data = self.svc.reports.gst_report(self.start.get() or None, self.end.get() or None)
        self.labels["out"].configure(text=inr0(data["outputTax"]))
        self.labels["in"].configure(text=inr0(data["inputTax"]))
        self.labels["net"].configure(text=inr0(data["net"]))
        self.table.set_rows([(r["rate"], (f"{r['rate']}%", inr(r["outTaxable"]), inr(r["outTax"]), inr(r["inTaxable"]),
                                          inr(r["inTax"]), inr(r["outTax"] - r["inTax"])), None) for r in data["rows"]])


class PaymentsTab(Tab):
    def build(self):
        self.start, self.end, _bar = date_range_bar(self, self.reload)
        self.labels = self.tiles([("received", "Received from customers"), ("paid", "Paid to distributors"),
                                  ("receivable", "Customers owe you"), ("payable", "You owe distributors")])
        lower = ttk.Frame(self)
        lower.pack(fill="both", expand=True)
        lower.columnconfigure(0, weight=1, uniform="p")
        lower.columnconfigure(1, weight=2, uniform="p")
        lower.rowconfigure(0, weight=1)
        left = card(lower)
        left.grid(row=0, column=0, sticky="nsew", padx=(0, 12))
        ttk.Label(left, text="Sales by payment mode", style="CardH2.TLabel").pack(anchor="w")
        self.mix = DataTable(left, [("mode", "Mode", 100, "w"), ("amount", "Amount", 110, "e")], height=6)
        self.mix.pack(fill="both", expand=True, pady=(8, 0))
        right = card(lower)
        right.grid(row=0, column=1, sticky="nsew")
        ttk.Label(right, text="Money received and paid", style="CardH2.TLabel").pack(anchor="w")
        self.table = DataTable(right, [("date", "Date", 90, "w"), ("type", "Type", 110, "w"), ("party", "From / to", 180, "w"),
                                       ("amount", "Amount", 100, "e"), ("mode", "Mode", 90, "w"), ("by", "By", 80, "w")],
                               height=10)
        self.table.pack(fill="both", expand=True, pady=(8, 0))

    def reload(self):
        data = self.svc.reports.payments_report(self.start.get() or None, self.end.get() or None)
        for key in ("received", "paid", "receivable", "payable"):
            self.labels[key].configure(text=inr0(data[key]))
        self.mix.set_rows([(m, (m, inr(v)), None) for m, v in sorted(data["salesMix"].items())])
        self.table.set_rows([(str(p["id"]), (p["date"], "Received" if p["partyType"] == "customer" else "Paid out",
                                             p["partyName"], inr(p["amount"]), p["mode"], p["createdBy"]), None)
                             for p in data["rows"]])


class ShiftsTab(Tab):
    def build(self):
        ttk.Label(self, text="Each pharmacist opens a shift with the cash in the drawer and closes it with a count "
                             "(sidebar → Start shift). Administrators see every shift.", style="Muted.TLabel").pack(
            anchor="w", pady=(0, 8))
        self.table = DataTable(self, [("who", "Pharmacist", 130, "w"), ("open", "Opened", 140, "w"),
                                      ("close", "Closed", 140, "w"), ("bills", "Bills", 50, "e"),
                                      ("sales", "Sales", 100, "e"), ("cash", "Cash sales", 100, "e"),
                                      ("expected", "Expected cash", 110, "e"), ("counted", "Counted", 100, "e"),
                                      ("diff", "Difference", 90, "e")], height=16)
        self.table.pack(fill="both", expand=True)
        ttk.Button(self, text="Export CSV", command=lambda: export_table(self, self.table, "phoebix-shifts.csv")).pack(
            anchor="e", pady=(8, 0))

    def reload(self):
        rows = []
        for f in self.svc.shifts.history():
            s = f["shift"]
            diff = f["difference"]
            rows.append((str(s["id"]), (s["name"], s["openedAt"].replace("T", " "),
                                        (s["closedAt"] or "open").replace("T", " "), f["bills"], inr(f["sales"]),
                                        inr(f["byMode"].get("Cash", 0)), inr(f["expectedCash"]),
                                        inr(s["closingCash"]) if s["closingCash"] is not None else "—",
                                        inr(diff) if diff is not None else "—"),
                         "warn" if diff is not None and abs(diff) >= 1 else None))
        self.table.set_rows(rows)
