"""Invoice preview window with print (via the default browser) and save-as-HTML."""
import os
import tempfile
import tkinter as tk
import webbrowser
from tkinter import filedialog, ttk

from . import theme
from ..services.printing import disc_text, invoice_html, qty_text  # noqa: F401 - shared builders
from .theme import inr
from .widgets import center_on_main


def print_invoice(inv):
    """Open the invoice in the browser with its print dialog."""
    handle, path = tempfile.mkstemp(suffix=".html", prefix="phoebix-invoice-")
    with os.fdopen(handle, "w", encoding="utf-8") as stream:
        stream.write(invoice_html(inv) + "<script>window.onload=()=>window.print()</script>")
    webbrowser.open(f"file:///{path}")


class InvoiceWindow(tk.Toplevel):
    def __init__(self, parent, inv):
        super().__init__(parent)
        self.withdraw()  # shown centred over the main window below
        self.transient(parent.winfo_toplevel())
        self.inv = inv
        self.title(f"Invoice {inv['sale']['id']}")
        self.configure(background=theme.CARD)
        text = tk.Text(self, wrap="word", font=("Consolas", 10), background=theme.CARD, relief="flat", padx=16, pady=12)
        text.pack(fill="both", expand=True)
        text.insert("1.0", self.render_text())
        text.configure(state="disabled")
        bar = ttk.Frame(self, padding=10)
        bar.pack(fill="x")
        ttk.Button(bar, text="Close", command=self.destroy).pack(side="right")
        ttk.Button(bar, text="Save as HTML", command=self.save).pack(side="right", padx=6)
        ttk.Button(bar, text="Print", style="Primary.TButton", command=self.print).pack(side="right")
        for attachment in inv.get("attachments") or []:
            ttk.Button(bar, text="📎 Prescription", command=lambda a=attachment["id"]: self.open_rx(a)).pack(side="left")
        self.bind("<Control-p>", lambda _e: self.print())
        self.bind("<Escape>", lambda _e: self.destroy())
        center_on_main(self, 560, 640)
        self.lift()
        self.focus_set()

    def render_text(self):
        inv, sale, store = self.inv, self.inv["sale"], self.inv["store"]
        t, w = sale["totals"], 52
        out = [store["name"].center(w), inv["title"].center(w), "-" * w,
               f"{sale['id']}   {sale['date']}   {sale['payment']} ({sale['status']})",
               f"Customer : {sale['customerName']}"]
        if sale.get("doctorName"):
            out.append(f"Doctor   : Dr {sale['doctorName']}")
        out += [f"Billed by: {(sale['soldBy'] or {}).get('name', '—')}", "-" * w]
        for l in inv["lines"]:
            out.append(f"{l['name'][:28]:<28}{qty_text(l):>10} x {l['price']:>8.2f}")
            disc = f"  disc {l['disc']:g}%" if l.get("disc") else ""
            out.append(f"   batch {l['batch']}  exp {l['expiry']}  GST {l['gst']}%{disc}  {l['taxable'] + l['tax']:>10.2f}")
        out += ["-" * w, f"{'Subtotal':<30}{inr(t['subtotal']):>22}", f"{'Discount':<30}{'-' + inr(t['discount']):>22}"]
        if inv["intra"]:
            out += [f"{'CGST':<30}{inr(sum(l['cgst'] for l in inv['lines'])):>22}",
                    f"{'SGST':<30}{inr(sum(l['sgst'] for l in inv['lines'])):>22}"]
        else:
            out.append(f"{'IGST':<30}{inr(sum(l['igst'] for l in inv['lines'])):>22}")
        out += [f"{'Points redeemed':<30}{'-' + inr(t['redeem']):>22}", f"{'TOTAL':<30}{inr(t['total']):>22}", "",
                f"Points earned: {sale['earned']}"]
        bank = inv["bank"]
        if inv["hasBank"]:
            out += ["", "Pay to:", f"  {bank['accountHolder']} — {bank['bankName']}",
                    f"  A/c {bank['accountNumber']}  IFSC {bank['ifsc']}", f"  UPI {bank['upiId']}"]
        return "\n".join(out)

    def print(self):
        print_invoice(self.inv)

    def open_rx(self, attachment_id):
        from .dialogs import open_attachment
        open_attachment(self, self._root().services, attachment_id)

    def save(self):
        path = filedialog.asksaveasfilename(parent=self, defaultextension=".html",
                                            initialfile=f"{self.inv['sale']['id']}.html", filetypes=[("HTML", "*.html")])
        if path:
            with open(path, "w", encoding="utf-8") as stream:
                stream.write(invoice_html(self.inv))
