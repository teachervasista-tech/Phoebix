# Phoebix

Pharmacy billing, stock and GST for Indian pharmacies. One Dart codebase for the Windows desktop app and the
Android app (Google Play). The Windows PC keeps the shop's data; phones and tablets pair with it and work on it
over the shop Wi-Fi. Phoebix 2.0 replaced an earlier Python app.

## Layers

| Folder | What | May not import |
|---|---|---|
| `lib/data` | SQLite schema and queries (drift) | Flutter, services, api, hub, ui |
| `lib/services` | Use cases over domain + data | Flutter, api, hub, ui |
| `lib/api` | What the UI talks to: local services or the PC hub | ui, hub |
| `lib/hub` | PC-side server for paired phones | Flutter, ui |
| `lib/print` | Invoices and barcode labels as PDF | Flutter, data, services, api, hub, ui |
| `lib/platform` | App folders, opening files, the Windows close hook | |
| `lib/ui` | Screens | data, services, hub |

Two shared packages sit beside the app, in `../packages`, so the owner app and the head-office server can
use them too:

| Package | What | May not import |
|---|---|---|
| `phoebix_core` | Pure business rules and models (GST, packs, barcodes, validation) | Flutter, `dart:io`, the app |
| `phoebix_ui_kit` | Theme, page frame, panels, tables, date range bar, stat tiles | `dart:io`, sqlite3, the app |

`lib/ui/widgets.dart` and `lib/ui/tables.dart` re-export the kit and add what needs the app's state or API
(`guard`, `showForm`, `Loader`, `exportRows`), so screens import them as before.

`test/layers_test.dart` fails if a rule is broken.

## Parity with the Python app

`../packages/phoebix_core/test/fixtures/domain_parity.json` holds cases recorded from the Python app's business
rules before it was removed. `domain_parity_test.dart` beside it checks the Dart rules give the same results and error messages (money
may differ by at most 1 paisa, because Dart works in whole paise). The fixtures are fixed now: when a rule
changes on purpose, update its case by hand.

## Working on it

```powershell
cd app
flutter analyze
flutter test
flutter run -d windows

cd ..\packages\phoebix_core
dart test          # the business rules and the parity cases
```

Useful run options:

| Option | What it does |
|---|---|
| `--dart-define=PHOEBIX_DEMO=true` | A new database starts with demo products, customers and bills |
| `--dart-define=PHOEBIX_MODE=phone` | Phone mode on Windows: pair with a PC window to try phones |
| `--dart-define=PHOEBIX_ENFORCE_LICENSE=true` | Require the Keygen licence in a debug build (release builds always do) |
| `PHOEBIX_DB_PATH` (environment) | Use another database file; backups go next to it |

## Releasing

See [store/PLAY_RELEASE.md](store/PLAY_RELEASE.md). In short:

```powershell
powershell -ExecutionPolicy Bypass -File tool\release_windows.ps1   # installer, portable zip, checksums
powershell -ExecutionPolicy Bypass -File tool\make_upload_key.ps1   # once: the Play upload key
powershell -ExecutionPolicy Bypass -File tool\release_android.ps1   # the .aab for Google Play
python tool/make_icons.py                                           # after changing assets/phoebix.png
```
