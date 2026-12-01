import os
import tkinter as tk
from tkinter import filedialog, messagebox, ttk

from ..platform.files import open_path
from ..services import lookups
from . import theme
from .theme import DataTable, card
from .widgets import Modal, Page, ScrollFrame, guarded

STORE_FIELDS = [("name", "Store name"), ("branch", "Branch"), ("address", "Address"), ("city", "City"),
                ("state", "State"), ("pincode", "PIN code"), ("phone", "Phone"), ("gstin", "GSTIN"),
                ("drugLicense", "Drug licence no."), ("invoicePrefix", "Invoice prefix")]
BANK_FIELDS = [("accountHolder", "Account holder"), ("bankName", "Bank name"), ("branch", "Branch"),
               ("accountNumber", "Account number"), ("ifsc", "IFSC"), ("upiId", "UPI ID")]


class SettingsPage(Page):
    title = "Settings"
    subtitle = "Store profile, bank account for payments, and backups · administrators only"
    admin_only = True

    def build(self):
        self.header()
        self.scroller = ScrollFrame(self)
        self.scroller.pack(fill="both", expand=True)
        body = self.scroller.inner
        body.configure(padding=(0, 0, 12, 12))
        for column in (0, 1):
            body.columnconfigure(column, weight=1, uniform="s")
        self.store_vars = self.panel(body, 0, "Store profile", STORE_FIELDS, self.save_store)
        self.bank_vars = self.panel(body, 1, "Bank details for payments", BANK_FIELDS, self.save_bank, bank=True)
        self.backup_panel(body)
        self.licence_text = None
        if self.svc.license:
            self.licence_panel(body)
        self.devices_box = None
        if self.svc.hub:
            self.devices_panel(body)

    # ---- licence ---------------------------------------------------------
    def licence_panel(self, parent):
        box = card(parent)
        box.grid(row=2, column=0, columnspan=2, sticky="new", pady=(12, 0))
        ttk.Label(box, text="Licence", style="CardH2.TLabel").pack(anchor="w")
        self.licence_text = ttk.Label(box, text="", style="Card.TLabel", wraplength=760, justify="left")
        self.licence_text.pack(anchor="w", pady=(4, 0))
        buttons = ttk.Frame(box, style="CardFlat.TFrame")
        buttons.pack(anchor="e", pady=(10, 0))
        ttk.Button(buttons, text="Deactivate this computer…", command=self.deactivate_licence).pack(side="left",
                                                                                                padx=(0, 6))
        ttk.Button(buttons, text="Check licence now", style="Primary.TButton", command=self.check_licence).pack(
            side="left")

    def refresh_licence(self, status=None):
        if not self.licence_text:
            return
        s = status or self.svc.license.status()
        renew = (s.get("renewBy") or "")[:10]
        expiry = (s.get("licenseExpiry") or "")[:10]
        lines = [("✔ Licensed" if s["ok"] else "✖ " + s["message"]) + (f" · {s['licenseName']}" if s.get("licenseName") else ""),
                 f"Licence key {s['keyHint'] or '—'} · computer ID {s['fingerprint']}",
                 f"Licence valid until {expiry or 'no expiry'} · works offline until {renew or '—'} · last online check "
                 f"{(s.get('lastOnline') or 'never')[:16].replace('T', ' ')}"]
        self.licence_text.configure(text="\n".join(lines))

    def check_licence(self):
        self.configure(cursor="watch")
        self.update_idletasks()
        try:
            online = self.svc.license.refresh()["online"]
            status = self.svc.license.status()
        finally:
            self.configure(cursor="")
        self.refresh_licence(status)
        self.app.toast("Licence checked online." if online else "Could not reach the licence server; using the "
                                                                "saved licence.")

    def deactivate_licence(self):
        if not messagebox.askyesno(
                "Deactivate this computer",
                "Release this computer's licence so it can be activated on another computer?\n\n"
                "Phoebix will close and will ask for the licence key the next time it is opened here. Needs internet.",
                icon="warning", parent=self.winfo_toplevel()):
            return
        ok, _ = guarded(self, lambda: self.svc.license.deactivate())
        if ok:
            messagebox.showinfo("Phoebix", "This computer has been deactivated. Phoebix will now close.",
                                parent=self.winfo_toplevel())
            self.app.on_close()

    # ---- mobile devices (LAN hub) ----------------------------------------
    def devices_panel(self, parent):
        box = self.devices_box = card(parent)
        box.grid(row=3, column=0, columnspan=2, sticky="new", pady=(12, 0))
        box.columnconfigure(0, weight=1)
        ttk.Label(box, text="Phones & tablets", style="CardH2.TLabel").grid(row=0, column=0, sticky="w")
        ttk.Label(box, text="Let the Phoebix Android app work on this shop's data over the shop Wi-Fi. This PC stays "
                            "the master copy: bills made on a phone appear here at once. Keep Phoebix open on this PC "
                            "while phones are in use.", style="CardMuted.TLabel", wraplength=760,
                  justify="left").grid(row=1, column=0, sticky="w", pady=(2, 6))
        row = ttk.Frame(box, style="Card.TFrame")
        row.grid(row=2, column=0, sticky="w")
        self.hub_enabled = tk.BooleanVar(value=False)
        self.hub_port = tk.StringVar()
        ttk.Checkbutton(row, text="Allow phones and tablets", variable=self.hub_enabled).pack(side="left")
        ttk.Label(row, text="Port", style="Card.TLabel").pack(side="left", padx=(16, 6))
        ttk.Entry(row, textvariable=self.hub_port, width=7).pack(side="left")
        ttk.Button(row, text="Save", command=self.save_hub).pack(side="left", padx=(10, 0))
        self.hub_status = ttk.Label(box, text="", style="Card.TLabel", wraplength=760, justify="left")
        self.hub_status.grid(row=3, column=0, sticky="w", pady=(6, 6))
        self.device_table = DataTable(box, [("name", "Device", 220, "w"), ("paired", "Paired", 140, "w"),
                                            ("seen", "Last used", 140, "w"), ("state", "Status", 100, "w")], height=4)
        self.device_table.grid(row=4, column=0, sticky="ew")
        buttons = ttk.Frame(box, style="Card.TFrame")
        buttons.grid(row=5, column=0, sticky="e", pady=(10, 0))
        ttk.Button(buttons, text="Remove device", command=self.remove_device).pack(side="left", padx=(0, 6))
        ttk.Button(buttons, text="Pair a phone or tablet…", style="Primary.TButton",
                   command=self.pair_device).pack(side="left")

    def refresh_devices(self):
        if not self.devices_box:
            return
        settings = self.svc.devices.hub_settings()
        self.hub_enabled.set(settings["enabled"])
        self.hub_port.set(str(settings["port"]))
        status = self.svc.hub.status()
        if status["running"]:
            text = (f"✔ Ready for phones at {status['address']}:{status['port']}. If Windows asks, allow Phoebix "
                    f"on private networks.")
        elif status["error"]:
            text = "✖ " + status["error"]
        else:
            text = "Off. Phones and tablets cannot connect."
        self.hub_status.configure(text=text)

        def stamp(value):
            return (value or "—")[:16].replace("T", " ")

        self.device_table.set_rows([
            (str(d["id"]), (d["name"], stamp(d["createdAt"]), stamp(d["lastSeen"]),
                            "Removed" if d["revokedAt"] else "Active"), "muted" if d["revokedAt"] else None)
            for d in self.svc.devices.list()])

    def save_hub(self):
        ok, _ = guarded(self, lambda: self.svc.devices.save_hub_settings(
            {"enabled": self.hub_enabled.get(), "port": self.hub_port.get()}))
        if ok:
            status = self.svc.hub.apply()
            self.app.toast("Phones & tablets are on." if status["running"] else
                           status["error"] or "Phones & tablets are off.")
            self.refresh_devices()

    def remove_device(self):
        selected = self.device_table.selected()
        if not selected:
            self.app.toast("Select a device first.")
            return
        if not messagebox.askyesno("Remove device", "Remove this device? It stops working at once and must be "
                                   "paired again to use Phoebix.", parent=self.winfo_toplevel()):
            return
        ok, _ = guarded(self, lambda: self.svc.devices.revoke(int(selected)))
        if ok:
            self.svc.hub.forget_device(int(selected))
            self.refresh_devices()

    def pair_device(self):
        if not self.svc.hub.status()["running"]:
            self.app.toast("Tick 'Allow phones and tablets' and Save first.")
            return
        ok, pairing = guarded(self, self.svc.devices.start_pairing)
        if ok:
            PairingDialog(self, pairing, self.svc.hub.pairing_link(pairing["code"]), self.on_paired)

    def on_paired(self, paired):
        self.refresh_devices()
        if paired:
            self.app.toast("Device paired.")

    # ---- backup & restore ----------------------------------------------
    def backup_panel(self, parent):
        box = card(parent)
        box.grid(row=1, column=0, columnspan=2, sticky="new", pady=(12, 0))
        box.columnconfigure(1, weight=1)
        ttk.Label(box, text="Backup & Restore", style="CardH2.TLabel").grid(row=0, column=0, columnspan=3, sticky="w")
        ttk.Label(box, text="Backups are taken automatically on start (once a day) and when Phoebix closes. "
                            "For a cloud copy, choose a folder inside Google Drive or OneDrive on this PC — "
                            "their desktop app uploads it.", style="CardMuted.TLabel", wraplength=760,
                  justify="left").grid(row=1, column=0, columnspan=3, sticky="w", pady=(2, 6))
        self.backup_vars = {k: tk.StringVar() for k in ("localDir", "cloudDir", "keep")}
        self.backup_auto = tk.BooleanVar(value=True)
        rows = [("localDir", "Local backup folder"), ("cloudDir", "Cloud-synced folder (optional)")]
        for row, (key, label) in enumerate(rows, start=2):
            ttk.Label(box, text=label, style="Card.TLabel").grid(row=row, column=0, sticky="w", pady=4, padx=(0, 12))
            ttk.Entry(box, textvariable=self.backup_vars[key]).grid(row=row, column=1, sticky="ew", pady=4)
            ttk.Button(box, text="Browse…", command=lambda k=key: self.pick_folder(k)).grid(row=row, column=2, padx=(6, 0))
        ttk.Label(box, text="Backups to keep", style="Card.TLabel").grid(row=4, column=0, sticky="w", pady=4)
        keep_row = ttk.Frame(box, style="Card.TFrame")
        keep_row.grid(row=4, column=1, sticky="w")
        ttk.Entry(keep_row, textvariable=self.backup_vars["keep"], width=6).pack(side="left")
        ttk.Checkbutton(keep_row, text="Automatic backups", variable=self.backup_auto).pack(side="left", padx=12)
        self.cloud_hint = ttk.Label(box, text="", style="CardMuted.TLabel", wraplength=760, justify="left")
        self.cloud_hint.grid(row=5, column=0, columnspan=3, sticky="w")
        self.backup_status = ttk.Label(box, text="", style="Card.TLabel", wraplength=760, justify="left")
        self.backup_status.grid(row=6, column=0, columnspan=3, sticky="w", pady=(6, 0))
        buttons = ttk.Frame(box, style="Card.TFrame")
        buttons.grid(row=7, column=0, columnspan=3, sticky="e", pady=(10, 0))
        ttk.Button(buttons, text="Restore from backup…", command=self.restore_backup).pack(side="left", padx=(0, 6))
        ttk.Button(buttons, text="Open backup folder", command=self.open_backup_folder).pack(side="left", padx=(0, 6))
        ttk.Button(buttons, text="Backup now", command=self.backup_now).pack(side="left", padx=(0, 6))
        ttk.Button(buttons, text="Save", style="Primary.TButton", command=self.save_backup).pack(side="left")

    def refresh_backup(self):
        s = self.svc.backup.settings()
        self.backup_vars["localDir"].set(s["localDir"] or s["effectiveLocalDir"])
        self.backup_vars["cloudDir"].set(s["cloudDir"])
        self.backup_vars["keep"].set(str(s["keep"]))
        self.backup_auto.set(bool(s.get("auto", True)))
        suggestions = self.svc.backup.cloud_suggestions()
        self.cloud_hint.configure(text=("Suggested cloud folder: " + suggestions[0]) if suggestions and not s["cloudDir"]
                                  else ("" if s["cloudDir"] else
                                        "No Google Drive / OneDrive folder found on this PC. Install the Drive or "
                                        "OneDrive desktop app, then choose a folder inside it."))
        last = s.get("lastOk") or "never"
        status = s.get("lastStatus") or "—"
        self.backup_status.configure(text=f"Last successful backup: {last.replace('T', ' ')}   ·   Last result: {status}")

    def pick_folder(self, key):
        path = filedialog.askdirectory(parent=self, initialdir=self.backup_vars[key].get() or None,
                                       title="Choose backup folder")
        if path:
            self.backup_vars[key].set(os.path.normpath(path))

    def backup_values(self):
        return {"localDir": self.backup_vars["localDir"].get(), "cloudDir": self.backup_vars["cloudDir"].get(),
                "keep": self.backup_vars["keep"].get(), "auto": self.backup_auto.get()}

    def save_backup(self):
        ok, _ = guarded(self, lambda: self.svc.backup.save_settings(self.backup_values()))
        if ok:
            self.app.toast("Backup settings saved.")
            self.refresh_backup()

    def backup_now(self):
        ok, _ = guarded(self, lambda: self.svc.backup.save_settings(self.backup_values()))
        if not ok:
            return
        self.configure(cursor="watch")
        self.update_idletasks()
        try:
            ok, result = guarded(self, lambda: self.svc.backup.backup_now())
        finally:
            self.configure(cursor="")
        if ok:
            if result["cloudError"]:
                messagebox.showwarning("Phoebix", f"Saved locally:\n{result['file']}\n\nCloud copy failed:\n"
                                       f"{result['cloudError']}", parent=self.winfo_toplevel())
            else:
                self.app.toast(f"Backup saved: {result['file']}" + (" (and cloud folder)" if result["cloudFile"] else ""))
        self.refresh_backup()

    def open_backup_folder(self):
        folder = self.svc.backup.settings()["effectiveLocalDir"]
        if os.path.isdir(folder):
            open_path(folder)
        else:
            self.app.toast("No backups have been saved yet.")

    def restore_backup(self):
        folder = self.svc.backup.settings()["effectiveLocalDir"]
        path = filedialog.askopenfilename(parent=self, title="Choose a Phoebix backup",
                                          initialdir=folder if os.path.isdir(folder) else None,
                                          filetypes=[("Phoebix backup", "*.zip *.sqlite3"), ("All files", "*.*")])
        if not path:
            return
        if not messagebox.askyesno(
                "Restore backup",
                f"Replace ALL current data with this backup?\n\n{os.path.basename(path)}\n\n"
                "A safety backup of the current data is taken first. Phoebix will close afterwards; "
                "open it again to continue.", icon="warning", parent=self.winfo_toplevel()):
            return
        ok, result = guarded(self, lambda: self.svc.backup.restore(path))
        if ok:
            messagebox.showinfo("Phoebix", "Backup restored. Phoebix will now close — please open it again.\n\n"
                                f"Safety backup of the previous data:\n{result['safetyBackup']}",
                                parent=self.winfo_toplevel())
            self.app.on_close(backup=False)

    def panel(self, parent, column, title, fields, command, bank=False):
        box = card(parent)
        box.grid(row=0, column=column, sticky="new", padx=(0 if column == 0 else 12, 0))
        ttk.Label(box, text=title, style="CardH2.TLabel").grid(row=0, column=0, columnspan=2, sticky="w")
        variables = {}
        for row, (key, label) in enumerate(fields, start=1):
            ttk.Label(box, text=label, style="Card.TLabel").grid(row=row, column=0, sticky="w", pady=4, padx=(0, 12))
            variables[key] = tk.StringVar()
            ttk.Entry(box, textvariable=variables[key], width=32).grid(row=row, column=1, sticky="ew", pady=4)
        row = len(fields) + 1
        if bank:
            ttk.Label(box, text="Account type", style="Card.TLabel").grid(row=row, column=0, sticky="w", pady=4)
            variables["accountType"] = tk.StringVar(value="Current")
            ttk.Combobox(box, textvariable=variables["accountType"], values=list(lookups.ACCOUNT_TYPES),
                         state="readonly").grid(row=row, column=1, sticky="ew", pady=4)
            row += 1
            self.bank_note = ttk.Label(box, text="", style="CardMuted.TLabel", wraplength=340)
            self.bank_note.grid(row=row, column=0, columnspan=2, sticky="w")
            row += 1
        button = ttk.Button(box, text="Save", style="Primary.TButton", command=command)
        button.grid(row=row, column=0, columnspan=2, sticky="e", pady=(12, 0))
        if bank:
            self.bank_button = button
        box.columnconfigure(1, weight=1)
        return variables

    def refresh(self):
        for key, value in self.svc.settings.store().items():
            if key in self.store_vars:
                self.store_vars[key].set(value)
        for key, value in self.svc.settings.bank().items():
            if key in self.bank_vars:
                self.bank_vars[key].set(value)
        self.refresh_backup()
        self.refresh_licence()
        self.refresh_devices()
        self.bank_note.configure(text="Shown on invoices as 'Pay to'.")

    def save_store(self):
        ok, _ = guarded(self, lambda: self.svc.settings.save_store({k: v.get() for k, v in self.store_vars.items()}))
        if ok:
            self.app.toast("Store profile saved.")

    def save_bank(self):
        ok, _ = guarded(self, lambda: self.svc.settings.save_bank({k: v.get() for k, v in self.bank_vars.items()}))
        if ok:
            self.app.toast("Bank details saved.")
            self.refresh()


