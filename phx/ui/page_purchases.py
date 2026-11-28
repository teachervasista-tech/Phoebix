"""Purchases: enter (or import) distributor bills, list them, return stock, and manage distributors."""
import tkinter as tk
from datetime import date, timedelta
from tkinter import filedialog, messagebox, ttk

from ..services import lookups
from ..services.core import ServiceError
from . import theme
from .labels import print_labels
from .theme import DataTable, card, inr
from .widgets import DatePickerEntry, FormDialog, Modal, Page, ask_amount, guarded

NEW_LINE = {"productId": None, "name": "", "batch": "", "expiry": "", "qty": "", "free": "0", "rate": "", "mrp": "",
            "price": "", "disc": "0", "gst": ""}
LINE_FIELDS = (("batch", "Batch *", 10), ("expiry", "Expiry *", 0), ("qty", "Qty (packs) *", 6), ("free", "Free", 5),
               ("rate", "Rate/pack *", 8), ("disc", "Disc %", 5), ("gst", "GST %", 5), ("mrp", "MRP", 8),
               ("price", "Sale price", 8))


def open_distributor_form(parent, on_save, admin):
    fields = [("name", "Distributor name *", "text", None, ""), ("phone", "Phone", "text", None, ""),
              ("email", "Email", "text", None, ""), ("gstin", "GSTIN", "text", None, ""),
              ("drugLicense", "Drug licence no.", "text", None, ""), ("address", "Address", "text", None, ""),
              ("state", "State", "text", None, "")]
    if admin:
        fields.append(("openingBalance", "Opening balance owed (₹)", "text", None, "0"))
    return FormDialog(parent, "Add distributor", fields, on_save, "Save distributor")


class PurchasesPage(Page):
    title = "Purchases"
    subtitle = "Distributor bills, returns and dues · F2 new bill · Ctrl+F2 bill list"

    def build(self):
        self.products, self.distributors = [], []
        self.header([("+ Distributor", self.add_distributor, False)])
        self.notebook = ttk.Notebook(self)
        self.notebook.pack(fill="both", expand=True)
        self.entry_tab = PurchaseEntry(self.notebook, self)
        self.list_tab = PurchaseList(self.notebook, self)
        self.return_tab = ReturnsTab(self.notebook, self)
        self.dist_tab = DistributorsTab(self.notebook, self)
        for tab, text in ((self.entry_tab, "New purchase bill"), (self.list_tab, "Purchase bills"),
                          (self.return_tab, "Returns to distributor"), (self.dist_tab, "Distributors & dues")):
            self.notebook.add(tab, text=f"  {text}  ")
        self.notebook.bind("<<NotebookTabChanged>>", lambda _e: self.refresh_tab())

    def refresh(self):
        self.products = self.svc.inventory.products()
        self.distributors = self.svc.purchases.distributors()
        for tab in (self.entry_tab, self.list_tab, self.return_tab, self.dist_tab):
            tab.reload()

    def refresh_tab(self):
        current = self.notebook.nametowidget(self.notebook.select())
        current.reload()

    def show_tab(self, name):
        tab = {"entry": self.entry_tab, "list": self.list_tab, "returns": self.return_tab,
               "distributors": self.dist_tab}[name]
        self.notebook.select(tab)
        return tab

    def shortcut(self, name):
        if name == "save" and self.notebook.select() == str(self.entry_tab):
            self.entry_tab.save()
            return True
        if name == "import":
            self.show_tab("entry").import_file()
            return True
        if name == "add_line" and self.notebook.select() == str(self.entry_tab):
            self.entry_tab.add_line()
            return True
        return False

    def add_distributor(self, then=None):
        def save(values):
            created = self.svc.purchases.add_distributor(values)
            self.app.toast(f"{created['name']} added.")
            self.refresh()
            if then:
                then(created)
        open_distributor_form(self, save, self.svc.session.is_admin)

    def distributor_names(self):
        return [d["name"] for d in self.distributors]

    def distributor_by_name(self, name):
        return next((d for d in self.distributors if d["name"] == name), None)

    def product_label(self, p):
        return f"{p['name']}" + (f" · {p['brand']}" if p["brand"] else "")

    def print_purchase_labels(self, purchase_id):
        ok, labels = guarded(self, lambda: self.svc.purchases.labels_for_purchase(purchase_id))
        if ok and labels:
            print_labels(self.svc.settings.store()["name"], labels)
            self.app.toast(f"{sum(l['copies'] for l in labels)} labels sent to the browser for printing.")


