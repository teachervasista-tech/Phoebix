# Deploying the head office

One Linux server runs the head office: the Phoebix server (the branches' sync API, the owner API, alerts and the
owner web app at `/owner/`) behind [Caddy](https://caddyserver.com), which gets and renews the TLS certificate.
Everything the head office keeps is one SQLite file on a Docker volume, with a copy each day next to it.

## What you need

- A Linux server (any VPS) with Docker and the Compose plugin, ports 80 and 443 open. 1 GB of memory runs it.
  Building the image needs about 4 GB: on a smaller server add swap, or build elsewhere (see Updating).
- A domain name, such as `hq.example.com`, whose DNS A record points at the server.

## First start

```sh
git clone <this repository> phoebix && cd phoebix/deploy
cp .env.example .env          # set PHOEBIX_DOMAIN and PHOEBIX_PUSH_SUBJECT
docker compose up -d --build
docker compose logs -f        # "Phoebix head office listening", then Caddy getting the certificate
```

Then `https://hq.example.com/v1/health` answers `{"ok":true,"protocol":1}`, and `https://hq.example.com/` opens the
owner app.

## Pharmacies, branches and owners

`admin` from [server/README.md](../server/README.md), run inside the container:

```sh
docker compose exec hq admin --db /data/hq.sqlite3 create-org "Sri Sai Pharmacy"
docker compose exec hq admin --db /data/hq.sqlite3 enrol-code ORG_ID --branch KPHB
docker compose exec hq admin --db /data/hq.sqlite3 add-owner ORG_ID ravi "Ravi Kumar"
```

At each branch PC: Settings → Head office, the address `https://hq.example.com` and the code. The owner signs in at
`https://hq.example.com/` (or the Android and Windows apps with the same address), and turns notifications on
under Alerts on each browser that should get them.

## Updating

```sh
cd phoebix && git pull && cd deploy && docker compose up -d --build
```

The server stops cleanly (it finishes the alert round it is in), and the new one starts with the same data. The owner
web app updates at each browser's next visit.

To build on another machine instead: `docker build -f deploy/Dockerfile -t phoebix-hq .` from the repository root,
then `docker save phoebix-hq | ssh server docker load`, and `docker compose up -d` on the server.

## Backups

The server copies the database each day to `/data/backups/hq-YYYY-MM-DD.sqlite3` in the volume, keeping 14. Those
copies are on the same disk: take them off the server too, for example each night from another machine:

```sh
ssh server 'cd phoebix/deploy && docker cp "$(docker compose ps -q hq)":/data/backups -' | tar -x -C ./phoebix-backups
```

To restore one:

```sh
docker compose stop hq
docker compose run --rm --entrypoint sh hq -c \
  'rm -f /data/hq.sqlite3-wal /data/hq.sqlite3-shm && cp /data/backups/hq-2026-12-01.sqlite3 /data/hq.sqlite3'
docker compose start hq
```

What branches pushed after that copy is not sent again: a branch forgets a change once the head office has
acknowledged it. Records that change again come back with the next push; the rest stay as they were in the copy.

The VAPID keys browsers subscribed with are in the database. A restored copy keeps them; a fresh database makes new
ones, and each owner turns notifications on again.
