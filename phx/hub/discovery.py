"""Announce the hub on the shop network (mDNS / Bonjour) so devices find it again when the PC's address changes.

Optional: without the zeroconf package the hub still works; devices then use the address from pairing."""
import socket
import threading

SERVICE_TYPE = "_phoebix._tcp.local."


def lan_address():
    """This PC's address on the local network (no packet is sent; the OS just picks the outgoing interface)."""
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        probe.connect(("10.255.255.255", 1))
        return probe.getsockname()[0]
    except OSError:
        return "127.0.0.1"
    finally:
        probe.close()


class Announcer:
    def __init__(self, port, fingerprint, address=None):
        self.port, self.fingerprint, self.address = port, fingerprint, address or lan_address()
        self._zc = self._info = None

    def start(self):
        """Announce the hub; False when zeroconf is not installed or the network refuses it."""
        try:
            from zeroconf import ServiceInfo, Zeroconf
        except ImportError:
            return False
        try:
            name = f"Phoebix {socket.gethostname()[:40]}.{SERVICE_TYPE}"
            self._info = ServiceInfo(SERVICE_TYPE, name, addresses=[socket.inet_aton(self.address)], port=self.port,
                                     properties={"fp": self.fingerprint})
            self._zc = Zeroconf()
            self._zc.register_service(self._info)
            return True
        except Exception:  # noqa: BLE001 - discovery is a convenience; the hub works without it
            self.stop()
            return False

    def stop(self):
        zc, info, self._zc, self._info = self._zc, self._info, None, None
        if not zc:
            return
        try:
            if info:
                zc.unregister_service(info)
        except Exception:  # noqa: BLE001 - leaving the network quietly is best effort
            pass
        try:
            zc.close()
        except Exception:  # noqa: BLE001
            pass


def find_hub(fingerprint, timeout=3.0):
    """(address, port) of the hub with this certificate fingerprint on the local network, or None."""
    try:
        from zeroconf import ServiceBrowser, Zeroconf
    except ImportError:
        return None
    found, done = [], threading.Event()

    class Listener:
        def add_service(self, zc, type_, name):
            info = zc.get_service_info(type_, name, timeout=1000)
            if info and (info.properties or {}).get(b"fp", b"").decode() == fingerprint and info.addresses:
                found.append((socket.inet_ntoa(info.addresses[0]), info.port))
                done.set()

        def update_service(self, zc, type_, name):
            self.add_service(zc, type_, name)

        def remove_service(self, zc, type_, name):
            pass

    zc = Zeroconf()
    try:
        ServiceBrowser(zc, SERVICE_TYPE, Listener())
        done.wait(timeout)
    finally:
        zc.close()
    return found[0] if found else None
