"""New Sale: several bills in tabs, product picker, cart with per-line discount, doctor, prescription,
rewards, payment and checkout."""
import os
import tkinter as tk
import webbrowser
from tkinter import filedialog, messagebox, ttk

from ..services import lookups
from ..services.core import ServiceError
from . import theme
from .theme import DataTable, card, inr
from .widgets import DatePickerEntry, FormDialog, Page, center_on_main, guarded

WALK_IN = "Walk-in customer"
NO_DOCTOR = "No doctor"
POLL_MS = 5000
MAX_TABS = 8


def new_tab_state(number):
    return {"number": number, "cart": [], "customer": WALK_IN, "doctor": NO_DOCTOR, "offer": "No offer",
            "manual_kind": "percent", "manual_value": "0", "redeem": "0", "payment": "Cash",
            "date": lookups.today(), "prescription": ""}


class PosPage(Page):
    title = "New Sale"
    subtitle = "Scan or pick products, apply rewards and bill · Ctrl+L lists the shortcuts"

    def build(self):
        self.products, self.customers, self.offers, self.doctors = [], [], [], []
        self.tabs = [new_tab_state(1)]
        self.active = 0
        self.cart = self.tabs[0]["cart"]
        self.pending_order = None
        self._poll_job = None
        self.summary_visible = True

        self.tab_bar = ttk.Frame(self)
        self.tab_bar.pack(fill="x", pady=(0, 8))
        body = ttk.Frame(self)
        body.pack(fill="both", expand=True)
        body.columnconfigure(0, weight=4, uniform="p")
        body.columnconfigure(1, weight=5, uniform="p")
        body.rowconfigure(0, weight=1)

        left = card(body)
        left.grid(row=0, column=0, sticky="nsew", padx=(0, 12))
        top = ttk.Frame(left, style="Card.TFrame")
        top.pack(fill="x")
        self.search = tk.StringVar()
        self.category = tk.StringVar(value="All")
        ttk.Label(top, text="▮▯▮▮▯▮  Search or scan", style="Card.TLabel",
                  font=(theme.FONT, 10, "bold")).pack(side="left", padx=(0, 8))
        self.search_entry = ttk.Entry(top, textvariable=self.search)
        self.search_entry.pack(side="left", fill="x", expand=True)
        self.search_entry.bind("<Return>", lambda _e: self.on_search_enter())
        self.search_entry.bind("<Down>", lambda _e: self.focus_products())
        self.category_box = ttk.Combobox(top, textvariable=self.category, state="readonly", width=16, values=["All"])
        self.category_box.pack(side="left", padx=(8, 0))
        self.search.trace_add("write", lambda *_: self.fill_products())
        self.category_box.bind("<<ComboboxSelected>>", lambda _e: self.fill_products())
        ttk.Label(left, text="Scan a barcode, or search by name, salt or maker and double-click. Ctrl+I medicine info · "
                             "Alt+S substitutes.", style="CardMuted.TLabel", wraplength=520).pack(anchor="w", pady=(6, 6))
        self.product_table = DataTable(left, [("name", "Product", 170, "w"), ("category", "Category", 80, "w"),
                                              ("price", "Strip/pack", 72, "e"), ("loose", "Per tab", 58, "e"),
                                              ("gst", "GST", 40, "e"), ("stock", "Stock", 110, "e")], height=16,
                                       on_double=lambda pid: self.pick_product(pid))
        self.product_table.tree.bind("<Return>", lambda _e: self.pick_product(self.product_table.selected()))
        self.product_table.pack(fill="both", expand=True)
        actions = ttk.Frame(left, style="Card.TFrame")
        actions.pack(fill="x", pady=(8, 0))
        ttk.Button(actions, text="Medicine info", command=self.show_info).pack(side="left")
        ttk.Button(actions, text="Substitutes", command=self.show_substitutes).pack(side="left", padx=6)
        ttk.Button(actions, text="Add to bill…", style="Primary.TButton",
                   command=lambda: self.pick_product(self.product_table.selected())).pack(side="right")

        right = card(body)
        right.grid(row=0, column=1, sticky="nsew")
        party = ttk.Frame(right, style="CardFlat.TFrame")
        party.pack(fill="x")
        party.columnconfigure(1, weight=1)
        ttk.Label(party, text="Patient", style="Card.TLabel").grid(row=0, column=0, sticky="w")
        self.customer = tk.StringVar(value=WALK_IN)
        self.customer_box = ttk.Combobox(party, textvariable=self.customer, state="readonly", width=28)
        self.customer_box.grid(row=0, column=1, sticky="ew", padx=8)
        self.customer_box.bind("<<ComboboxSelected>>", lambda _e: self.customer_changed())
        ttk.Button(party, text="+ New", command=self.new_customer).grid(row=0, column=2)
        ttk.Label(party, text="Doctor", style="Card.TLabel").grid(row=1, column=0, sticky="w", pady=(6, 0))
        self.doctor = tk.StringVar(value=NO_DOCTOR)
        self.doctor_box = ttk.Combobox(party, textvariable=self.doctor, state="readonly", width=28)
        self.doctor_box.grid(row=1, column=1, sticky="ew", padx=8, pady=(6, 0))
        ttk.Button(party, text="+ New", command=self.new_doctor).grid(row=1, column=2, pady=(6, 0))
        meta = ttk.Frame(right, style="CardFlat.TFrame")
        meta.pack(fill="x", pady=(6, 0))
        ttk.Label(meta, text="Bill date", style="Card.TLabel").pack(side="left")
        self.bill_date = tk.StringVar(value=lookups.today())
        self.date_picker = DatePickerEntry(meta, textvariable=self.bill_date, width=11, style="CardFlat.TFrame")
        self.date_picker.pack(side="left", padx=8)
        self.prescription = tk.StringVar(value="")
        self.rx_label = ttk.Label(meta, text="", style="CardMuted.TLabel")
        ttk.Button(meta, text="📎 Prescription", command=self.attach_prescription).pack(side="right")
        self.rx_label.pack(side="right", padx=6)
        self.cart_list = CartList(right, on_change=self.change_line_qty, on_remove=self.remove_line,
                                  on_batch=self.change_batch, on_disc=self.update_totals)
        self.cart_list.pack(fill="both", expand=True, pady=(10, 4))
        cart_bar = ttk.Frame(right, style="Card.TFrame")
        cart_bar.pack(fill="x")
        self.cart_count = ttk.Label(cart_bar, text="", style="CardMuted.TLabel")
        self.cart_count.pack(side="left")
        ttk.Button(cart_bar, text="Clear bill", command=self.clear_cart).pack(side="right")
        self.summary_toggle = ttk.Button(cart_bar, text="Hide summary (Alt+F)", command=self.toggle_summary)
        self.summary_toggle.pack(side="right", padx=6)

        self.summary = ttk.Frame(right, style="Card.TFrame")
        self.summary.pack(fill="x")
        form = ttk.Frame(self.summary, style="Card.TFrame")
        form.pack(fill="x", pady=(10, 0))
        form.columnconfigure(1, weight=1)
        self.offer = tk.StringVar(value="No offer")
        self.manual_kind, self.manual_value = tk.StringVar(value="percent"), tk.StringVar(value="0")
        self.redeem = tk.StringVar(value="0")
        ttk.Label(form, text="Offer", style="Card.TLabel").grid(row=0, column=0, sticky="w", pady=2)
        self.offer_box = ttk.Combobox(form, textvariable=self.offer, state="readonly")
        self.offer_box.grid(row=0, column=1, columnspan=2, sticky="ew", pady=2, padx=(8, 0))
        ttk.Label(form, text="Bill discount", style="Card.TLabel").grid(row=1, column=0, sticky="w", pady=2)
        discount_row = ttk.Frame(form, style="Card.TFrame")
        discount_row.grid(row=1, column=1, columnspan=2, sticky="w", pady=2, padx=(8, 0))
        ttk.Entry(discount_row, textvariable=self.manual_value, width=8).pack(side="left")
        ttk.Combobox(discount_row, textvariable=self.manual_kind, values=["percent", "fixed"], state="readonly",
                     width=8).pack(side="left", padx=6)
        ttk.Label(discount_row, text="(percent, or a fixed ₹ amount)", style="CardMuted.TLabel").pack(side="left")
        ttk.Label(form, text="Redeem points", style="Card.TLabel").grid(row=2, column=0, sticky="w", pady=2)
        redeem_row = ttk.Frame(form, style="Card.TFrame")
        redeem_row.grid(row=2, column=1, columnspan=2, sticky="w", pady=2, padx=(8, 0))
        ttk.Entry(redeem_row, textvariable=self.redeem, width=8).pack(side="left")
        self.redeem_hint = ttk.Label(redeem_row, text="", style="CardMuted.TLabel")
        self.redeem_hint.pack(side="left", padx=6)
        for variable in (self.offer, self.manual_kind, self.manual_value, self.redeem):
            variable.trace_add("write", lambda *_: self.update_totals())
        self.totals_label = ttk.Label(self.summary, text="", style="Card.TLabel", justify="right", font=(theme.FONT, 10))
        self.totals_label.pack(anchor="e", pady=(10, 0))

        self.total_big = ttk.Label(right, text=inr(0), style="Stat.TLabel")
        self.total_big.pack(anchor="e")
        pay = ttk.Frame(right, style="Card.TFrame")
        pay.pack(fill="x", pady=(6, 0))
        self.payment = tk.StringVar(value="Cash")
        for method in lookups.PAYMENT_METHODS:
            ttk.Radiobutton(pay, text=method, value=method, variable=self.payment,
                            command=self.update_totals).pack(side="left", padx=(0, 10))
        buttons = ttk.Frame(right, style="Card.TFrame")
        buttons.pack(fill="x", pady=(8, 0))
        self.print_button = ttk.Button(buttons, text="Save & print (Ctrl+P)", command=lambda: self.checkout(mode="print"))
        self.print_button.pack(side="right", padx=(6, 0))
        self.checkout_button = ttk.Button(buttons, text="Checkout", style="Primary.TButton", command=self.checkout)
        self.checkout_button.pack(side="right", fill="x", expand=True)
        self.pending = ttk.Frame(right, style="Card.TFrame")
        self.pending_label = ttk.Label(self.pending, text="", style="Card.TLabel", wraplength=360, justify="left")
        self.pending_label.pack(anchor="w")
        pending_buttons = ttk.Frame(self.pending, style="Card.TFrame")
        pending_buttons.pack(anchor="w", pady=(4, 0))
        ttk.Button(pending_buttons, text="Check payment status", command=self.check_payment).pack(side="left")
        ttk.Button(pending_buttons, text="Reopen PhonePe", command=self.reopen_payment).pack(side="left", padx=6)
        ttk.Button(pending_buttons, text="Dismiss", command=self.dismiss_payment).pack(side="left")
        self.redirect_url = None
        self.draw_tabs()

    # ---- bill tabs -------------------------------------------------------
    def _vars(self):
        return {"customer": self.customer, "doctor": self.doctor, "offer": self.offer,
                "manual_kind": self.manual_kind, "manual_value": self.manual_value, "redeem": self.redeem,
                "payment": self.payment, "date": self.bill_date, "prescription": self.prescription}

    def save_tab(self):
        state = self.tabs[self.active]
        for key, var in self._vars().items():
            state[key] = var.get()
        state["cart"] = self.cart

    def load_tab(self, index):
        self.active = index
        state = self.tabs[index]
        self.cart = state["cart"]
        for key, var in self._vars().items():
            var.set(state[key])
        self.show_prescription()
        self.redraw_cart()
        self.draw_tabs()

    def switch_tab(self, index):
        if index == self.active or not 0 <= index < len(self.tabs):
            return
        if self.pending_order:
            self.app.toast("Finish or dismiss the PhonePe payment before switching bills.")
            return
        self.save_tab()
        self.load_tab(index)
        self.after_idle(self.focus_search)

    def new_tab(self):
        if len(self.tabs) >= MAX_TABS:
            self.app.toast(f"At most {MAX_TABS} bills can be open; finish one first.")
            return False
        if self.pending_order:
            self.app.toast("Finish or dismiss the PhonePe payment before opening another bill.")
            return False
        self.save_tab()
        self.tabs.append(new_tab_state(max(t["number"] for t in self.tabs) + 1))
        self.load_tab(len(self.tabs) - 1)
        self.after_idle(self.focus_search)
        return True

    def close_tab(self, index=None):
        index = self.active if index is None else index
        if self.pending_order and index == self.active:
            self.app.toast("Finish or dismiss the PhonePe payment first.")
            return
        state = self.tabs[index]
        cart = self.cart if index == self.active else state["cart"]
        if cart and not messagebox.askyesno("Close bill", f"Bill {state['number']} has items. Discard it?",
                                            parent=self.winfo_toplevel()):
            return
        if index != self.active:
            self.save_tab()  # keep what is on screen before the list shifts
        del self.tabs[index]
        if not self.tabs:
            self.tabs.append(new_tab_state(1))
        if index < self.active:
            target = self.active - 1
        elif index == self.active:
            target = min(index, len(self.tabs) - 1)
        else:
            target = self.active
        self.load_tab(target)

    def next_tab(self):
        self.switch_tab((self.active + 1) % len(self.tabs))

    def draw_tabs(self):
        for child in self.tab_bar.winfo_children():
            child.destroy()
        for i, state in enumerate(self.tabs):
            cart = self.cart if i == self.active else state["cart"]
            count = len(cart)
            text = f"Bill {state['number']}" + (f" · {count}" if count else "")
            style = "NavActive.TButton" if i == self.active else "TButton"
            ttk.Button(self.tab_bar, text=text, style=style, command=lambda k=i: self.switch_tab(k)).pack(
                side="left", padx=(0, 2))
            if len(self.tabs) > 1:
                ttk.Button(self.tab_bar, text="✕", width=2, command=lambda k=i: self.close_tab(k)).pack(
                    side="left", padx=(0, 8))
        ttk.Button(self.tab_bar, text="+ New bill (Ctrl+T)", command=self.new_tab).pack(side="left", padx=(6, 0))

    # ---- keyboard ------------------------------------------------------------
    def shortcut(self, name):
        actions = {"save": lambda: self.checkout(mode="save"), "print": lambda: self.checkout(mode="print"),
                   "new_tab": self.new_tab, "close_tab": self.close_tab, "next_tab": self.next_tab,
                   "subs": self.show_substitutes, "info": self.show_info, "rx": self.attach_prescription,
                   "summary": self.toggle_summary, "customer": self.customer_box.focus_set,
                   "doctor": self.doctor_box.focus_set, "search": self.focus_search_now}
        action = actions.get(name)
        if action:
            action()
            return True
        return False

    def focus_search_now(self):
        self.search_entry.focus_set()
        self.search_entry.select_range(0, "end")

    def focus_products(self):
        children = self.product_table.tree.get_children()
        if children:
            self.product_table.tree.focus_set()
            self.product_table.tree.selection_set(children[0])
            self.product_table.tree.focus(children[0])
        return "break"

    # ---- data ----------------------------------------------------------
    def refresh(self):
        self.products = self.svc.inventory.products()
        self.customers = self.svc.customers.list()
        self.offers = self.svc.loyalty.usable_offers()
        self.doctors = self.svc.doctors.list()
        categories = ["All"] + sorted({p["category"] for p in self.products})
        self.category_box.configure(values=categories)
        names = [WALK_IN] + [f"{c['name']} · {c['phone']}" for c in self.customers]
        keep = self.customer.get()
        self.customer_box.configure(values=names)
        self.customer.set(keep if keep in names else WALK_IN)
        doctor_names = [NO_DOCTOR] + [self.doctor_label(d) for d in self.doctors]
        keep = self.doctor.get()
        self.doctor_box.configure(values=doctor_names)
        self.doctor.set(keep if keep in doctor_names else NO_DOCTOR)
        offer_names = ["No offer"] + [self.offer_label(o) for o in self.offers]
        self.offer_box.configure(values=offer_names)
        if self.offer.get() not in offer_names:
            self.offer.set("No offer")
        admin = self.svc.session.is_admin
        self.date_picker.entry.configure(state="normal" if admin else "readonly")
        self.date_picker.button.configure(state="normal" if admin else "disabled")
        self.fill_products()
        self.update_totals()
        self.after_idle(self.focus_search)

    @staticmethod
    def offer_label(offer):
        value = f"{offer['discount']:g}%" if offer["type"] == "percent" else f"₹{offer['discount']:g}"
        return f"{offer['name']} ({value} off)"

    @staticmethod
    def doctor_label(doctor):
        return f"Dr {doctor['name']}" + (f" · {doctor['specialty']}" if doctor["specialty"] else "")

    def fill_products(self):
        words, category = self.search.get().strip().lower().split(), self.category.get()
        rows = []
        self.visible_ids = []
        for p in self.products:
            if category not in ("All", "") and p["category"] != category:
                continue
            haystack = f"{p['name']} {p['brand']} {p['hsn']} {p['barcode']} {p['composition']} {p['manufacturer']}".lower()
            if words and not all(w in haystack for w in words):
                continue
            self.visible_ids.append(p["id"])
            sellable = any(b["stock"] > 0 and not lookups.is_expired(b["expiry"]) for b in p["batches"])
            loose = inr(lookups.unit_price(p, "loose")) if p.get("allowLoose") else "—"
            rows.append((p["id"], (p["name"], p["category"], inr(p["price"]), loose, f"{p['gst']}%",
                                   lookups.format_stock(p["stock"], lookups.pack_size(p))),
                         None if sellable else "muted"))
        self.product_table.set_rows(rows)

    def selected_customer(self):
        name = self.customer.get()
        if name == WALK_IN:
            return None
        values = list(self.customer_box.cget("values"))
        index = values.index(name) - 1 if name in values else -1
        return self.customers[index] if 0 <= index < len(self.customers) else None

    def selected_doctor(self):
        return next((d for d in self.doctors if self.doctor_label(d) == self.doctor.get()), None)

    def selected_offer(self):
        label = self.offer.get()
        return next((o for o in self.offers if self.offer_label(o) == label), None)

    def request(self):
        customer, offer, doctor = self.selected_customer(), self.selected_offer(), self.selected_doctor()
        try:
            manual_value = float(self.manual_value.get() or 0)
        except ValueError:
            manual_value = 0
        try:
            redeem = int(self.redeem.get() or 0)
        except ValueError:
            redeem = 0
        return {"lines": [{"productId": l["productId"], "batchId": l["batchId"], "qty": l["qty"], "unit": l["unit"],
                           "disc": l.get("disc", 0)} for l in self.cart],
                "customerId": customer["id"] if customer else None, "offerId": offer["id"] if offer else None,
                "doctorId": doctor["id"] if doctor else None, "date": self.bill_date.get().strip(),
                "prescription": self.prescription.get() or None,
                "manual": None if offer else (self.manual_kind.get(), manual_value), "redeem": max(redeem, 0)}

    # ---- cart ----------------------------------------------------------
    @staticmethod
    def line_key(line):
        return f"{line['batchId']}|{line['unit']}"

    def reserved_units(self, exclude=None):
        """Base units (tablets) already taken from each batch by the cart."""
        reserved = {}
        for line in self.cart:
            if line is not exclude:
                reserved[line["batchId"]] = reserved.get(line["batchId"], 0) + line["qty"] * line["perUnit"]
        return reserved

    def product(self, product_id):
        return next((p for p in self.products if p["id"] == product_id), None)

    def on_search_enter(self):
        """Enter in the search box: a scanned barcode adds that product; otherwise a single match is added."""
        text = self.search.get().strip()
        if not text:
            return
        try:
            scan = self.svc.inventory.lookup_scan(text)
        except ServiceError:
            scan = {"product": None}
        if scan["product"]:
            self.search.set("")
            self.pick_product(scan["product"]["id"], batch_no=scan.get("batch") or None)
            return
        if len(self.visible_ids) == 1:
            only = self.visible_ids[0]  # clearing the search below re-lists everything
            self.search.set("")
            self.pick_product(only)
            return
        looks_like_code = text.replace(" ", "").isdigit() or "\x1d" in text or text.startswith("(01)")
        self.app.toast(f"No product has barcode {text}. Add it in Inventory → Scan barcode." if looks_like_code
                       else "Several products match — pick one from the list (↓ moves into the list).")
        if looks_like_code:
            self.search.set("")

    def focus_search(self):
        if self.winfo_ismapped() and self.grab_current() is None:
            self.search_entry.focus_set()

    def pick_product(self, product_id, batch_no=None):
        """Double-click / Enter / scan: ask strips + tablets for loose-sale items, else add one pack.

        batch_no: batch printed in a scanned 2D code; billed from that batch when it has stock."""
        product = self.product(product_id)
        if not product:
            self.app.toast("Select a product first.")
            return
        if product.get("allowLoose") and lookups.pack_size(product) > 1:
            QuantityDialog(self, product, batch_no)
        else:
            if self.add_product(product_id, "pack", batch_no=batch_no):
                self.app.toast(f"Added {product['name']}.")
            self.after_idle(self.focus_search)

    def plan_from_batch(self, product, unit, count, batch_no):
        """Take everything from the chosen/scanned batch if it is unexpired and has enough free stock."""
        batch = next((b for b in product["batches"] if b["batch"] == batch_no), None)
        if not batch or lookups.is_expired(batch["expiry"]):
            return None
        free = batch["stock"] - self.reserved_units().get(batch["id"], 0)
        need = count * (lookups.pack_size(product) if unit == "pack" else 1)
        return [(batch, count)] if free >= need else None

    def add_product(self, product_id, unit="pack", count=1, quiet=False, batch_no=None, disc=0):
        """Add `count` packs or loose tablets, spread over batches (earliest expiry first). Returns True if added."""
        product = self.product(product_id)
        if not product:
            if not quiet:
                self.app.toast("Select a product first.")
            return False
        if unit == "loose" and not product.get("allowLoose"):
            if not quiet:
                self.app.toast(f"{product['name']} is sold only as a full pack.")
            return False
        plan = (batch_no and self.plan_from_batch(product, unit, count, batch_no)) or \
            self.svc.inventory.allocate(product, self.reserved_units(), unit, count)
        if not plan:
            if not quiet:
                self.app.toast(f"Not enough unexpired stock of {product['name']}.")
            return False
        per_pack = lookups.pack_size(product)
        for batch, qty in plan:
            line = next((l for l in self.cart if l["batchId"] == batch["id"] and l["unit"] == unit), None)
            if line:
                line["qty"] += qty
            else:
                self.cart.append({"productId": product["id"], "batchId": batch["id"], "name": product["name"],
                                  "batch": batch["batch"], "expiry": batch["expiry"],
                                  "price": lookups.unit_price(product, unit), "qty": qty,
                                  "stock": batch["stock"], "unit": unit, "perUnit": per_pack if unit == "pack" else 1,
                                  "label": lookups.unit_label(unit, per_pack), "disc": disc,
                                  "maxDisc": product.get("maxDiscount", 100)})
        self.redraw_cart()
        return True

    def change_line_qty(self, line, delta):
        """Per-row − / + buttons."""
        if line not in self.cart:
            return
        if delta > 0:
            free = line["stock"] - self.reserved_units(exclude=line).get(line["batchId"], 0)
            if (line["qty"] + delta) * line["perUnit"] > free:
                # This batch is used up; take the extra from the next batch if there is one.
                if not self.add_product(line["productId"], line["unit"], delta, quiet=True, disc=line.get("disc", 0)):
                    self.app.toast(f"No more stock of {line['name']}.")
                return
        line["qty"] += delta
        if line["qty"] <= 0:
            self.cart.remove(line)
        self.redraw_cart()

    def batch_choices(self, line):
        """Other unexpired batches that can take this whole line: [(batch, free units)]."""
        product = self.product(line["productId"])
        if not product:
            return []
        reserved = self.reserved_units(exclude=line)
        need = line["qty"] * line["perUnit"]
        return [(b, b["stock"] - reserved.get(b["id"], 0)) for b in sorted(product["batches"], key=lambda b: b["expiry"])
                if b["id"] != line["batchId"] and not lookups.is_expired(b["expiry"])
                and b["stock"] - reserved.get(b["id"], 0) >= need]

    def move_line(self, line, batch):
        twin = next((l for l in self.cart if l is not line and l["batchId"] == batch["id"] and l["unit"] == line["unit"]),
                    None)
        if twin:
            twin["qty"] += line["qty"]
            self.cart.remove(line)
        else:
            line.update(batchId=batch["id"], batch=batch["batch"], expiry=batch["expiry"], stock=batch["stock"])
        self.redraw_cart()
        self.app.toast(f"{line['name']} now billed from batch {batch['batch']} (exp {batch['expiry']}).")

    def change_batch(self, line, widget=None):
        """Click a line's batch to bill it from another batch."""
        choices = self.batch_choices(line)
        if not choices:
            self.app.toast(f"No other batch of {line['name']} has enough stock for this line.")
            return
        menu = tk.Menu(self, tearoff=False)
        product = self.product(line["productId"])
        for batch, free in choices:
            menu.add_command(label=f"Batch {batch['batch']} · exp {batch['expiry']} · "
                                   f"{lookups.format_stock(free, lookups.pack_size(product))} free",
                             command=lambda b=batch: self.move_line(line, b))
        x, y = (widget.winfo_rootx(), widget.winfo_rooty() + widget.winfo_height()) if widget else self.winfo_pointerxy()
        menu.tk_popup(x, y)

    def remove_line(self, line):
        """Per-row ✕ button."""
        if line in self.cart:
            self.cart.remove(line)
            self.redraw_cart()

    def clear_cart(self):
        self.cart.clear()
        self.redeem.set("0")
        self.prescription.set("")
        self.show_prescription()
        self.redraw_cart()

    def redraw_cart(self):
        self.cart_list.show(self.cart)
        count = len(self.cart)
        self.cart_count.configure(text=f"{count} item{'s' if count != 1 else ''} in bill" if count else "Bill is empty")
        self.update_totals()
        if hasattr(self, "tab_bar"):
            self.draw_tabs()

    def customer_changed(self):
        self.redeem.set("0")
        self.update_totals()

    def update_totals(self):
        if not hasattr(self, "total_big"):
            return
        totals = self.svc.billing.quote(self.request())
        customer = self.selected_customer()
        self.redeem_hint.configure(text=f"max {totals['maxRedeem']} of {customer['points']}" if customer else "select a customer")
        line_disc = f"Item discounts  −{inr(totals['lineDiscount'])}\n" if totals.get("lineDiscount") else ""
        self.totals_label.configure(text=(
            f"{line_disc}Subtotal  {inr(totals['subtotal'])}\nBill discount  −{inr(totals['discount'])}\n"
            f"GST  {inr(totals['tax'])}\nPoints  −{inr(totals['redeem'])}"))
        self.total_big.configure(text=inr(totals["total"]))
        online = self.payment.get() in lookups.ONLINE_METHODS
        state = "disabled" if self.pending_order else "normal"
        self.checkout_button.configure(text="Pay with PhonePe" if online else "Checkout", state=state)
        self.print_button.configure(state="disabled" if online or self.pending_order else "normal")

    def toggle_summary(self):
        if self.summary_visible:
            self.summary.pack_forget()
        else:
            self.summary.pack(fill="x", before=self.total_big)
        self.summary_visible = not self.summary_visible
        self.summary_toggle.configure(text="Hide summary (Alt+F)" if self.summary_visible else "Show summary (Alt+F)")

    # ---- prescription --------------------------------------------------
    def attach_prescription(self):
        path = filedialog.askopenfilename(parent=self, title="Attach prescription",
                                          filetypes=[("Images and PDF", "*.jpg *.jpeg *.png *.bmp *.gif *.pdf *.webp "
                                                                        "*.tif *.tiff"), ("All files", "*.*")])
        if path:
            self.prescription.set(os.path.normpath(path))
            self.show_prescription()

    def show_prescription(self):
        path = self.prescription.get()
        self.rx_label.configure(text=f"Rx: {os.path.basename(path)}" if path else "")

    # ---- people ---------------------------------------------------------
    def new_customer(self):
        def save(values):
            created = self.svc.customers.add(values)
            self.refresh()
            self.customer.set(f"{created['name']} · {created['phone']}")
            self.update_totals()
            self.app.toast(f"{created['name']} added to customers.")
        open_customer_form(self, save)

    def new_doctor(self):
        def save(values):
            created = self.svc.doctors.add(values)
            self.refresh()
            self.doctor.set(self.doctor_label(created))
            self.app.toast(f"Dr {created['name']} added.")
        open_doctor_form(self, save)

    # ---- medicine info / substitutes ------------------------------------
    def focused_product_id(self):
        """The product selected on the left, else the last item on the bill."""
        selected = self.product_table.selected()
        if selected:
            return selected
        return self.cart[-1]["productId"] if self.cart else None

    def show_info(self):
        from .dialogs import MedicineInfoDialog
        product_id = self.focused_product_id()
        if not product_id:
            self.app.toast("Select a medicine first.")
            return
        MedicineInfoDialog(self, self.app, product_id, on_add=self.pick_product)

    def show_substitutes(self):
        from .dialogs import SubstitutesDialog
        product_id = self.focused_product_id()
        if not product_id:
            self.app.toast("Select a medicine first.")
            return
        SubstitutesDialog(self, self.app, product_id, on_add=self.pick_product)

    # ---- repeat a bill -----------------------------------------------------
    def load_repeat(self, repeat):
        """Fill a fresh bill tab with the items of an earlier bill (see BillingService.repeat_request)."""
        if self.cart and not self.new_tab():
            return
        customer = next((c for c in self.customers if c["id"] == repeat.get("customerId")), None)
        self.customer.set(f"{customer['name']} · {customer['phone']}" if customer else WALK_IN)
        doctor = next((d for d in self.doctors if d["id"] == repeat.get("doctorId")), None)
        self.doctor.set(self.doctor_label(doctor) if doctor else NO_DOCTOR)
        missing = [item for item in repeat["items"]
                   if not self.add_product(item["productId"], item["unit"], item["qty"], quiet=True,
                                           disc=item.get("disc", 0))]
        self.redraw_cart()
        if missing:
            names = ", ".join(sorted({(self.product(i["productId"]) or {"name": "?"})["name"] for i in missing}))
            self.app.toast(f"Not enough stock to repeat: {names}")
        else:
            self.app.toast("Bill items loaded — check and save.")

    # ---- checkout ------------------------------------------------------
    def checkout(self, mode="preview"):
        """mode: preview (show the invoice), save (just save), print (save and print)."""
        method = self.payment.get()
        request = self.request()
        if method in lookups.ONLINE_METHODS:
            ok, started = guarded(self, lambda: self.svc.payments.start(request, method))
            if not ok:
                return
            self.pending_order, self.redirect_url = started["merchantOrderId"], started["redirectUrl"]
            webbrowser.open(self.redirect_url)
            self.show_pending("Complete the payment in your browser. Phoebix will confirm it automatically.")
            self.schedule_poll()
            return
        ok, sale = guarded(self, lambda: self.svc.billing.checkout(request, method))
        if ok:
            self.sale_done(sale, mode)

    def sale_done(self, sale, mode="preview"):
        self.cart.clear()
        self.redeem.set("0")
        self.manual_value.set("0")
        self.offer.set("No offer")
        self.doctor.set(NO_DOCTOR)
        self.bill_date.set(lookups.today())
        self.prescription.set("")
        self.show_prescription()
        self.dismiss_payment()
        self.refresh()
        self.redraw_cart()
        self.app.toast(f"{sale['id']} saved · {inr(sale['total'])} · billed by {sale['soldBy']['username']}")
        if mode == "print":
            self.app.print_invoice(sale["id"])
        elif mode == "preview":
            self.app.open_invoice(sale["id"])

    # ---- PhonePe -------------------------------------------------------
    def show_pending(self, text):
        self.pending_label.configure(text=text)
        self.pending.pack(fill="x", pady=(8, 0))
        self.update_totals()

    def dismiss_payment(self):
        if self._poll_job:
            self.after_cancel(self._poll_job)
            self._poll_job = None
        self.pending_order = None
        self.pending.pack_forget()
        self.update_totals()

    def reopen_payment(self):
        if self.redirect_url:
            webbrowser.open(self.redirect_url)

    def schedule_poll(self):
        self._poll_job = self.after(POLL_MS, lambda: self.check_payment(quiet=True))

    def check_payment(self, quiet=False):
        if not self.pending_order:
            return
        try:
            result = self.svc.payments.check(self.pending_order)
        except ServiceError as error:
            if quiet:
                self.pending_label.configure(text=f"{error}\nWill keep retrying…")
                self.schedule_poll()
            else:
                messagebox.showerror("Phoebix", str(error), parent=self.winfo_toplevel())
            return
        status = result["status"]
        if status == "COMPLETED":
            self.sale_done(result["sale"])
        elif status in ("FAILED", "EXPIRED"):
            self.dismiss_payment()
            messagebox.showwarning("Phoebix", f"The PhonePe payment {status.lower()}. No sale was recorded.",
                                   parent=self.winfo_toplevel())
        elif status == "RECONCILIATION_REQUIRED":
            self.dismiss_payment()
            messagebox.showerror("Phoebix", result.get("message", "Reconcile this payment."), parent=self.winfo_toplevel())
        else:
            self.pending_label.configure(text="Waiting for the payment to be completed…")
            self.schedule_poll()


