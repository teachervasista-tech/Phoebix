"""Global search (Ctrl+Space): medicines, customers, doctors, distributors, manufacturers, bills — and sums."""
from ..domain import trade

LIMIT_PER_KIND = 8


def _hit(text, *fields):
    haystack = " ".join(str(f or "") for f in fields).lower()
    return all(word in haystack for word in text.split())


class SearchService:
    def __init__(self, db, session):
        self.db, self.session = db, session

    def search(self, query):
        """[{kind, id, title, detail}] best matches per kind. A calculation comes first as kind 'calc'."""
        self.session.require_user()
        text = " ".join((query or "").lower().split())
        if not text:
            return []
        results = []
        value = trade.calculate(text)
        if value is not None:
            results.append({"kind": "calc", "id": str(value), "title": f"= {value:,.4f}".rstrip("0").rstrip("."),
                            "detail": "Calculator · Enter copies the result"})
        with self.db.unit_of_work() as repos:
            products, customers = repos.products.all(), repos.customers.all()
            doctors, distributors = repos.doctors.all(), repos.distributors.all()
            sales, purchases = repos.sales.all(), repos.purchases.all()
            manufacturers = repos.products.manufacturers()

        def add(kind, rows):
            results.extend(rows[:LIMIT_PER_KIND])

        add("product", [{"kind": "product", "id": p["id"], "title": p["name"],
                         "detail": " · ".join(x for x in (p["composition"], p["manufacturer"], p["category"]) if x)}
                        for p in products if _hit(text, p["name"], p["brand"], p["composition"], p["manufacturer"],
                                                  p["barcode"], p["hsn"])])
        add("customer", [{"kind": "customer", "id": c["id"], "title": c["name"], "detail": f"Customer · {c['phone']}"}
                         for c in customers if _hit(text, c["name"], c["phone"], c["email"])])
        add("doctor", [{"kind": "doctor", "id": d["id"], "title": d["name"],
                        "detail": " · ".join(x for x in ("Doctor", d["specialty"], d["phone"]) if x)}
                       for d in doctors if _hit(text, d["name"], d["phone"], d["registration"], d["specialty"])])
        add("distributor", [{"kind": "distributor", "id": d["id"], "title": d["name"],
                             "detail": " · ".join(x for x in ("Distributor", d["phone"], d["gstin"]) if x)}
                            for d in distributors if _hit(text, d["name"], d["phone"], d["gstin"])])
        add("manufacturer", [{"kind": "manufacturer", "id": m, "title": m, "detail": "Manufacturer · show its products"}
                             for m in manufacturers if _hit(text, m)])
        add("sale", [{"kind": "sale", "id": s["id"], "title": s["id"],
                      "detail": f"Sales bill · {s['date']} · {s['customerName']} · {s['total']:.2f} · {s['status']}"}
                     for s in sales if _hit(text, s["id"], s["customerName"])])
        add("purchase", [{"kind": "purchase", "id": p["id"], "title": f"{p['invoiceNo']} ({p['id']})",
                          "detail": f"Purchase bill · {p['date']} · {p['distributorName']} · {p['total']:.2f}"}
                         for p in purchases if _hit(text, p["id"], p["invoiceNo"], p["distributorName"])])
        return results
