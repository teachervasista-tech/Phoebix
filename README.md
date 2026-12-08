# Phoebix

Pharmacy billing, stock and GST for Indian pharmacies, for Windows and Android.

The repository is a Dart workspace: one `flutter pub get` (in any member) resolves them all, with one
`pubspec.lock` at the top.

| Folder | What |
|---|---|
| [app/](app/) | The Phoebix app for each shop or branch, Windows and Android |
| [packages/phoebix_core/](packages/phoebix_core/) | Business rules and models (GST, money, packs, barcodes, validation): pure Dart |
| [packages/phoebix_ui_kit/](packages/phoebix_ui_kit/) | The look and the building blocks every screen uses: theme, page frame, tables |
| [packages/phoebix_sync_protocol/](packages/phoebix_sync_protocol/) | What a branch and the head office say to each other: pure Dart |
| [server/](server/) | The head-office server that branches of a pharmacy group send to |
| [docs/multi-branch/](docs/multi-branch/) | The design for several branches with an owner app |

- [app/README.md](app/README.md): how the code is organised, and how to run and test it;
- [app/store/PLAY_RELEASE.md](app/store/PLAY_RELEASE.md): building the Windows installer and the Google Play
  release.

Phoebix 2.0 replaced an earlier Python app, which was removed from this repository after the Flutter app took
over. It is still in the git history before that removal.
