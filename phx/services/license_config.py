"""Keygen.sh licensing settings, compiled into Phoebix.exe.

Neither value is secret: the account ID is part of every API URL and the public key can only *check*
signatures. They are kept in code (not in .env) so a copied exe cannot be pointed at someone else's
Keygen account or signing key. Fill both in from the Keygen dashboard before building a release
(build_exe.bat refuses to build while they are empty).
"""

# Keygen dashboard -> Settings: "Account ID" (a UUID).
ACCOUNT_ID = "7074c29e-d1dc-4a2b-bb86-e96fe761303a"

# Keygen dashboard -> Settings -> Public keys: the Ed25519 key, as 64 hex characters.
PUBLIC_KEY_HEX = "c05dc11d0d730dafe0cc955eb7c820dc7a03612f0a158e45deac8ba0036e6796"

API_BASE = "https://api.keygen.sh/v1/accounts/{account}"

# How long a PC may run without reaching Keygen. Each successful online check renews it.
MACHINE_FILE_TTL_SECONDS = 30 * 24 * 3600

# While Phoebix is open it re-checks the licence online this often.
RECHECK_SECONDS = 6 * 3600

# Seconds to wait for Keygen before treating the PC as offline.
HTTP_TIMEOUT = 12


def is_configured():
    return bool(ACCOUNT_ID.strip()) and len(PUBLIC_KEY_HEX.strip()) == 64
