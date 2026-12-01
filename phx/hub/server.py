"""HTTPS server that runs inside the desktop app and serves paired devices.

Endpoints (all JSON, see codec.py):
  GET  /ping   no auth: {"app": "phoebix", "version": ...}; lets a device check it found the right hub.
  POST /pair   {"code", "name"} -> {"token", "deviceId", "name"}; the one-time code comes from the PC's QR code.
  POST /rpc    Authorization: Bearer <token>; {"service", "method", "args", "kwargs"} -> {"result": ...}
               or {"error": {"type", "message"}}.

Each paired device gets its own Services facade (Services.for_session), so each has its own signed-in user,
while all of them share the PC's database. Only methods in allowlist.ALLOWED can be called.
"""
import logging
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlencode

from .. import __version__
from ..services.core import AuthError, ServiceError
from . import codec, tls
from .allowlist import WITHOUT_SIGN_IN, allowed
from .discovery import Announcer, lan_address

log = logging.getLogger("phoebix.hub")

MAX_BODY = 16 * 1024 * 1024  # a 10 MB prescription, base64-encoded, plus the bill
IDLE_SIGN_OUT_SECONDS = 8 * 3600
REQUEST_TIMEOUT = 30
PAIR_SCHEME = "phoebix://pair"


def reject_file_paths(value):
    """Devices send file contents, never paths: a path would be read on the PC, not on the phone."""
    if isinstance(value, dict):
        rx = value.get("prescription")
        if isinstance(rx, str) and rx.strip():
            raise ServiceError("Send the prescription file itself, not a file path.")
        for item in value.values():
            reject_file_paths(item)
    elif isinstance(value, (list, tuple)):
        for item in value:
            reject_file_paths(item)


class Hub:
    def __init__(self, services, folder, port, host="0.0.0.0", idle_sign_out=IDLE_SIGN_OUT_SECONDS, announce=True):
        self.services, self.folder, self.port, self.host = services, folder, port, host
        self.announce = announce
        self.idle_sign_out = idle_sign_out
        self.fingerprint = None
        self.address = None
        self._server = self._thread = self._announcer = None
        self._facades, self._lock = {}, threading.Lock()

    # ---- lifecycle ------------------------------------------------------
    def start(self):
        cert_path, key_path = tls.ensure_certificate(self.folder)
        self.fingerprint = tls.certificate_fingerprint(cert_path)
        context = tls.server_context(cert_path, key_path)
        server = ThreadingHTTPServer((self.host, self.port), _Handler)
        server.daemon_threads = True
        # Handshake in each request's own thread, so one slow device cannot hold up the others.
        server.socket = context.wrap_socket(server.socket, server_side=True, do_handshake_on_connect=False)
        server.hub = self
        self._server = server
        self.port = server.server_address[1]  # the real port when 0 was asked for (tests)
        self.address = lan_address() if self.host in ("0.0.0.0", "") else self.host
        self._thread = threading.Thread(target=server.serve_forever, name="phoebix-hub", daemon=True)
        self._thread.start()
        if self.announce:
            self._announcer = Announcer(self.port, self.fingerprint, self.address)
            threading.Thread(target=self._announcer.start, name="phoebix-hub-mdns", daemon=True).start()
        return self

    def stop(self):
        if self._announcer:
            # zeroconf can take seconds to say goodbye on the network; never hold up closing the app for it.
            threading.Thread(target=self._announcer.stop, name="phoebix-hub-mdns-stop", daemon=True).start()
        if self._server:
            self._server.shutdown()
            self._server.server_close()
        self._server = self._thread = self._announcer = None
        with self._lock:
            self._facades.clear()

    @property
    def running(self):
        return self._server is not None

    def pairing_link(self, code):
        return f"{PAIR_SCHEME}?" + urlencode({"h": self.address, "p": self.port, "fp": self.fingerprint, "c": code})

    # ---- per-device sessions -------------------------------------------
    def facade_for(self, device):
        now = time.monotonic()
        with self._lock:
            entry = self._facades.get(device["id"])
            if entry is None:
                entry = self._facades[device["id"]] = [self.services.for_session(), now]
            facade, last_used = entry
            if now - last_used > self.idle_sign_out:
                facade.session.user = None
            entry[1] = now
            return facade

    def forget_device(self, device_id):
        with self._lock:
            self._facades.pop(device_id, None)

    # ---- request handling (called from handler threads) -----------------
    def handle_pair(self, body):
        return self.services.devices.complete_pairing(body.get("code"), body.get("name"))

    def handle_rpc(self, device, body):
        service, method = str(body.get("service") or ""), str(body.get("method") or "")
        args, kwargs = body.get("args") or [], body.get("kwargs") or {}
        if not allowed(service, method) or not isinstance(args, list) or not isinstance(kwargs, dict):
            raise ServiceError("This action is not available on mobile devices.")
        facade = self.facade_for(device)
        if (service, method) not in WITHOUT_SIGN_IN and not facade.session.user:
            raise AuthError("Sign in to continue.")
        reject_file_paths(args)
        reject_file_paths(kwargs)
        return getattr(getattr(facade, service), method)(*args, **kwargs)


