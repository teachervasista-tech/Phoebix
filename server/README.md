# Phoebix head-office server

Branches of a pharmacy group enrol here with a one-time code, then push what changes in their database. The owner
app ([owner/](../owner/)) signs in here and reads figures across the branches. A single shop never uses it.

Everything is kept in one SQLite file: pharmacy groups (orgs), enrolment codes, branches, the latest state of each
record every branch has sent, and owner-app accounts and sign-ins. Only hashes of enrolment codes, branch tokens,
passwords and session tokens are stored.

The owner's figures are worked out from what the branches pushed, with the same `phoebix_core` code the branch's
own dashboard runs (`lib/books.dart`), so an owner sees the branch's numbers as of its last push.

## Run it

```powershell
cd server
dart run bin/server.dart --db hq.sqlite3 --port 8080 --web ../owner/build/web
```

`--web` serves the owner app's web build at `/owner/`, on the same address as the API, so a browser needs no
CORS. Build it with `flutter build web --base-href /owner/` in `owner/`.

It serves plain HTTP on `127.0.0.1`. In production put a TLS reverse proxy in front of it (Caddy, nginx) and give
branches the `https://` address: the branch app refuses a head office that is not `https://`, except
`http://localhost` for trying it out. [deploy/](../deploy/) does this with Docker and Caddy on one Linux server.

Two more options:
- `--push-subject mailto:support@example.com` (or an `https://` address) is the contact browser push services see.
  Without it alerts still show in the owner app, but are not sent as notifications.
- `--backup-dir /var/lib/phoebix/backups` keeps a copy of the database each day (`hq-YYYY-MM-DD.sqlite3`, the
  newest 14). Without it, back the file up like any SQLite file: `sqlite3 hq.sqlite3 ".backup hq-copy.sqlite3"`
  is safe while the server runs.

## Alerts

The server raises alerts from what the branches push, and once a minute on its own:
- **No sync:** a branch has sent nothing for 3 hours, between 08:00 and 22:00 India time. Closes at its next push.
- **Expiring and expired stock:** a batch with stock near or past its expiry. Looked at again each day.
- **Low stock:** a product at or under its reorder level (only products with one). Closes when restocked.
- **A bill cancelled** and **a large refund** (₹1,000 or more unless an owner sets another amount; 0: never).

Each person sees the alerts of the branches they see. New ones go to every browser they turned notifications on
in (owner app → Alerts), as Web Push: one notification per alert, or one for all of them when more than three
arrive together. The VAPID keys are made on first use and kept in the database. Browsers allow push only on
`https://` (or `localhost`).

## Pharmacies and codes

Only for pharmacies whose Keygen licence carries the `MULTI_BRANCH` entitlement (the branch app checks it before
it sends a code):

```powershell
dart run bin/admin.dart --db hq.sqlite3 create-org "Sri Sai Pharmacy"           # gives the org id
dart run bin/admin.dart --db hq.sqlite3 enrol-code ORG_ID --branch KPHB          # one branch, valid 24 h
dart run bin/admin.dart --db hq.sqlite3 list                                      # pharmacies
dart run bin/admin.dart --db hq.sqlite3 list ORG_ID                               # their branches
dart run bin/admin.dart --db hq.sqlite3 revoke BRANCH_ID                          # a stolen PC, a closed branch
```

The owner types the address and the code at the branch PC under Settings → Head office.

## Owner-app accounts

```powershell
dart run bin/admin.dart --db hq.sqlite3 add-owner ORG_ID ravi "Ravi Kumar"       # prints a temporary password
dart run bin/admin.dart --db hq.sqlite3 add-owner ORG_ID kphb.mgr "Asha" --role manager --branches BRANCH_ID
dart run bin/admin.dart --db hq.sqlite3 owners ORG_ID
dart run bin/admin.dart --db hq.sqlite3 reset-password ravi                       # new temporary password
dart run bin/admin.dart --db hq.sqlite3 disable-owner ravi                        # or enable-owner
```

An owner sees every branch of the pharmacy; a manager only the branches given. The temporary password must be
changed at first sign-in. Five wrong passwords lock a username for a minute, as in the branch app. A sign-in lasts
30 days; changing or resetting the password ends the others.

