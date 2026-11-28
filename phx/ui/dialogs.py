"""Dialogs shared by several screens: medicine info, substitutes, global search, shortcuts, returns."""
import os
import tempfile
import tkinter as tk
import webbrowser
from tkinter import ttk

from ..services import lookups
from ..services.core import ServiceError
from . import theme
from .theme import DataTable, inr
from .widgets import Modal, guarded

SHORTCUTS = [
    ("Anywhere", [("F1", "New sale (opens another bill tab if already on New Sale)"), ("F2", "New purchase bill"),
                  ("Ctrl+F1", "Sales report"), ("Ctrl+F2", "Purchase report"),
                  ("Ctrl+Space", "Global search · calculator"), ("Ctrl+L", "This list of shortcuts")]),
    ("New Sale", [("Ctrl+S", "Save bill"), ("Ctrl+P", "Save and print bill"), ("Ctrl+T", "New bill tab"),
                  ("Ctrl+W", "Close bill tab"), ("Ctrl+Tab", "Next bill tab"), ("Alt+S", "Substitutes of selected medicine"),
                  ("Ctrl+I", "Medicine info"), ("Alt+E", "Attach prescription"), ("Alt+F", "Hide / show bill summary"),
                  ("Alt+C", "Focus customer"), ("Alt+D", "Focus doctor"), ("F3", "Focus search / scan box")]),
    ("Purchases", [("Ctrl+S", "Save purchase bill"), ("Ctrl+O", "Import distributor bill (CSV)"),
                   ("Ctrl+Enter", "Add line")]),
    ("Tables", [("Right-click heading", "Show or hide columns"), ("Drag heading edge", "Resize a column"),
                ("Enter / double-click", "Open the selected row")]),
]


def open_attachment(widget, svc, attachment_id):
    ok, found = guarded(widget, lambda: svc.billing.attachment(attachment_id))
    if not ok:
        return
    name, content = found
    suffix = os.path.splitext(name)[1] or ".bin"
    handle, path = tempfile.mkstemp(suffix=suffix, prefix="phoebix-rx-")
    with os.fdopen(handle, "wb") as stream:
        stream.write(content)
    if hasattr(os, "startfile"):
        os.startfile(path)  # noqa: S606 - opens the prescription in the default viewer
    else:
        webbrowser.open(f"file:///{path}")


class ShortcutsDialog(Modal):
    def __init__(self, parent):
        super().__init__(parent, "Keyboard shortcuts")
        ttk.Label(self, text="Keyboard shortcuts", style="CardH2.TLabel").grid(row=0, column=0, columnspan=2, sticky="w")
        row = 1
        for group, keys in SHORTCUTS:
            ttk.Label(self, text=group, style="Card.TLabel", font=(theme.FONT, 10, "bold")).grid(
                row=row, column=0, columnspan=2, sticky="w", pady=(12, 2))
            row += 1
            for key, text in keys:
                ttk.Label(self, text=key, style="Card.TLabel", font=("Consolas", 10)).grid(row=row, column=0, sticky="w",
                                                                                         padx=(8, 18))
                ttk.Label(self, text=text, style="CardMuted.TLabel").grid(row=row, column=1, sticky="w")
                row += 1
        ttk.Button(self, text="Close", command=self.destroy).grid(row=row, column=1, sticky="e", pady=(14, 0))
        self.show()