class PurchaseEntry(ttk.Frame):
    """Type a bill line by line, or import the distributor's CSV and fix what did not match."""

    def __init__(self, parent, page):
        super().__init__(parent, padding=(0, 12, 0, 0))
        self.page, self.svc = page, page.svc
        self.lines, self.editing = [], None
        head = card(self, padding=(14, 10))
        head.pack(fill="x")
        self.distributor, self.invoice_no = tk.StringVar(), tk.StringVar()
        self.date, self.payment = tk.StringVar(value=lookups.today()), tk.StringVar(value="Credit")
        ttk.Label(head, text="Distributor *", style="Card.TLabel").grid(row=0, column=0, sticky="w")
        self.distributor_box = ttk.Combobox(head, textvariable=self.distributor, state="readonly", width=30)
        self.distributor_box.grid(row=0, column=1, sticky="w", padx=(6, 4))
        self.distributor_box.bind("<<ComboboxSelected>>", lambda _e: self.distributor_changed())
        ttk.Button(head, text="+", width=3, command=lambda: page.add_distributor(self.picked_new_distributor)).grid(
            row=0, column=2, padx=(0, 14))
        ttk.Label(head, text="Invoice no. *", style="Card.TLabel").grid(row=0, column=3, sticky="w")
        ttk.Entry(head, textvariable=self.invoice_no, width=16).grid(row=0, column=4, sticky="w", padx=(6, 14))
        ttk.Label(head, text="Bill date", style="Card.TLabel").grid(row=0, column=5, sticky="w")
        DatePickerEntry(head, textvariable=self.date, width=11, style="CardFlat.TFrame").grid(row=0, column=6, padx=(6, 14))
        ttk.Label(head, text="Payment", style="Card.TLabel").grid(row=0, column=7, sticky="w")
        ttk.Combobox(head, textvariable=self.payment, values=list(lookups.PURCHASE_PAYMENTS), state="readonly",
                     width=8).grid(row=0, column=8, padx=(6, 0))
        self.distributor_info = ttk.Label(head, text="Choose a distributor to see past purchases and dues.",
                                          style="CardMuted.TLabel")
        self.distributor_info.grid(row=1, column=0, columnspan=9, sticky="w", pady=(6, 0))

        # The line form wraps onto two rows so it fits a 1366-pixel screen.
        line = card(self, padding=(14, 10))
        line.pack(fill="x", pady=(10, 0))
        ttk.Label(line, text="Product *", style="Card.TLabel").grid(row=0, column=0, sticky="w")
        self.product = tk.StringVar()
        self.product_box = ttk.Combobox(line, textvariable=self.product, width=36, postcommand=self.filter_products)
        self.product_box.grid(row=1, column=0, sticky="w", padx=(0, 10))
        self.product_box.bind("<<ComboboxSelected>>", lambda _e: self.product_chosen())
        self.vars = {}
        first_row = 5  # batch, expiry, qty, free, rate on the first row; the rest below
        for index, (key, label, width) in enumerate(LINE_FIELDS):
            row, col = (0, index + 1) if index < first_row else (2, index - first_row + 1)
            ttk.Label(line, text=label, style="Card.TLabel").grid(row=row, column=col, sticky="w", pady=(4 if row else 0, 0))
            var = tk.StringVar()
            self.vars[key] = var
            if key == "expiry":
                widget = DatePickerEntry(line, textvariable=var, width=10, min_date=date.today(), style="CardFlat.TFrame")
            else:
                widget = ttk.Entry(line, textvariable=var, width=max(width, 9))
            widget.grid(row=row + 1, column=col, sticky="w", padx=(0, 8))
        self.line_button = ttk.Button(line, text="Add line (Ctrl+Enter)", style="Primary.TButton", command=self.add_line)
        self.line_button.grid(row=3, column=first_row, sticky="e")
        self.line_note = ttk.Label(line, text="Rate is per pack before GST.\nDouble-click a line below to change it.",
                                   style="CardMuted.TLabel", justify="left")
        self.line_note.grid(row=2, column=0, rowspan=2, sticky="w")
        self.line_error = ttk.Label(line, text="", style="Bad.TLabel")
        self.line_error.grid(row=4, column=0, columnspan=first_row + 1, sticky="w")

        tools = ttk.Frame(self)
        tools.pack(fill="x", pady=(10, 4))
        ttk.Button(tools, text="Import distributor bill (CSV)…  Ctrl+O", command=self.import_file).pack(side="left")
        ttk.Button(tools, text="Remove line", command=self.remove_line).pack(side="left", padx=6)
        ttk.Button(tools, text="Clear all", command=self.clear).pack(side="left")
        self.table = DataTable(self, [("name", "Product", 190, "w"), ("batch", "Batch", 75, "w"),
                                      ("expiry", "Expiry", 85, "w"), ("qty", "Qty", 45, "e"), ("free", "Free", 45, "e"),
                                      ("rate", "Rate", 65, "e"), ("disc", "Disc", 45, "e"), ("gst", "GST", 45, "e"),
                                      ("mrp", "MRP", 65, "e"), ("amount", "Amount", 85, "e"),
                                      ("note", "Check", 200, "w")], height=7, on_double=self.edit_line)
        self.table.pack(fill="both", expand=True)

        bottom = card(self, padding=(14, 10))
        bottom.pack(fill="x", pady=(10, 0), side="bottom", before=tools)  # keeps its room when the window is short
        self.cash_discount, self.extra_discount, self.credit_note = (tk.StringVar(value="0") for _ in range(3))
        for col, (label, var) in enumerate((("Cash discount %", self.cash_discount),
                                            ("Extra discount ₹", self.extra_discount),
                                            ("Credit note ₹", self.credit_note))):
            ttk.Label(bottom, text=label, style="Card.TLabel").grid(row=0, column=col * 2, sticky="w")
            ttk.Entry(bottom, textvariable=var, width=9).grid(row=0, column=col * 2 + 1, sticky="w", padx=(6, 16))
            var.trace_add("write", lambda *_: self.update_totals())
        self.credit_hint = ttk.Label(bottom, text="", style="CardMuted.TLabel")
        self.credit_hint.grid(row=0, column=6, sticky="w")
        bottom.columnconfigure(6, weight=1)
        ttk.Button(bottom, text="Save purchase (Ctrl+S)", style="Primary.TButton", command=self.save).grid(
            row=0, column=7, sticky="e")
        self.totals = ttk.Label(bottom, text="", style="Card.TLabel", justify="left")
        self.totals.grid(row=1, column=0, columnspan=8, sticky="w", pady=(8, 0))

    # ---- data -------------------------------------------------------------
    def reload(self):
        names = self.page.distributor_names()
        self.distributor_box.configure(values=names)
        if self.distributor.get() not in names:
            self.distributor.set("")
        self.distributor_changed()
        self.filter_products()
        self.draw()

    def picked_new_distributor(self, created):
        self.distributor.set(created["name"])
        self.distributor_changed()

    def distributor_changed(self):
        d = self.page.distributor_by_name(self.distributor.get())
        self.available_credit = 0
        if not d:
            self.distributor_info.configure(text="Choose a distributor to see past purchases and dues.")
            self.credit_hint.configure(text="")
            return
        s = self.svc.purchases.distributor_summary(d["id"])
        self.available_credit = s["creditNotes"]
        self.distributor_info.configure(
            text=f"{s['purchases']} earlier bills ({inr(s['purchased'])}) · last {s['lastPurchase'] or '—'} · "
                 f"outstanding {inr(s['balance'])} · credit notes {inr(s['creditNotes'])}" +
                 (f" · GSTIN {d['gstin']}" if d["gstin"] else ""))
        self.credit_hint.configure(text=f"available {inr(s['creditNotes'])}")
        self.update_totals()

    def filter_products(self):
        text = self.product.get().strip().lower()
        labels = [self.page.product_label(p) for p in self.page.products
                  if not text or all(w in f"{p['name']} {p['brand']} {p['barcode']}".lower() for w in text.split())]
        self.product_box.configure(values=labels[:200])

    def chosen_product(self):
        label = self.product.get()
        return next((p for p in self.page.products if self.page.product_label(p) == label), None)

    def product_chosen(self):
        p = self.chosen_product()
        if not p:
            return
        last_rate = next((b["purchaseRate"] for b in reversed(p["batches"]) if b["purchaseRate"]), "")
        for key, value in (("mrp", f"{p['mrp']:g}"), ("price", f"{p['price']:g}"), ("gst", str(p["gst"]))):
            self.vars[key].set(value)
        if not self.vars["rate"].get() and last_rate:
            self.vars["rate"].set(f"{last_rate:g}")

    # ---- lines --------------------------------------------------------------
    def form_line(self):
        p = self.chosen_product()
        line = {key: var.get().strip() for key, var in self.vars.items()}
        line.update(productId=p["id"] if p else None, name=p["name"] if p else self.product.get().strip())
        return line

    def add_line(self):
        line = self.form_line()
        if not line["productId"]:
            self.line_error.configure(text="Choose the product from the list (add new products in Inventory first).")
            return
        try:
            self.svc.purchases.preview({"lines": [line]})
        except ServiceError as error:
            self.line_error.configure(text=str(error))
            return
        self.line_error.configure(text="")
        if self.editing is not None:
            self.lines[self.editing] = line
            self.editing = None
            self.line_button.configure(text="Add line (Ctrl+Enter)")
        else:
            self.lines.append(line)
        self.product.set("")
        for key, var in self.vars.items():
            var.set("0" if key in ("free", "disc") else "")
        self.product_box.focus_set()
        self.draw()

    def edit_line(self, iid):
        if iid is None:
            return
        index = int(iid)
        line = self.lines[index]
        product = next((p for p in self.page.products if p["id"] == line.get("productId")), None)
        self.product.set(self.page.product_label(product) if product else line.get("name", ""))
        for key, var in self.vars.items():
            var.set(str(line.get(key, "") or ""))
        self.editing = index
        self.line_button.configure(text="Update line")
        if not product:
            self.line_error.configure(text=f"'{line.get('name')}' is not one of the shop's products: pick the matching "
                                           "product above (or add it in Inventory), then Update line.")
        self.product_box.focus_set()

    def remove_line(self):
        selected = self.table.selected()
        if selected is None:
            self.page.app.toast("Select a line first.")
            return
        del self.lines[int(selected)]
        self.editing = None
        self.line_button.configure(text="Add line (Ctrl+Enter)")
        self.draw()

    def clear(self):
        if self.lines and not messagebox.askyesno("Clear purchase", "Remove all lines?", parent=self.winfo_toplevel()):
            return
        self.lines.clear()
        self.invoice_no.set("")
        for var in (self.cash_discount, self.extra_discount, self.credit_note):
            var.set("0")
        self.draw()

    def line_problem(self, line):
        if not line.get("productId"):
            return f"⚠ not matched: {line.get('name')}"
        if line.get("expiryError"):
            return "⚠ " + line["expiryError"]
        try:
            self.svc.purchases.preview({"lines": [line]})
        except ServiceError as error:
            return "⚠ " + str(error)
        return ""

    def draw(self):
        rows = []
        for i, line in enumerate(self.lines):
            problem = self.line_problem(line)
            try:
                amount = float(line["qty"] or 0) * float(line["rate"] or 0) * (1 - float(line["disc"] or 0) / 100) * (
                    1 + float(line["gst"] or 0) / 100)
            except ValueError:
                amount = 0
            rows.append((str(i), (line.get("matched") or line["name"], line["batch"], line["expiry"], line["qty"],
                                  line["free"], line["rate"], line["disc"], line["gst"], line["mrp"], inr(amount),
                                  problem or "OK"), "warn" if problem else None))
        self.table.set_rows(rows)
        self.update_totals()

    def request(self):
        d = self.page.distributor_by_name(self.distributor.get())
        return {"distributorId": d["id"] if d else None, "invoiceNo": self.invoice_no.get(), "date": self.date.get(),
                "payment": self.payment.get(), "cashDiscountPct": self.cash_discount.get(),
                "extraDiscount": self.extra_discount.get(), "creditNote": self.credit_note.get(),
                "lines": self.lines}

    def update_totals(self):
        if not hasattr(self, "totals"):
            return
        valid = [l for l in self.lines if not self.line_problem(l)]
        try:
            t = self.svc.purchases.preview({**self.request(), "lines": valid})
        except ServiceError as error:
            self.totals.configure(text=str(error))
            return
        bad = len(self.lines) - len(valid)
        self.totals.configure(text=(f"{len(valid)} lines" + (f" (+{bad} to fix)" if bad else "") +
                                    f"   Gross {inr(t['gross'])}   Discounts −{inr(t['lineDiscount'] + t['cashDiscount'])}"
                                    f"   Taxable {inr(t['taxable'])}   GST {inr(t['tax'])}\n"
                                    f"Extra −{inr(t['extraDiscount'])}   Credit note −{inr(t['creditNote'])}   "
                                    f"BILL TOTAL {inr(t['total'])}"))

    def save(self):
        problems = [self.line_problem(l) for l in self.lines]
        if any(problems):
            messagebox.showerror("Phoebix", "Fix the lines marked ⚠ first (double-click a line to change it).",
                                 parent=self.winfo_toplevel())
            return
        ok, purchase = guarded(self, lambda: self.svc.purchases.save(self.request()))
        if not ok:
            return
        self.lines.clear()
        self.invoice_no.set("")
        for var in (self.cash_discount, self.extra_discount, self.credit_note):
            var.set("0")
        self.page.refresh()
        self.page.app.toast(f"{purchase['id']} saved · {purchase['invoiceNo']} · {inr(purchase['total'])} · stock updated")
        if messagebox.askyesno("Barcode labels", "Stock updated. Print barcode labels for the packs received?\n\n"
                                                 "Products without a barcode get an in-store code.",
                               parent=self.winfo_toplevel()):
            self.page.print_purchase_labels(purchase["id"])

    # ---- import -------------------------------------------------------------
    def import_file(self):
        path = filedialog.askopenfilename(parent=self, title="Distributor bill (CSV / Excel)",
                                          filetypes=[("Bill files", "*.csv *.tsv *.txt *.xlsx"), ("All files", "*.*")])
        if not path:
            return
        ok, table = guarded(self, lambda: self.svc.purchases.read_bill_file(path))
        if ok:
            ColumnMappingDialog(self, table, self.imported)

    def imported(self, lines):
        for line in lines:
            line.setdefault("price", "")
            for key in NEW_LINE:
                line.setdefault(key, NEW_LINE[key])
                if line[key] is None:
                    line[key] = ""
            line["free"] = line["free"] or "0"
            line["disc"] = line["disc"] or "0"
        self.lines.extend(lines)
        self.draw()
        unmatched = sum(1 for l in lines if not l["productId"])
        self.page.app.toast(f"Imported {len(lines)} lines" + (f" · {unmatched} need a product chosen" if unmatched else ""))