class CartList(ttk.Frame):
    """Bill lines, each with − qty +, a discount box, a clickable batch and ✕ (a Treeview cannot hold these)."""

    COLUMNS = (("Item", 1, "w"), ("Qty", 0, "center"), ("Rate", 0, "e"), ("Disc %", 0, "center"),
               ("Amount", 0, "e"), ("", 0, "e"))

    def __init__(self, parent, on_change, on_remove, on_batch=None, on_disc=None):
        super().__init__(parent, style="Card.TFrame")
        self.on_change, self.on_remove, self.on_batch, self.on_disc = on_change, on_remove, on_batch, on_disc
        head = tk.Frame(self, background="#f1f4f6")
        head.pack(fill="x")
        self._columns(head)
        for col, (text, _w, anchor) in enumerate(self.COLUMNS):
            tk.Label(head, text=text, background="#f1f4f6", foreground=theme.MUTED, anchor=anchor,
                     font=(theme.FONT, 9, "bold"), padx=6, pady=5).grid(row=0, column=col, sticky="ew")
        body = tk.Frame(self, background=theme.CARD)
        body.pack(fill="both", expand=True)
        self.canvas = tk.Canvas(body, background=theme.CARD, highlightthickness=0, height=200)
        scroll = ttk.Scrollbar(body, orient="vertical", command=self.canvas.yview)
        self.canvas.configure(yscrollcommand=scroll.set)
        scroll.pack(side="right", fill="y")
        self.canvas.pack(side="left", fill="both", expand=True)
        self.rows = tk.Frame(self.canvas, background=theme.CARD)
        self._window = self.canvas.create_window(0, 0, window=self.rows, anchor="nw")
        self.rows.bind("<Configure>", lambda _e: self.canvas.configure(scrollregion=self.canvas.bbox("all")))
        self.canvas.bind("<Configure>", lambda e: self.canvas.itemconfigure(self._window, width=e.width))
        for widget in (self.canvas, self.rows):
            widget.bind("<MouseWheel>", self._wheel)
        self.row_widgets = []

    def _columns(self, frame):
        frame.columnconfigure(0, weight=1)
        for col, minsize in ((1, 124), (2, 60), (3, 52), (4, 74), (5, 28)):
            frame.columnconfigure(col, minsize=minsize)

    def _wheel(self, event):
        self.canvas.yview_scroll(int(-event.delta / 120), "units")

    @staticmethod
    def amount(line):
        return line["qty"] * line["price"] * (1 - (line.get("disc") or 0) / 100)

    def show(self, lines):
        for child in self.rows.winfo_children():
            child.destroy()
        self.row_widgets = []
        self._columns(self.rows)
        if not lines:
            tk.Label(self.rows, text="No items yet — double-click a product on the left.", background=theme.CARD,
                     foreground=theme.MUTED, pady=18).grid(row=0, column=0, columnspan=6)
        for index, line in enumerate(lines):
            bg = theme.CARD if index % 2 == 0 else "#fafbfc"
            r = index * 2
            name = tk.Frame(self.rows, background=bg)
            name.grid(row=r, column=0, sticky="nsew")
            tk.Label(name, text=line["name"], background=bg, foreground=theme.INK, anchor="w",
                     font=(theme.FONT, 10)).pack(anchor="w", padx=(6, 0), pady=(4, 0))
            batch = tk.Label(name, text=f"Batch {line['batch']}" + (f" · exp {line['expiry']}" if line.get("expiry") else "")
                             + ("  ▾" if self.on_batch else ""), background=bg, foreground=theme.MUTED, anchor="w",
                             font=(theme.FONT, 8), cursor="hand2" if self.on_batch else "")
            batch.pack(anchor="w", padx=(6, 0), pady=(0, 4))
            if self.on_batch:
                batch.bind("<Button-1>", lambda _e, l=line, w=batch: self.on_batch(l, w))
            qty = tk.Frame(self.rows, background=bg)
            qty.grid(row=r, column=1, sticky="nsew")
            inner = tk.Frame(qty, background=bg)
            inner.place(relx=0.5, rely=0.5, anchor="center")
            minus = self._button(inner, "−", lambda l=line: self.on_change(l, -1), bg)
            minus.pack(side="left")
            label = line["label"] + ("s" if line["label"] and line["qty"] != 1 else "")
            count = tk.Label(inner, text=f"{line['qty']} {label}".strip(), background=bg, width=8,
                             font=(theme.FONT, 10, "bold"), foreground=theme.INK)
            count.pack(side="left")
            plus = self._button(inner, "+", lambda l=line: self.on_change(l, 1), bg)
            plus.pack(side="left")
            tk.Label(self.rows, text=inr(line["price"]), background=bg, foreground=theme.INK, anchor="e", padx=6,
                     font=(theme.FONT, 10)).grid(row=r, column=2, sticky="nsew")
            disc_var = tk.StringVar(value=f"{line.get('disc', 0):g}")
            disc_cell = tk.Frame(self.rows, background=bg)
            disc_cell.grid(row=r, column=3, sticky="nsew")
            disc = ttk.Entry(disc_cell, textvariable=disc_var, width=4, justify="center")
            disc.place(relx=0.5, rely=0.5, anchor="center")
            amount = tk.Label(self.rows, text=inr(self.amount(line)), background=bg, foreground=theme.INK, anchor="e",
                              padx=6, font=(theme.FONT, 10, "bold"))
            amount.grid(row=r, column=4, sticky="nsew")
            disc_var.trace_add("write", lambda *_, l=line, v=disc_var, a=amount, e=disc: self._disc_changed(l, v, a, e))
            remove = self._button(self.rows, "✕", lambda l=line: self.on_remove(l), bg, danger=True)
            remove.grid(row=r, column=5, sticky="e", padx=(0, 4))
            tk.Frame(self.rows, background=theme.LINE, height=1).grid(row=r + 1, column=0, columnspan=6, sticky="ew")
            self.row_widgets.append({"line": line, "minus": minus, "plus": plus, "remove": remove, "count": count,
                                     "disc": disc_var, "amount": amount, "batch": batch})
        for widget in self.rows.winfo_children():
            widget.bind("<MouseWheel>", self._wheel)
        self.canvas.yview_moveto(1.0 if lines else 0.0)

    def _disc_changed(self, line, var, amount_label, entry):
        text = var.get().strip()
        try:
            value = float(text) if text else 0.0
        except ValueError:
            entry.configure(foreground=theme.CORAL)
            return
        limit = min(100.0, float(line.get("maxDisc", 100)))
        too_much = not 0 <= value <= limit
        entry.configure(foreground=theme.CORAL if too_much else theme.INK)
        line["disc"] = max(0.0, min(value, limit))
        amount_label.configure(text=inr(self.amount(line)))
        if self.on_disc:
            self.on_disc()

    @staticmethod
    def _button(parent, text, command, bg, danger=False):
        colour = theme.CORAL if danger else theme.GREEN
        return tk.Button(parent, text=text, command=command, width=2, relief="flat", cursor="hand2",
                         background=bg, foreground=colour, activebackground=theme.GREEN_LIGHT,
                         activeforeground=colour, font=(theme.FONT, 11, "bold"), borderwidth=0)