## Endpoints

| Route | Who | What |
|---|---|---|
| `GET /v1/health` | anyone | `{ok, protocol}` |
| `POST /v1/enrol` | a branch with a code | uses the code up; gives the branch id and token |
| `POST /v1/sync/push` | a branch (Bearer token) | stores up to 500 changes; gives `ackedThrough` |
| `GET /v1/sync/commands` | a branch (Bearer token) | up to 100 commands it has not acknowledged yet (transfers to dispatch, to receive, cancelled; central products; staff accounts) |
| `POST /v1/sync/commands/ack` | a branch (Bearer token) | `{ids}`: those commands are done with |
| `DELETE /v1/branch` | a branch (Bearer token) | the branch disconnects; its token stops working |
| `POST /v1/owner/login` | anyone | `{username, password}`; gives a session `token` and the `user` |
| `POST /v1/owner/logout`, `POST /v1/owner/password`, `GET /v1/owner/me` | owner (Bearer token) | sign out; change the password `{current, next}`; who and which branches |
| `GET /v1/owner/dashboard?day=` | owner | each branch's day and week, totals, stock alerts |
| `GET /v1/owner/branches/<id>?day=` | owner | one branch's dashboard, as the branch shows it |
| `GET /v1/owner/stock?q=&filter=low\|expiring` | owner | stock per branch, products matched by central product, else barcode, else name |
| `GET /v1/owner/sales?start=&end=` | owner | bills, takings, payment modes, refunds and days per branch |
| `GET /v1/owner/transfers?status=` | owner | transfers between the owner's branches, newest first |
| `POST /v1/owner/transfers` | owner | `{from, to, lines: [{productId, units}], note}`: asks the source branch to send it; no more than it last sent it had |
| `GET /v1/owner/transfers/<id>`, `POST /v1/owner/transfers/<id>/cancel` | owner | one transfer; cancel it while it is still requested |
| `GET /v1/owner/transfer-stock?from=&q=` | owner | what a branch has in stock to send (50 at a time) |
| `GET /v1/owner/products?q=` | owner | the central product list (300 at a time), with how many branches keep their own price or have not taken the latest |
| `GET /v1/owner/products/<id>` | owner | one central product and its price at each branch |
| `POST /v1/owner/products`, `POST /v1/owner/products/<id>` | owners only | a new central product, or a change to one, from the product form (prices in rupees); every branch is sent it |
| `POST /v1/owner/products/import` | owners only | `{branch}`: adds that branch's products to the list (those not in it yet, by barcode, else name) |
| `GET /v1/owner/users` | owner | each branch's staff accounts as it last sent them, and the changes on their way |
| `POST /v1/owner/users` | owner, or a manager for their branches | `{branch, username, name, role}`: a new account; gives the temporary password, once |
| `POST /v1/owner/users/<branch>/<username>/active` | owner, or a manager for their branches | `{active}`: switches the account off or on |
| `POST /v1/owner/users/<branch>/<username>/password` | owner, or a manager for their branches | a new temporary password, given once |
| `GET /v1/owner/alerts` | owner | open conditions and the last 30 days' alerts, how many are unseen, and the `pushKey` |
| `POST /v1/owner/alerts/seen` | owner | `{through}`: alerts up to that id were seen |
| `GET /v1/owner/alerts/settings`, `POST /v1/owner/alerts/settings` | owner; changing: owners only | `{refundOver}`: the refund that is raised (rupees; empty or 0: never) |
| `POST /v1/owner/alerts/subscribe`, `POST /v1/owner/alerts/unsubscribe` | owner | this browser's push subscription; `{endpoint}` to stop |

Every request carries `x-phoebix-protocol`. The server accepts the current version and the one before it. The
messages are defined in [packages/phoebix_sync_protocol](../packages/phoebix_sync_protocol/).

## Test

```powershell
dart test
```

The branch app's `test/hq_test.dart` also enrols and pushes against this server's handler in memory, and checks
that the head office works out a branch's dashboard exactly as the branch does.
