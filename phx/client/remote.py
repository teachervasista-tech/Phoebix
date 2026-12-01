"""RemoteServices: the same shape as phx.services.container.Services, but every call runs on the paired PC.

    conn = HubConnection.from_pairing_link(link)       # once, from the QR code
    pairing = conn.pair("Counter tablet")               # returns the token to store on the device
    svc = RemoteServices(HubConnection(host, port, fingerprint, token))
    svc.auth.login("asha", "...")
    svc.billing.checkout(request, "Cash")

Errors come back as the same exception types the desktop UI already handles (ServiceError, AuthError), plus
HubUnavailable (a ServiceError) when the PC cannot be reached. The connection pins the hub's certificate
fingerprint from the QR code, so the device only ever talks to that PC.
"""
import hashlib
import hmac
import http.client
import socket
import ssl
from urllib.parse import parse_qs, urlparse

from ..hub import codec
from ..hub.allowlist import ALLOWED
from ..services.core import AuthError, ServiceError, Session

DEFAULT_TIMEOUT = 20


class HubUnavailable(ServiceError):
    """The PC could not be reached (switched off, Phoebix closed, different Wi-Fi, firewall)."""


class NotPaired(ServiceError):
    """The PC does not recognise this device any more (removed in Settings, or never paired)."""


class HubConnection:
    def __init__(self, host, port, fingerprint, token=None, timeout=DEFAULT_TIMEOUT, on_address_change=None,
                 discover=True):
        self.host, self.port, self.fingerprint = host, int(port), (fingerprint or "").lower()
        self.token, self.timeout = token, timeout
        # Called with (host, port) when the hub was found at a new address, so the app can save it.
        self.on_address_change = on_address_change
        self.discover = discover

    @classmethod
    def from_pairing_link(cls, link):
        """Connection details and the one-time code from a phoebix://pair?... link (the QR code)."""
        parsed = urlparse(link.strip())
        query = {k: v[0] for k, v in parse_qs(parsed.query).items()}
        if f"{parsed.scheme}://{parsed.netloc}" != "phoebix://pair" or not all(k in query for k in ("h", "p", "fp", "c")):
            raise ServiceError("This is not a Phoebix pairing code.")
        return cls(query["h"], query["p"], query["fp"]), query["c"]

    # ---- transport ------------------------------------------------------
    def _open(self):
        try:
            return self._connect()
        except HubUnavailable as error:
            if not self.discover or not isinstance(error.__cause__, OSError):
                raise
            from ..hub.discovery import find_hub
            found = find_hub(self.fingerprint)
            if not found or found == (self.host, self.port):
                raise
            self.host, self.port = found
            if self.on_address_change:
                self.on_address_change(*found)
            return self._connect()

    def _connect(self):
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT)
        context.minimum_version = ssl.TLSVersion.TLSv1_2
        # The certificate is self-signed; trust comes from pinning its fingerprint below instead of a CA.
        context.check_hostname = False
        context.verify_mode = ssl.CERT_NONE
        conn = http.client.HTTPSConnection(self.host, self.port, timeout=self.timeout, context=context)
        try:
            conn.connect()
        except (OSError, ssl.SSLError) as error:
            conn.close()
            raise HubUnavailable(f"Can't reach the Phoebix PC at {self.host}. Check that Phoebix is open on the PC "
                                 f"and that this device is on the same Wi-Fi.") from error
        der = conn.sock.getpeercert(binary_form=True) or b""
        if not hmac.compare_digest(hashlib.sha256(der).hexdigest(), self.fingerprint):
            conn.close()
            raise HubUnavailable("The PC at this address is not the Phoebix PC this device was paired with. "
                                 "Pair the device again.")
        return conn

    def _request(self, method, path, payload=None):
        conn = self._open()
        try:
            headers = {"Content-Type": "application/json"}
            if self.token:
                headers["Authorization"] = f"Bearer {self.token}"
            conn.request(method, path, body=codec.dumps(payload) if payload is not None else None, headers=headers)
            response = conn.getresponse()
            raw = response.read()
        except (OSError, http.client.HTTPException) as error:
            raise HubUnavailable("The connection to the Phoebix PC was lost. Try again.") from error
        finally:
            conn.close()
        try:
            data = codec.loads(raw)
        except ValueError:
            raise HubUnavailable("The Phoebix PC sent a reply this device could not read.") from None
        error = data.get("error") if isinstance(data, dict) else None
        if error:
            kind, message = error.get("type"), error.get("message") or "The request failed."
            raise {"AuthError": AuthError, "NotPaired": NotPaired}.get(kind, ServiceError)(message)
        return data

    # ---- calls ----------------------------------------------------------
    def ping(self):
        return self._request("GET", "/ping")

    def pair(self, code, device_name):
        """Exchange the one-time code for this device's token (kept on the device from then on)."""
        result = self._request("POST", "/pair", {"code": code, "name": device_name})
        self.token = result["token"]
        return result

    def call(self, service, method, *args, **kwargs):
        return self._request("POST", "/rpc", {"service": service, "method": method, "args": list(args),
                                              "kwargs": kwargs})["result"]


class _ServiceProxy:
    def __init__(self, owner, name):
        self._owner, self._name = owner, name

    def __getattr__(self, method):
        if method.startswith("_") or method not in ALLOWED[self._name]:
            raise AttributeError(f"{self._name}.{method} is not available on mobile devices")
        return lambda *args, **kwargs: self._owner._call(self._name, method, *args, **kwargs)


class RemoteServices:
    """Drop-in for Services in the mobile UI. session mirrors the user signed in on the PC for this device."""

    def __init__(self, connection):
        self.connection = connection
        self.session = Session()
        self.license = None
        for name in ALLOWED:
            setattr(self, name, _ServiceProxy(self, name))

    def _call(self, service, method, *args, **kwargs):
        try:
            result = self.connection.call(service, method, *args, **kwargs)
        except (AuthError, NotPaired) as error:
            # Signed out on the PC (idle, restarted) or not paired: the UI must go back to sign-in.
            if not isinstance(error, AuthError) or "Sign in" in str(error):
                self.session.user = None
            raise
        if (service, method) == ("auth", "login"):
            self.session.user = result
        elif (service, method) == ("auth", "logout"):
            self.session.user = None
        return result


def device_label():
    return (socket.gethostname() or "Mobile device")[:60]
