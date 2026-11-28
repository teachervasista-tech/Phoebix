"""First-run seeding: default accounts and settings, plus optional demo data."""
import json
import os
import re
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

from ..domain import rules
from ..domain.security import hash_password


def resolve_date(value, today=None):
    match = re.fullmatch(r"@offset:(-?\d+)", value or "")
    if not match:
        return value
    return ((today or date.today()) + timedelta(days=int(match.group(1)))).isoformat()


def pack_size_from_text(text):
    """'MediCare · 15 tablets' -> 15; anything that is not a count of tablets/capsules -> 1."""
    match = re.search(r"(\d+)\s*(tablets?|tabs?|capsules?|caps?)\b", text or "", re.IGNORECASE)
    return int(match.group(1)) if match else 1


def seed_users(repos):
    if repos.users.count():
        return
    now = datetime.now(timezone.utc).isoformat()
    admin_password = os.environ.get("PHOEBIX_ADMIN_PASSWORD")
    repos.users.add("admin", "Arjun Sharma", "admin", hash_password(admin_password or "admin123"),
                    not admin_password, now)
    repos.users.add("cashier", "Priya Nair", "staff", hash_password("cashier123"), True, now)


def seed_empty(repos):
    """A new shop: default settings only, no products, customers, offers or bills."""
    if repos.settings.has("seeded"):
        return
    repos.settings.put("seeded", {"at": datetime.now(timezone.utc).isoformat(), "demo": False})
    repos.settings.put("store", dict(rules.DEFAULT_STORE))
    repos.settings.put("rules", dict(rules.DEFAULT_RULES))
    repos.settings.put("bank", dict(rules.DEFAULT_BANK))


def seed_sample_data(repos, sample_path):
    if repos.settings.has("seeded"):
        return
    repos.settings.put("seeded", {"at": datetime.now(timezone.utc).isoformat(), "demo": True})
    sample = json.loads(Path(sample_path).read_text(encoding="utf-8"))
    repos.settings.put("store", {**rules.DEFAULT_STORE, **sample["store"], "name": "Phoebix Pharmacy"})
    repos.settings.put("rules", {**rules.DEFAULT_RULES, **sample["rules"]})
    repos.settings.put("bank", rules.DEFAULT_BANK)
    for p in sample["products"]:
        per_pack = int(p.get("unitsPerPack") or pack_size_from_text(p.get("brand", "")))
        repos.products.add({**{k: p.get(k, "") for k in ("id", "name", "brand", "category", "hsn", "reorder",
                                                          "price", "mrp", "gst", "emoji", "tone")},
                            "unitsPerPack": per_pack, "allowLoose": p.get("allowLoose", per_pack > 1)})
        batches = p.get("batches") or [{"id": f"{p['id']}-batch-1", "batch": p.get("batch", ""),
                                        "expiry": p.get("expiry", ""), "stock": p.get("stock", 0)}]
        for b in batches:
            # Sample stock is counted in packs; the database holds base units.
            repos.products.add_batch(b["id"], p["id"], b["batch"], resolve_date(b["expiry"]), b["stock"] * per_pack)
    for c in sample["customers"]:
        repos.customers.add({"address": "", "state": "", "gstin": "", "drugLicense": "", **c})
    for o in sample.get("offers", []):
        repos.offers.add(o["id"], o["name"], o["discount"], o["type"], resolve_date(o["end"]))
    for t in reversed(sample["transactions"]):
        seq = int(re.search(r"(\d+)$", t["id"]).group(1))
        repos.sales.add({**t, "seq": seq, "date": resolve_date(t["date"]), "soldBy": None})


def bootstrap(db, sample_path=None):
    """First start: login accounts always; demo products/customers/bills only when sample_path is given.

    A database is seeded once ("seeded" setting), so demo data is never mixed into a shop's real data later."""
    with db.unit_of_work(write=True) as repos:
        seed_users(repos)
        if sample_path:
            seed_sample_data(repos, sample_path)
        else:
            seed_empty(repos)
