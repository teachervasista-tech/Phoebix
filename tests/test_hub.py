"""The desktop hub and the mobile client, end to end over a real HTTPS socket on this machine."""
import tempfile
import unittest
from pathlib import Path

from phx.client.remote import HubConnection, HubUnavailable, NotPaired, RemoteServices
from phx.hub import codec
from phx.hub.allowlist import ALLOWED
from phx.hub.server import Hub
from phx.services.container import Services
from phx.services.core import AuthError, ServiceError

ROOT = Path(__file__).resolve().parents[1]
SAMPLE = ROOT / "sample_state.json"


class HubTestCase(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.svc = Services(Path(self.tmp.name) / "t.sqlite3", SAMPLE)
        self.hub = Hub(self.svc, Path(self.tmp.name) / "hub", port=0, host="127.0.0.1", announce=False).start()
        self.addCleanup(self.hub.stop)
        self.svc.auth.login("admin", "admin123")

    def pair(self, name="Counter tablet"):
        code = self.svc.devices.start_pairing()["code"]
        conn, link_code = HubConnection.from_pairing_link(self.hub.pairing_link(code))
        conn.discover = False
        self.assertEqual(link_code, code)
        conn.pair(link_code, name)
        return conn

    def remote(self):
        remote = RemoteServices(self.pair())
        remote.auth.login("admin", "admin123")
        return remote

    def stock(self, svc, product_id, batch_id):
        product = next(p for p in svc.inventory.products() if p["id"] == product_id)
        return next(b for b in product["batches"] if b["id"] == batch_id)["stock"]


class PairingTests(HubTestCase):
    def test_ping_needs_no_pairing(self):
        conn = HubConnection("127.0.0.1", self.hub.port, self.hub.fingerprint, discover=False)
        self.assertEqual(conn.ping()["app"], "phoebix")

    def test_code_pairs_one_device_only(self):
        code = self.svc.devices.start_pairing()["code"]
        conn, _ = HubConnection.from_pairing_link(self.hub.pairing_link(code))
        conn.discover = False
        result = conn.pair(code, "Phone 1")
        self.assertTrue(result["token"])
        self.assertEqual(self.svc.devices.list()[0]["name"], "Phone 1")
        with self.assertRaises(ServiceError):
            HubConnection("127.0.0.1", self.hub.port, self.hub.fingerprint, discover=False).pair(code, "Phone 2")

    def test_wrong_code_and_unpaired_token_are_refused(self):
        self.svc.devices.start_pairing()
        conn = HubConnection("127.0.0.1", self.hub.port, self.hub.fingerprint, discover=False)
        with self.assertRaises(ServiceError):
            conn.pair("guess", "Phone")
        conn.token = "not-a-token"
        with self.assertRaises(NotPaired):
            conn.call("inventory", "products")

    def test_wrong_certificate_fingerprint_is_refused(self):
        conn = HubConnection("127.0.0.1", self.hub.port, "0" * 64, discover=False)
        with self.assertRaises(HubUnavailable):
            conn.ping()

    def test_revoked_device_stops_working(self):
        remote = self.remote()
        self.assertTrue(remote.inventory.products())
        self.svc.devices.revoke(self.svc.devices.list()[0]["id"])
        with self.assertRaises(NotPaired):
            remote.inventory.products()
        self.assertIsNone(remote.session.user)

    def test_only_admin_can_pair(self):
        self.svc.auth.logout()
        with self.assertRaises(AuthError):
            self.svc.devices.start_pairing()

    def test_hub_unreachable_is_a_service_error(self):
        port = self.hub.port
        self.hub.stop()
        with self.assertRaises(HubUnavailable):
            HubConnection("127.0.0.1", port, "0" * 64, timeout=2, discover=False).ping()


class RemoteCallTests(HubTestCase):
    def test_every_call_needs_sign_in_except_login(self):
        remote = RemoteServices(self.pair())
        with self.assertRaises(AuthError):
            remote.inventory.products()
        with self.assertRaises(AuthError):
            remote.auth.login("admin", "wrong")
        user = remote.auth.login("admin", "admin123")
        self.assertEqual(remote.session.user["username"], user["username"])
        remote.auth.logout()
        self.assertIsNone(remote.session.user)
        with self.assertRaises(AuthError):
            remote.inventory.products()

    def test_each_device_has_its_own_session(self):
        first = self.remote()
        second = RemoteServices(self.pair("Phone 2"))
        self.assertTrue(first.inventory.products())
        with self.assertRaises(AuthError):
            second.inventory.products()

    def test_sale_from_device_updates_the_pc(self):
        remote = self.remote()
        product = self.svc.inventory.products()[0]
        batch = next(b for b in product["batches"] if b["stock"] > 5)
        before = self.stock(self.svc, product["id"], batch["id"])
        sale = remote.billing.checkout({"lines": [{"productId": product["id"], "batchId": batch["id"], "qty": 2}]},
                                       "Cash")
        self.assertEqual(self.svc.billing.sale(sale["id"])["id"], sale["id"])
        self.assertLess(self.stock(self.svc, product["id"], batch["id"]), before)
        self.assertEqual(self.stock(remote, product["id"], batch["id"]), self.stock(self.svc, product["id"], batch["id"]))
        invoice = remote.billing.invoice(sale["id"])
        self.assertEqual(invoice["sale"]["id"], sale["id"])

    def test_prescription_travels_as_bytes_not_as_a_path(self):
        remote = self.remote()
        product = self.svc.inventory.products()[0]
        batch = next(b for b in product["batches"] if b["stock"] > 5)
        line = {"productId": product["id"], "batchId": batch["id"], "qty": 1}
        secret = Path(self.tmp.name) / "pc-only.png"
        secret.write_bytes(b"\x89PNG on the PC")
        with self.assertRaises(ServiceError):
            remote.billing.checkout({"lines": [line], "prescription": str(secret)}, "Cash")
        sale = remote.billing.checkout({"lines": [line], "prescription": {"name": "rx.png", "data": b"\x89PNG phone"}},
                                       "Cash")
        attachment = remote.billing.sale(sale["id"])["attachments"][0]
        name, content = remote.billing.attachment(attachment["id"])
        self.assertEqual((name, content), ("rx.png", b"\x89PNG phone"))
        with self.assertRaises(ServiceError):
            remote.billing.checkout({"lines": [line], "prescription": {"name": "rx.exe", "data": b"MZ"}}, "Cash")

    def test_methods_outside_the_allowlist_are_refused(self):
        remote = self.remote()
        with self.assertRaises(AttributeError):
            remote.backup.restore  # noqa: B018 - not even offered by the client
        for service, method in (("backup", "restore"), ("purchases", "read_bill_file"), ("reports", "export_sales"),
                                ("devices", "list"), ("auth", "_failures"), ("db", "path")):
            with self.assertRaises(ServiceError, msg=f"{service}.{method}"):
                remote.connection.call(service, method, "C:/anything")

    def test_csv_and_bill_file_by_content(self):
        remote = self.remote()
        self.assertTrue(remote.reports.csv_text("sales").startswith("Invoice,"))
        table = remote.purchases.read_bill_data("bill.csv", b"Item,Batch,Expiry,Qty,Rate\nPara,B1,2027-01,10,5\n")
        self.assertEqual(table["rows"][0][0], "Para")

    def test_allowlisted_methods_exist(self):
        for service, methods in ALLOWED.items():
            for method in methods:
                self.assertTrue(callable(getattr(getattr(self.svc, service), method, None)), f"{service}.{method}")


class CodecTests(unittest.TestCase):
    def test_round_trip_of_python_types(self):
        value = {"b": b"\x00\xff", "s": {2, 1}, "t": (1, 2), "n": None}
        self.assertEqual(codec.loads(codec.dumps(value)), {"b": b"\x00\xff", "s": [1, 2], "t": [1, 2], "n": None})


if __name__ == "__main__":
    unittest.main()
