/// Keygen.sh licensing settings, built into Phoebix (ported from phx/services/license_config.py).
///
/// Neither value is secret: the account ID is part of every API URL, and the public key can only check
/// signatures. They are kept in code so a copied app cannot be pointed at someone else's Keygen account.
library;

/// Keygen dashboard → Settings: "Account ID".
const keygenAccountId = '7074c29e-d1dc-4a2b-bb86-e96fe761303a';

/// Keygen dashboard → Settings → Public keys: the Ed25519 key, as 64 hex characters.
const keygenPublicKeyHex = 'c05dc11d0d730dafe0cc955eb7c820dc7a03612f0a158e45deac8ba0036e6796';

const keygenApiBase = 'https://api.keygen.sh/v1/accounts/';

/// How long a PC may run without reaching Keygen. Each successful online check renews it.
const machineFileTtl = Duration(days: 30);

/// While Phoebix is open it checks the licence online this often.
const licenceRecheck = Duration(hours: 6);

/// How long to wait for Keygen before treating the PC as offline.
const keygenTimeout = Duration(seconds: 12);
