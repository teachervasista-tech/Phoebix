"""Printable barcode label sheet (EAN-13 bars drawn as SVG), opened in the browser to print."""
import html
import os
import tempfile
import webbrowser

from ..services import lookups
from .theme import inr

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


def print_labels(store_name, labels):
    handle, path = tempfile.mkstemp(suffix=".html", prefix="phoebix-labels-")
    with os.fdopen(handle, "w", encoding="utf-8") as stream:
        stream.write(labels_html(store_name, labels) + "<script>window.onload=()=>window.print()</script>")
    webbrowser.open(f"file:///{path}")
    return path
