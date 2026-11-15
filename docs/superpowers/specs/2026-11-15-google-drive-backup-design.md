# Google Drive backup — design

Date: 2026-11-15. Status: approved in chat, waiting for spec review.

## Goal

Let the user keep encrypted backups of their data on their own Google Drive, made automatically
and periodically, and restore them from Drive (also on first launch on a new phone).

## Decisions

| Topic | Decision |
|---|---|
| Transport | Google Drive REST API v3, signed in with the user's Google account inside the app. |
| Scope | `https://www.googleapis.com/auth/drive.file` only (the app sees just the files it created). |
| Location | A visible folder named `Nummi` in the user's Drive. |
| Encryption | Same `NMB1` backup format as today, protected by the backup password. |
| Password for automatic backups | Asked once when automatic backup is turned on; the Argon2id key and its salt are kept in Keystore-backed secure storage, never the password itself. |
| Trigger | Tied to app use, no background work: when the app is left, and again on unlock / resume. |
| Frequencies | Every change, daily (default), weekly, monthly. A backup is only made when the data changed since the last successful upload. |
| Retention | Last 10 backups made by Nummi in the folder; older ones are deleted. |
| Restore | From the Backup screen and from the first-run welcome cards. |

Rejected: true background backups with WorkManager (needs a background Dart engine, a native
plugin for a silent token and reading the vault outside the app; unreliable on MIUI; it would save
the same data, since data only changes while the app is used). Rejected: a single Drive file picked
through the Storage Access Framework (one copy only, background writes to the Drive provider are not
guaranteed).

## Components

### `lib/drive.dart` — Drive client (no UI)

Takes an authenticated `http.Client` (bearer token added by the caller), so tests pass a
`MockClient`. Operations:

* `findOrCreateFolder()` → folder id of `Nummi` (`mimeType = application/vnd.google-apps.folder`,
  `trashed = false`), created in the Drive root when missing.
* `upload(folderId, name, bytes)` → multipart upload (`uploadType=multipart`), returns file id.
* `list(folderId)` → backups in the folder: id, name, size, createdTime, newest first. Only files
  ending in `.nummi`.
* `download(fileId)` → bytes (`alt=media`).
* `delete(fileId)`.

HTTP errors become a `DriveError` with a kind: `offline`, `unauthorized` (401/403 on auth),
`other` (status + message).

### `lib/auto_backup.dart` — scheduling (pure logic)

* `enum BackupFrequency { everyChange, daily, weekly, monthly }`.
* `class DriveBackupConfig` — device-local settings, JSON in `flutter_secure_storage`:
  `enabled`, `frequency`, `accountEmail`, `lastSuccess` (DateTime?), `lastHash` (hex SHA-256 of
  the plaintext JSON of the last uploaded data), `lastError` (String?), `needsReconnect` (bool),
  `salt` and `key` (base64; present only while automatic backup is on).
* `bool isDue(config, now, dataHash)` — false when disabled, needing reconnection, or
  `dataHash == lastHash`; otherwise true for `everyChange`, and for the other frequencies when
  `lastSuccess` is null or at least 1 day / 7 days / 1 calendar month old.
* `List<String> toDelete(backups, keep: 10)` — ids of backups beyond the newest 10.
* `String backupName(DateTime)` → `Nummi_Backup_yyyy-MM-dd_HHmm.nummi`.

The config is not stored in `Data`, because `Data` goes into backups and the key must never
travel with them; it is also specific to the phone.

### `lib/vault.dart`

* `makeBackupWithKey(Data data, Uint8List salt, Uint8List key)` — same output as `makeBackup`
  but with a given salt/key, so automatic backups need no Argon2id run. `makeBackup` reuses it.
* Files made this way open with the existing `readBackup(bytes, password)`.

### `lib/state.dart` — `AppState`

