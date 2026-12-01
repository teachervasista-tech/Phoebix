"""A stable raw identifier for this device, used (hashed) as the licence fingerprint."""
import os
import platform
import uuid
from pathlib import Path

from . import is_android

DEVICE_ID_FILE = "device-id"


def _windows_machine_guid():
    try:
        import winreg
        with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Cryptography", 0,
                            winreg.KEY_READ | winreg.KEY_WOW64_64KEY) as key:
            return winreg.QueryValueEx(key, "MachineGuid")[0]
    except OSError:
        return ""


def _install_id(folder):
    """A random ID made once per install and kept in app storage (Android gives apps no hardware ID)."""
    folder = Path(folder)
    path = folder / DEVICE_ID_FILE
    try:
        value = path.read_text(encoding="utf-8").strip()
        if value:
            return value
    except OSError:
        pass
    value = uuid.uuid4().hex
    folder.mkdir(parents=True, exist_ok=True)
    path.write_text(value, encoding="utf-8")
    return value


def raw_device_id(storage_dir=None):
    """Windows MachineGuid; on Android a per-install ID in storage_dir; elsewhere machine-id or MAC + hostname.

    Reinstalling the Android app makes a new ID, so the licence sees a new device (deactivate the old one)."""
    if is_android():
        return _install_id(storage_dir or os.environ.get("FLET_APP_STORAGE_DATA") or Path.home())
    raw = _windows_machine_guid() if os.name == "nt" else ""
    if not raw:
        for path in ("/etc/machine-id", "/var/lib/dbus/machine-id"):
            try:
                raw = Path(path).read_text().strip()
                break
            except OSError:
                continue
    return raw or f"{uuid.getnode():012x}-{platform.node()}"
