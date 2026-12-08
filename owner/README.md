# Phoebix Owner

The owner's app: every branch of the pharmacy in one place, read from the head-office server
([server/](../server/)). It runs on Android, Windows and the web. A single shop never needs it.

It reads only from the head office, never from a branch. The figures are as fresh as each branch's last push,
and every page says how fresh. Its actions are stock transfers, the central product list and branch staff
accounts.

| Page | What it shows |
|---|---|
| Dashboard | today's sales and bills across branches, what customers owe and what is owed to distributors, each branch's day and when it last sent, the week, stock alerts |
| Branch (tap a branch) | that branch's own dashboard: the same figures, worked out by the same `phoebix_core` code |
| Stock | each product's stock at every branch, matched by central product (else barcode, else name); search; low or expiring only |
| Sales | bills, takings, items, refunds and payment modes per branch for a range of days |
| Transfers | stock sent between branches: asked for, sent, received. New transfer picks two branches and products from the source's stock. The source dispatches it, the destination receives it, both in the branch app. A transfer can be cancelled until it is dispatched |
| Products | the central product list: every branch takes these details, and these prices unless it keeps its own. Owners fill it from a branch (Import from a branch), add products and change them; each product shows its price at every branch. Managers can look but not change it |
| Staff | each branch's accounts. Add staff (cashier or administrator), switch an account off or on, or give it a new password: the temporary password is shown once, to hand over, and the person chooses their own at the first sign-in. Managers look after the staff of their branches |

## Accounts

Vasista Tech creates the account on the server (`bin/admin.dart add-owner`, see the server README). The owner
signs in with the temporary password and must choose their own before seeing anything. An owner sees every
branch. A manager sees only the branches given to them.

The sign-in (session token), the server address and who is signed in are kept with `shared_preferences` so the
app opens signed in. The token is not a password: it stops working after 30 days, or when the password is
changed or reset on the server.

## Run and build

```powershell
cd owner
flutter run -d windows
flutter build apk --release
flutter build windows --release
flutter build web --base-href /owner/       # then: dart run bin/server.dart ... --web ../owner/build/web
```

From Git Bash, put `MSYS_NO_PATHCONV=1` before `flutter build web`, or it rewrites `/owner/` into a Windows
path.

On the web build served by the head office, the server address is the page's own and is not asked for. The
Android and Windows apps ask for it once (`https://`, or `http://localhost` for trying it out).

## Test

```powershell
flutter test
```

The tests run the app against the real server's handler over an in-memory store, through an http `MockClient`.
The app may not import the branch app, the server, SQLite or `dart:io` (see `app/test/layers_test.dart`).
