# Phoebix multi-branch architecture

Status: proposed · 2026-12-08 · Wireframes: [wireframes.html](wireframes.html)

## Status
- **Phase 1 (done):** `phoebix_core` and `phoebix_ui_kit` extracted.
- **Phase 2, sync (done):** protocol package, branch outbox and push, Settings → Head office, server with
  enrolment and push, `bin/admin.dart` for groups and codes.
- **Phase 2b, owner app (done):** owner and manager accounts on the server (temporary password changed at first
  sign-in, lockout as in the branch app, 30-day sign-ins), the read-only owner API under `/v1/owner/`, and
  `owner/` (Android, Windows, Web): Dashboard, Branch, Stock across branches, Sales by branch. The web build is
  served by the server at `/owner/`. Transfers, central products and branch users (commands) are phase 3.
- **Phase 3, commands and stock transfers (done):** the server queues commands for a branch, which pulls them after
  each push. An owner or manager makes a transfer in the owner app (Transfers → New transfer, limited to what the
  source last sent). The source branch's staff dispatch it from the new Transfers page (FEFO batches, fewer units
  allowed, never more), which takes the stock off. The destination receives it, counting what arrived, which adds
  the stock. Requested → In transit → Received. The owner can cancel only while it is still requested.
- **Phase 3, central products and prices (done):** owners keep one product list for every branch (owner app →
  Products), filled from a branch's products or added one at a time. Every change goes to every branch as a command.
  The branch links it to its own product, or adds it with no stock, and takes its details and price. A branch admin
  can choose Own price at this branch (Inventory → Edit) to keep a different price; otherwise the head office's price
  is the price, and a price changed at the branch without that choice is refused. Managers can see the list but not
  change it.
- **Phase 3, branch users (done):** owners, and managers for the branches given to them, look after each branch's
  staff accounts in the owner app (Staff): add an account (cashier or administrator), switch one off or on, give a
  new temporary password. Each change goes to the branch as a command. The head office makes the temporary password,
  shows it once and sends only its hash, which it forgets once the branch confirms; the person chooses their own at
  the first sign-in. A branch keeps at least one active administrator. The branch's own administrators manage users
  as before. Owner and manager accounts stay with Vasista Tech (`bin/admin.dart`) for now. Phase 3 is complete.
- **Phase 4, alerts (done):** the server raises alerts from what branches push, and once a minute on its own: a
  branch silent for 3 hours in the day (India time), expiring or expired batches, low stock (products with a
  reorder level), a cancelled bill and a refund over an amount the owner sets. A condition is raised once while it
  lasts and closes when it clears. The owner app lists them (Alerts) with how many are unseen, and sends new ones
  to each browser that turned notifications on, as Web Push (VAPID keys kept in the database). The server also
  keeps a daily copy of its database (`--backup-dir`).
- **Phase 4, web deploy:** `deploy/` builds one image (owner web app and server, `dart build cli` so SQLite comes
  with it) and runs it behind Caddy for TLS with Docker Compose. Built and run locally without Docker; the image
  itself is not yet built or deployed.

Where phase 4 differs from the design below, and why:
- **Web Push for the browser only:** the Android and Windows owner apps show alerts when opened, but get no
  notifications; that needs Firebase (Android) and a Windows notifier, which can come later.
- **Still SQLite, not Postgres:** one file with a daily copy suits a few pharmacy groups on one server.
- **Two more alerts than planned** (cancelled bills, large refunds): the data was already arriving.

Where phase 3 differs from the design below, and why:
- **Commands are pulled after a push, not on their own loop:** `GET /v1/sync/commands` returns what is not yet
  acknowledged, and `POST /v1/sync/commands/ack` with the ids takes it away. A branch acknowledges a command once it
  is stored, so the same command arriving twice changes nothing. A branch leaves a kind it doesn't know
  unacknowledged, so an update can apply it later.
- **No separate command table on the branch:** a transfer command is stored straight into the branch's `transfers`
  table (schema 4). The branch's answers (dispatched, received) go up as ordinary `transfer` records through the
  outbox, and the server moves its own copy on from those. A status only moves forward, and what left the shelf wins
  over a late cancel.
- **The protocol stays at version 1:** `transfer` is a new entity and the command routes are new, and a branch only
  has transfers once a new server sends it some.
- **A received product is matched by barcode, then by name,** and made from the sender's details when the branch
  doesn't have it. The batch is added to a batch with the same number and expiry, otherwise it is made. Since central
  products, a product linked to one is matched by that first.