class PairingDialog(Modal):
    """Shows the one-time pairing QR code and closes by itself once a device has used it."""

    def __init__(self, page, pairing, link, on_done):
        super().__init__(page, "Pair a phone or tablet")
        self.page, self.on_done, self.paired, self.closed = page, on_done, False, False
        self.known = {d["id"] for d in page.svc.devices.list()}
        ttk.Label(self, text="Pair a phone or tablet", style="CardH2.TLabel").pack(anchor="w")
        ttk.Label(self, text="1. Connect the phone to this shop's Wi-Fi.\n2. Open the Phoebix app and tap "
                             "'Pair with PC'.\n3. Scan this code.", style="Card.TLabel",
                  justify="left").pack(anchor="w", pady=(6, 10))
        self.image = qr_image(link)
        if self.image:
            ttk.Label(self, image=self.image, style="Card.TLabel").pack(pady=(0, 8))
        else:
            ttk.Label(self, text="Install the 'segno' package to show a QR code. Meanwhile, paste this into the app:",
                      style="CardMuted.TLabel", wraplength=420).pack(anchor="w")
        link_box = ttk.Entry(self, width=60)
        link_box.insert(0, link)
        link_box.configure(state="readonly")
        link_box.pack(fill="x")
        ttk.Label(self, text=f"The code works once, until {pairing['expiresAt'][11:16]}.",
                  style="CardMuted.TLabel").pack(anchor="w", pady=(6, 10))
        ttk.Button(self, text="Close", command=self.close).pack(anchor="e")
        self.protocol("WM_DELETE_WINDOW", self.close)
        self.bind("<Escape>", lambda _e: self.close())
        self.show()
        self._timer = self.after(2000, self.poll)

    def poll(self):
        if self.closed:
            return
        if {d["id"] for d in self.page.svc.devices.list()} - self.known:
            self.paired = True
            self.close()
            return
        self._timer = self.after(2000, self.poll)

    def close(self):
        if self.closed:
            return
        self.closed = True
        self.after_cancel(self._timer)
        if not self.paired:
            guarded(self.page, self.page.svc.devices.cancel_pairing)
        self.destroy()
        self.on_done(self.paired)


def qr_image(text, scale=6):
    """A Tk image of a QR code for text, or None when segno is not installed."""
    try:
        import segno
    except ImportError:
        return None
    import base64
    import io
    buffer = io.BytesIO()
    segno.make(text, error="m").save(buffer, kind="png", scale=scale, border=2)
    return tk.PhotoImage(data=base64.b64encode(buffer.getvalue()))
