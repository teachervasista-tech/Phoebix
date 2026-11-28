"""Keygen licensing against a fake Keygen server that signs real machine files with a test Ed25519 key."""
import base64
import hashlib
import json
import os
import tempfile
import unittest
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path

from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

from phx.services.licensing import LicenseError, LicenseService, Offline

ACCOUNT = "acct-test"


class Clock:
    def __init__(self):
        self.now = datetime(2026, 11, 28, 9, 0, tzinfo=timezone.utc)

    def __call__(self):
        return self.now


class FakeKeygen:
    """Just enough of the Keygen API: validate-key, machine create/check-out/delete, licence-key auth."""

    def __init__(self, clock, signing_key=None):
        self.clock = clock
        self.signing_key = signing_key or Ed25519PrivateKey.generate()
        self.licenses = {}  # key -> {id, status, expiry, max}
        self.machines = {}  # id -> {fingerprint, licenseKey}
        self.offline = False
        self.calls = []

    @property
    def public_hex(self):
        return self.signing_key.public_key().public_bytes(serialization.Encoding.Raw,
                                                         serialization.PublicFormat.Raw).hex()

    def add_license(self, key, max_machines=1, status="ACTIVE", expiry=None):
        self.licenses[key] = {"id": str(uuid.uuid4()), "status": status, "expiry": expiry, "max": max_machines,
                              "name": "Test Pharmacy"}

    def _machines_of(self, key):
        return {mid: m for mid, m in self.machines.items() if m["licenseKey"] == key}

    def transport(self, method, url, headers, body=None):
        if self.offline:
            raise Offline("no network")
        self.calls.append((method, url))
        base = f"https://api.keygen.sh/v1/accounts/{ACCOUNT}"
        assert url.startswith(base), url
        path, _, query = url[len(base):].partition("?")
        auth_key = (headers.get("Authorization") or "").removeprefix("License ")
        if method == "POST" and path == "/licenses/actions/validate-key":
            key, fingerprint = body["meta"]["key"], body["meta"]["scope"]["fingerprint"]
            lic = self.licenses.get(key)
            if not lic:
                return 200, {"meta": {"valid": False, "code": "NOT_FOUND", "detail": "does not exist"}, "data": None}
            data = {"id": lic["id"], "type": "licenses"}
            if lic["status"] != "ACTIVE":
                return 200, {"meta": {"valid": False, "code": lic["status"]}, "data": data}
            if not any(m["fingerprint"] == fingerprint for m in self._machines_of(key).values()):
                return 200, {"meta": {"valid": False, "code": "NO_MACHINE"}, "data": data}
            return 200, {"meta": {"valid": True, "code": "VALID"}, "data": data}
        lic = self.licenses.get(auth_key)
        if not lic:
            return 401, {"errors": [{"title": "Unauthorized"}]}
        if method == "POST" and path == "/machines":
            if body["data"]["relationships"]["license"]["data"]["id"] != lic["id"]:
                return 403, {"errors": [{"title": "Forbidden"}]}
            if len(self._machines_of(auth_key)) >= lic["max"]:
                return 422, {"errors": [{"title": "Unprocessable resource", "code": "MACHINE_LIMIT_EXCEEDED",
                                         "detail": "machine count has exceeded maximum allowed by current policy"}]}
            mid = str(uuid.uuid4())
            self.machines[mid] = {"fingerprint": body["data"]["attributes"]["fingerprint"], "licenseKey": auth_key}
            return 201, {"data": {"id": mid, "type": "machines"}}
        if path.startswith("/machines/"):
            ident = path.split("/")[2]
            mid = next((m for m, v in self._machines_of(auth_key).items() if ident in (m, v["fingerprint"])), None)
            if not mid:
                return 404, {"errors": [{"title": "Not found"}]}
            if method == "DELETE":
                del self.machines[mid]
                return 204, {}
            if path.endswith("/actions/check-out"):
                ttl = int(dict(p.split("=") for p in query.split("&"))["ttl"])
                return 200, {"data": {"type": "machine-files", "attributes": {
                    "certificate": self.certificate(auth_key, mid, ttl)}}}
        return 404, {"errors": [{"title": "Not found"}]}

    def certificate(self, key, machine_id, ttl, issued=None, fingerprint=None, signing_key=None):
        lic, machine = self.licenses[key], self.machines[machine_id]
        fingerprint = fingerprint or machine["fingerprint"]
        issued = issued or self.clock()
        payload = {"meta": {"issued": issued.isoformat().replace("+00:00", "Z"),
                            "expiry": (issued + timedelta(seconds=ttl)).isoformat().replace("+00:00", "Z"), "ttl": ttl},
                   "data": {"type": "machines", "id": machine_id, "attributes": {"fingerprint": fingerprint}},
                   "included": [{"type": "licenses", "id": lic["id"],
                                 "attributes": {"name": lic["name"], "status": lic["status"], "expiry": lic["expiry"]}}]}
        aes_key = hashlib.sha256((key + fingerprint).encode()).digest()
        iv = os.urandom(12)
        sealed = AESGCM(aes_key).encrypt(iv, json.dumps(payload).encode(), None)
        enc = ".".join(base64.b64encode(p).decode() for p in (sealed[:-16], iv, sealed[-16:]))
        sig = base64.b64encode((signing_key or self.signing_key).sign(f"machine/{enc}".encode())).decode()
        blob = base64.b64encode(json.dumps({"enc": enc, "sig": sig, "alg": "aes-256-gcm+ed25519"}).encode()).decode()
        lines = [blob[i:i + 80] for i in range(0, len(blob), 80)]
        return "-----BEGIN MACHINE FILE-----\n" + "\n".join(lines) + "\n-----END MACHINE FILE-----\n"


class LicensingTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.clock = Clock()
        self.keygen = FakeKeygen(self.clock)
        self.keygen.add_license("KEY-AAAA-1111")

    def service(self, fingerprint="a" * 64, folder="pc1", **extra):
        options = {"transport": self.keygen.transport, "fingerprint": fingerprint, "account_id": ACCOUNT,
                   "public_key_hex": self.keygen.public_hex, "clock": self.clock, "ttl": 7 * 24 * 3600}
        options.update(extra)
        return LicenseService(self.root / folder, **options)

    def test_activate_then_run_offline(self):
        pc = self.service()
        self.assertFalse(pc.check()["ok"])
        status = pc.activate("  KEY-AAAA-1111 ")
        self.assertTrue(status["ok"], status["message"])
        self.assertEqual(status["licenseName"], "Test Pharmacy")
        self.assertTrue((self.root / "pc1" / "machine.lic").is_file())
        self.keygen.offline = True
        self.clock.now += timedelta(days=3)
        self.assertTrue(pc.check()["ok"], "works offline within the machine file's validity")

    def test_copied_to_another_pc_does_not_run(self):
        self.service().activate("KEY-AAAA-1111")
        other = self.service(fingerprint="b" * 64)  # same licence folder copied over, different PC
        self.keygen.offline = True
        status = other.check()
        self.assertFalse(status["ok"])
        self.assertIn("another computer", status["message"])

    def test_tampered_or_forged_file_rejected(self):
        pc = self.service()
        pc.activate("KEY-AAAA-1111")
        path = self.root / "pc1" / "machine.lic"
        original = path.read_text()
        envelope = json.loads(base64.b64decode("".join(l for l in original.splitlines() if not l.startswith("-----"))))
        envelope["enc"] = "A" + envelope["enc"][1:]
        path.write_text("-----BEGIN MACHINE FILE-----\n" + base64.b64encode(json.dumps(envelope).encode()).decode()
                        + "\n-----END MACHINE FILE-----\n")
        self.keygen.offline = True
        self.assertIn("not genuine", pc.check()["message"])
        mid = next(iter(self.keygen.machines))
        forged = self.keygen.certificate("KEY-AAAA-1111", mid, 10 ** 8, signing_key=Ed25519PrivateKey.generate())
        path.write_text(forged)
        self.assertIn("not genuine", pc.check()["message"])
        path.write_text("rubbish")
        self.assertIn("damaged", pc.check()["message"])

    def test_expired_file_needs_online_renewal(self):
        pc = self.service()
        pc.activate("KEY-AAAA-1111")
        self.keygen.offline = True
        self.clock.now += timedelta(days=8)
        status = pc.check()
        self.assertFalse(status["ok"])
        self.assertIn("renewed online", status["message"])
        self.keygen.offline = False
        self.assertTrue(pc.check()["ok"], "an online check renews the machine file")

    def test_suspended_licence_stops_at_next_online_check(self):
        pc = self.service()
        pc.activate("KEY-AAAA-1111")
        self.keygen.licenses["KEY-AAAA-1111"]["status"] = "SUSPENDED"
        status = pc.check()
        self.assertFalse(status["ok"])
        self.assertIn("suspended", status["message"])
        self.assertFalse((self.root / "pc1" / "machine.lic").exists())
        self.keygen.offline = True
        self.assertFalse(pc.check()["ok"], "stays blocked offline")

    def test_pc_removed_in_dashboard(self):
        pc = self.service()
        pc.activate("KEY-AAAA-1111")
        self.keygen.machines.clear()
        status = pc.check()
        self.assertFalse(status["ok"])
        self.assertIn("removed", status["message"])

    def test_seat_limit_and_deactivate_to_move(self):
        first, second = self.service(), self.service(fingerprint="c" * 64, folder="pc2")
        first.activate("KEY-AAAA-1111")
        with self.assertRaises(LicenseError) as ctx:
            second.activate("KEY-AAAA-1111")
        self.assertIn("maximum number of computers", str(ctx.exception))
        first.deactivate()
        self.assertFalse(first.check()["ok"])
        self.assertTrue(second.activate("KEY-AAAA-1111")["ok"])

    def test_reactivating_same_pc_uses_existing_seat(self):
        pc = self.service()
        pc.activate("KEY-AAAA-1111")
        (self.root / "pc1" / "machine.lic").unlink()
        self.assertTrue(pc.activate("KEY-AAAA-1111")["ok"])
        self.assertEqual(len(self.keygen.machines), 1)

    def test_clock_turned_back(self):
        pc = self.service()
        pc.activate("KEY-AAAA-1111")
        self.clock.now += timedelta(days=2)
        self.keygen.offline = True
        self.assertTrue(pc.check()["ok"])
        self.clock.now -= timedelta(days=3)
        status = pc.check()
        self.assertFalse(status["ok"])
        self.assertIn("date and time", status["message"])

    def test_bad_key_offline_and_unconfigured(self):
        pc = self.service()
        with self.assertRaises(LicenseError) as ctx:
            pc.activate("WRONG")
        self.assertIn("does not exist", str(ctx.exception))
        self.keygen.offline = True
        with self.assertRaises(LicenseError) as ctx:
            pc.activate("KEY-AAAA-1111")
        self.assertIn("internet", str(ctx.exception))
        unconfigured = self.service(account_id="", public_key_hex="")
        self.assertIn("no licence configuration", unconfigured.check()["message"])
        with self.assertRaises(LicenseError):
            unconfigured.activate("KEY-AAAA-1111")

    def test_expired_licence_inside_machine_file(self):
        self.keygen.licenses["KEY-AAAA-1111"]["expiry"] = "2026-12-01T00:00:00Z"
        pc = self.service()
        pc.activate("KEY-AAAA-1111")
        self.keygen.offline = True
        self.clock.now = datetime(2026, 12, 2, tzinfo=timezone.utc)
        self.assertIn("expired", pc.check()["message"])

    def test_real_fingerprint_is_stable(self):
        from phx.services.licensing import machine_fingerprint
        self.assertEqual(machine_fingerprint(), machine_fingerprint())
        self.assertEqual(len(machine_fingerprint()), 64)


