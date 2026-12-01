"""Platform glue: the few places where Windows desktop and Android differ (folders, opening files, device ID)."""
import os
import sys


def is_android():
    """True inside the Android build (CPython for Android exposes getandroidapilevel)."""
    return hasattr(sys, "getandroidapilevel") or "ANDROID_ARGUMENT" in os.environ or "ANDROID_ROOT" in os.environ \
        and "FLET_APP_STORAGE_DATA" in os.environ


def is_windows():
    return os.name == "nt"
