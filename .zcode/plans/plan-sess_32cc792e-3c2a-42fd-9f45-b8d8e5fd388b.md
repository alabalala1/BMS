## Google Drive Backup/Restore — Implementation Plan

Confirmed: **Raw `.db` file** format, **new Google Drive section** in the Network tab, **full working code + setup docs**, and **dynamic per-user auth** (works for any end user who installs the app — not tied to your account).

### Code changes (what I'll write)

1. **`pubspec.yaml`** — add `google_sign_in: ^6.2.1`, `googleapis: ^13.0.0`, `googleapis_auth: ^1.6.0`, `http: ^1.2.0`.

2. **`lib/services/google_drive/google_sign_in_service.dart`** (NEW) — auth logic separated from UI. Uses `GoogleSignIn(scopes: [DriveApi.driveFileScope])` so the app sees only files it created. Handles sign-in / silent sign-in / sign-out, exposes an authenticated `http.Client` that auto-refreshes expired tokens. Typed `AuthError` for cancel/denial/expiry.

3. **`lib/services/google_drive/google_drive_service.dart`** (NEW) — dedicated Drive service: `findOrCreateFolder("MyApp Backups")` (reuse if exists), `uploadBackup`, `listBackups`, `downloadBackup`, `deleteBackup`. All `async`. Typed exceptions: `DriveAuthException`, `DriveNetworkException`, `DriveApiException` (detects 401 → re-auth), `NoInternetException`.

4. **`lib/services/google_drive/backup_provider.dart`** (NEW) — `ChangeNotifier` matching your `HttpServerProvider` pattern. State: `isSignedIn`, `currentUserEmail`, `isBusy`, `backups`. Reuses `DatabaseHelper.getDatabaseBackupPath()` (upload) + `importDatabase()` (restore). **Manual-only** — backup/restore only fire on button taps.

5. **`lib/main.dart`** — register `BackupProvider` in `MultiProvider`.

6. **`lib/features/settings/screens/settings_screen.dart`** — add new section **"النسخ الاحتياطي على Google Drive"** at top of `_buildNetworkTab()`: sign-in/out card, backup button, restore via bottom-sheet list (tap=restore, icon=delete), busy spinners, Arabic snackbars/dialogs matching existing style.

7. **`SETUP_GOOGLE_DRIVE.md`** (NEW) — manual GCP setup (enable Drive API, OAuth consent screen, Android OAuth client with package name `com.bms.app` + **SHA-1/SHA-256 for both debug AND release keystores**, Client ID to paste into code). Plus a **Distribution checklist** (release SHA-1, publish consent screen to Production, `drive.file` unverified-app warning).

### Why it's distribution-ready
- Client ID is tied to the **app** (package + signing cert), not your account.
- `drive.file` scope = each user only sees their own backups.
- Works for any end user once their device's Google account picker picks an account.

No changes needed to `database_helper.dart`, `AndroidManifest.xml`, or Gradle (minSdk 24 already satisfies `google_sign_in`).

After writing: run `flutter pub get` + `flutter analyze`.

### One manual dependency
The OAuth **Client ID** from GCP must be pasted into `google_sign_in_service.dart` — I'll leave a clearly-marked constant for it. Until then, sign-in fails with a clear config error (no crash).