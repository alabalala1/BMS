An elegant and robust way to protect a Flutter application using a hybrid offline/online approach is entirely achievable.

Before diving into the detailed plan, let's establish a quick reality check regarding app security. In Flutter, you cannot realistically "encrypt the entire application binary" so that it decrypts at runtime when a user types a key. Instead, what you are looking for is a Cryptographic Licensing System. The app's code remains compiled, but its core features are securely locked behind a cryptographic wall. To keep your system secure without requiring a continuous internet connection, you can use Asymmetric Cryptography (RSA or Ed25519). You keep the Private Key hidden on your own machine to generate activation keys, and embed a Public Key inside the Flutter app to verify them.

The Master Implementation Plan
Step 1: The 10-Day NTP-Verified Trial
To prevent users from simply changing their phone's settings clock backward to cheat the trial, you will use Network Time Protocol (NTP).

First Launch (Initialization):

The app checks if a trial_start_date exists in Flutter Secure Storage (which persists better than standard Shared Preferences and is encrypted on the device).

If it doesn't exist, the app forces an internet connection check to fetch the true timestamp from a reliable NTP server (e.g., time.google.com or time.windows.com) using a Flutter package like ntp.

Once fetched, save this trial_start_date securely.

Subsequent Launches (The "Two-Connect" Buffer):

Every time the app opens, check the local device time against the saved trial_start_date.

If the device is connected to the internet, silently fetch the NTP time in the background. Update a last_known_true_time variable.

Tamper Prevention: If the current device time is earlier than the last_known_true_time, the user has altered their clock. Immediately lock the app and display a warning.

Expiration:

If Current NTP Time (or validated local time) - trial_start_date > 10 days, set an internal flag is_expired = true, lock the user out, and show the activation screen.

Step 2: The Cryptographic Activation Key System
Since you want to sell keys offline without a heavy database architecture, an asymmetric signature verification system is ideal.

The Key Generator (Your Private Tool):

You create a simple desktop script or web tool (using Python or Dart) that holds a Private Key.

When someone buys the app, you take their unique identifier (like their email or a generated Device ID) and bundle it with an expiration condition (e.g., "user@email.com|lifetime").

You sign this string using your Private Key. This outputs a long cryptographic hash string. This string is their Activation Key.

The App Verifier (Inside your Flutter App):

The user pastes this Activation Key into your app.

The app contains your Public Key hardcoded into its source code.

Using cryptography, the Public Key mathematically verifies that the Activation Key could only have been created by your Private Key, and checks if it matches their email/Device ID.

Once verified, a permanent flag is_activated = true is written to Secure Storage, removing the 10-day limitation entirely.

Critical Caveat: The "Uninstall" Loophole
If a user completely uninstalls the app, Flutter's Secure Storage is wiped clean on Android (and sometimes iOS depending on iCloud keychain settings). If they reinstall, they could get another 10 days.

To prevent this without a centralized backend database, you should use a Device Fingerprint package (like android_id and device_info_plus) to capture a unique hardware hash. If you truly want zero-reset trials, you will need a minimal Firebase or Supabase database that simply records: [Device_ID : Trial_Start_Date]. When the app connects to the internet those two required times, it cross-references this database.

To help you visualize how these interlocking time checks, clock-tampering defenses, and cryptographic keys function inside your application state, use the simulator below.