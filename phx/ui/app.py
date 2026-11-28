"""Main window: sign-in flow, sidebar navigation, page hosting, keyboard shortcuts, search and shifts."""
import tkinter as tk
from tkinter import messagebox, ttk

from ..services.core import ServiceError
from ..services.container import Services
from . import theme
from .login import LoginFrame, force_password_change
from .page_customers import CustomersPage
from .page_dashboard import DashboardPage
from .page_inventory import InventoryPage
from .page_pos import PosPage
from .page_purchases import PurchasesPage
from .page_reports import ReportsPage
from .page_rewards import RewardsPage
from .page_settings import SettingsPage
from .page_users import UsersPage
from .invoice import InvoiceWindow, print_invoice
from .theme import inr
from .widgets import FormDialog, install_native_dialog_centering

PAGES = [("dashboard", "▦  Dashboard", DashboardPage), ("pos", "🧾  New Sale  F1", PosPage),
         ("purchases", "📦  Purchases  F2", PurchasesPage),
         ("inventory", "💊  Inventory", InventoryPage), ("customers", "👥  Customers", CustomersPage),
         ("rewards", "🎁  Rewards & Offers", RewardsPage), ("reports", "📊  Reports", ReportsPage),
         ("users", "🔑  Users", UsersPage), ("settings", "⚙  Settings", SettingsPage)]

# key sequence -> (action name, handled by the visible page first?)
SHORTCUTS = {"<F1>": "sale", "<F2>": "purchase", "<Control-F1>": "sales_report", "<Control-F2>": "purchase_report",
             "<Control-space>": "search", "<Control-l>": "shortcuts", "<Control-s>": "save", "<Control-p>": "print",
             "<Control-t>": "new_tab", "<Control-w>": "close_tab", "<Control-Tab>": "next_tab", "<Alt-s>": "subs",
             "<Control-i>": "info", "<Alt-e>": "rx", "<Alt-f>": "summary", "<Alt-c>": "customer", "<Alt-d>": "doctor",
             "<F3>": "search_box", "<Control-o>": "import", "<Control-Return>": "add_line"}
PAGE_ACTIONS = {"search_box": "search"}


