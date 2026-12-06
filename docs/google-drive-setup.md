# Google Drive backup — Google Cloud setup

Nummi signs in with Google and calls the Drive API, so Google must know the app. One-time setup:

1. Open https://console.cloud.google.com/, create a project (e.g. "Nummi").
2. APIs & Services › Library › **Google Drive API** › Enable.
3. Google Auth Platform (APIs & Services › OAuth consent screen), user type External:
   * Data access › Add or remove scopes: only `https://www.googleapis.com/auth/drive.file`.
     It is a non-sensitive scope, so the app needs no verification.
   * Branding: app name "Nummi", your email as user support and developer contact, home page
     `https://github.com/lodauria/nummi`, privacy policy
     `https://lodauria.github.io/nummi/privacy-policy.html`, authorized domains `github.com` and
     `lodauria.github.io`. No logo: a logo requires brand verification, which needs a domain of
     your own. "Publish app" stays disabled until home page and privacy policy are filled in.
   * Audience › **Publish app** (to production). In "testing" only the listed test users can
     connect, and their authorizations expire after 7 days.
4. Clients › Create client › **Android**: package name `it.nummi.app`, SHA-1 of the signing key.
   Each key that signs an installed copy needs its own Android client:
   * App signing key `nummi-signing.jks` (release APKs and copies installed from Google Play,
     see `docs/development.md` › Signing):
     `A1:29:D3:A5:CD:16:26:D3:A7:81:E6:C8:30:52:3D:96:FF:2F:23:1A`.
   * Debug key `~/.android/debug.keystore` (debug builds):
     `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`
     (today `3E:C7:B5:0D:F1:33:AE:0B:08:B6:65:8F:B2:78:CE:56:1F:57:1B:3B`).
5. Clients › Create client › **Web application** (no redirect URIs). Copy its client id
   (`….apps.googleusercontent.com`) into `googleWebClientId` in `lib/google_config.dart`.
   Android sign-in uses it as `serverClientId`; it is not a secret.

While `googleWebClientId` is empty the Google Drive features are hidden.