* Holds the loaded `DriveBackupConfig` and a `DriveService` (sign-in + client).
* `paused()`: before the PIN check / `lock()`, if not demo and `isDue`, seal the bytes now (data is
  cleared by `lock()`), then upload asynchronously. The upload runs even with the PIN off.
* `resumed()` and after unlock: if `isDue` (e.g. a previous failure, or recurring operations just
  booked), run it again.
* Only one backup runs at a time; a request while one is running is dropped.
* On success: `lastSuccess`, `lastHash`, clear `lastError`, apply retention. On failure: store
  `lastError`; on `unauthorized` set `needsReconnect` (automatic backups pause until the user
  reconnects from the Backup screen). No pop-up when the failure happens while leaving the app.
* Google sign-in screens run inside `outside()`, so they don't trigger the PIN lock.

### Sign-in

`google_sign_in` v7: `authenticate()` for the account, `authorizationClient` for the
`drive.file` scope and the access token. Silent authorization is used for automatic backups; the
interactive flow only when the user taps a button. A web OAuth client id is passed as
`serverClientId` if the Credential Manager flow requires it.

## UI

### Backup screen — new "Google Drive" section (below the two current cards)

* Not connected: "Connect Google Drive".
* Connected: account email and "Disconnect" (clears token, salt, key and config); switch
  "Automatic backup" (turning it on asks the backup password twice with the strength meter, as
  today); frequency picker; "Back up now"; status line ("Last backup: …" or the last error in the
  error colour, or "Reconnect Google Drive"); "Restore from Google Drive" (list with date and size →
  password → "replaces your data" confirmation → existing restore); "Change backup password"
  (derives a new salt/key for future backups).
* Hidden in demo mode, like the other backup actions.

### Settings

A "Google Drive backup" entry that opens the Backup screen.

### First run

Next to "Restore a backup" (file), "Restore from Google Drive": sign in → list → password → PIN
creation, as the file restore. After it, offer to turn on automatic backup with the password just
used (no second prompt).

### Text

All new strings in `lib/l10n/app_it.arb` and `lib/l10n/app_en.arb`.

## Security model changes (to record in `MECHANICS.md`)

* Release builds get the `INTERNET` permission. The app only talks to Google sign-in and
  `www.googleapis.com`, and only once Drive is connected.
* Only the `NMB1` file encrypted with the backup password leaves the phone; Google sees file
  name, date and size.
* The derived backup key stays in Keystore-backed storage and never goes into a backup.
* `FLAG_SECURE`, `allowBackup=false`, the PIN lock and the vault encryption are unchanged.
* Update "Left out on purpose" (automatic backups now exist, to Drive) and "Security".

## Google Cloud setup (done by the user, guided)

1. Create a Google Cloud project and enable the Google Drive API.
2. OAuth consent screen: external, app name Nummi, scope `drive.file`, publish to production
   (non-sensitive scope, no verification; in testing mode grants expire after 7 days).
3. OAuth client of type Android: package `it.nummi.app`, SHA-1 of `~/.android/debug.keystore`
   (`3E:C7:B5:0D:F1:33:AE:0B:08:B6:65:8F:B2:78:CE:56:1F:57:1B:3B`), which signs both debug and
   release builds.
4. OAuth client of type Web, if needed for `serverClientId`; its id goes into the code.

## Testing

* Unit: `isDue` for each frequency, same/different hash, disabled, `needsReconnect`;
  `toDelete`; `backupName`; config JSON round trip; `makeBackupWithKey` output opens with
  `readBackup` and the password; Drive client against `MockClient` (folder lookup/creation,
  multipart body, list parsing and filtering, download, delete, error mapping).
* Existing widget and l10n tests keep passing; `flutter analyze` clean.
* Manual on the `Pixel_3_API_29` emulator (Play Store image): connect, back up now, see the file
  on Drive, automatic backup when leaving the app after a change, retention, restore from the
  Backup screen and from first run. The physical phone only if the user asks.

## Out of scope

Wi-Fi-only option, background (WorkManager) backups, backups to other cloud providers, syncing
between devices.
