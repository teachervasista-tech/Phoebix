"""Keygen.sh licensing: activate this PC, keep a signed machine file, and refuse to run without one.

How it holds together:
* Activation (online, once per PC): validate the licence key scoped to this PC's fingerprint, activate the
  PC as a Keygen "machine" if needed, then check out a machine file.
* The machine file is encrypted with SHA-256(licence key + fingerprint) and signed with the account's
  Ed25519 key. Phoebix only runs when the signature verifies with the public key compiled into the exe,
  the file is for this PC's fingerprint and has not expired. Copying the exe or its licence folder to
  another PC therefore does not work, and nobody can make a machine file without Keygen's private key.
* Every start (and every few hours while open) Phoebix re-validates online and renews the file. A licence
  that was suspended, expired or had this PC removed stops working at the next online check; offline, the
  PC keeps working until its machine file expires.
"""
import base64
import hashlib
import hmac
import json
import os
import platform
import socket
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path

from . import license_config
from .core import ServiceError

APP_SALT = b"phoebix-pharmacy-desktop"
MACHINE_FILE = "machine.lic"
STATE_FILE = "license.json"
ACTIVATION_CODES = ("NO_MACHINE", "NO_MACHINES", "FINGERPRINT_SCOPE_MISMATCH")
CLOCK_SKEW = timedelta(minutes=10)
JSON_API = "application/vnd.api+json"

MESSAGES = {
    "NOT_FOUND": "This licence key does not exist. Check it and try again.",
    "SUSPENDED": "This licence has been suspended. Contact your Phoebix supplier.",
    "EXPIRED": "This licence has expired. Contact your Phoebix supplier to renew it.",
    "BANNED": "This licence has been blocked. Contact your Phoebix supplier.",
    "OVERDUE": "This licence missed its required check-in. Connect to the internet and try again.",
    "TOO_MANY_MACHINES": "This licence is already in use on its maximum number of computers. Deactivate it on "
                         "another computer (Settings → Licence) or ask your supplier for more seats.",
    "NO_MACHINE": "This computer is not activated for this licence.",
    "NO_MACHINES": "This computer is not activated for this licence.",
    "FINGERPRINT_SCOPE_MISMATCH": "This computer is not activated for this licence.",
}


class LicenseError(ServiceError):
    """The licence cannot be used; the message is shown to the user."""


class Offline(Exception):
    """Keygen could not be reached (no internet, firewall, timeout)."""


def _now():
    return datetime.now(timezone.utc)


def _parse_time(value):
    if not value:
        return None
    return datetime.fromisoformat(str(value).replace("Z", "+00:00"))


def machine_fingerprint():
    """Stable per-Windows-install ID, hashed so the raw machine GUID never leaves the PC."""
    raw = ""
    if os.name == "nt":
        try:
            import winreg
            with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Cryptography", 0,
                                winreg.KEY_READ | winreg.KEY_WOW64_64KEY) as key:
                raw = winreg.QueryValueEx(key, "MachineGuid")[0]
        except OSError:
            raw = ""
    if not raw:
        for path in ("/etc/machine-id", "/var/lib/dbus/machine-id"):
            try:
                raw = Path(path).read_text().strip()
                break
            except OSError:
                continue
    if not raw:
        import uuid
        raw = f"{uuid.getnode():012x}-{platform.node()}"
    return hmac.new(APP_SALT, raw.encode(), hashlib.sha256).hexdigest()


def urllib_transport(method, url, headers, body=None, timeout=license_config.HTTP_TIMEOUT):
    """(status, parsed JSON or {}) — raises Offline when Keygen cannot be reached."""
    data = json.dumps(body).encode() if body is not None else None
    request = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:  # noqa: S310 - fixed https API URL
            raw = response.read()
            return response.status, json.loads(raw) if raw else {}
    except urllib.error.HTTPError as error:
        raw = error.read()
        try:
            return error.code, json.loads(raw) if raw else {}
        except ValueError:
            return error.code, {}
    except (urllib.error.URLError, TimeoutError, socket.timeout, ConnectionError, OSError) as error:
        raise Offline(str(error)) from error


