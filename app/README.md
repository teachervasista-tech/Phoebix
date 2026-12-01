# Phoebix (Flutter)

One Dart codebase for the Windows desktop app and the Android app (Google Play). It replaces the Python app in
the repository root, which stays as the reference spec until this app passes the same tests.

## Layers

| Folder | What | May not import |
|---|---|---|
| `lib/domain` | Pure business rules (GST, packs, barcodes, validation) | Flutter, `dart:io`, any other layer |
| `lib/data` | SQLite schema and queries (drift) | Flutter, services, api, hub, ui |
| `lib/services` | Use cases over domain + data | Flutter, api, hub, ui |
| `lib/api` | What the UI talks to: local services or the PC hub | ui, hub |
| `lib/hub` | PC-side server for paired phones | Flutter, ui |
| `lib/ui` | Screens | data, services, hub |

`test/layers_test.dart` fails if a rule is broken.

## Parity with the Python app

`tools/parity/export_fixtures.py` (repository root) runs fixed cases through the Python rules and writes
`test/fixtures/domain_parity.json`. The Dart tests must give the same results and error messages; money may
differ by at most 1 paisa because Dart works in whole paise.

```powershell
python tools/parity/export_fixtures.py   # from the repository root, after changing a Python rule
cd app
flutter analyze
flutter test
flutter run -d windows
```

Android builds need the SDK licences accepted once: `flutter doctor --android-licenses`.
