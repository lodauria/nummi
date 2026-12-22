# Google Play listing

Everything needed to fill in Nummi's page and declarations in Play Console. Play Console labels
are given in English with the Italian console labels in brackets.

| Path | What it holds |
|---|---|
| `listing/<lang>/title.txt` | App name (max 30 characters) |
| `listing/<lang>/short_description.txt` | Short description (max 80) |
| `listing/<lang>/full_description.txt` | Full description (max 4000) |
| `listing/<lang>/release_notes.txt` | What's new in the current version (max 500), also used for the GitHub release |
| `graphics/icon-512.png` | Store icon, 512 × 512, full square (Play rounds the corners) |
| `graphics/feature-graphic-<lang>.png` | Feature graphic, 1024 × 500 |
| `screenshots/<lang>/01…06.png` | Phone screenshots, 1080 × 1920, with captions |
| `make_graphics.py` | Regenerates icon, feature graphics and screenshots |

`<lang>` is `en-US` (default language of the listing) or `it-IT` (translation).

## Regenerating the graphics

The screenshots are emulator captures of a **debug** build (release builds block captures) in
demo mode ("Try with sample data"), with the status bar in demo mode
(`adb shell settings put global sysui_demo_allowed 1`, then `am broadcast -a com.android.systemui.demo`
with `clock -e hhmm 0941`, a full battery, Wi-Fi with `-e fully true`, no mobile network and no
notifications). Capture with
`adb -s emulator-5554 emu screenrecord screenshot <dir>` (`adb screencap` is black with Impeller).
For Italian, reset the app and run `adb shell cmd locale set-app-locales it.nummi.app --locales it-IT`.

Put the 1080-wide captures in `<captures>/en/` and `<captures>/it/` with the names listed in
`CAPTIONS` in `make_graphics.py` (operations list, calculator, yearly overview, a category's
detail, reports, PIN creation with three digits typed), then run
`python store/make_graphics.py <captures>`. The script removes the "Demo mode" strip and adds the
caption. The captures themselves are not kept in the repository.

## Main store listing (Grow users › Store presence › Main store listing)

Copy the texts from `listing/`, upload the icon, the feature graphic and the six phone screenshots.
Add the Italian translation (Manage translations › Add your own translation text › Italian) with
the `it-IT` files. Tablet and Chromebook screenshots are optional and not provided.

## Store settings (Store settings / Impostazioni dello store)

* App category: **Finance** (Finanza). Tags: pick the closest to budgeting / expense tracking.
* Contact email: `lorenzodauria97@gmail.com`. Website: `https://github.com/lodauria/nummi`.
  Phone: leave empty.

## App content (Policy and programs › App content / Contenuti dell'app)

| Declaration | Answer | Why |
|---|---|---|
| Privacy policy | `https://lodauria.github.io/nummi/privacy-policy.html` | Source: `docs/privacy-policy.html`. |
| Ads (Annunci) | **No**, the app does not contain ads | |
| App access (Accesso all'app) | **All functionality is available without any special access** | The PIN is created by whoever installs the app; demo mode needs nothing. |
| Content rating (Classificazione dei contenuti) | Category **All other app types** (Tutti gli altri tipi di app); answer **No** to every question (violence, sexuality, language, drugs, gambling, user interaction or content sharing, location sharing, digital purchases, web browsing) | Expected result: PEGI 3 / Everyone. |
| Target audience (Pubblico di destinazione) | **18 and over** only; "could appeal to children": **No** | Keeps the app outside the Families policy. |
| News app (App di notizie) | **No** | |
| Health apps (App per la salute) | **None** of the health features | |
| Government apps | **No** | |
| Financial features (Funzionalità finanziarie) | **My app doesn't provide any financial features** (if the form lists an option for budgeting or personal finance tracking, pick that instead) | Nummi only records what the user types; it offers no banking, loans, payments, trading, crypto, insurance or advice. |
| Advertising ID (ID pubblicità) | **No** | The manifest has no `AD_ID` permission and no ads or analytics SDK. |
| Data safety (Sicurezza dei dati) | See below | |

### Data safety

* **Does your app collect or share any of the required user data types?** → **No.**
  That ends the form. Reasons, from Google's definitions:
  * Data processed only on the device is not "collected": operations, accounts, categories,
    settings, the PIN hash and the fingerprint result never leave the phone.
  * Data sent off the device but end-to-end encrypted, readable only by the sender and the
    recipient, does not have to be disclosed: Google Drive backups are encrypted on the phone with
    the user's backup password (Argon2id + XChaCha20-Poly1305) before upload, and only the user
    has the key.
  * Exports (encrypted backup files and CSV) are started by the user, who chooses where they go.
  * The developer has no server, no analytics and no crash reporting.
* If Google ever asks to declare the Google account email used for the Drive sign-in, declare
  **Email address**: collected, not shared, optional, for **App functionality**, processed on the
  device and sent only to Google to authorize Drive access.

## Before going to production

* Countries: all, or at least Italy and the English-speaking ones.
* Update `README.md`, which still says that Nummi is not on Google Play.
* Release notes: rewrite `release_notes.txt` for each version and paste both languages in the release.
