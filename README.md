# Phoebix — Pharmacy desktop application

A native Windows desktop app for Indian pharmacies: GST billing, batch/expiry inventory, customers, loyalty points & offers, reports, PhonePe payments, user logins and bank details for payments.

There is **no server and no browser**. Phoebix is one process (`Phoebix.exe`) that talks to a local SQLite file, so it works fully offline (only PhonePe payments need internet).

## Architecture

Strict layers; dependencies point downward only.

```
phx/ui        Tkinter screens. Only calls services. No SQL, no business rules.
phx/services  Application use-cases: auth, billing, payments, inventory, customers,
              loyalty, reports. Enforces roles, orchestrates units of work.
phx/domain    Pure business rules: GST/discount/points maths, validation, password hashing.
              No I/O.
phx/data      SQLite schema, repositories, unit of work. The only code that imports sqlite3.
main.py       Composition root: builds Database -> Services -> UI.
```

| Layer | May import | Must not import |
|---|---|---|
| `ui` | `services` | `data`, `domain`, `sqlite3` |
| `services` | `domain`, `data` | `ui`, `tkinter`, `sqlite3` |
| `domain` | standard library only | `data`, `services`, `ui` |
| `data` | `sqlite3` | `domain`, `services`, `ui` |

`tests/test_layers.py` fails if any of these rules is broken. Checkout (stock, points, invoice number, sale) runs in a single SQLite transaction through `Database.unit_of_work()`.

## Run

Build once (Python 3.10+ is needed on the build PC only), then double-click the result:

```powershell
build_exe.bat
dist\Phoebix.exe
```

From source: `python main.py`. Run the tests with `python -m unittest discover -s tests -t .`.

The database and `.env` live in `%LOCALAPPDATA%\Phoebix\` when run as the exe (`data\phoebix_desktop.sqlite3`), or in the project folder when run from source. Set `PHOEBIX_DB_PATH` to use another file. This edition uses a new database file; data from the earlier web edition is not imported.

### Rebuilding with a fresh database

To reset the database and start fresh:

```powershell
rebuild_fresh.bat
```

Or manually set the environment variable before running:

```powershell
set PHOEBIX_RESET_DB=1
dist\Phoebix.exe
```

This deletes the existing database and associated WAL files, then creates a fresh one with default sample data on next run.

## Sign-in and users

| Login ID | Password | Role |
|---|---|---|
| `admin` | `admin123` | Administrator |
| `cashier` | `cashier123` | Staff |

Both must choose a new password at first sign-in (or set `PHOEBIX_ADMIN_PASSWORD` in `.env` before the first start). Passwords are PBKDF2-SHA256 hashes; five wrong attempts lock a login ID for one minute.

- Every sale records the signed-in login ID (`Sold by`), shown on invoices, reports and CSV exports. It comes from the session, never from a form.
- Only administrators manage users, bank details, reward rules/offers and point adjustments. These rules are enforced in the service layer, not just by disabling buttons.

### Role-based access

**Administrator** sees all features:
- Dashboard, New Sale, Inventory, Customers, Rewards & Offers, Reports, Users, Settings

**Cashier (Staff)** sees only:
- Dashboard, New Sale, Inventory, Customers, Reports

Settings, Rewards & Offers, and Users management are restricted to administrators.

## Features

- **Dashboard**: sales snapshot, what customers owe you and what you owe distributors, alerts for low stock, near-expiry / expired stock and distributor payments due.
- **New Sale (F1)**: several bills open at once in tabs, search by name / salt / manufacturer or scan, earliest-expiry batch picking (or choose the batch), per-line discount limited by each medicine's maximum discount, bill discount, offers, points, patient and doctor, back-dated bills (administrators), prescription attachment, substitutes by composition (Alt+S), medicine info with purchase history (Ctrl+I), Cash / Credit / UPI / Card, save (Ctrl+S) or save and print (Ctrl+P). *Available to all users.*
- **Purchases (F2)**: distributor bills typed line by line or imported from the distributor's CSV with column mapping; batch, expiry, quantity + free, rate, line and cash discount, extra discount, credit-note adjustment, cash or credit. Saving adds stock batch by batch and records the cost; barcode labels can be printed (products without a barcode get an in-store EAN-13). Returns to distributors (expired, near-expiry, damaged) become credit notes. Distributors list shows purchases, outstanding and credit notes; administrators record payments made. Administrators can cancel a wrongly entered bill if its stock is untouched.
- **Inventory**: batches and expiry, low-stock and near-expiry filters, add product (with manufacturer and composition), receive stock, medicine info, label printing, CSV export. *Available to all users.*
- **Customers**: profiles, tiers, points; credit dues with "Receive payment"; doctors. *Available to all users.*
- **Reports (Ctrl+F1)**: overview with gross profit; sales bills with open/print, return items, repeat bill, prescription, cancel (administrators); returns; stock valued at cost, price and MRP; GST output vs input by rate; payments and dues; pharmacist shifts. Every table exports to CSV; right-click a column heading to show or hide columns.
- **Shifts**: each pharmacist starts a shift with the cash in the drawer and ends it with a count; Phoebix shows the expected cash and the difference.
- **Global search (Ctrl+Space)**: menus, medicines, compositions, customers, doctors, distributors, manufacturers, sales and purchase bills, and a calculator. **Ctrl+L** lists every shortcut.

Upgrading keeps your data: the new tables and columns are added to an existing database on first start. Prescriptions are stored inside the database, so they are included in backups. Importing bills straight from an email inbox and sending bills by SMS are not included (they need an email or SMS provider account).
- **Rewards & Offers** (admin only): earn/redeem rules, bonus toggles, percentage or fixed offers.
- **Users** (admin only): create users, manage roles, reset passwords.
- **Settings** (admin only): store profile and the bank account payments are made to (printed as "Pay to" on invoices).

## PhonePe payments

UPI and card use PhonePe Standard Checkout. Phoebix creates the order, opens PhonePe's payment page in your browser, then polls the order status every few seconds (or use **Check payment status**). The sale, stock and points are written only after PhonePe confirms the order is `COMPLETED` for the exact invoice amount. If stock changed while the customer was paying, the order is marked for reconciliation instead of silently selling.

1. Get the Client ID, Client Secret and Client Version from the PhonePe Business dashboard.
2. Copy `.env.example` to `.env` (in `%LOCALAPPDATA%\Phoebix\` for the exe) and fill them in.
3. Restart Phoebix. For live payments set `PHONEPE_ENV=production`.

This has not been run against a live PhonePe account yet; test in the sandbox first.
