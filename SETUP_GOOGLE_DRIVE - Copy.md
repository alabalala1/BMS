# Google Drive Backup — Setup Guide

This document covers the **one-time manual setup** required for the Google
Drive backup/restore feature to work. The code is already implemented in the
app; you just need to create a Google Cloud project and an OAuth client.

The setup takes ~10 minutes. **Until you complete it, the "Sign in with
Google" button will fail with a clear error — that's expected, not a crash.**

> All of this is configured against **the app itself** (its package name +
> signing key), **not** your personal Google account. Once set up, *every*
> end user who installs the app signs in with *their own* Google account and
> backs up to *their own* Drive. See [Distribution checklist](#distribution-checklist)
> at the bottom.

---

## 1. Create (or open) a Google Cloud project

1. Go to <https://console.cloud.google.com/>.
2. Click the project picker (top bar) → **New Project**.
   - Name: e.g. `BMS App`
   - Click **Create**.
3. Make sure that project is now selected in the top bar.

## 2. Enable the Google Drive API

1. In the Console, open **APIs & Services → Library** (left sidebar).
2. Search for **Google Drive API**.
3. Open it → click **Enable**.

(Only the Drive API is needed — there is no Firebase setup for this feature.)

## 3. Configure the OAuth consent screen

1. Go to **APIs & Services → OAuth consent screen**.
2. User type: **External** → **Create**.
3. Fill in:
   - **App name**: `BMS App`
   - **User support email**: your email
   - **Developer contact information**: your email
4. Click **Save and Continue** through Scopes and Test users for now —
   we'll add the scope and test users below.

### 3a. Add the `drive.file` scope

A **scope** is a permission your app requests from the user. The app needs
exactly one: `drive.file`. This is the **minimum** permission — it lets the
app see and create **only** its own files (the `MyApp Backups` folder and the
backups inside it). The app can **never** read the user's other Drive files.

> **Do not** add `drive` (full access) or `drive.readonly` — those are
> over-broad and will trigger stricter Google verification. `drive.file` is
> all this feature needs.

You'll do this on the **Scopes** step of the consent screen wizard (the step
right after the basic app info you filled in step 3 above).

**If you're still in the wizard:**
1. You should be on the **Scopes** step (step 2 of 4 in the wizard).
2. Click the blue **Add or Remove Scopes** button.
3. A panel opens with a search box and a long filterable list of scopes.
4. In the **Manually add scopes** box (top right of the panel), paste this
   exact scope ID:
   ```
   https://www.googleapis.com/auth/drive.file
   ```
5. The scope appears in the selected list. Make sure its checkbox is **ticked**.
6. At the bottom of the panel, click **Save and Continue**. You should now see
   `drive.file` listed under "Non-sensitive scopes" on the Scopes step.
7. Click **Save and Continue** to move on.