class PhoebixApp(tk.Tk):
    def __init__(self, services: Services, assets_dir=None):
        super().__init__()
        self.services = services
        self.set_icon(assets_dir)
        self.title("Phoebix — Pharmacy")
        self.geometry("1320x820")
        self.minsize(1080, 680)
        theme.apply_theme(self)
        install_native_dialog_centering()
        self._body = None
        self._pages, self._nav, self._current = {}, {}, None
        self._toast_job = None
        self.protocol("WM_DELETE_WINDOW", self.on_close)
        self.bind_shortcuts()
        self.show_login()
        self._licence_result = None
        if getattr(self.services, "license", None):
            from ..services.license_config import RECHECK_SECONDS
            self._recheck_ms = RECHECK_SECONDS * 1000
            self.after(self._recheck_ms, self.recheck_licence)

    # ---- licence ----------------------------------------------------------
    def recheck_licence(self):
        """Every few hours: renew the machine file online in the background, then verify it here."""
        import threading
        licence = self.services.license

        def work():
            try:
                licence.refresh()
            finally:
                self._licence_result = licence.status()
        threading.Thread(target=work, daemon=True).start()
        self.after(1000, self._licence_checked)

    def _licence_checked(self):
        if self._licence_result is None:
            self.after(1000, self._licence_checked)
            return
        result, self._licence_result = self._licence_result, None
        if result["ok"]:
            self.after(self._recheck_ms, self.recheck_licence)
            return
        messagebox.showerror("Phoebix licence", f"{result['message']}\n\nPhoebix will now close. Your data is safe.",
                             parent=self)
        self.on_close()

    def set_icon(self, assets_dir):
        """Use the Phoebix logo for this window and every dialog (instead of the Tk/Python feather)."""
        from pathlib import Path
        folder = Path(assets_dir) if assets_dir else Path(__file__).resolve().parents[2] / "assets"
        ico, png = folder / "phoebix.ico", folder / "phoebix-64.png"
        try:
            if ico.is_file():
                self.iconbitmap(default=str(ico))  # default= applies to all later Toplevels too
            elif png.is_file():
                self._icon_image = tk.PhotoImage(file=str(png))
                self.iconphoto(True, self._icon_image)
        except tk.TclError:
            pass  # a missing/unreadable icon must never stop the app

    def report_callback_exception(self, exc, value, tb):
        """The windowed exe has no console, so show unexpected errors instead of dropping them."""
        import traceback
        traceback.print_exception(exc, value, tb)
        messagebox.showerror("Phoebix", f"Something went wrong:\n\n{value}", parent=self)

    def on_close(self, backup=True):
        """Take a closing backup (if enabled), then exit. Kept synchronous so the copy finishes."""
        if backup:
            self.title("Phoebix — saving backup…")
            self.update_idletasks()
            self.services.backup.auto_backup("close", force=True)
        self.destroy()

    # ---- keyboard shortcuts ----------------------------------------------
    def bind_shortcuts(self):
        for sequence, action in SHORTCUTS.items():
            self.bind_all(sequence, lambda e, a=action: self.on_shortcut(a))
            if sequence.startswith(("<Control-", "<Alt-")) and sequence[-2].isalpha() and sequence[-3] == "-":
                upper = sequence[:-2] + sequence[-2].upper() + ">"  # same shortcut with Caps Lock on
                self.bind_all(upper, lambda e, a=action: self.on_shortcut(a))

    def on_shortcut(self, action):
        """Global actions first, then the visible page's own (save, print, tabs…). Ignored behind a dialog."""
        if self.services.session.user is None or not self._nav or self.grab_current() is not None:
            return None
        if action == "sale":
            if self._current == "pos":
                self._pages["pos"].new_tab()
            else:
                self.navigate("pos")
        elif action == "purchase":
            self.navigate("purchases")
            if self._current == "purchases":
                self._pages["purchases"].show_tab("entry")
        elif action == "sales_report":
            self.navigate("reports")
            if self._current == "reports":
                self._pages["reports"].show_tab("sales")
        elif action == "purchase_report":
            self.navigate("purchases")
            if self._current == "purchases":
                self._pages["purchases"].show_tab("list")
        elif action == "search":
            from .dialogs import GlobalSearch
            GlobalSearch(self)
        elif action == "shortcuts":
            from .dialogs import ShortcutsDialog
            ShortcutsDialog(self)
        else:
            page = self._pages.get(self._current)
            handler = getattr(page, "shortcut", None)
            if not (handler and handler(PAGE_ACTIONS.get(action, action))):
                return None
        return "break"

    # ---- sign-in flow -------------------------------------------------
    def show_login(self):
        self._reset_body()
        self._pages.clear()
        self._nav.clear()
        self._body = LoginFrame(self, self.services, self.after_login)
        self._body.pack(fill="both", expand=True)

    def after_login(self, user):
        if user["mustChangePassword"]:
            force_password_change(self, self.services, self.show_shell, self.sign_out)
        else:
            self.show_shell()

    def sign_out(self):
        self.services.auth.logout()
        self.show_login()

    def _reset_body(self):
        if self._body is not None:
            self._body.destroy()
            self._body = None

    # ---- shell ---------------------------------------------------------
    def show_shell(self):
        self._reset_body()
        user = self.services.session.user
        shell = ttk.Frame(self)
        shell.pack(fill="both", expand=True)
        self._body = shell
        side = ttk.Frame(shell, style="Side.TFrame", padding=(14, 22, 14, 14), width=230)
        side.pack(side="left", fill="y")
        side.pack_propagate(False)
        ttk.Label(side, text="Phoebix", style="Brand.TLabel").pack(anchor="w", padx=8)
        store = self.services.settings.store()
        ttk.Label(side, text=f"{store['name']} · {store['branch']}", style="Side.TLabel", wraplength=190).pack(
            anchor="w", padx=8, pady=(2, 18))
        self._nav.clear()
        for key, label, page_class in PAGES:
            if page_class.admin_only and not self.services.session.is_admin:
                continue
            button = ttk.Button(side, text=label, style="Nav.TButton", command=lambda k=key: self.navigate(k))
            button.pack(fill="x", pady=1)
            self._nav[key] = button
        ttk.Button(side, text="🔍  Search  Ctrl+Space", style="Nav.TButton",
                   command=lambda: self.on_shortcut("search")).pack(fill="x", pady=(10, 1))
        ttk.Label(side, text="").pack(expand=True)
        self.shift_label = ttk.Label(side, text="", style="Side.TLabel", justify="left", wraplength=190)
        self.shift_label.pack(anchor="w", padx=8, pady=(0, 4))
        self.shift_button = ttk.Button(side, text="Start shift", command=self.toggle_shift)
        self.shift_button.pack(fill="x", pady=(0, 10))
        ttk.Label(side, text=f"{user['name']}\n@{user['username']} · {user['role']}", style="Side.TLabel",
                  justify="left").pack(anchor="w", padx=8, pady=(0, 8))
        ttk.Button(side, text="Sign out", command=self.sign_out).pack(fill="x")
        self.content = ttk.Frame(shell)
        self.content.pack(side="left", fill="both", expand=True)
        self.status = ttk.Label(self.content, text="", style="Muted.TLabel", padding=(28, 4))
        self.status.pack(side="bottom", fill="x")
        self._host = ttk.Frame(self.content)
        self._host.pack(fill="both", expand=True)
        self._current = None
        self.show_shift()
        self.navigate("dashboard")

    def menu_entries(self):
        return [(key, label) for key, label, _cls in PAGES if key in self._nav]

    def navigate(self, key):
        page_class = next((c for k, _l, c in PAGES if k == key), None)
        if page_class is None or key not in self._nav:
            # Admin-only pages have no menu entry for staff; refuse direct navigation too.
            self.toast("Only an administrator can open that page.")
            return
        if self._current:
            self._pages[self._current].pack_forget()
            self._nav[self._current].configure(style="Nav.TButton")
        if key not in self._pages:
            self._pages[key] = page_class(self._host, self)
        self._current = key
        self._nav[key].configure(style="NavActive.TButton")
        self._pages[key].pack(fill="both", expand=True)
        self._pages[key].refresh()

    def refresh_pages(self, *keys):
        """Mark other pages stale so they reload when next shown (the visible one reloads now)."""
        for key, page in self._pages.items():
            if key == self._current:
                page.refresh()

    # ---- shifts ----------------------------------------------------------
    def show_shift(self):
        shift = self.services.shifts.current()
        if shift:
            self.shift_label.configure(text=f"Shift open since {shift['openedAt'][11:16]}\n"
                                            f"opening cash {inr(shift['openingCash'])}")
            self.shift_button.configure(text="End shift")
        else:
            self.shift_label.configure(text="No shift open")
            self.shift_button.configure(text="Start shift")

    def toggle_shift(self):
        if self.services.shifts.current():
            self.end_shift()
        else:
            def save(values):
                self.services.shifts.open(values["amount"])
                self.show_shift()
                self.toast("Shift started. Bills you make are tracked against it.")
            FormDialog(self, "Start shift", [("amount", "Cash in drawer now (₹)", "text", None, "0")], save, "Start",
                       note="Count the cash in the drawer before you start billing.")

    def end_shift(self):
        figures = self.services.shifts.summary()
        modes = ", ".join(f"{m} {inr(v)}" for m, v in sorted(figures["byMode"].items())) or "no sales"

        def save(values):
            closed = self.services.shifts.close(values["amount"], values.get("note", ""))
            self.show_shift()
            diff = closed["difference"]
            verdict = "Cash matches." if abs(diff) < 0.5 else (f"Cash is {'over' if diff > 0 else 'short'} by "
                                                                  f"{inr(abs(diff))}.")
            messagebox.showinfo("Shift closed", f"{closed['bills']} bills · {inr(closed['sales'])}\n"
                                                f"Expected cash {inr(closed['expectedCash'])} · counted "
                                                f"{inr(closed['shift']['closingCash'])}\n\n{verdict}", parent=self)
        FormDialog(self, "End shift", [("amount", "Cash counted in drawer (₹)", "text", None, ""),
                                       ("note", "Note", "text", None, "")], save, "End shift",
                   note=(f"{figures['bills']} bills ({modes}). Opening cash {inr(figures['shift']['openingCash'])}, "
                         f"cash refunds {inr(figures['cashRefunds'])}, dues collected in cash {inr(figures['collected'])}, "
                         f"cash paid to distributors {inr(figures['paidOut'])}.\nExpected in drawer: "
                         f"{inr(figures['expectedCash'])}"))

    # ---- helpers used by pages ----------------------------------------
    def toast(self, message):
        self.status.configure(text=message)
        if self._toast_job:
            self.after_cancel(self._toast_job)
        self._toast_job = self.after(5000, lambda: self.status.configure(text=""))

    def open_invoice(self, sale_id):
        from .widgets import guarded
        ok, invoice = guarded(self, lambda: self.services.billing.invoice(sale_id))
        if ok:
            InvoiceWindow(self, invoice)

    def print_invoice(self, sale_id):
        from .widgets import guarded
        ok, invoice = guarded(self, lambda: self.services.billing.invoice(sale_id))
        if ok:
            print_invoice(invoice)

    def repeat_bill(self, repeat):
        self.navigate("pos")
        self._pages["pos"].load_repeat(repeat)

    def open_search_result(self, result):
        """What Enter does on a global-search result."""
        kind, key = result["kind"], result["id"]
        try:
            if kind == "menu":
                self.navigate(key)
            elif kind == "calc":
                self.clipboard_clear()
                self.clipboard_append(key)
                self.toast(f"{result['title']} — copied to the clipboard.")
            elif kind == "product":
                from .dialogs import MedicineInfoDialog
                on_add = None
                if self._current == "pos":
                    on_add = self._pages["pos"].pick_product
                MedicineInfoDialog(self, self, key, on_add=on_add)
            elif kind == "customer":
                self.navigate("customers")
                self._pages["customers"].select(key)
            elif kind == "doctor":
                self.navigate("customers")
                self._pages["customers"].show_tab(2)
            elif kind == "distributor":
                self.navigate("purchases")
                self._pages["purchases"].show_tab("distributors")
            elif kind == "manufacturer":
                self.navigate("inventory")
                self._pages["inventory"].show_search(key)
            elif kind == "sale":
                self.open_invoice(key)
            elif kind == "purchase":
                from .page_purchases import PurchaseView
                self.navigate("purchases")
                PurchaseView(self, self._pages["purchases"], self.services.purchases.purchase(key))
        except ServiceError as error:
            messagebox.showerror("Phoebix", str(error), parent=self)
