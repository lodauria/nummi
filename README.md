<p align="center">
  <img src="branding/nummi-icon-512.png" alt="Nummi logo" width="112">
</p>

<h1 align="center">Nummi</h1>

<p align="center">
  <b>Know where your money goes, and keep it to yourself.</b><br>
  A personal finance app for Android. No account, no ads, no cloud: your data stays on your phone, encrypted.
</p>

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=it.nummi.app"><img alt="Get it on Google Play" src="https://img.shields.io/badge/Google%20Play-download-0F7C67"></a>
  <a href="https://github.com/lodauria/nummi/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/lodauria/nummi?label=APK&color=0F7C67"></a>
  <img alt="Android 7.0+" src="https://img.shields.io/badge/Android-7.0%2B-3FD0A7">
  <img alt="Built with Flutter" src="https://img.shields.io/badge/built%20with-Flutter-02569B">
  <img alt="English and Italian" src="https://img.shields.io/badge/languages-EN%20%7C%20IT-F3C14E">
  <a href="LICENSE"><img alt="License: GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-B8860B"></a>
</p>

<p align="center">
  <img src="docs/screenshots/home.png" alt="Operations list" width="200">&nbsp;
  <img src="docs/screenshots/overview.png" alt="Monthly overview by category" width="200">&nbsp;
  <img src="docs/screenshots/reports.png" alt="Yearly report with the cash flow by category" width="200">
</p>

## Why Nummi

Most budgeting apps want you to sign up, sync to their servers or watch ads. Nummi does none of
that. You write down what you spend and earn, and Nummi shows you where it went: by day, by
category, by month and by year. Everything is stored in a single encrypted file on your phone,
behind a PIN or your fingerprint.

## Features

- **Fast entry.** Add an expense in a few taps, with a built-in calculator (`12.50+8`), categories,
  tags and notes. Save frequent ones as templates.
- **Accounts and transfers.** Current account, credit card, savings… Move money between them and
  choose which ones count in your totals.
- **Recurring and planned.** Rent, salary, subscriptions: set them once and they are booked when
  due. See what is planned up to the end of the month.
- **Reports.** Month and year overview by category and tag, cash flow from income to expenses and
  savings, trends over the last 12 months, comparison with the average and with the year before.
- **Your data, your way.** Encrypted backups to a file or to your own Google Drive, plus CSV import
  and export for spreadsheets.
- **Comfortable.** Light and dark theme, English and Italian, amounts in your currency formatted
  for your language.
- **Try before you commit.** Start with sample data to explore the app, then begin for real.

<p align="center">
  <img src="docs/screenshots/calc.png" alt="New operation with the built-in calculator" width="200">&nbsp;
  <img src="docs/screenshots/trends.png" alt="Expenses by category over the last 12 months" width="200">&nbsp;
  <img src="docs/screenshots/drawer.png" alt="Side menu" width="200">
</p>

## Privacy and security

- **Nothing leaves your phone** unless you turn on the Google Drive backup. There is no Nummi
  server and no analytics.
- **Encrypted at rest.** The data file is encrypted with XChaCha20-Poly1305; the key lives in the
  Android Keystore.
- **Locked when you leave.** A 6-digit PIN (stored only as an Argon2id hash) or your fingerprint is
  asked as soon as you switch away. Repeated wrong PINs make you wait longer and longer.
- **Backups are encrypted too**, with a separate backup password, so you can restore them on a new
  phone. On Google Drive Nummi can only see the files it created, and Google only sees encrypted
  files.
- **No screenshots** of the app and its content is hidden in the recent apps screen.

The full security model is in [`MECHANICS.md`](MECHANICS.md#security).

## Download and install

You need Android 7.0 or newer.

**[Get Nummi on Google Play](https://play.google.com/store/apps/details?id=it.nummi.app)**: the
easiest way, with automatic updates.

Then open Nummi, pick **Try with sample data** to look around, or set your PIN and start.

### Without Google Play

You can also install the APK file published in the
[GitHub releases](https://github.com/lodauria/nummi/releases/latest):

1. On your phone, open the
   **[latest release](https://github.com/lodauria/nummi/releases/latest)**.
2. Under **Assets**, tap `nummi-<version>.apk` to download it.
3. Open the downloaded file (from the browser's notification or from the *Files* / *Downloads* app).
4. The first time, Android asks you to allow installs from this source: tap **Settings**, turn on
   **Allow from this source**, then go back.
5. Tap **Install**. If Google Play Protect says the app is from an unknown developer, choose
   **More details › Install anyway**.

**Updating the APK:** download the APK of the new release and install it over the existing app. Your data
is kept. It is still a good idea to make a backup first (side menu › *Backup*).

## Build from source

Nummi is a Flutter app. With Flutter, JDK 17 and the Android SDK installed:

```sh
flutter test
flutter build apk --release   # build/app/outputs/flutter-apk/app-release.apk
```

More details, including how releases are published, are in
[`docs/development.md`](docs/development.md).

## Documentation

- [`MECHANICS.md`](MECHANICS.md): rules, data model, formulas and security model.
- [`docs/development.md`](docs/development.md): building, testing, signing and releasing.
- [`store/`](store/): Google Play texts, graphics and declarations.
- [`branding/`](branding/): logo, icon and brand colours.

## License

Copyright © 2026 Lorenzo D'Auria. Nummi is free software, released under the
[GNU General Public License, version 3](LICENSE): you can use, study, change and share it, as long
as you keep the copyright notices and release your modified versions under the same license.
The Outfit font has its own license, the [SIL Open Font License](assets/fonts/Outfit-OFL.txt).