class MedicineInfoDialog(Modal):
    """Ctrl+I: composition, batches, who it was bought from at what rate, and stock/discount limits."""

    def __init__(self, parent, app, product_id, on_add=None):
        super().__init__(parent, "Medicine info")
        self.app, self.svc, self.product_id, self.on_add = app, app.services, product_id, on_add
        info = self.svc.inventory.medicine_info(product_id)
        p = info["product"]
        self.product = p
        ttk.Label(self, text=p["name"], style="CardH2.TLabel").grid(row=0, column=0, columnspan=4, sticky="w")
        facts = [("Composition", p["composition"] or "— (add it with Inventory → Edit product)"),
                 ("Manufacturer", p["manufacturer"] or "—"), ("Brand · pack", p["brand"] or "—"),
                 ("Category", p["category"]), ("HSN · GST", f"{p['hsn'] or '—'} · {p['gst']}%"),
                 ("Price · MRP", f"{inr(p['price'])} · {inr(p['mrp'])} per pack"),
                 ("Stock", info["stockText"] + ("  (below minimum)" if info["belowMin"] else "")
                  + ("  (above maximum)" if info["aboveMax"] else "")),
                 ("Margin on last purchase", f"{info['margin']}%" if info["margin"] is not None else "—"),
                 ("Barcode", p["barcode"] or "—")]
        for row, (label, value) in enumerate(facts, start=1):
            ttk.Label(self, text=label, style="CardMuted.TLabel").grid(row=row, column=0, sticky="nw", padx=(0, 12))
            ttk.Label(self, text=value, style="Card.TLabel", wraplength=420, justify="left").grid(
                row=row, column=1, columnspan=3, sticky="w")
        row = len(facts) + 1
        ttk.Label(self, text="Batches", style="Card.TLabel", font=(theme.FONT, 10, "bold")).grid(
            row=row, column=0, sticky="w", pady=(12, 4))
        batches = DataTable(self, [("batch", "Batch", 90, "w"), ("expiry", "Expiry", 90, "w"),
                                   ("stock", "Stock", 110, "e"), ("rate", "Cost/pack", 80, "e"),
                                   ("from", "Bought from", 160, "w")], height=4)
        batches.grid(row=row + 1, column=0, columnspan=4, sticky="nsew")
        per_pack = lookups.pack_size(p)
        batches.set_rows([(b["id"], (b["batch"], b["expiry"], lookups.format_stock(b["stock"], per_pack),
                                     inr(b["purchaseRate"]) if b["purchaseRate"] else "—", b["distributor"] or "—"),
                           "warn" if lookups.is_expired(b["expiry"]) else None) for b in p["batches"]])
        ttk.Label(self, text="Purchase history", style="Card.TLabel", font=(theme.FONT, 10, "bold")).grid(
            row=row + 2, column=0, sticky="w", pady=(12, 4))
        history = DataTable(self, [("date", "Date", 90, "w"), ("from", "Distributor", 150, "w"),
                                   ("inv", "Invoice", 80, "w"), ("qty", "Qty+free", 70, "e"),
                                   ("rate", "Rate", 70, "e"), ("disc", "Disc", 50, "e"),
                                   ("net", "Net/pack", 80, "e")], height=4)
        history.grid(row=row + 3, column=0, columnspan=4, sticky="nsew")
        history.set_rows([(str(i), (h["date"], h["distributor"], h["invoiceNo"], f"{h['qty']}+{h['free']}",
                                    inr(h["rate"]), f"{h['disc']:g}%", inr(h["landedRate"])), None)
                          for i, h in enumerate(info["history"])])
        limits = ttk.Frame(self, style="Card.TFrame")
        limits.grid(row=row + 4, column=0, columnspan=4, sticky="w", pady=(12, 0))
        self.vars = {}
        admin = self.svc.session.is_admin
        for col, (key, label, value) in enumerate((("reorder", "Reorder (packs)", p["reorder"]),
                                                   ("min", "Min stock", p["minStock"]),
                                                   ("max", "Max stock", p["maxStock"]),
                                                   ("disc", "Max disc %", f"{p['maxDiscount']:g}"))):
            ttk.Label(limits, text=label, style="CardMuted.TLabel").grid(row=0, column=col, sticky="w", padx=(0, 10))
            var = tk.StringVar(value=str(value))
            self.vars[key] = var
            ttk.Entry(limits, textvariable=var, width=10, state="normal" if admin else "readonly").grid(
                row=1, column=col, sticky="w", padx=(0, 10))
        self.error = ttk.Label(self, text="", style="Bad.TLabel")
        self.error.grid(row=row + 5, column=0, columnspan=4, sticky="w")
        buttons = ttk.Frame(self, style="Card.TFrame")
        buttons.grid(row=row + 6, column=0, columnspan=4, sticky="e", pady=(10, 0))
        ttk.Button(buttons, text="Close", command=self.destroy).pack(side="right", padx=(8, 0))
        if admin:
            ttk.Button(buttons, text="Save limits", style="Primary.TButton", command=self.save).pack(side="right")
        ttk.Button(buttons, text="Substitutes (Alt+S)",
                   command=lambda: SubstitutesDialog(self, self.app, product_id, self.on_add)).pack(side="right", padx=8)
        self.bind("<Alt-s>", lambda _e: SubstitutesDialog(self, self.app, product_id, self.on_add))
        self.show()

    def save(self):
        try:
            self.svc.inventory.set_limits(self.product_id, self.vars["reorder"].get(), self.vars["min"].get(),
                                          self.vars["max"].get(), self.vars["disc"].get())
        except ServiceError as error:
            self.error.configure(text=str(error))
            return
        self.app.toast(f"Limits saved for {self.product['name']}.")
        self.destroy()