class _Handler(BaseHTTPRequestHandler):
    server_version = "PhoebixHub"
    protocol_version = "HTTP/1.0"
    timeout = REQUEST_TIMEOUT

    def log_message(self, fmt, *args):  # keep request lines out of the desktop app's console
        log.debug("%s %s", self.client_address[0], fmt % args)

    @property
    def hub(self):
        return self.server.hub

    def _send(self, status, payload):
        data = codec.dumps(payload)
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _error(self, status, kind, message):
        self._send(status, {"error": {"type": kind, "message": message}})

    def do_GET(self):
        if self.path == "/ping":
            self._send(200, {"app": "phoebix", "version": __version__})
        else:
            self._error(404, "NotFound", "Not found.")

    def do_POST(self):
        try:
            length = int(self.headers.get("Content-Length") or 0)
        except ValueError:
            length = -1
        if not 0 < length <= MAX_BODY:
            return self._error(413 if length > MAX_BODY else 400, "ServiceError", "The request is empty or too large.")
        try:
            body = codec.loads(self.rfile.read(length))
            if not isinstance(body, dict):
                raise ValueError("not an object")
        except ValueError:
            return self._error(400, "ServiceError", "The request could not be read.")

        try:
            if self.path == "/pair":
                return self._send(200, self.hub.handle_pair(body))
            if self.path != "/rpc":
                return self._error(404, "NotFound", "Not found.")
            auth = self.headers.get("Authorization") or ""
            token = auth[7:].strip() if auth.startswith("Bearer ") else ""
            device = self.hub.services.devices.device_for_token(token)
            if not device:
                return self._error(401, "NotPaired", "This device is not paired with the PC (or was removed). "
                                                     "Pair it again from Settings on the PC.")
            return self._send(200, {"result": self.hub.handle_rpc(device, body)})
        except AuthError as error:
            return self._error(200, "AuthError", str(error))
        except ServiceError as error:
            return self._error(200, "ServiceError", str(error))
        except Exception:  # noqa: BLE001 - never leak internals to the network; log them on the PC
            log.exception("Hub request failed: %s", self.path)
            return self._error(500, "HubError", "The PC could not complete this request.")


class HubController:
    """What the desktop app holds: starts or stops the hub to match the saved hub settings."""

    def __init__(self, services, folder, announce=True):
        self.services, self.folder, self.announce = services, folder, announce
        self.hub, self.error = None, ""

    def apply(self):
        settings = self.services.devices.hub_settings()
        wanted = settings["enabled"]
        if self.hub and (not wanted or self.hub.port != settings["port"]):
            self.hub.stop()
            self.hub = None
        if wanted and not self.hub:
            try:
                self.hub = Hub(self.services, self.folder, settings["port"], announce=self.announce).start()
                self.error = ""
            except OSError as error:
                self.hub, self.error = None, f"Could not start on port {settings['port']}: {error.strerror or error}"
        if not wanted:
            self.error = ""
        return self.status()

    def status(self):
        hub = self.hub
        return {"running": bool(hub and hub.running), "address": hub.address if hub else "",
                "port": hub.port if hub else self.services.devices.hub_settings()["port"],
                "fingerprint": hub.fingerprint if hub else "", "error": self.error}

    def pairing_link(self, code):
        if not self.hub:
            raise ServiceError("Turn on mobile devices first.")
        return self.hub.pairing_link(code)

    def forget_device(self, device_id):
        if self.hub:
            self.hub.forget_device(device_id)

    def stop(self):
        if self.hub:
            self.hub.stop()
            self.hub = None
