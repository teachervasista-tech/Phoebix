"""Where Phoebix keeps its database, backups, licence and .env on each platform."""
import os
from pathlib import Path

from . import is_android


def app_dir(frozen, source_root):
    r"""The writable data folder.

    * Android: the app's private storage that Flet provides (FLET_APP_STORAGE_DATA).
    * Built Windows exe: %LOCALAPPDATA%\Phoebix.
    * Running from source: the repository folder, so development data stays next to the code.
    """
    if is_android():
        storage = os.environ.get("FLET_APP_STORAGE_DATA")
        return Path(storage) if storage else Path.home() / "phoebix"
    if frozen:
        localappdata = os.environ.get("LOCALAPPDATA", "")
        if localappdata:
            return Path(localappdata) / "Phoebix"
        return Path.home() / "AppData" / "Local" / "Phoebix"
    return Path(source_root)


def database_path(base):
    """PHOEBIX_DB_PATH overrides the default data/phoebix_desktop.sqlite3 under the app folder."""
    override = os.environ.get("PHOEBIX_DB_PATH")
    return Path(override) if override else Path(base) / "data" / "phoebix_desktop.sqlite3"


def backup_dir(base):
    """Default local backup folder; PHOEBIX_BACKUP_DIR overrides it (the Settings page can too)."""
    override = os.environ.get("PHOEBIX_BACKUP_DIR")
    return Path(override) if override else Path(base) / "backups"


def license_dir(base):
    return Path(base) / "license"


def load_env_file(base):
    """Read KEY=value lines from <app folder>/.env without overriding variables already set."""
    env_path = Path(base) / ".env"
    if not env_path.is_file():
        return
    for line in env_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            key, value = line.split("=", 1)
            os.environ.setdefault(key.strip(), value.strip().strip("\"'"))
