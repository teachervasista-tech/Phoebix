"""Open a file or folder with the system's default app.

The desktop uses os.startfile (Windows) or the browser. The mobile UI registers its own opener with
set_opener(), because on Android only the Flet page can hand a file to another app.
"""
import os
import webbrowser
from pathlib import Path

_opener = None


def set_opener(func):
    """Register func(path) as the way to open files (the Flet UI does this on Android). None restores the default."""
    global _opener
    _opener = func


def open_path(path):
    """Open a file or folder; returns False when nothing on this platform can open it."""
    path = str(path)
    if _opener is not None:
        _opener(path)
        return True
    if hasattr(os, "startfile"):
        os.startfile(path)  # noqa: S606 - opens a local file or folder in its default app
        return True
    return webbrowser.open(Path(path).resolve().as_uri())