def _errors_text(payload):
    errors = payload.get("errors") or []
    parts = []
    for e in errors:
        code = e.get("code") or ""
        if code in MESSAGES:
            return MESSAGES[code]
        parts.append(" ".join(x for x in (e.get("title"), e.get("detail")) if x))
    return "; ".join(p for p in parts if p) or "Keygen refused the request."


def _machine_limit(payload):
    for e in payload.get("errors") or []:
        if "MACHINE_LIMIT" in (e.get("code") or "") or "limit" in (e.get("detail") or "").lower():
            return True
    return False


def verify_machine_file(text, license_key, fingerprint, public_key_hex, now=None):
    """Check a Keygen machine file and return its decoded payload. Raises LicenseError if it is not
    genuine, not for this PC/licence, expired, or issued in the future (clock turned back)."""
    from cryptography.exceptions import InvalidSignature, InvalidTag
    from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
    from cryptography.hazmat.primitives.ciphers.aead import AESGCM

    now = now or _now()
    body = "".join(line.strip() for line in (text or "").splitlines() if line.strip() and not line.startswith("-----"))
    try:
        envelope = json.loads(base64.b64decode(body))
        enc, sig, alg = envelope["enc"], envelope["sig"], envelope["alg"]
    except (ValueError, KeyError, TypeError) as error:
        raise LicenseError("The licence file is damaged. Connect to the internet and activate again.") from error
    if alg not in ("aes-256-gcm+ed25519", "base64+ed25519"):
        raise LicenseError(f"Unsupported licence file algorithm '{alg}'.")
    try:
        public_key = Ed25519PublicKey.from_public_bytes(bytes.fromhex(public_key_hex))
        public_key.verify(base64.b64decode(sig), f"machine/{enc}".encode())
    except (InvalidSignature, ValueError) as error:
        raise LicenseError("The licence file is not genuine.") from error
    try:
        if alg.startswith("aes-256-gcm"):
            ciphertext, iv, tag = (base64.b64decode(part) for part in enc.split("."))
            key = hashlib.sha256((license_key + fingerprint).encode()).digest()
            plaintext = AESGCM(key).decrypt(iv, ciphertext + tag, None)
        else:
            plaintext = base64.b64decode(enc)
        payload = json.loads(plaintext)
    except (InvalidTag, ValueError) as error:
        raise LicenseError("This licence file belongs to another computer or licence key.") from error
    meta = payload.get("meta") or {}
    issued, expiry = _parse_time(meta.get("issued")), _parse_time(meta.get("expiry"))
    if not issued or not expiry:
        raise LicenseError("The licence file has no validity period.")
    if issued > now + CLOCK_SKEW:
        raise LicenseError("This computer's date and time are wrong (earlier than the licence was issued). "
                           "Correct the clock and start Phoebix again.")
    if expiry < now:
        raise LicenseError("The licence needs to be renewed online. Connect this computer to the internet and "
                           "start Phoebix again.")
    machine = payload.get("data") or {}
    if (machine.get("attributes") or {}).get("fingerprint") != fingerprint:
        raise LicenseError("This licence file belongs to another computer.")
    license_doc = next((i for i in payload.get("included") or [] if i.get("type") == "licenses"), None)
    if license_doc:
        attributes = license_doc.get("attributes") or {}
        status = (attributes.get("status") or "").upper()
        if status in ("SUSPENDED", "BANNED", "EXPIRED"):
            raise LicenseError(MESSAGES.get(status, f"Licence status: {status}."))
        license_expiry = _parse_time(attributes.get("expiry"))
        if license_expiry and license_expiry < now:
            raise LicenseError(MESSAGES["EXPIRED"])
    return payload