- **The link to the central list lives on the branch's product** (`central_id`, `local_price`, schema 5), not in a
  table at the head office: it reaches the server with the branch's pushes like any other change, so the server
  reads each branch's price from what the branch sent. The server sends its best guess at the branch's own product
  with each command (the one already linked, else by barcode, else by name); the branch decides.
- **A branch that drifts is set back:** when a branch that follows the head office pushes another price (changed
  before the rule existed, or by an older app), the server sends it the central price again, once while one is on
  its way. Details other than the price are taken at the next change.
- **The pack size follows the central list** unless loose units are on hand, which cannot be counted in the new
  size; then the branch keeps its own until the next change after they are sold.
- **No per-branch choice of which branches get a change,** and no removing a product from the list yet: every
  change goes to every branch, and a branch's product stays a branch product.
- **Staff accounts are named by username** in commands, since each branch numbers its users itself. A change the
  branch cannot make (the username is taken there, the account is gone, it would switch off the last active
  administrator) is confirmed and passed over; the owner sees how things stand from the branch's next push. Someone
  signed in when their account is switched off stays signed in until they sign out, as when a branch administrator
  switches them off.

Where phase 2 differs from the design below, and why:
- **Server database: SQLite**, not Postgres, behind `HqStore` (`server/lib/store.dart`): it runs and is tested on a
  developer PC with no setup and hosts as one process and a file. Postgres can replace it behind the same methods.
- **The outbox is filled by SQLite triggers** (`app/lib/data/schema.dart`), not by calls in each repository: no
  write path can be missed, and the triggers record nothing until the shop enrols. A record's state is read when it
  is sent, so a record changed many times goes once. A `reset` row makes the server forget the branch's records
  first (on enrolment, after a restore from a backup).
- **No `phoebix_hq_client` package yet.** The push needs the branch's database and services, so it is
  `app/lib/services/hq.dart`; only the message shapes are shared, in `phoebix_sync_protocol`. Commands (owner →
  branch) came in phase 3.
- **The server stores each record as the branch sends it** (`branch_rows`: branch, entity, id, JSON), not in
  per-entity tables. The owner API rebuilds each branch's records from it with the same `phoebix_core` functions
  the branch's repositories use (`records.dart`), and works out figures with the branch's dashboard code
  (`figures.dart`), so the two cannot drift. `app/test/hq_test.dart` checks that they agree. It works out every
  answer on request; rollups come when there are enough branches to need them.
- **Owner sign-in: username and password** (PBKDF2, as in the branch app), not JWT: a random session token whose
  hash the server keeps, so a sign-in can be ended at once (password change, reset, account switched off).
  Accounts are made by Vasista Tech with `bin/admin.dart`. Owner-made accounts come with the Users page.
- **Products are matched across branches by barcode, else by name**, until the central product list (phase 3)
  gives them one id.
- **Entitlement:** the machine file is checked out with `include=license.entitlements,license`, so the
  `MULTI_BRANCH` entitlement is read offline from the signed file. Keygen documents the include; the shape of the
  entitlement objects inside the file is assumed to be JSON:API's (`type: entitlements`, `attributes.code`) and must
  be checked against a real licence before release.

## Summary
- Each branch runs today's Phoebix app with its own local SQLite database. Billing stays fully
  offline.
- When a branch is enrolled with head office, it pushes its changes to a small **HQ server**
  (Dart + Postgres). A new **owner app** (Android, Windows, Web) reads every branch from that
  server.
- The owner's light-control actions travel back down as **commands**: stock transfers, the
  central product and price list, and branch users. Each branch applies them through its own
  services, so business rules run in one place only.
- Single-shop customers keep using the same branch app and never need the server or the owner
  app. Multi-branch is an add-on that a licence entitlement plus enrolment switches on.
- Everything lives in **this repository**, organised as a Dart pub workspace. The branch app,
  owner app and server are versioned and released independently.

## Products

| Product | Who installs it | Platforms | Release tag |
|---|---|---|---|
| Branch app (`app/`) | Every shop: single-shop or branch | Windows, Android | `branch-vX.Y.Z` |
| Owner app (`owner/`) | Owner and managers of a multi-branch pharmacy | Android, Windows, Web | `owner-vX.Y.Z` |
| HQ server (`server/`) | Hosted by Vasista Tech | Linux container | `server-vX.Y.Z` |

## Repository layout

