# Phoebix

Pharmacy billing, stock and GST for Indian pharmacies. One Dart codebase for the Windows desktop app and the
Android app (Google Play). The Windows PC keeps the shop's data; phones and tablets pair with it and work on it
over the shop Wi-Fi. Phoebix 2.0 replaced an earlier Python app.

## Layers

| Folder | What | May not import |
|---|---|---|
| `lib/domain` | Pure business rules (GST, packs, barcodes, validation) | Flutter, `dart:io`, any other layer |
| `lib/data` | SQLite schema and queries (drift) | Flutter, services, api, hub, ui |
| `lib/services` | Use cases over domain + data | Flutter, api, hub, ui |
| `lib/api` | What the UI talks to: local services or the PC hub | ui, hub |
| `lib/hub` | PC-side server for paired phones | Flutter, ui |
| `lib/print` | Invoices and barcode labels as PDF | Flutter, data, services, api, hub, ui |
| `lib/platform` | App folders, opening files, the Windows close hook | |
| `lib/ui` | Screens | data, services, hub |

`test/layers_test.dart` fails if a rule is broken.

## Parity with the Python app

`test/fixtures/domain_parity.json` holds cases recorded from the Python app's business rules before it was
removed. `test/domain_parity_test.dart` checks the Dart rules give the same results and error messages (money
may differ by at most 1 paisa, because Dart works in whole paise). The fixtures are fixed now: when a rule
changes on purpose, update its case by hand.

## Working on it

```powershell
cd app
flutter analyze
flutter test
flutter run -d windows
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

## Video tour

[tool/video/tour.dart](tool/video/tour.dart) drives the desktop app (and the phone look) over a demo shop and saves
a 1080p frame sequence with captions; [tool/video/encode.ps1](tool/video/encode.ps1) turns it into an MP4 with the
encoder built into Windows. It takes about 7 minutes, and nothing needs installing:

```powershell
$env:PHOEBIX_VIDEO_OUT = "$env:TEMP\phoebix-frames"; flutter test tool/video/tour.dart
powershell -ExecutionPolicy Bypass -File tool\video\encode.ps1 -Frames $env:PHOEBIX_VIDEO_OUT -Out ..\video\Phoebix-tour.mp4
```

`chapters.txt` in the frames folder has the timestamps for the YouTube description. The tour reads the screens by
their labels: when a label it uses changes, the run stops at that step (set `PHOEBIX_VIDEO_TRACE` to a file to
log each step). The video ends on a contact card for a demo or to buy (Vasista Technologies' logo is
[tool/video/vasista.png](tool/video/vasista.png)), held 12 seconds so YouTube's end screen fits over it.