**If you already finished the wizard (you're on the consent screen overview):**
1. Open **APIs & Services → OAuth consent screen**.
2. Under "Scopes", click **Edit app** (or scroll to the Scopes card and click
   the pencil icon).
3. Continue to the **Scopes** step and follow steps 2–7 above.

**How to verify it worked:** on the OAuth consent screen overview, the
**Scopes** card should list exactly one entry:
`https://www.googleapis.com/auth/drive.file`. If you see it, you're done
with this step.

### 3b. Add yourself as a test user (Development phase only)

The consent screen starts in **Testing** status. In Testing status, Google
blocks sign-in for everyone **except** accounts you explicitly list as
**Test users**. This is a safety measure while your app is unverified.

Since you're the developer, you must add your own Google account here or
**your own sign-in will fail** with an "access blocked" error.

1. Finish the wizard (keep clicking **Save and Continue**) until you land on
   the **Test users** step (step 4 of 4 in the wizard).
   - *If you already finished the wizard:* open
     **APIs & Services → OAuth consent screen**, find the **Test users**
     card, and click **+ Add Users**.
2. Click **+ Add Users**.
3. A small dialog appears with one email field.
4. Enter the **full Google email** you'll sign in with during testing — e.g.
   `yourname@gmail.com` (or any Google Workspace email). Use a **real**
   address you can actually open on your test device.
5. Click **Add** (then **Save** if you're in the overview, not the wizard).
6. Repeat if you want to test with a second account (e.g. a backup Gmail).

**How to verify it worked:** the **Test users** card on the consent screen
overview should list every email you added. Those accounts (and only those)
can now sign in while the app is in Testing status.

> **Why this matters:** if you skip this and try to sign in with an account
> that isn't a test user, Google shows the user an "Access blocked:
> This app's request is invalid" screen and sign-in fails silently from the
> app's perspective (it looks like the user cancelled).

> **For other people / public distribution:** test users are only for the
> Development phase. When you're ready to let anyone sign in, you move the
> consent screen to **Production** (see the Distribution checklist) and the
> test-user list stops mattering. Until then, every tester's Gmail must be
> added here first.

## 4. Create the Android OAuth credential

This is the key step that ties the app to Google.

1. Go to **APIs & Services → Credentials** → **Create Credentials** →
   **OAuth client ID**.
2. Application type: **Android**.
3. **Name**: `BMS Android` (anything you like).
4. **Package name**: `com.bms.app` *(must match `applicationId` in
   `android/app/build.gradle` exactly).*
5. **SHA-1 certificate fingerprint**: paste the SHA-1 of your keystore (see
   the next section for how to get it).
6. *(Optional but recommended)* **SHA-256**: paste it too.
7. Click **Create**.

### Getting your SHA-1 / SHA-256 fingerprints

You need to register a fingerprint for **every** keystore you build with.

#### Debug keystore (for `flutter run` / debug builds)

Run:

```bash
keytool -list -v \
  -alias androiddebugkey \
  -keystore %USERPROFILE%\.android\debug.keystore \
  -storepass android
```

(Git Bash / Linux / macOS: replace `%USERPROFILE%` with `~`.) Copy the
`SHA1:` and `SHA256:` lines.

#### Release keystore (for the APK/AAB you distribute)

Run:

```bash
keytool -list -v \
  -alias <your-release-alias> \
  -keystore <path-to-your-release.keystore>
```

Enter your keystore password when prompted. Copy the SHA-1 / SHA-256 lines.

> **You must register BOTH** the debug and release SHA-1 fingerprints to the
> same OAuth client (edit the client → add another fingerprint). This is the
> most common cause of "it works on my device but not after I distribute it".

> If you eventually publish via the **Google Play App Signing** program,
> Play re-signs your app with its own key. You must also add Play's
> **App signing key certificate** SHA-1 (found in Play Console → your app →
> Release → Setup → App signing). Add it the same way.

## 5. Put the Client ID into the app

> For an **Android-only** app, the `google_sign_in` package matches your app
> to the OAuth client purely via package name + SHA-1 that you registered in
> step 4. **You usually don't need to paste any Client ID string into the
> code.** The default configuration works.

If you later add iOS or a backend server, you'll need the **Client ID
string** — find it on the Credentials page (the value that looks like
`123456789-abc...apps.googleusercontent.com`).

- For a **server backend**, set `serverClientId` in
  `lib/services/google_drive/google_sign_in_service.dart`.
- For **iOS**, add a reversed-client-id URL scheme to
  `ios/Runner/Info.plist` (covered if/when you add iOS).

## 6. Build and test

```bash
flutter clean
flutter pub get
flutter run
```

1. Open the app → Settings → **الشبكة و المشاركة** tab.
2. Under **النسخ الاحتياطي على Google Drive**, tap
   **تسجيل الدخول بحساب Google**.
3. The native Google account picker appears → choose your account.
4. Grant the `drive.file` permission.
5. Tap **نسخ احتياطي إلى Google Drive** to upload.
6. Tap **استعادة من Google Drive** to list and restore.

---

## Distribution checklist

When you're ready to ship the app to other users, verify each item:

- [ ] **Release SHA-1 (and SHA-256)** registered in the OAuth client — not
      just the debug one. (See section 4.)
- [ ] If using **Google Play App Signing**: also add Play's **app signing
      key** SHA-1 to the OAuth client.
- [ ] **OAuth consent screen → Publish** (move from Testing → Production).
      In Testing mode, only users in the *Test users* list can sign in.
- [ ] Keep the package name `com.bms.app` — don't change it after publishing.
- [ ] **"Unverified app" warning**: because `drive.file` is a *sensitive*
      scope, users may see an "app not verified" screen. They can still
      proceed (Advanced → Go to app) and sign in works. To **remove** the
      warning for mass distribution you submit Google's verification process
      (brand verification + security assessment). For smaller or early
      distributions this is optional; most developers ship with the warning.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| Sign-in fails: `PlatformException(sign_in_failed, ...)` | SHA-1 not registered, or wrong package name in the OAuth client. |
| Works on `flutter run` but fails in release APK | Release SHA-1 not registered. |
| Only your account works, others get an error | Consent screen still in Testing — add them as test users, or publish. |
| `ApiRequestException` 403 with `drive.file` scope | Make sure you enabled the Drive API (section 2). |
| Sign-in succeeds but upload throws `DriveAuthException(expired)` | Token expired and couldn't refresh — sign out and sign back in. |
| "Unverified app" warning shown | Expected — users tap Advanced → Go to app. See distribution checklist. |

---

## What each Flutter package does

| Package | Why it's needed |
|---|---|
| `google_sign_in` | Shows the native Android account picker and obtains the OAuth tokens. |
| `googleapis` | The typed Google Drive REST client (`files.list/create/get/delete`, upload/download). |
| `googleapis_auth` | Auth plumbing (used together with the Drive client). |
| `http` | The HTTP transport used by the Drive client and our auth header injection. |

## Security / privacy

- **`drive.file` scope only** — the app can never see the user's other Drive
  files, only the ones it created (the `MyApp Backups` folder + backups).
- **Per-user isolation** — each end user signs in with their own Google
  account, so backups are stored in *their* Drive and only they can see them.
- **Manual only** — nothing is ever uploaded automatically; every action is
  triggered by a user tap.
