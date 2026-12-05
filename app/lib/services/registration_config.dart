/// Where a new shop's registration (first run on a PC) is sent, built into Phoebix.
///
/// The app posts the details to Vasista Tech's Google Apps Script web app (tool/activation_relay.gs), which
/// emails them to [activationEmail] and adds a row to the registrations Google Sheet. The recipient is fixed
/// in the script, not here, so this URL can only ever deliver to Vasista Tech's own inbox and is safe to ship
/// inside the app.
library;

/// Shown to the shop when the email could not be sent, so they can write to it themselves.
const activationEmail = 'activation@vasista-tech.com';

/// Apps Script → Deploy → Manage deployments: the web app URL, such as
/// https://script.google.com/macros/s/AKfy…/exec. Empty: this build cannot send registrations (the shop is
/// asked to email [activationEmail] instead).
const activationRelayUrl =
    'https://script.google.com/a/macros/vasista-tech.com/s/AKfycbyv20-cdjWCz5QXG0SESk0pAd8xKH_kWc66-rgPZgY_bk9ClVJ1FmMHEDGKj95MjNoWbQ/exec';

/// How long to wait for the web app (each of its two requests) before treating the PC as offline.
const relayTimeout = Duration(seconds: 20);
