"""Mobile devices that work against this PC: hub settings, one-time pairing codes, paired devices.

The PC is the hub; phones and tablets are terminals that call its services over the shop's network.
An administrator starts pairing on the PC, which shows a one-time code (as a QR code). The phone sends the
code back once and receives a long random token that identifies it from then on. Only a SHA-256 of the
token is stored, so reading the database does not give anyone a working token. Revoking a device stops
its token working at once.
"""
import hashlib
import hmac
import secrets
from datetime import datetime, timedelta

from .billing import now_stamp
from .core import ServiceError

HUB_KEY = "hub"
PAIRING_KEY = "hubPairing"
DEFAULT_PORT = 8765
DEFAULT_HUB = {"enabled": False, "port": DEFAULT_PORT}
PAIRING_MINUTES = 10
MAX_NAME = 60


def token_hash(token):
    return hashlib.sha256(str(token).encode()).hexdigest()


class DeviceService:
    def __init__(self, db, session):
        self.db, self.session = db, session

    # ---- hub settings (admin) ----------------------------------------
    def hub_settings(self):
        with self.db.unit_of_work() as repos:
            return repos.settings.get(HUB_KEY, DEFAULT_HUB)

    def save_hub_settings(self, data):
        self.session.require_admin()
        enabled = bool(data.get("enabled"))
        try:
            port = int(data.get("port") or DEFAULT_PORT)
        except (TypeError, ValueError):
            raise ServiceError("Port must be a number.") from None
        if not 1024 <= port <= 65535:
            raise ServiceError("Choose a port between 1024 and 65535.")
        with self.db.unit_of_work(write=True) as repos:
            repos.settings.put(HUB_KEY, {"enabled": enabled, "port": port})
        return self.hub_settings()

    # ---- pairing --------------------------------------------------------
    def start_pairing(self):
        """A new one-time pairing code, valid for 10 minutes. Starting again replaces the previous code."""
        self.session.require_admin()
        code = secrets.token_urlsafe(16)
        expires = (datetime.now() + timedelta(minutes=PAIRING_MINUTES)).replace(microsecond=0).isoformat()
        with self.db.unit_of_work(write=True) as repos:
            repos.settings.put(PAIRING_KEY, {"codeHash": token_hash(code), "expiresAt": expires})
        return {"code": code, "expiresAt": expires}

    def cancel_pairing(self):
        self.session.require_admin()
        with self.db.unit_of_work(write=True) as repos:
            repos.settings.put(PAIRING_KEY, {})

    def complete_pairing(self, code, device_name):
        """Called by the hub when a phone presents a pairing code. Returns the device's new token (shown once)."""
        name = " ".join(str(device_name or "").split())[:MAX_NAME] or "Mobile device"
        with self.db.unit_of_work(write=True) as repos:
            pending = repos.settings.get(PAIRING_KEY, {})
            expected = pending.get("codeHash") or ""
            if not expected or not hmac.compare_digest(expected, token_hash(code or "")):
                raise ServiceError("This pairing code is not valid. Start pairing again on the PC.")
            if pending.get("expiresAt", "") < now_stamp():
                raise ServiceError("This pairing code has expired. Start pairing again on the PC.")
            token = secrets.token_urlsafe(32)
            device_id = repos.devices.add(name, token_hash(token), now_stamp())
            repos.settings.put(PAIRING_KEY, {})  # one code pairs one device
        return {"token": token, "deviceId": device_id, "name": name}

    def device_for_token(self, token):
        """The active device this token belongs to (and note that it was seen), or None."""
        if not token:
            return None
        with self.db.unit_of_work() as repos:
            device = repos.devices.active_by_token_hash(token_hash(token))
        now = now_stamp()
        # Record "last seen" at most once a minute, so ordinary calls stay read-only.
        if device and (device["lastSeen"] or "")[:16] != now[:16]:
            with self.db.unit_of_work(write=True) as repos:
                repos.devices.touch(device["id"], now)
        return device

    # ---- paired devices (admin) ----------------------------------------
    def list(self):
        self.session.require_admin()
        with self.db.unit_of_work() as repos:
            return repos.devices.all()

    def revoke(self, device_id):
        self.session.require_admin()
        with self.db.unit_of_work(write=True) as repos:
            if not repos.devices.revoke(int(device_id), now_stamp()):
                raise ServiceError("Device not found or already removed.")
