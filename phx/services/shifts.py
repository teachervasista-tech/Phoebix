"""Pharmacist shifts: open with the cash in the drawer, close with a count; everything billed in between is
tracked against the shift."""
from ..domain import trade
from .billing import now_stamp, wrap
from .core import ServiceError


def _cash(value, label):
    try:
        amount = round(float(str(value or 0).replace(",", "")), 2)
    except (TypeError, ValueError):
        raise ServiceError(f"{label} must be a number.") from None
    if amount < 0:
        raise ServiceError(f"{label} cannot be negative.")
    return amount


class ShiftService:
    def __init__(self, db, session):
        self.db, self.session = db, session

    def current(self):
        user = self.session.require_user()
        with self.db.unit_of_work() as repos:
            return repos.shifts.open_for(user["id"])

    def open(self, opening_cash=0):
        user = self.session.require_user()
        amount = _cash(opening_cash, "Opening cash")
        with self.db.unit_of_work(write=True) as repos:
            if repos.shifts.open_for(user["id"]):
                raise ServiceError("Your shift is already open.")
            shift_id = repos.shifts.open(user, now_stamp(), amount)
            return repos.shifts.get(shift_id)

    def _figures(self, repos, shift):
        sales = [s for s in repos.sales.all() if s.get("shiftId") == shift["id"] and s["status"] != "Cancelled"]
        refunds = [r for r in repos.sale_returns.all() if r.get("shiftId") == shift["id"]]
        ledger = [p for p in repos.ledger.all() if p.get("shiftId") == shift["id"]]
        by_mode = {}
        for s in sales:
            by_mode[s["payment"]] = round(by_mode.get(s["payment"], 0) + s["total"], 2)
        cash_refunds = sum(r["total"] for r in refunds if r["refundMode"] == "Cash")
        collected = sum(p["amount"] for p in ledger if p["partyType"] == "customer" and p["mode"] == "Cash")
        paid_out = sum(p["amount"] for p in ledger if p["partyType"] == "distributor" and p["mode"] == "Cash")
        expected = shift["openingCash"] + by_mode.get("Cash", 0) + collected - cash_refunds - paid_out
        return {"shift": shift, "bills": len(sales), "sales": round(sum(s["total"] for s in sales), 2),
                "byMode": by_mode, "cashRefunds": round(cash_refunds, 2), "collected": round(collected, 2),
                "paidOut": round(paid_out, 2), "expectedCash": round(expected, 2),
                "difference": None if shift["closingCash"] is None else round(shift["closingCash"] - expected, 2)}

    def summary(self, shift_id=None):
        user = self.session.require_user()
        with self.db.unit_of_work() as repos:
            shift = repos.shifts.get(shift_id) if shift_id else repos.shifts.open_for(user["id"])
            if not shift:
                raise ServiceError("No open shift.")
            if shift["userId"] != user["id"] and not self.session.is_admin:
                raise ServiceError("You can only see your own shifts.")
            return self._figures(repos, shift)

    def close(self, counted_cash, note=""):
        user = self.session.require_user()
        counted = _cash(counted_cash, "Counted cash")
        note = wrap(lambda: trade.clean_text(note, "Note", 200))
        with self.db.unit_of_work(write=True) as repos:
            shift = repos.shifts.open_for(user["id"])
            if not shift:
                raise ServiceError("You have no open shift.")
            figures = self._figures(repos, shift)
            repos.shifts.close(shift["id"], now_stamp(), counted, figures["expectedCash"], note)
            return self._figures(repos, repos.shifts.get(shift["id"]))

    def history(self):
        """All shifts for administrators; a staff member sees their own."""
        user = self.session.require_user()
        with self.db.unit_of_work() as repos:
            shifts = [s for s in repos.shifts.all() if self.session.is_admin or s["userId"] == user["id"]]
            return [self._figures(repos, s) for s in shifts]
