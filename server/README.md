# Phoebix head-office server

Branches of a pharmacy group enrol here with a one-time code, then push what changes in their database. The owner
app will read it from here (next phase). A single shop never uses it.

Everything is kept in one SQLite file: pharmacy groups (orgs), enrolment codes, branches, and the latest state of
each record every branch has sent. Only hashes of enrolment codes and branch tokens are stored.

## Run it

```powershell
cd server
dart run bin/server.dart --db hq.sqlite3 --port 8080
```

It serves plain HTTP on `127.0.0.1`. In production put a TLS reverse proxy in front of it (Caddy, nginx) and give
branches the `https://` address: the branch app refuses a head office that is not `https://`, except
`http://localhost` for trying it out.

Back up the database file like any SQLite file. `sqlite3 hq.sqlite3 ".backup hq-copy.sqlite3"` is safe while the
server runs.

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

## Endpoints

| Route | Who | What |
|---|---|---|
| `GET /v1/health` | anyone | `{ok, protocol}` |
| `POST /v1/enrol` | a branch with a code | uses the code up; gives the branch id and token |
| `POST /v1/sync/push` | a branch (Bearer token) | stores up to 500 changes; gives `ackedThrough` |
| `DELETE /v1/branch` | a branch (Bearer token) | the branch disconnects; its token stops working |

Every request carries `x-phoebix-protocol`. The server accepts the current version and the one before it. The
messages are defined in [packages/phoebix_sync_protocol](../packages/phoebix_sync_protocol/).

## Test

```powershell
dart test
```

The branch app's `test/hq_test.dart` also enrols and pushes against this server's handler in memory.