class SubstitutesDialog(Modal):
    """Alt+S: same salt and strength, other brands. on_add(product_id) bills the chosen one."""

    def __init__(self, parent, app, product_id, on_add=None):
        super().__init__(parent, "Substitutes")
        self.app, self.on_add = app, on_add
        try:
            found = app.services.inventory.substitutes(product_id)
        except ServiceError as error:
            self.destroy()
            app.toast(str(error))
            return
        product = next(p for p in app.services.inventory.products() if p["id"] == product_id)
        ttk.Label(self, text=f"Substitutes for {product['name']}", style="CardH2.TLabel").pack(anchor="w")
        ttk.Label(self, text=product["composition"], style="CardMuted.TLabel").pack(anchor="w", pady=(2, 8))
        self.table = DataTable(self, [("name", "Medicine", 200, "w"), ("maker", "Manufacturer", 140, "w"),
                                      ("price", "Price/pack", 80, "e"), ("unit", "Per unit", 70, "e"),
                                      ("stock", "Stock", 110, "e")], height=8,
                               on_double=self.choose)
        self.table.pack(fill="both", expand=True)
        self.table.set_rows([(p["id"], (p["name"], p["manufacturer"] or "—", inr(p["price"]),
                                        inr(p["price"] / lookups.pack_size(p)),
                                        lookups.format_stock(p["stock"], lookups.pack_size(p))),
                              None if p["stock"] > 0 else "muted") for p in found])
        if not found:
            ttk.Label(self, text="No other medicine in stock has this composition.", style="CardMuted.TLabel").pack(
                anchor="w", pady=6)
        buttons = ttk.Frame(self, style="Card.TFrame")
        buttons.pack(fill="x", pady=(10, 0))
        ttk.Button(buttons, text="Close", command=self.destroy).pack(side="right")
        if on_add:
            ttk.Button(buttons, text="Add to bill", style="Primary.TButton",
                       command=lambda: self.choose(self.table.selected())).pack(side="right", padx=8)
        if found:
            self.table.tree.selection_set(found[0]["id"])
        self.show(focus=self.table.tree)

    def choose(self, product_id):
        if not product_id or not self.on_add:
            return
        self.destroy()
        self.on_add(product_id)


class GlobalSearch(Modal):
    """Ctrl+Space: one box that finds menus, medicines, people and bills; also a calculator."""

    def __init__(self, app):
        super().__init__(app, "Search Phoebix", padding=(14, 12))
        self.app = app
        self.query = tk.StringVar()
        entry = ttk.Entry(self, textvariable=self.query, width=70, font=(theme.FONT, 12))
        entry.pack(fill="x")
        ttk.Label(self, text="Medicines, compositions, customers, doctors, distributors, manufacturers, bills, menus "
                             "— or type a sum like 120*3+45", style="CardMuted.TLabel").pack(anchor="w", pady=(4, 6))
        self.table = DataTable(self, [("title", "Result", 260, "w"), ("detail", "", 380, "w")], height=12,
                               on_double=lambda _iid: self.open())
        self.table.pack(fill="both", expand=True)
        self.results = []
        self.query.trace_add("write", lambda *_: self.update_results())
        entry.bind("<Down>", lambda _e: self.move(1))
        entry.bind("<Up>", lambda _e: self.move(-1))
        entry.bind("<Return>", lambda _e: self.open())
        self.show(focus=entry)

    def update_results(self):
        text = self.query.get().strip()
        menus = [{"kind": "menu", "id": key, "title": label.split("  ", 1)[-1], "detail": "Menu"}
                 for key, label in self.app.menu_entries() if text and text.lower() in label.lower()]
        try:
            found = self.app.services.search.search(text)
        except ServiceError:
            found = []
        self.results = menus + found
        self.table.set_rows([(str(i), (r["title"], r["detail"]), "good" if r["kind"] == "calc" else None)
                             for i, r in enumerate(self.results)])
        if self.results:
            self.table.tree.selection_set("0")

    def move(self, step):
        if not self.results:
            return "break"
        current = int(self.table.selected() or 0)
        target = max(0, min(len(self.results) - 1, current + step))
        self.table.tree.selection_set(str(target))
        self.table.tree.see(str(target))
        return "break"

    def open(self):
        selected = self.table.selected()
        if selected is None:
            return
        result = self.results[int(selected)]
        self.destroy()
        self.app.open_search_result(result)


