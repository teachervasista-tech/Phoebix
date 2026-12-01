"""Printable barcode label sheet (EAN-13 bars drawn as SVG), opened in the browser to print."""
import os
import tempfile
import webbrowser

from ..services.printing import MAX_LABELS, barcode_svg, labels_html  # noqa: F401 - shared builders


def print_labels(store_name, labels):
    handle, path = tempfile.mkstemp(suffix=".html", prefix="phoebix-labels-")
    with os.fdopen(handle, "w", encoding="utf-8") as stream:
        stream.write(labels_html(store_name, labels) + "<script>window.onload=()=>window.print()</script>")
    webbrowser.open(f"file:///{path}")
    return path
