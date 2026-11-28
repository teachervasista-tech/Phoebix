"""Phoebix desktop application (package `phx`).

Layers (dependencies point downward only):
    ui        -> services
    services  -> domain, data
    domain    -> nothing (pure business rules, no I/O)
    data      -> sqlite3 only
"""
APP_NAME = "Phoebix"
# Release version: shown in the exe's file properties, the installer and the release file names.
# Raise it for every release that goes to customers (the installer uses it to upgrade in place).
__version__ = "1.1.0"
