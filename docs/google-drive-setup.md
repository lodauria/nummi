# Google Drive backup — Google Cloud setup

Nummi signs in with Google and calls the Drive API, so Google must know the app. One-time setup:

1. Open https://console.cloud.google.com/, create a project (e.g. "Nummi").
2. APIs & Services › Library › **Google Drive API** › Enable.
3. APIs & Services › OAuth consent screen (Google Auth Platform): app name "Nummi", user type
   External, your email as support and developer contact. Data access › Add scope
   `https://www.googleapis.com/auth/drive.file`. Audience › **Publish app** (to production):
   `drive.file` is not a sensitive scope, so no verification is needed, and authorizations in
   "testing" mode expire after 7 days.
4. Clients › Create client › **Android**: package name `it.nummi.app`, SHA-1 of the signing key.
   Each key that signs an installed copy needs its own Android client:
   * Google Play app signing key (copies installed from Google Play): SHA-1 in Play Console ›
     Test and release › App integrity › App signing.
   * Upload key `nummi-upload.jks` (release builds made on this PC):
     `F1:1B:93:B9:9B:27:26:4A:5B:58:16:29:59:CA:F5:E8:37:EA:94:97`.
   * Debug key `~/.android/debug.keystore` (debug builds):
     `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`
     (today `3E:C7:B5:0D:F1:33:AE:0B:08:B6:65:8F:B2:78:CE:56:1F:57:1B:3B`).
5. Clients › Create client › **Web application** (no redirect URIs). Copy its client id
   (`….apps.googleusercontent.com`) into `googleWebClientId` in `lib/google_config.dart`.
   Android sign-in uses it as `serverClientId`; it is not a secret.

While `googleWebClientId` is empty the Google Drive features are hidden.