```
Phoebix/
  pubspec.yaml                 workspace root
  packages/
    phoebix_core/              domain models, GST/money rules (rules.dart, trade.dart), formatters
    phoebix_ui_kit/            theme, KPI cards, tables, report widgets
    phoebix_sync_protocol/     sync events, commands, PROTOCOL_VERSION
    phoebix_hq_client/         outbox, push/pull loop, enrolment + transfer screens
  app/                         branch POS (path unchanged: installer and release scripts keep working)
  owner/                       owner app
  server/                      HQ server + Postgres migrations
  docs/multi-branch/           this design
```

Which code each package may use:

| Package | Used by | Must not import |
|---|---|---|
| `phoebix_core` | app, owner, server | Flutter, sqlite3, dart:io |
| `phoebix_ui_kit` | app, owner | sqlite3, `app/` code |
| `phoebix_sync_protocol` | hq_client, owner, server | Flutter |
| `phoebix_hq_client` | app only | owner, server |

`app/test/layers_test.dart` is extended to check these rules. In `app/`, only the HQ hook
(`app/lib/services/hq_hook.dart`) may import `phoebix_hq_client`.

### Where a new feature goes
- **A single shop also needs it** (billing, stock, purchases, reports, GST): build it in `app/`,
  or in `phoebix_core` if the rule is shared. It ships in the next branch release, and every
  customer gets it.
- **Only makes sense across branches** (transfers, central prices, group reports): build it in
  `phoebix_hq_client`, `owner/` and `server/`. It ships in owner and server releases, plus a
  branch release only if the branch has to react.
- **A screen element both apps show** (report tables, KPI cards): build it in `phoebix_ui_kit`.

## Packaging the add-on
- The branch app is one binary for everyone.
- `phoebix_hq_client` stays dormant unless both of these hold:
  1. The Keygen licence carries the `multi-branch` entitlement.
  2. `settings['hq']` holds an enrolment, written by "Connect to head office".
- While dormant it writes no outbox rows, opens no sockets and shows no screens. The only sign of
  it is a locked "Head office" card in Settings.
- **Turning a single shop into a branch:** enrol it. No reinstall and no data migration; the
  first push is a full snapshot.
- **Optional lean build:** `--dart-define PHOEBIX_HQ=false` compiles the hook to a no-op so the
  add-on's code is left out of the binary.

## Runtime architecture

```
Branch PC (SQLite) --push outbox (HTTPS)-->  HQ server  <--REST (JWT)-- Owner app
         ^          <--pull commands--------  (Postgres)
   LAN hub + phones (unchanged)
```

1. **The branch is the source of truth.** The server only holds copies, and billing never
   waits on it.
2. **Data goes up and commands come down.** The owner never edits branch rows directly, so
   there is no two-way merge to resolve.
3. **Identity:** the server issues `branch_id` (UUID) and a branch token at enrolment. Each
   branch keeps its own licence seat.

### Branch side
- **Migration 2 → 3** (`app/lib/data/schema.dart`) adds:
  ```sql
  CREATE TABLE sync_outbox (
    seq INTEGER PRIMARY KEY AUTOINCREMENT,
    entity TEXT NOT NULL,      -- sale | sale_return | purchase | purchase_return | batch | product
                               -- | customer_due | distributor_due | shift | user
    entity_id TEXT NOT NULL,
    op TEXT NOT NULL,          -- upsert | cancel | delete
    payload_json TEXT NOT NULL,
    created_at TEXT NOT NULL,
    sent_at TEXT
  );
  CREATE TABLE hq_commands (id TEXT PRIMARY KEY, kind TEXT NOT NULL, payload_json TEXT NOT NULL,
    received_at TEXT NOT NULL, applied_at TEXT, error TEXT);
  ```
- **Outbox writes:** the repos in `app/lib/data/database.dart` call `Outbox.record(...)` inside
  the same `db.write` transaction as the change. When the shop isn't enrolled, this does nothing.
- **Push/pull loop** (`phoebix_hq_client`): it runs on a timer, the way the backup timer in
  `app/lib/services/backup.dart` does.
  - It pushes up to 500 unsent rows, then marks them sent.
  - It pulls commands and applies each one through existing services, recording `applied_at`
    or `error`.
  - Every 60 s while online, and right away after a bill.
- **New methods** in `app/lib/api/methods.dart`: `hq.status`, `hq.enrol`, `hq.syncNow`,
  `hq.disconnect`, `transfer.incoming`, `transfer.receive`.
- **Never synced:** bank details, prescription attachments (BLOBs), password hashes, device
  tokens.

### Sync protocol (`phoebix_sync_protocol`)

