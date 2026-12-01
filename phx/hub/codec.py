"""JSON for hub calls, shared by the hub and the mobile client.

Service results are plain JSON apart from a few Python types: bytes (prescription files) travel as
{"$bytes": base64}, sets and tuples as lists, dates as ISO text and paths as text.
"""
import base64
import json
from datetime import date, datetime
from pathlib import PurePath

BYTES_TAG = "$bytes"


def _default(value):
    if isinstance(value, (bytes, bytearray)):
        return {BYTES_TAG: base64.b64encode(bytes(value)).decode("ascii")}
    if isinstance(value, (set, frozenset)):
        return sorted(value, key=str)
    if isinstance(value, (datetime, date)):
        return value.isoformat()
    if isinstance(value, PurePath):
        return str(value)
    raise TypeError(f"{type(value).__name__} cannot be sent to or from the hub")


def _object_hook(obj):
    if len(obj) == 1 and BYTES_TAG in obj:
        return base64.b64decode(obj[BYTES_TAG])
    return obj


def dumps(value):
    return json.dumps(value, default=_default, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


def loads(raw):
    return json.loads(raw.decode("utf-8") if isinstance(raw, (bytes, bytearray)) else raw, object_hook=_object_hook)