class ColumnMappingDialog(Modal):
    """Which column of the distributor's file holds which detail. Guessed from the headings; change if wrong."""

    NONE = "(not in file)"

    def __init__(self, entry, table, on_done):
        super().__init__(entry, "Map bill columns")
        self.entry, self.table, self.on_done = entry, table, on_done
        headers = [h or f"Column {i + 1}" for i, h in enumerate(table["headers"])]
        guess = lookups.guess_mapping(table["headers"])
        ttk.Label(self, text="Match the bill's columns", style="CardH2.TLabel").grid(row=0, column=0, columnspan=4, sticky="w")
        ttk.Label(self, text=f"{len(table['rows'])} rows found. Phoebix guessed the columns from their headings.",
                  style="CardMuted.TLabel").grid(row=1, column=0, columnspan=4, sticky="w", pady=(2, 8))
        self.choices = {}
        for i, (field, label) in enumerate(lookups.IMPORT_FIELDS):
            row, col = 2 + i % 6, (i // 6) * 2
            ttk.Label(self, text=label, style="Card.TLabel").grid(row=row, column=col, sticky="w", padx=(0 if col == 0 else 20, 8),
                                                                 pady=2)
            var = tk.StringVar(value=headers[guess[field]] if field in guess else self.NONE)
            ttk.Combobox(self, textvariable=var, values=[self.NONE] + headers, state="readonly", width=22).grid(
                row=row, column=col + 1, sticky="w", pady=2)
            self.choices[field] = var
        self.headers = headers
        preview = DataTable(self, [(f"c{i}", h, 90, "w") for i, h in enumerate(headers[:10])], height=4)
        preview.grid(row=9, column=0, columnspan=4, sticky="ew", pady=(10, 0))
        preview.set_rows([(str(i), [str(c) for c in row[:10]], None) for i, row in enumerate(table["rows"][:6])])
        self.error = ttk.Label(self, text="", style="Bad.TLabel")
        self.error.grid(row=10, column=0, columnspan=4, sticky="w")
        buttons = ttk.Frame(self, style="Card.TFrame")
        buttons.grid(row=11, column=0, columnspan=4, sticky="e", pady=(10, 0))
        ttk.Button(buttons, text="Cancel", command=self.destroy).pack(side="right", padx=(8, 0))
        ttk.Button(buttons, text="Import lines", style="Primary.TButton", command=self.submit).pack(side="right")
        self.show()

    def submit(self):
        mapping = {field: self.headers.index(var.get()) for field, var in self.choices.items() if var.get() != self.NONE}
        try:
            lines = self.entry.svc.purchases.import_lines(self.table, mapping)
        except ServiceError as error:
            self.error.configure(text=str(error))
            return
        self.destroy()
        self.on_done(lines)


def date_range_bar(parent, on_change):
    """From / to date fields with quick ranges; returns (from_var, to_var)."""
    bar = ttk.Frame(parent)
    bar.pack(fill="x", pady=(0, 8))
    start, end = tk.StringVar(value=(date.today() - timedelta(days=30)).isoformat()), tk.StringVar(value=lookups.today())
    ttk.Label(bar, text="From").pack(side="left")
    DatePickerEntry(bar, textvariable=start, width=11).pack(side="left", padx=(4, 10))
    ttk.Label(bar, text="To").pack(side="left")
    DatePickerEntry(bar, textvariable=end, width=11).pack(side="left", padx=(4, 10))

    def quick(days):
        start.set((date.today() - timedelta(days=days)).isoformat() if days is not None else "")
        end.set(lookups.today() if days is not None else "")
        on_change()
    for text, days in (("Today", 0), ("7 days", 7), ("30 days", 30), ("This year", 365), ("All", None)):
        ttk.Button(bar, text=text, command=lambda d=days: quick(d)).pack(side="left", padx=(0, 4))
    ttk.Button(bar, text="Apply", style="Primary.TButton", command=on_change).pack(side="left", padx=(6, 0))
    return start, end, bar


class PurchaseList(ttk.Frame):
    def __init__(self, parent, page):
        super().__init__(parent, padding=(0, 12, 0, 0))
        self.page, self.svc = page, page.svc
        self.start, self.end, bar = date_range_bar(self, self.reload)
        self.summary = ttk.Label(bar, text="", style="Muted.TLabel")
        self.summary.pack(side="right")
        self.table = DataTable(self, [("date", "Date", 90, "w"), ("id", "Bill", 80, "w"), ("inv", "Invoice no.", 110, "w"),
                                      ("dist", "Distributor", 200, "w"), ("lines", "Items", 50, "e"),
                                      ("pay", "Payment", 70, "w"), ("status", "Status", 80, "w"),
                                      ("tax", "GST", 80, "e"), ("total", "Total", 100, "e"), ("by", "Entered by", 90, "w")],
                               height=16, on_double=self.view)
        self.table.pack(fill="both", expand=True)
        buttons = ttk.Frame(self)
        buttons.pack(fill="x", pady=(8, 0))
        ttk.Button(buttons, text="View bill", command=lambda: self.view(self.table.selected())).pack(side="left")
        ttk.Button(buttons, text="Print barcode labels", command=self.labels).pack(side="left", padx=6)
        ttk.Button(buttons, text="Cancel bill (admin)", command=self.cancel).pack(side="left")
        ttk.Button(buttons, text="Export CSV", command=self.export).pack(side="right")

    def reload(self):
        data = self.svc.reports.purchases_report(self.start.get() or None, self.end.get() or None)
        self.table.set_rows([(p["id"], (p["date"], p["id"], p["invoiceNo"], p["distributorName"], len(p["lines"]),
                                        p["payment"], p["status"], inr(p["totals"]["tax"]), inr(p["total"]), p["createdBy"]),
                              "muted" if p["status"] == "Cancelled" else None) for p in data["rows"]])
        self.summary.configure(text=f"{data['count']} bills · {inr(data['total'])} · GST {inr(data['tax'])}")

    def view(self, purchase_id):
        if purchase_id:
            PurchaseView(self, self.page, self.svc.purchases.purchase(purchase_id))

    def labels(self):
        selected = self.table.selected()
        if not selected:
            self.page.app.toast("Select a purchase bill first.")
            return
        self.page.print_purchase_labels(selected)

    def cancel(self):
        selected = self.table.selected()
        if not selected:
            self.page.app.toast("Select a purchase bill first.")
            return
        if not messagebox.askyesno("Cancel purchase", f"Cancel {selected}? Its stock is taken back out of inventory.",
                                   parent=self.winfo_toplevel()):
            return
        ok, _ = guarded(self, lambda: self.svc.purchases.cancel(selected))
        if ok:
            self.page.app.toast(f"{selected} cancelled.")
            self.page.refresh()

    def export(self):
        export_table(self, self.table, "phoebix-purchases.csv")


class PurchaseView(Modal):
    def __init__(self, parent, page, purchase):
        super().__init__(parent, f"Purchase {purchase['id']}")
        t = purchase["totals"]
        ttk.Label(self, text=f"{purchase['distributorName']} · invoice {purchase['invoiceNo']}", style="CardH2.TLabel").pack(
            anchor="w")
        ttk.Label(self, text=f"{purchase['id']} · {purchase['date']} · {purchase['payment']} · {purchase['status']} · "
                             f"entered by {purchase['createdBy']}", style="CardMuted.TLabel").pack(anchor="w", pady=(2, 8))
        table = DataTable(self, [("name", "Product", 190, "w"), ("batch", "Batch", 80, "w"), ("exp", "Expiry", 85, "w"),
                                 ("qty", "Qty+free", 70, "e"), ("rate", "Rate", 70, "e"), ("disc", "Disc", 50, "e"),
                                 ("gst", "GST", 45, "e"), ("taxable", "Taxable", 85, "e"), ("amount", "Amount", 90, "e")],
                          height=min(12, max(4, len(purchase["lines"]))))
        table.pack(fill="both", expand=True)
        table.set_rows([(str(i), (l["name"], l["batch"], l["expiry"], f"{l['qty']}+{l['free']}", inr(l["rate"]),
                                  f"{l['disc']:g}%", f"{l['gst']}%", inr(l["taxable"]), inr(l["amount"])), None)
                        for i, l in enumerate(purchase["lines"])])
        ttk.Label(self, text=(f"Gross {inr(t['gross'])} · line discount −{inr(t['lineDiscount'])} · cash discount "
                              f"{t['cashDiscountPct']:g}% −{inr(t['cashDiscount'])} · taxable {inr(t['taxable'])} · "
                              f"GST {inr(t['tax'])}\nExtra discount −{inr(t['extraDiscount'])} · credit note "
                              f"−{inr(t['creditNote'])} · TOTAL {inr(t['total'])}"),
                  style="Card.TLabel", justify="right").pack(anchor="e", pady=(10, 0))
        buttons = ttk.Frame(self, style="Card.TFrame")
        buttons.pack(fill="x", pady=(10, 0))
        ttk.Button(buttons, text="Close", command=self.destroy).pack(side="right")
        ttk.Button(buttons, text="Print barcode labels",
                   command=lambda: page.print_purchase_labels(purchase["id"])).pack(side="right", padx=8)
        self.show()


class ReturnsTab(ttk.Frame):
    """Send expired / near-expiry / damaged stock back; the value becomes a credit note for the next bill."""

    def __init__(self, parent, page):
        super().__init__(parent, padding=(0, 12, 0, 0))
        self.page, self.svc = page, page.svc
        self.items = []
        top = ttk.Frame(self)
        top.pack(fill="both", expand=True)
        top.columnconfigure(0, weight=1, uniform="r")
        top.columnconfigure(1, weight=1, uniform="r")
        left = card(top)
        left.grid(row=0, column=0, sticky="nsew", padx=(0, 10))
        ttk.Label(left, text="Expired and expiring within 90 days", style="CardH2.TLabel").pack(anchor="w")
        ttk.Label(left, text="Double-click a batch to add it to the return.", style="CardMuted.TLabel").pack(anchor="w")
        self.candidates = DataTable(left, [("name", "Product", 150, "w"), ("batch", "Batch", 70, "w"),
                                           ("exp", "Expiry", 80, "w"), ("stock", "Stock", 90, "e"),
                                           ("from", "Bought from", 120, "w")], height=10, on_double=self.add_candidate)
        self.candidates.pack(fill="both", expand=True, pady=(6, 0))
        right = card(top)
        right.grid(row=0, column=1, sticky="nsew")
        ttk.Label(right, text="Return to distributor", style="CardH2.TLabel").grid(row=0, column=0, columnspan=4, sticky="w")
        self.distributor, self.reason = tk.StringVar(), tk.StringVar(value="Expiry")
        ttk.Label(right, text="Distributor *", style="Card.TLabel").grid(row=1, column=0, sticky="w", pady=(8, 0))
        self.distributor_box = ttk.Combobox(right, textvariable=self.distributor, state="readonly", width=26)
        self.distributor_box.grid(row=1, column=1, sticky="w", pady=(8, 0))
        ttk.Label(right, text="Reason", style="Card.TLabel").grid(row=1, column=2, sticky="w", padx=(10, 4), pady=(8, 0))
        ttk.Combobox(right, textvariable=self.reason, values=list(lookups.RETURN_REASONS), state="readonly",
                     width=12).grid(row=1, column=3, sticky="w", pady=(8, 0))
        ttk.Label(right, text="Any batch: product", style="Card.TLabel").grid(row=2, column=0, sticky="w", pady=(8, 0))
        self.product = tk.StringVar()
        self.product_box = ttk.Combobox(right, textvariable=self.product, state="readonly", width=26)
        self.product_box.grid(row=2, column=1, sticky="w", pady=(8, 0))
        self.product_box.bind("<<ComboboxSelected>>", lambda _e: self.product_chosen())
        self.batch = tk.StringVar()
        self.batch_box = ttk.Combobox(right, textvariable=self.batch, state="readonly", width=24)
        self.batch_box.grid(row=2, column=2, columnspan=2, sticky="w", padx=(10, 0), pady=(8, 0))
        qty_row = ttk.Frame(right, style="Card.TFrame")
        qty_row.grid(row=3, column=0, columnspan=4, sticky="w", pady=(8, 0))
        self.packs, self.loose, self.rate = tk.StringVar(value="0"), tk.StringVar(value="0"), tk.StringVar()
        for label, var, width in (("Packs", self.packs, 6), ("+ loose units", self.loose, 6),
                                  ("Rate/pack (blank = cost)", self.rate, 8)):
            ttk.Label(qty_row, text=label, style="Card.TLabel").pack(side="left", padx=(0, 4))
            ttk.Entry(qty_row, textvariable=var, width=width).pack(side="left", padx=(0, 10))
        ttk.Button(qty_row, text="Add", command=self.add_manual).pack(side="left")
        self.list = DataTable(right, [("name", "Product", 150, "w"), ("batch", "Batch", 70, "w"),
                                      ("qty", "Qty", 90, "e"), ("rate", "Rate", 70, "e")], height=6)
        self.list.grid(row=4, column=0, columnspan=4, sticky="nsew", pady=(8, 0))
        right.rowconfigure(4, weight=1)
        right.columnconfigure(1, weight=1)
        self.error = ttk.Label(right, text="", style="Bad.TLabel", wraplength=480)
        self.error.grid(row=5, column=0, columnspan=4, sticky="w")
        buttons = ttk.Frame(right, style="Card.TFrame")
        buttons.grid(row=6, column=0, columnspan=4, sticky="e", pady=(6, 0))
        ttk.Button(buttons, text="Remove", command=self.remove).pack(side="left", padx=(0, 6))
        ttk.Button(buttons, text="Save return / credit note", style="Primary.TButton", command=self.save).pack(side="left")
        ttk.Label(self, text="Past returns", style="H2.TLabel").pack(anchor="w", pady=(12, 4))
        self.history = DataTable(self, [("date", "Date", 90, "w"), ("id", "Return", 70, "w"), ("dist", "Distributor", 200, "w"),
                                        ("reason", "Reason", 100, "w"), ("lines", "Items", 50, "e"),
                                        ("total", "Credit note", 100, "e"), ("by", "By", 80, "w")], height=5)
        self.history.pack(fill="x")

    def reload(self):
        self.rows = self.svc.purchases.return_candidates()
        self.candidates.set_rows([(r["batchId"], (r["name"], r["batch"], r["expiry"], r["stockText"], r["distributor"] or "—"),
                                   "warn" if r["expired"] else None) for r in self.rows])
        self.distributor_box.configure(values=self.page.distributor_names())
        self.product_box.configure(values=[self.page.product_label(p) for p in self.page.products])
        self.history.set_rows([(r["id"], (r["date"], r["id"], r["distributorName"], r["reason"], len(r["lines"]),
                                          inr(r["total"]), r["createdBy"]), None) for r in self.svc.purchases.returns()])
        self.draw()

    def product_chosen(self):
        p = next((p for p in self.page.products if self.page.product_label(p) == self.product.get()), None)
        self.batch_options = {f"{b['batch']} · exp {b['expiry']} · {lookups.format_stock(b['stock'], lookups.pack_size(p))}": b
                              for b in p["batches"] if b["stock"] > 0} if p else {}
        self.batch_box.configure(values=list(self.batch_options))
        self.batch.set(next(iter(self.batch_options), ""))

    def add_candidate(self, batch_id):
        row = next((r for r in self.rows if r["batchId"] == batch_id), None)
        if not row:
            return
        if row["distributor"] and not self.distributor.get():
            self.distributor.set(row["distributor"])
        self.reason.set("Expiry" if row["expired"] else "Near expiry")
        self._add(row["batchId"], row["name"], row["batch"], row["stock"], row["unitsPerPack"], "")

    def add_manual(self):
        p = next((p for p in self.page.products if self.page.product_label(p) == self.product.get()), None)
        b = getattr(self, "batch_options", {}).get(self.batch.get())
        if not p or not b:
            self.error.configure(text="Choose a product and batch.")
            return
        try:
            units = int(self.packs.get() or 0) * lookups.pack_size(p) + int(self.loose.get() or 0)
        except ValueError:
            self.error.configure(text="Quantities must be whole numbers.")
            return
        if units < 1:
            self.error.configure(text="Enter how many to return.")
            return
        self._add(b["id"], p["name"], b["batch"], units, lookups.pack_size(p), self.rate.get().strip())
        self.packs.set("0")
        self.loose.set("0")

    def _add(self, batch_id, name, batch, units, per_pack, rate):
        self.items = [i for i in self.items if i["batchId"] != batch_id]
        self.items.append({"batchId": batch_id, "name": name, "batch": batch, "units": units, "perPack": per_pack,
                           "rate": rate})
        self.error.configure(text="")
        self.draw()

    def remove(self):
        selected = self.list.selected()
        self.items = [i for i in self.items if i["batchId"] != selected]
        self.draw()

    def draw(self):
        self.list.set_rows([(i["batchId"], (i["name"], i["batch"], lookups.format_stock(i["units"], i["perPack"]),
                                            i["rate"] or "cost"), None) for i in self.items])

    def save(self):
        d = self.page.distributor_by_name(self.distributor.get())
        if not d:
            self.error.configure(text="Choose the distributor the goods go back to.")
            return
        try:
            record = self.svc.purchases.return_to_distributor(
                d["id"], [{"batchId": i["batchId"], "units": i["units"], "rate": i["rate"]} for i in self.items],
                self.reason.get())
        except ServiceError as error:
            self.error.configure(text=str(error))
            return
        self.items = []
        self.page.refresh()
        self.page.app.toast(f"{record['id']} saved · credit note {inr(record['total'])} from {record['distributorName']} "
                            "— use it on their next bill.")


class DistributorsTab(ttk.Frame):
    def __init__(self, parent, page):
        super().__init__(parent, padding=(0, 12, 0, 0))
        self.page, self.svc = page, page.svc
        self.summary = ttk.Label(self, text="", style="Muted.TLabel")
        self.summary.pack(anchor="w", pady=(0, 6))
        self.table = DataTable(self, [("name", "Distributor", 200, "w"), ("phone", "Phone", 110, "w"),
                                      ("gstin", "GSTIN", 140, "w"), ("bills", "Bills", 50, "e"),
                                      ("bought", "Purchased", 100, "e"), ("due", "Outstanding", 100, "e"),
                                      ("credit", "Credit notes", 100, "e"), ("last", "Last bill", 90, "w"),
                                      ("paid", "Last paid", 90, "w")], height=12)
        self.table.pack(fill="both", expand=True)
        buttons = ttk.Frame(self)
        buttons.pack(fill="x", pady=(8, 0))
        ttk.Button(buttons, text="+ Add distributor", command=self.page.add_distributor).pack(side="left")
        ttk.Button(buttons, text="Record payment made (admin)", style="Primary.TButton", command=self.pay).pack(
            side="left", padx=6)
        ttk.Button(buttons, text="Export CSV", command=lambda: export_table(self, self.table, "phoebix-distributors.csv")).pack(
            side="right")
        ttk.Label(self, text="Payments made", style="H2.TLabel").pack(anchor="w", pady=(12, 4))
        self.payments = DataTable(self, [("date", "Date", 90, "w"), ("name", "Distributor", 200, "w"),
                                         ("amount", "Amount", 100, "e"), ("mode", "Mode", 100, "w"),
                                         ("note", "Note", 200, "w"), ("by", "By", 80, "w")], height=5)
        self.payments.pack(fill="x")

    def reload(self):
        rows = self.svc.purchases.summaries()
        self.table.set_rows([(s["distributor"]["id"], (s["distributor"]["name"], s["distributor"]["phone"] or "—",
                                                      s["distributor"]["gstin"] or "—", s["purchases"], inr(s["purchased"]),
                                                      inr(s["balance"]), inr(s["creditNotes"]), s["lastPurchase"] or "—",
                                                      s["lastPaid"] or "—"), "warn" if s["balance"] > 0 else None)
                             for s in rows])
        self.summary.configure(text=f"{len(rows)} distributors · you owe {inr(sum(max(0, s['balance']) for s in rows))} "
                                    f"· credit notes {inr(sum(s['creditNotes'] for s in rows))}")
        self.payments.set_rows([(str(p["id"]), (p["date"], p["partyName"], inr(p["amount"]), p["mode"], p["note"],
                                               p["createdBy"]), None) for p in self.svc.purchases.distributor_payments()])

    def pay(self):
        selected = self.table.selected()
        if not selected:
            self.page.app.toast("Select a distributor first.")
            return
        if not self.svc.session.is_admin:
            self.page.app.toast("Only an administrator can record payments to distributors.")
            return
        s = self.svc.purchases.distributor_summary(selected)

        def save(values):
            self.svc.purchases.pay_distributor(selected, values["amount"], values["mode"], values["note"])
            self.page.app.toast(f"Payment to {s['distributor']['name']} recorded.")
            self.reload()
        ask_amount(self, f"Pay {s['distributor']['name']}", "Amount paid (₹) *", save,
                   note=f"Outstanding {inr(s['balance'])}", default=f"{max(0, s['balance']):.2f}",
                   modes=list(lookups.LEDGER_MODES))


def export_table(widget, table, filename):
    """Save what a table shows as CSV (the main window owns the services and the status line)."""
    app = widget.winfo_toplevel()
    path = filedialog.asksaveasfilename(parent=widget, defaultextension=".csv", initialfile=filename,
                                        filetypes=[("CSV", "*.csv")])
    if path:
        app.services.reports.export_rows(path, *table.rows())
        app.toast(f"Saved {path}")
