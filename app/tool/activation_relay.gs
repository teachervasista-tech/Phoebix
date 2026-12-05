/**
 * Phoebix registration relay: a Google Apps Script web app, attached to the registrations Google Sheet.
 *
 * When a shop registers Phoebix on a new PC, the app POSTs JSON here:
 *   { subject, body, replyTo, fields: { registeredAt, businessName, …, computerId, version } }
 * The script emails subject + body to TO (reply-to: the shop owner) and adds a row to the "Registrations"
 * tab, then answers { ok: true }, or { ok: false, error } so the app tells the shop and retries later.
 * The recipient is fixed here, so the public web app URL can only ever send mail to Vasista Tech.
 *
 * Setting up (once):
 *  1. Signed in to the Workspace account that should send the emails, create a Google Sheet, for example
 *     "Phoebix registrations".
 *  2. In the Sheet: Extensions → Apps Script. Replace Code.gs with this file and save.
 *  3. Choose the function testRelay and press Run. Allow the permissions it asks for (send email as you,
 *     edit this spreadsheet). A test email arrives and a test row appears; delete the row afterwards.
 *  4. Deploy → New deployment → type "Web app". Execute as: Me. Who has access: Anyone. Deploy.
 *  5. Copy the web app URL (https://script.google.com/macros/s/…/exec) into activationRelayUrl in
 *     app/lib/services/registration_config.dart, then build the Windows app.
 *
 * Changing this script later: Deploy → Manage deployments → edit (pencil) → Version: New version → Deploy.
 * That keeps the same URL, so apps already installed keep working. "New deployment" would make a new URL.
 *
 * Opening the URL in a browser shows {"ok":true,"service":"phoebix-registration"}: a quick check that it is up.
 */

const TO = 'activation@vasista-tech.com';
const SHEET_NAME = 'Registrations';
const SUBJECT_START = 'Activation request - ';

/** The Sheet's columns: [field the app sends, column heading]. receivedAt and emailStatus are added here. */
const COLUMNS = [
  ['receivedAt', 'Received'],
  ['registeredAt', 'Registered (shop PC time)'],
  ['storeName', 'Store name'],
  ['ownerName', 'Owner'],
  ['businessName', 'Business name'],
  ['businessType', 'Business type'],
  ['mobile', 'Mobile'],
  ['email', 'Email'],
  ['pan', 'PAN'],
  ['address', 'Address'],
  ['city', 'City'],
  ['state', 'State'],
  ['pincode', 'PIN code'],
  ['storePhone', 'Store phone'],
  ['gstin', 'GSTIN'],
  ['drugLicense', 'Drug licence no.'],
  ['computerId', 'Computer ID'],
  ['computerName', 'Computer name'],
  ['version', 'Phoebix version'],
  ['emailStatus', 'Email'],
];

function doPost(e) {
  let data;
  try {
    data = JSON.parse(e.postData.contents);
  } catch (err) {
    return reply_({ ok: false, error: 'The request was not valid JSON.' });
  }
  const subject = text_(data.subject, 200);
  const body = text_(data.body, 5000);
  if (!subject.startsWith(SUBJECT_START) || !body) {
    return reply_({ ok: false, error: 'This is not a Phoebix registration.' });
  }
  const fields = data.fields && typeof data.fields === 'object' ? data.fields : {};
  const replyTo = text_(data.replyTo, 120);

  const lock = LockService.getScriptLock();
  lock.waitLock(20000);
  try {
    try {
      const mail = { to: TO, subject: subject, body: body, name: 'Phoebix registration' };
      if (/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(replyTo)) mail.replyTo = replyTo;
      MailApp.sendEmail(mail);
    } catch (err) {
      // Logged anyway, so a registration is never lost; the app sends it again later (a second row then).
      log_(fields, 'Not sent: ' + message_(err));
      return reply_({ ok: false, error: message_(err) });
    }
    log_(fields, 'Sent');
    return reply_({ ok: true });
  } finally {
    lock.releaseLock();
  }
}

function doGet() {
  return reply_({ ok: true, service: 'phoebix-registration' });
}

/** Run once from the editor (step 3): asks for permissions, then sends a test email and logs a test row. */
function testRelay() {
  const result = doPost({
    postData: {
      contents: JSON.stringify({
        subject: SUBJECT_START + 'Test Pharmacy - Test Owner',
        body: 'A test of the Phoebix registration relay. Delete the test row from the Sheet.',
        replyTo: Session.getActiveUser().getEmail(),
        fields: { registeredAt: new Date().toISOString(), storeName: 'Test Pharmacy', ownerName: 'Test Owner' },
      }),
    },
  });
  Logger.log(result.getContent());
}

function log_(fields, emailStatus) {
  const book = SpreadsheetApp.getActiveSpreadsheet();
  const sheet = book.getSheetByName(SHEET_NAME) || book.insertSheet(SHEET_NAME);
  if (sheet.getLastRow() === 0) {
    sheet.appendRow(COLUMNS.map(function (c) { return c[1]; }));
    sheet.getRange(1, 1, 1, COLUMNS.length).setFontWeight('bold');
    sheet.setFrozenRows(1);
  }
  const values = Object.assign({}, fields, { receivedAt: new Date(), emailStatus: emailStatus });
  sheet.appendRow(COLUMNS.map(function (c) {
    const value = values[c[0]];
    return value instanceof Date ? value : cell_(value);
  }));
}

/** Text for a cell. Anything starting like a formula (=, +, -, @) is kept as plain text, never run. */
function cell_(value) {
  const t = text_(value, 300);
  return /^[=+\-@]/.test(t) ? "'" + t : t;
}

function text_(value, limit) {
  if (value === null || value === undefined) return '';
  return String(value).trim().slice(0, limit);
}

function message_(err) {
  return String((err && err.message) || err);
}

function reply_(object) {
  return ContentService.createTextOutput(JSON.stringify(object)).setMimeType(ContentService.MimeType.JSON);
}
