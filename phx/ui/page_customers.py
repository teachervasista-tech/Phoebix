import tkinter as tk
from tkinter import filedialog, ttk

from ..services import lookups
from ..services.core import ServiceError
from .page_pos import open_customer_form, open_doctor_form
from .page_purchases import export_table
from .theme import DataTable, inr, inr0
from .widgets import FormDialog, Page, ask_amount


class CustomersPage(Page):
    title = "Customers"
    subtitle = "Patients, credit dues and doctors"

    def build(self):
        self.header([("Export CSV", self.export, False), ("Adjust points", self.adjust, False),
                     ("+ New customer", self.add, True)])
        self.notebook = ttk.Notebook(self)
        self.notebook.pack(fill="both", expand=True)
        people = ttk.Frame(self.notebook, padding=(0, 12, 0, 0))
        self.notebook.add(people, text="  Customers  ")
        self.search = tk.StringVar()
        ttk.Entry(people, textvariable=self.search, width=34).pack(anchor="w", pady=(0, 10))
        self.search.trace_add("write", lambda *_: self.fill())
        self.table = DataTable(people, [("name", "Customer", 190, "w"), ("phone", "Phone", 120, "w"),
                                        ("email", "Email", 180, "w"), ("state", "State", 100, "w"),
                                        ("tier", "Tier", 70, "w"), ("points", "Points", 70, "e"),
                                        ("spent", "Total spent", 100, "e"), ("visits", "Visits", 60, "e"),
                                        ("joined", "Joined", 90, "w")], height=18)
        self.table.pack(fill="both", expand=True)

        dues = ttk.Frame(self.notebook, padding=(0, 12, 0, 0))
        self.notebook.add(dues, text="  Credit dues  ")
        self.dues_summary = ttk.Label(dues, text="", style="Muted.TLabel")
        self.dues_summary.pack(anchor="w", pady=(0, 6))
        self.dues = DataTable(dues, [("name", "Customer", 200, "w"), ("phone", "Phone", 120, "w"),
                                     ("bills", "Credit bills", 90, "e"), ("oldest", "Oldest bill", 100, "w"),
                                     ("balance", "Owes", 110, "e")], height=10)
        self.dues.pack(fill="both", expand=True)
        dues_buttons = ttk.Frame(dues)
        dues_buttons.pack(fill="x", pady=(8, 0))
        ttk.Button(dues_buttons, text="Receive payment", style="Primary.TButton", command=self.collect).pack(side="left")
        ttk.Button(dues_buttons, text="Export CSV", command=lambda: export_table(self, self.dues, "phoebix-dues.csv")).pack(
            side="right")
        ttk.Label(dues, text="Payments received", style="H2.TLabel").pack(anchor="w", pady=(12, 4))
        self.received = DataTable(dues, [("date", "Date", 90, "w"), ("name", "Customer", 200, "w"),
                                         ("amount", "Amount", 100, "e"), ("mode", "Mode", 100, "w"),
                                         ("note", "Note", 200, "w"), ("by", "By", 80, "w")], height=5)
        self.received.pack(fill="x")

        doctors = ttk.Frame(self.notebook, padding=(0, 12, 0, 0))
        self.notebook.add(doctors, text="  Doctors  ")
        self.doctors = DataTable(doctors, [("name", "Doctor", 200, "w"), ("specialty", "Specialty", 140, "w"),
                                           ("phone", "Phone", 120, "w"), ("reg", "Registration", 120, "w"),
                                           ("bills", "Bills", 60, "e"), ("value", "Value", 100, "e")], height=14)
        self.doctors.pack(fill="both", expand=True)
        ttk.Button(doctors, text="+ Add doctor", command=self.add_doctor).pack(anchor="w", pady=(8, 0))
        self.customers = []
        self.notebook.bind("<<NotebookTabChanged>>", lambda _e: self.refresh())

    def show_tab(self, index):
        self.notebook.select(index)

    def refresh(self):
        self.customers = self.svc.customers.list()
        self.fill()
        balances = self.svc.credit.balances()
        self.dues.set_rows([(b["customer"]["id"], (b["customer"]["name"], b["customer"]["phone"], b["creditBills"],
                                                  b["oldest"] or "—", inr(b["balance"])),
                             "warn" if b["balance"] > 0 else None) for b in balances])
        self.dues_summary.configure(text=f"Customers owe {inr(sum(max(0, b['balance']) for b in balances))} in total. "
                                         "Credit bills are made by choosing 'Credit' at checkout.")
        self.received.set_rows([(str(p["id"]), (p["date"], p["partyName"], inr(p["amount"]), p["mode"], p["note"],
                                               p["createdBy"]), None) for p in self.svc.credit.payments()])
        self.doctors.set_rows([(d["id"], (d["name"], d["specialty"] or "—", d["phone"] or "—", d["registration"] or "—",
                                          d["bills"], inr0(d["value"])), None) for d in self.svc.doctors.summary()])

    def select(self, customer_id):
        self.show_tab(0)
        self.search.set("")
        if self.table.tree.exists(customer_id):
            self.table.tree.selection_set(customer_id)
            self.table.tree.see(customer_id)

    def fill(self):
        text = self.search.get().strip().lower()
        rows = [(c["id"], (c["name"], c["phone"], c["email"], c["state"] or "—", c["tier"], c["points"],
                           inr0(c["spent"]), c["visits"], c["joined"]), None)
                for c in self.customers if not text or text in f"{c['name']} {c['phone']} {c['email']}".lower()]
        self.table.set_rows(rows)

    def add(self):
        def save(values):
            customer = self.svc.customers.add(values)
            self.app.toast(f"{customer['name']} added.")
            self.refresh()
        open_customer_form(self, save)

    def add_doctor(self):
        def save(values):
            doctor = self.svc.doctors.add(values)
            self.app.toast(f"Dr {doctor['name']} added.")
            self.refresh()
        open_doctor_form(self, save)

    def collect(self):
        customer_id = self.dues.selected()
        balance = next((b for b in self.svc.credit.balances() if b["customer"]["id"] == customer_id), None)
        if not balance:
            self.app.toast("Select a customer with dues first.")
            return

        def save(values):
            self.svc.credit.collect(customer_id, values["amount"], values["mode"], values["note"])
            self.app.toast(f"Payment from {balance['customer']['name']} recorded.")
            self.refresh()
        ask_amount(self, f"Receive from {balance['customer']['name']}", "Amount received (₹) *", save,
                   note=f"Owes {inr(balance['balance'])}", default=f"{max(0, balance['balance']):.2f}",
                   modes=list(lookups.LEDGER_MODES))

    def adjust(self):
        customer = next((c for c in self.customers if c["id"] == self.table.selected()), None)
        if not customer:
            self.app.toast("Select a customer first.")
            return

        def save(values):
            try:
                delta = int(values["delta"])
            except ValueError:
                raise ServiceError("Enter a whole number of points (negative to deduct).") from None
            self.svc.customers.adjust_points(customer["id"], delta)
            self.refresh()
        FormDialog(self, "Adjust points", [
            ("customer", "Customer", "readonly", None, f"{customer['name']} ({customer['points']} pts)"),
            ("delta", "Points to add / deduct", "text", None, "0")], save, "Apply",
            note="Administrators only. Use a negative number to deduct.")

    def export(self):
        path = filedialog.asksaveasfilename(parent=self, defaultextension=".csv", initialfile="phoebix-customers.csv",
                                            filetypes=[("CSV", "*.csv")])
        if path:
            self.svc.reports.export_customers(path)
            self.app.toast(f"Saved {path}")
