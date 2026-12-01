"""The service methods a paired device may call. Nothing outside this list is reachable from the network.

Left out on purpose: anything that reads or writes files on the PC by path (backup.restore, backup.save_settings,
purchases.read_bill_file, reports.export_*), background jobs (backup.run, auto_backup*), the licence and the
device list itself. Devices send file contents instead (purchases.read_bill_data, a prescription as
{"name", "data"}) and receive CSV text (reports.csv_text).

Keep this in step with the mobile pages: each page should call only methods listed here.
"""
ALLOWED = {
    "auth": {"login", "logout", "change_password"},
    "users": {"list", "create", "update"},
    "settings": {"store", "bank", "rules", "save_store", "save_bank"},
    "inventory": {"add_product", "alert_note", "alerts", "allocate", "free_units", "link_barcode", "lookup_scan",
                  "manufacturers", "medicine_info", "pick_batch", "products", "receive_stock", "set_limits",
                  "set_pack", "substitutes", "update_product"},
    "customers": {"add", "adjust_points", "list"},
    "loyalty": {"add_offer", "delete_offer", "offers", "rules", "save_rules", "stats", "toggle_offer",
                "toggle_rule", "usable_offers"},
    "billing": {"attachment", "cancel", "checkout", "invoice", "quote", "repeat_request", "return_items",
                "returnable", "returns", "sale", "sales", "sales_with_prescription"},
    "doctors": {"add", "list", "summary"},
    "credit": {"balances", "collect", "payments", "total_due"},
    "purchases": {"add_distributor", "assign_barcodes", "cancel", "distributor_payments", "distributor_summary",
                  "distributors", "import_lines", "labels_for_products", "labels_for_purchase", "pay_distributor",
                  "preview", "purchase", "purchases", "read_bill_data", "return_candidates",
                  "return_to_distributor", "returns", "save", "summaries"},
    "shifts": {"close", "current", "history", "open", "summary"},
    "search": {"search"},
    "payments": {"check", "is_configured", "start"},
    "backup": {"settings", "warning", "list_backups", "backup_now"},
    "reports": {"dashboard", "gst_report", "payments_report", "profit_report", "purchases_report", "reports",
                "returns_report", "sales_report", "stock_report", "csv_text"},
}

# Callable before signing in (every other call needs a signed-in user on that device).
WITHOUT_SIGN_IN = {("auth", "login")}


def allowed(service, method):
    return method in ALLOWED.get(service, ())
