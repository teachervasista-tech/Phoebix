"""Licence activation window, shown before sign-in when this PC has no valid licence."""
import tkinter as tk
from tkinter import ttk

from ..services.core import ServiceError
from . import theme


class ActivationWindow(tk.Tk):
    """Runs its own mainloop; `activated` is True once a licence was verified."""

    def __init__(self, license_service, message, assets_dir=None):
        super().__init__()
        self.license = license_service
        self.activated = False
        self.title("Phoebix — Activate licence")
        theme.apply_theme(self)
        self._set_icon(assets_dir)
        self.resizable(False, False)
        box = ttk.Frame(self, style="Card.TFrame", padding=(28, 24))
        box.pack(fill="both", expand=True, padx=24, pady=24)
        ttk.Label(box, text="Phoebix", style="Brand.TLabel", background=theme.CARD).grid(row=0, column=0, columnspan=2,
                                                                                        sticky="w")
        ttk.Label(box, text="Activate this computer", style="CardH2.TLabel").grid(row=1, column=0, columnspan=2,
                                                                                  sticky="w", pady=(4, 8))
        self.message = ttk.Label(box, text=message, style="Card.TLabel", wraplength=440, justify="left")
        self.message.grid(row=2, column=0, columnspan=2, sticky="w")
        ttk.Label(box, text="Licence key", style="Card.TLabel").grid(row=3, column=0, sticky="w", pady=(16, 4))
        self.key = tk.StringVar()
        entry = ttk.Entry(box, textvariable=self.key, width=52)
        entry.grid(row=4, column=0, columnspan=2, sticky="ew")
        entry.bind("<Return>", lambda _e: self.activate())
        ttk.Label(box, text=f"Computer ID: {license_service.fingerprint[:12]} · an internet connection is needed "
                            "to activate.", style="CardMuted.TLabel").grid(row=5, column=0, columnspan=2, sticky="w",
                                                                         pady=(6, 0))
        self.error = ttk.Label(box, text="", style="Bad.TLabel", wraplength=440, justify="left")
        self.error.grid(row=6, column=0, columnspan=2, sticky="w", pady=(8, 0))
        buttons = ttk.Frame(box, style="CardFlat.TFrame")
        buttons.grid(row=7, column=0, columnspan=2, sticky="e", pady=(14, 0))
        ttk.Button(buttons, text="Quit", command=self.destroy).pack(side="right", padx=(8, 0))
        self.button = ttk.Button(buttons, text="Activate", style="Primary.TButton", command=self.activate)
        self.button.pack(side="right")
        self.update_idletasks()
        w, h = self.winfo_reqwidth(), self.winfo_reqheight()
        self.geometry(f"+{(self.winfo_screenwidth() - w) // 2}+{(self.winfo_screenheight() - h) // 3}")
        entry.focus_set()

    def _set_icon(self, assets_dir):
        from pathlib import Path
        folder = Path(assets_dir) if assets_dir else Path(__file__).resolve().parents[2] / "assets"
        try:
            if (folder / "phoebix.ico").is_file():
                self.iconbitmap(default=str(folder / "phoebix.ico"))
        except tk.TclError:
            pass

    def activate(self):
        self.error.configure(text="")
        self.button.configure(state="disabled", text="Activating…")
        self.configure(cursor="watch")
        self.update()
        try:
            result = self.license.activate(self.key.get())
        except ServiceError as error:
            self.error.configure(text=str(error))
            return
        finally:
            if self.winfo_exists():
                self.button.configure(state="normal", text="Activate")
                self.configure(cursor="")
        if result["ok"]:
            self.activated = True
            self.destroy()
        else:
            self.error.configure(text=result["message"])