```
POST /sync/push            Authorization: Branch <token>   X-Phoebix-Protocol: 1
{ "branch_id": "…", "events": [ { "seq": 1042, "entity": "sale", "entity_id": "B-2026-01873",
  "op": "upsert", "at": "2026-12-08T10:14:03+05:30", "data": { …SaleDto… } } ] }
→ { "acked_through": 1042 }

GET  /sync/commands?after=<cursor>   → { "commands": [ { "id": "…", "kind": "transfer.send", "data": {…} } ] }
POST /sync/commands/ack     { "results": [ { "id": "…", "ok": true } ] }
```

- **Idempotency:** the server stores each event under `(branch_id, seq)` and ignores repeats.
  Its copied tables are keyed by `(branch_id, entity, entity_id)`.
- **Versions:** the server accepts `PROTOCOL_VERSION` N and N-1. If a branch is older than that,
  it gets `426`. The branch then shows "Update to keep head-office sync" and carries on billing.

Command kinds:
- `transfer.send`
- `product.upsert`: from the central list. Branch overrides are kept when the branch has
  "local price" ticked.
- `user.create`, `user.disable`
- `settings.rules`

### HQ server (`server/`)
- **Stack:** Dart `shelf` and `postgres`, one container, managed Postgres with daily backups,
  TLS at the proxy.
- **Tables:**
  - `orgs`, `branches`, `owner_users`, `branch_tokens`, `events`
  - copied tables: `sales`, `sale_lines`, `sale_returns`, `purchases`, `stock_levels`,
    `customer_dues`, `distributor_dues`, `shifts`
  - `commands`, `transfers`, `central_products`
  - `branch_day_stats`: a rollup refreshed as events arrive, so dashboards load fast
- **Owner API** (`/owner/*`, JWT, optional TOTP 2FA, roles `owner` and `manager`): `dashboard`,
  `branches`, `sales`, `stock`, `reports/{sales,returns,stock,gst,dues,shifts}`, `transfers`,
  `products`, `users`, `enrol-code`.
- **Isolation:** every query filters on `org_id`, taken from the token. Tests check that one
  organisation can never read another's data.
- **Licensing:** Keygen stays per PC. The server checks the org's `multi-branch` entitlement
  when a branch enrols and when owners sign in.

### Owner app (`owner/`)
- **Code:** Flutter, using `phoebix_core` and `phoebix_ui_kit`. State uses `ChangeNotifier`
  with `InheritedNotifier`, as `app/lib/ui/state.dart` does, and screens switch in an
  `IndexedStack` shell like `app/lib/ui/shell.dart`.
- **Data:** online only. Phones keep a short-lived cache so they open quickly.
- **Screens:** Dashboard, Branch detail, Stock across branches, Transfers, Central products,
  Reports, Users, Branches and enrolment. See the wireframes.

## Delivery phases
1. **Workspace:** extract `phoebix_core` and `phoebix_ui_kit`. The branch app must behave
   exactly as before, with all existing tests passing. Ships as a normal branch release.
2. **Read path:**
   - outbox and migration 3, enrolment
   - server ingest and owner API
   - owner app: Dashboard, Branch detail, Reports, Stock (read-only)
3. **Light control:** transfers in both apps, central products and prices, branch users.
4. **Alerts and web:** no-sync, expiry and low-stock alerts as push notifications; deploy the
   owner web app.

## Decisions
- **ADR-1: one repo (monorepo), not a separate repository.** The three products share models,
  rules and the protocol. Separate repos would let them drift apart and need version pinning for
  every change.
- **ADR-2: push and commands, not two-way database sync.** Keeps branches offline-first and
  avoids merge conflicts. The cost is that the owner can't edit branch data directly, which
  "view + light control" doesn't require.
- **ADR-3: one branch binary with an add-on.** Single-shop customers become branches without a
  reinstall, and branch features reach every customer from one release line.

## Verification plan
- **Unit:** an outbox row is written in the same transaction as each change. A rollback leaves
  no outbox row behind.
- **Server:** pushing the same batch twice creates no duplicates. Org isolation holds.
  Protocol N-1 is accepted and N-2 gets `426`.
- **Integration:** two branch databases (set `PHOEBIX_DB_PATH` for each) against a local
  Postgres. The owner dashboard totals must equal the sum of each branch's
  `reports.dashboard()`.
- **Offline:** stop the server, bill, restart it, and check the branch catches up with no gaps.
- **Single shop:** a release build without the entitlement writes no outbox rows and makes no
  HQ network calls.