class SaleReturnDialog(Modal):
    """Take back items from a bill; stock goes back into the same batch."""

    def __init__(self, parent, app, sale_id, on_done=None):
        super().__init__(parent, f"Return items · {sale_id}")
        self.app, self.sale_id, self.on_done = app, sale_id, on_done
        sale, lines = app.services.billing.returnable(sale_id)
        self.lines = lines
        ttk.Label(self, text=f"Return items from {sale_id}", style="CardH2.TLabel").grid(row=0, column=0, columnspan=4,
                                                                                       sticky="w")
        ttk.Label(self, text=f"{sale['date']} · {sale['customerName']} · {inr(sale['total'])} · {sale['payment']}",
                  style="CardMuted.TLabel").grid(row=1, column=0, columnspan=4, sticky="w", pady=(2, 10))
        for col, text in enumerate(("Item", "Sold", "Can return", "Return now")):
            ttk.Label(self, text=text, style="CardMuted.TLabel").grid(row=2, column=col, sticky="w", padx=(0, 12))
        self.qty = []
        for i, line in enumerate(lines):
            unit = line.get("unitLabel", "")
            ttk.Label(self, text=f"{line['name']} · batch {line['batch']}", style="Card.TLabel").grid(
                row=3 + i, column=0, sticky="w", padx=(0, 12), pady=2)
            ttk.Label(self, text=f"{line['qty']} {unit}".strip(), style="Card.TLabel").grid(row=3 + i, column=1, sticky="w")
            ttk.Label(self, text=str(line["left"]), style="Card.TLabel").grid(row=3 + i, column=2, sticky="w")
            var = tk.StringVar(value="0")
            ttk.Spinbox(self, from_=0, to=line["left"], textvariable=var, width=6,
                        state="normal" if line["left"] else "disabled").grid(row=3 + i, column=3, sticky="w")
            self.qty.append(var)
        row = 3 + len(lines)
        modes = list(lookups.REFUND_MODES) if sale["status"] == "Credit" else ["Cash"]
        self.mode = tk.StringVar(value=modes[-1] if sale["status"] == "Credit" else "Cash")
        ttk.Label(self, text="Refund", style="Card.TLabel").grid(row=row, column=0, sticky="w", pady=(12, 0))
        ttk.Combobox(self, textvariable=self.mode, values=modes, state="readonly", width=18).grid(
            row=row, column=1, columnspan=3, sticky="w", pady=(12, 0))
        self.error = ttk.Label(self, text="", style="Bad.TLabel", wraplength=420)
        self.error.grid(row=row + 1, column=0, columnspan=4, sticky="w")
        buttons = ttk.Frame(self, style="Card.TFrame")
        buttons.grid(row=row + 2, column=0, columnspan=4, sticky="e", pady=(10, 0))
        ttk.Button(buttons, text="Cancel", command=self.destroy).pack(side="right", padx=(8, 0))
        ttk.Button(buttons, text="Save return", style="Primary.TButton", command=self.save).pack(side="right")
        self.show()

    def save(self):
        try:
            items = [{"index": line["index"], "qty": int(var.get() or 0)} for line, var in zip(self.lines, self.qty)]
        except ValueError:
            self.error.configure(text="Enter whole numbers.")
            return
        try:
            record = self.app.services.billing.return_items(self.sale_id, items, self.mode.get())
        except ServiceError as error:
            self.error.configure(text=str(error))
            return
        self.destroy()
        verb = "Refund" if record["refundMode"] == "Cash" else "Adjusted against dues:"
        self.app.toast(f"{record['id']} saved · {verb} {inr(record['total'])}")
        if self.on_done:
            self.on_done(record)