class LicenseService:
    def __init__(self, folder, transport=None, fingerprint=None, account_id=None, public_key_hex=None,
                 clock=None, ttl=None):
        self.folder = Path(folder)
        self.transport = transport or urllib_transport
        self.fingerprint = fingerprint or machine_fingerprint()
        self.account_id = account_id if account_id is not None else license_config.ACCOUNT_ID.strip()
        self.public_key_hex = public_key_hex if public_key_hex is not None else license_config.PUBLIC_KEY_HEX.strip()
        self.clock = clock or _now
        self.ttl = ttl or license_config.MACHINE_FILE_TTL_SECONDS
        self.last = None

    # ---- storage -----------------------------------------------------------
    @property
    def configured(self):
        return bool(self.account_id) and len(self.public_key_hex) == 64

    def _state(self):
        try:
            return json.loads((self.folder / STATE_FILE).read_text(encoding="utf-8"))
        except (OSError, ValueError):
            return {}

    def _save_state(self, state):
        self.folder.mkdir(parents=True, exist_ok=True)
        tmp = self.folder / (STATE_FILE + ".part")
        tmp.write_text(json.dumps(state), encoding="utf-8")
        os.replace(tmp, self.folder / STATE_FILE)

    def _save_machine_file(self, text):
        self.folder.mkdir(parents=True, exist_ok=True)
        tmp = self.folder / (MACHINE_FILE + ".part")
        tmp.write_text(text, encoding="utf-8")
        os.replace(tmp, self.folder / MACHINE_FILE)

    def _drop_machine_file(self):
        try:
            (self.folder / MACHINE_FILE).unlink()
        except OSError:
            pass

    # ---- Keygen API ----------------------------------------------------------
    def _url(self, path, query=None):
        url = license_config.API_BASE.format(account=urllib.parse.quote(self.account_id)) + path
        return url + ("?" + urllib.parse.urlencode(query, doseq=True) if query else "")

    def _call(self, method, path, key=None, body=None, query=None):
        headers = {"Accept": JSON_API}
        if body is not None:
            headers["Content-Type"] = JSON_API
        if key:
            headers["Authorization"] = f"License {key}"
        return self.transport(method, self._url(path, query), headers, body)

    def _validate(self, key):
        status, payload = self._call("POST", "/licenses/actions/validate-key",
                                     body={"meta": {"key": key, "scope": {"fingerprint": self.fingerprint}}})
        if status >= 500:
            raise Offline(f"Keygen returned {status}")
        if payload.get("errors") and not payload.get("meta"):
            raise LicenseError(_errors_text(payload))
        return payload

    def _activate_machine(self, key, license_id):
        status, payload = self._call("POST", "/machines", key=key, body={"data": {
            "type": "machines",
            "attributes": {"fingerprint": self.fingerprint, "platform": platform.platform(terse=True)[:60],
                           "name": (platform.node() or "Phoebix PC")[:60]},
            "relationships": {"license": {"data": {"type": "licenses", "id": license_id}}}}})
        if status >= 400 or payload.get("errors"):
            if _machine_limit(payload):
                raise LicenseError(MESSAGES["TOO_MANY_MACHINES"])
            raise LicenseError("Activation failed: " + _errors_text(payload))
        return payload["data"]["id"]

    def _check_out(self, key, machine_id):
        status, payload = self._call("POST", f"/machines/{urllib.parse.quote(machine_id, safe='')}/actions/check-out",
                                     key=key, query={"encrypt": "true", "ttl": self.ttl, "include": "license"})
        if status >= 400 or payload.get("errors"):
            raise LicenseError("Could not download the licence file: " + _errors_text(payload))
        certificate = ((payload.get("data") or {}).get("attributes") or {}).get("certificate")
        if not certificate:
            raise LicenseError("Keygen did not return a licence file.")
        return certificate

    # ---- what the app calls ----------------------------------------------------
    def status(self):
        """Offline check of what is on disk. Returns {"ok", "message", ...} and never touches the network."""
        if not self.configured:
            return self._result(False, "This copy of Phoebix has no licence configuration. Contact your supplier.")
        state = self._state()
        if not state.get("key"):
            return self._result(False, "Enter your licence key to activate Phoebix on this computer.")
        now = self.clock()
        last_seen = _parse_time(state.get("lastSeen"))
        if last_seen and now < last_seen - CLOCK_SKEW:
            return self._result(False, "This computer's date and time have gone backwards. Correct the clock and "
                                       "start Phoebix again.", state)
        try:
            text = (self.folder / MACHINE_FILE).read_text(encoding="utf-8")
        except OSError:
            return self._result(False, state.get("reason") or "This computer is not activated. Connect to the "
                                                               "internet and activate it.", state)
        try:
            payload = verify_machine_file(text, state["key"], self.fingerprint, self.public_key_hex, now)
        except LicenseError as error:
            return self._result(False, str(error), state)
        if not last_seen or now > last_seen:
            state["lastSeen"] = now.isoformat()
            self._save_state(state)
        expiry = _parse_time(payload["meta"]["expiry"])
        license_doc = next((i for i in payload.get("included") or [] if i.get("type") == "licenses"), {})
        attributes = license_doc.get("attributes") or {}
        return self._result(True, "Licensed", state, renewBy=expiry.isoformat(),
                            licenseName=attributes.get("name") or "", licenseExpiry=attributes.get("expiry"))

    def _result(self, ok, message, state=None, **extra):
        state = state or {}
        key = state.get("key", "")
        self.last = {"ok": ok, "message": message, "keyHint": f"…{key[-6:]}" if key else "",
                     "machineId": state.get("machineId", ""), "lastOnline": state.get("lastOnline", ""),
                     "fingerprint": self.fingerprint[:12], **extra}
        return self.last

    def refresh(self):
        """Online re-check: renew the machine file, or remove it if the licence/PC was revoked.
        Returns {"online": bool, "changed": bool}. Never raises for network trouble."""
        state = self._state()
        if not self.configured or not state.get("key"):
            return {"online": False, "changed": False}
        try:
            payload = self._validate(state["key"])
            meta = payload.get("meta") or {}
            if meta.get("valid"):
                machine_id = state.get("machineId") or self.fingerprint
                self._save_machine_file(self._check_out(state["key"], machine_id))
                state.update(lastOnline=self.clock().isoformat(), reason="")
                self._save_state(state)
                return {"online": True, "changed": False}
            code = meta.get("code") or ""
            reason = ("This computer was removed from the licence. Activate it again." if code in ACTIVATION_CODES
                      else MESSAGES.get(code) or f"Licence not valid: {meta.get('detail') or code}")
        except LicenseError as error:
            reason = str(error)
        except Offline:
            return {"online": False, "changed": False}
        self._drop_machine_file()
        state["reason"] = reason
        self._save_state(state)
        return {"online": True, "changed": True}

    def check(self, online=True):
        """Start-up check: refresh online when possible, then verify what is on disk."""
        if online:
            self.refresh()
        return self.status()

    def activate(self, license_key):
        """Activate this PC with a licence key (needs internet). Returns status() or raises LicenseError."""
        key = (license_key or "").strip()
        if not self.configured:
            raise LicenseError("This copy of Phoebix has no licence configuration. Contact your supplier.")
        if not key:
            raise LicenseError("Enter your licence key.")
        try:
            payload = self._validate(key)
            meta = payload.get("meta") or {}
            code = meta.get("code") or ""
            if meta.get("valid"):
                machine_id = self.fingerprint  # already activated on this PC; the fingerprint addresses it
            elif code in ACTIVATION_CODES:
                license_id = (payload.get("data") or {}).get("id")
                if not license_id:
                    raise LicenseError(MESSAGES["NOT_FOUND"])
                machine_id = self._activate_machine(key, license_id)
            else:
                raise LicenseError(MESSAGES.get(code) or f"Licence not valid: {meta.get('detail') or code}")
            certificate = self._check_out(key, machine_id)
        except Offline as error:
            raise LicenseError("Cannot reach the licence server. Check the internet connection and try again.") from error
        verify_machine_file(certificate, key, self.fingerprint, self.public_key_hex, self.clock())
        self._save_machine_file(certificate)
        now = self.clock().isoformat()
        self._save_state({"key": key, "machineId": machine_id, "lastOnline": now, "lastSeen": now, "reason": ""})
        return self.status()

    def deactivate(self):
        """Release this PC's seat (to move the licence to another computer). Needs internet."""
        state = self._state()
        if not state.get("key"):
            raise LicenseError("This computer is not activated.")
        machine_id = state.get("machineId") or self.fingerprint
        try:
            status, payload = self._call("DELETE", f"/machines/{urllib.parse.quote(machine_id, safe='')}",
                                         key=state["key"])
        except Offline as error:
            raise LicenseError("Deactivating needs an internet connection.") from error
        if status >= 400 and status != 404:
            raise LicenseError("Deactivation failed: " + _errors_text(payload))
        self._drop_machine_file()
        self._save_state({"reason": "This computer was deactivated."})
        return self.status()
