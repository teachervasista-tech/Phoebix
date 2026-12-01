"""Printable documents (invoice, barcode label sheet) as standalone HTML, shared by the desktop and mobile UIs."""
import html

from ..domain.money import inr, inr0  # noqa: F401 - inr0 re-exported for the UIs
from . import lookups


def qty_text(line):
    """'10 tab', '2 strip' or plain '3' — old invoices have no unit label."""
    return f"{line['qty']} {line.get('unitLabel', '')}".strip()


def disc_text(line):
    """'5%' for a discounted line, '—' otherwise (older bills have no discount field)."""
    return f"{line['disc']:g}%" if line.get("disc") else "—"


def invoice_html(inv):
    sale, store, bank, customer = inv["sale"], inv["store"], inv["bank"], inv["customer"]
    esc = html.escape
    rows = "".join(
        f"<tr><td>{esc(l['name'])}<br><small>HSN {esc(l['hsn'])} · Batch {esc(l['batch'])} · Exp {esc(l['expiry'])}</small></td>"
        f"<td class=r>{esc(qty_text(l))}</td><td class=r>{inr(l['price'])}</td>"
        f"<td class=r>{disc_text(l)}</td>"
        f"<td class=r>{l['gst']}%</td>"
        f"<td class=r>{inr(l['taxable'])}</td><td class=r>{inr(l['taxable'] + l['tax'])}</td></tr>" for l in inv["lines"])
    doctor = f"<br>Doctor: Dr {esc(sale['doctorName'])}" if sale.get("doctorName") else ""
    returns = "".join(f"<p><small>Returned {esc(r['date'])} ({esc(r['id'])}): {inr(r['total'])} · {esc(r['refundMode'])}"
                      f"</small></p>" for r in inv.get("returns") or [])
    tax_rows = (f"<tr><td>CGST</td><td class=r>{inr(sum(l['cgst'] for l in inv['lines']))}</td></tr>"
                f"<tr><td>SGST</td><td class=r>{inr(sum(l['sgst'] for l in inv['lines']))}</td></tr>" if inv["intra"] else
                f"<tr><td>IGST</td><td class=r>{inr(sum(l['igst'] for l in inv['lines']))}</td></tr>")
    t = sale["totals"]
    bank_block = ""
    if inv["hasBank"]:
        bank_block = ("<h4>Pay to</h4><p>" + "<br>".join(esc(x) for x in [
            bank["accountHolder"], f"{bank['bankName']} {bank['branch']}".strip(),
            f"A/c {bank['accountNumber']} ({bank['accountType']})" if bank["accountNumber"] else "",
            f"IFSC {bank['ifsc']}" if bank["ifsc"] else "", f"UPI {bank['upiId']}" if bank["upiId"] else ""] if x) + "</p>")
    who = (sale["soldBy"] or {}).get("name", "")
    return f"""<!doctype html><meta charset=utf-8><title>{esc(sale['id'])}</title>
<style>body{{font:14px Segoe UI,Arial;margin:32px;color:#202b35}}table{{border-collapse:collapse;width:100%}}
td,th{{padding:6px;border-bottom:1px solid #e9edf0;text-align:left}}.r{{text-align:right}}small{{color:#87919c}}
h2{{margin:0}}.tot{{width:300px;margin-left:auto}}</style>
<h2>{esc(store['name'])}</h2><p>{esc(store['address'])} {esc(store['city'])} {esc(store['state'])} {esc(store['pincode'])}<br>
Ph {esc(store['phone'])} · GSTIN {esc(store['gstin'] or '—')} · DL {esc(store['drugLicense'] or '—')}</p>
<h3>{esc(inv['title'])}</h3>
<p><b>{esc(sale['id'])}</b> · {esc(sale['date'])} · {esc(sale['payment'])} ({esc(sale['status'])})<br>
Customer: {esc(sale['customerName'])}{(' · ' + esc(customer['phone'])) if customer else ''}
{(' · GSTIN ' + esc(customer['gstin'])) if customer and customer['gstin'] else ''}{doctor}<br>Billed by: {esc(who)}</p>
<table><tr><th>Item</th><th class=r>Qty</th><th class=r>Rate</th><th class=r>Disc</th><th class=r>GST</th><th class=r>Taxable</th><th class=r>Amount</th></tr>{rows}</table>
<table class=tot><tr><td>Subtotal</td><td class=r>{inr(t['subtotal'])}</td></tr><tr><td>Discount</td><td class=r>−{inr(t['discount'])}</td></tr>
{tax_rows}<tr><td>Points redeemed</td><td class=r>−{inr(t['redeem'])}</td></tr>
<tr><td><b>Total</b></td><td class=r><b>{inr(t['total'])}</b></td></tr></table>
<p>Points earned: {sale['earned']}</p>{returns}{bank_block}<p><small>Thank you for choosing {esc(store['name'])}.</small></p>"""


MAX_LABELS = 600


def barcode_svg(code, module=1.6, height=38):
    """Bars for an EAN-13; other (manufacturer) codes are printed as text only."""
    try:
        bits = lookups.ean13_modules(code)
    except ValueError:
        return f"<div class=code>{html.escape(code)}</div>"
    width = len(bits) * module
    bars = "".join(f'<rect x="{i * module:.2f}" y="0" width="{module:.2f}" height="{height}"/>'
                   for i, bit in enumerate(bits) if bit == "1")
    digits = code[1:] if len(code) == 14 else code
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width:.0f}" height="{height + 12}" '
            f'viewBox="0 0 {width:.2f} {height + 12}">{bars}'
            f'<text x="{width / 2:.1f}" y="{height + 11}" font-size="10" text-anchor="middle" '
            f'font-family="Consolas,monospace">{digits}</text></svg>')


def labels_html(store_name, labels):
    cells, count = [], 0
    for label in labels:
        for _ in range(max(1, int(label.get("copies") or 1))):
            if count >= MAX_LABELS:
                break
            count += 1
            cells.append(
                f"<div class=label><b>{html.escape(label['name'][:34])}</b>"
                f"{barcode_svg(label['barcode']) if label['barcode'] else '<div class=code>no barcode</div>'}"
                f"<small>B {html.escape(label['batch'] or '—')} · Exp {html.escape(label['expiry'] or '—')} · "
                f"MRP {inr(label['mrp'])}</small><small>{html.escape(store_name)}</small></div>")
    return f"""<!doctype html><meta charset=utf-8><title>Barcode labels</title>
<style>@page{{margin:8mm}}body{{font:11px Segoe UI,Arial;margin:0}}.grid{{display:flex;flex-wrap:wrap;gap:4mm}}
.label{{width:48mm;height:30mm;border:1px dashed #bbb;padding:2mm;box-sizing:border-box;display:flex;
flex-direction:column;align-items:center;justify-content:space-between;overflow:hidden;page-break-inside:avoid}}
.label b{{font-size:10px;white-space:nowrap;overflow:hidden;max-width:100%}}small{{font-size:8px;color:#333}}
.code{{font:12px Consolas,monospace}}@media print{{.label{{border-color:#eee}}}}</style>
<div class=grid>{''.join(cells)}</div>{'<p>Only the first %d labels are shown.</p>' % MAX_LABELS if count >= MAX_LABELS else ''}"""