class LicensingUiTests(unittest.TestCase):
    """The activation window and the Settings panel."""

    def setUp(self):
        import tkinter as tk
        try:
            probe = tk.Tk()
            probe.destroy()
        except tk.TclError as error:
            self.skipTest(f"No display available: {error}")
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.clock = Clock()
        self.keygen = FakeKeygen(self.clock)
        self.keygen.add_license("KEY-UI-1")
        self.licence = LicenseService(self.root / "lic", transport=self.keygen.transport, fingerprint="d" * 64,
                                      account_id=ACCOUNT, public_key_hex=self.keygen.public_hex, clock=self.clock)

    def test_activation_window(self):
        from phx.ui.activation import ActivationWindow
        window = ActivationWindow(self.licence, "Enter your licence key.")
        window.key.set("WRONG")
        window.activate()
        self.assertIn("does not exist", window.error.cget("text"))
        window.key.set("KEY-UI-1")
        window.activate()
        self.assertTrue(window.activated)

    def test_settings_licence_panel(self):
        from phx.services.container import Services
        from phx.ui.app import PhoebixApp
        from tests.test_layers import SAMPLE
        self.licence.activate("KEY-UI-1")
        services = Services(self.root / "db.sqlite3", SAMPLE)
        services.license = self.licence
        services.auth.login("admin", "admin123")
        services.auth.change_password("admin123", "admin123-new")
        app = PhoebixApp(services)
        self.addCleanup(app.destroy)
        app.show_shell()
        app.navigate("settings")
        app.update()
        text = app._pages["settings"].licence_text.cget("text")
        self.assertIn("Licensed", text)
        self.assertIn("Test Pharmacy", text)
        self.assertIn("…Y-UI-1", text)  # only the last 6 characters of the key are shown


if __name__ == "__main__":
    unittest.main()