class QuantityDialog(tk.Toplevel):
    """Ask how many strips and/or loose tablets the customer wants, and optionally which batch."""

    AUTO = "Earliest expiry (automatic)"

    def __init__(self, page, product, batch_no=None):
        super().__init__(page)
        self.withdraw()
        self.page, self.product, self.batch_no = page, product, batch_no
        # Return the cursor to the search/scan box when this closes, ready for the next scan.
        self.bind("<Destroy>", lambda e: e.widget is self and page.after_idle(page.focus_search), add="+")
        self.title(f"Add {product['name']}")
        self.transient(page.winfo_toplevel())
        self.configure(background=theme.CARD, padx=22, pady=18)
        self.resizable(False, False)
        per_pack = lookups.pack_size(product)
        self.per_pack = per_pack
        self.strip_price, self.tab_price = lookups.unit_price(product, "pack"), lookups.unit_price(product, "loose")
        units, packs = page.svc.inventory.free_units(product, page.reserved_units())
        self.free_units_, self.free_packs = units, packs
        ttk.Label(self, text=product["name"], style="CardH2.TLabel").grid(row=0, column=0, columnspan=3, sticky="w")
        ttk.Label(self, text=f"{per_pack} tablets per strip · available {lookups.format_stock(units, per_pack)}",
                  style="CardMuted.TLabel").grid(row=1, column=0, columnspan=3, sticky="w", pady=(2, 10))
        self.strips, self.tabs = tk.StringVar(value="1" if packs else "0"), tk.StringVar(value="0" if packs else "1")
        rows = (("Strips", self.strips, max(packs, 0), f"× {inr(self.strip_price)} per strip"),
                ("Loose tablets", self.tabs, max(units, 0), f"× {inr(self.tab_price)} per tablet"))
        self.spins = []
        for r, (label, var, top, hint) in enumerate(rows, start=2):
            ttk.Label(self, text=label, style="Card.TLabel").grid(row=r, column=0, sticky="w", pady=4, padx=(0, 12))
            spin = ttk.Spinbox(self, textvariable=var, from_=0, to=top, width=8, increment=1)
            spin.grid(row=r, column=1, sticky="w", pady=4)
            ttk.Label(self, text=hint, style="CardMuted.TLabel").grid(row=r, column=2, sticky="w", padx=(10, 0))
            var.trace_add("write", lambda *_: self.update_total())
            self.spins.append(spin)
        reserved = page.reserved_units()
        self.batches = {f"Batch {b['batch']} · exp {b['expiry']} · {lookups.format_stock(b['stock'] - reserved.get(b['id'], 0), per_pack)}": b
                        for b in sorted(product["batches"], key=lambda b: b["expiry"])
                        if b["stock"] - reserved.get(b["id"], 0) > 0 and not lookups.is_expired(b["expiry"])}
        scanned = next((k for k, b in self.batches.items() if b["batch"] == batch_no), None)
        self.batch_choice = tk.StringVar(value=scanned or self.AUTO)
        ttk.Label(self, text="Batch", style="Card.TLabel").grid(row=4, column=0, sticky="w", pady=4)
        ttk.Combobox(self, textvariable=self.batch_choice, values=[self.AUTO] + list(self.batches), state="readonly",
                     width=40).grid(row=4, column=1, columnspan=2, sticky="w", pady=4)
        quick = ttk.Frame(self, style="Card.TFrame")
        quick.grid(row=5, column=0, columnspan=3, sticky="w", pady=(6, 0))
        ttk.Label(quick, text="Quick:", style="CardMuted.TLabel").pack(side="left", padx=(0, 6))
        presets = [("1 strip", 1, 0), ("2 strips", 2, 0), ("1 tablet", 0, 1)]
        if per_pack // 2 > 1:
            presets.append((f"{per_pack // 2} tablets", 0, per_pack // 2))
        for text, strips, tabs in presets:
            if (strips <= packs) and (tabs <= units) and (strips or tabs):
                ttk.Button(quick, text=text, command=lambda s=strips, t=tabs: self.preset(s, t)).pack(
                    side="left", padx=(0, 4))
        self.total = ttk.Label(self, text="", style="CardH2.TLabel")
        self.total.grid(row=6, column=0, columnspan=3, sticky="e", pady=(12, 0))
        self.error = ttk.Label(self, text="", style="Bad.TLabel", wraplength=380)
        self.error.grid(row=7, column=0, columnspan=3, sticky="w")
        buttons = ttk.Frame(self, style="Card.TFrame")
        buttons.grid(row=8, column=0, columnspan=3, sticky="e", pady=(10, 0))
        ttk.Button(buttons, text="Cancel", command=self.destroy).pack(side="right", padx=(8, 0))
        self.add_button = ttk.Button(buttons, text="Add to bill", style="Primary.TButton", command=self.submit)
        self.add_button.pack(side="right")
        self.bind("<Return>", lambda _e: self.submit())
        self.bind("<Escape>", lambda _e: self.destroy())
        self.update_total()
        center_on_main(self)
        self.lift()
        first = self.spins[0] if packs else self.spins[1]
        first.focus_set()
        first.selection_range(0, "end")
        self._grab()

    def _grab(self, tries=20):
        try:
            self.grab_set()
        except tk.TclError:
            if tries and self.winfo_exists():
                self.after(50, lambda: self._grab(tries - 1))

    def preset(self, strips, tabs):
        self.strips.set(str(strips))
        self.tabs.set(str(tabs))
        self.submit()

    def counts(self):
        try:
            strips, tabs = int(self.strips.get() or 0), int(self.tabs.get() or 0)
        except ValueError:
            return None
        return (strips, tabs) if strips >= 0 and tabs >= 0 else None

    def update_total(self):
        counts = self.counts()
        if counts is None:
            self.total.configure(text="Enter whole numbers")
            return
        strips, tabs = counts
        self.total.configure(text=f"Total {inr(strips * self.strip_price + tabs * self.tab_price)}")

    def submit(self):
        counts = self.counts()
        if counts is None:
            self.error.configure(text="Enter whole numbers (0 or more).")
            return
        strips, tabs = counts
        if not strips and not tabs:
            self.error.configure(text="Enter at least one strip or tablet.")
            return
        if strips * self.per_pack + tabs > self.free_units_ or strips > self.free_packs:
            self.error.configure(text=f"Only {lookups.format_stock(self.free_units_, self.per_pack)} available.")
            return
        chosen = self.batches.get(self.batch_choice.get())
        batch_no = chosen["batch"] if chosen else self.batch_no
        # Strips first (they must come whole from one batch), then loose tablets from what is left.
        snapshot = [dict(line) for line in self.page.cart]
        pid = self.product["id"]
        ok = (not strips or self.page.add_product(pid, "pack", strips, quiet=True, batch_no=batch_no)) and (
            not tabs or self.page.add_product(pid, "loose", tabs, quiet=True, batch_no=batch_no))
        if not ok:
            self.page.cart[:] = snapshot
            self.page.redraw_cart()
            self.error.configure(text="Not enough stock in whole strips for that combination; "
                                      "try fewer strips or more loose tablets.")
            return
        self.destroy()


def open_customer_form(parent, on_save):
    return FormDialog(parent, "Add customer", [
        ("name", "Name *", "text", None, ""), ("phone", "Phone *", "text", None, ""),
        ("email", "Email", "text", None, ""), ("address", "Address", "text", None, ""),
        ("state", "State", "text", None, ""), ("gstin", "GSTIN", "text", None, ""),
        ("drugLicense", "Drug licence no.", "text", None, "")], on_save, "Save customer")


def open_doctor_form(parent, on_save):
    return FormDialog(parent, "Add doctor", [
        ("name", "Doctor's name *", "text", None, ""), ("specialty", "Specialty", "text", None, ""),
        ("phone", "Phone", "text", None, ""), ("registration", "Registration no.", "text", None, "")],
        on_save, "Save doctor")
