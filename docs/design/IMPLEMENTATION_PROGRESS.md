# V2 implementation progress

## Screen 02 — implemented
- Search by project/client, status filters, overdue filter and delivery alerts from real dates.
- Four project metrics, actual invoice totals/collections and expenses, optional budget.
- Quick creation sheet stores client, budget and start/delivery dates. Safe database upgrade 5 -> 6 adds nullable budget; existing rows remain valid.
- Fixed five navigation destinations preserved. Project cards open the existing workspace, pending Screen 03 redesign.
- No project manager or completion percentage exists in the current schema. UI explicitly marks them unavailable; completed projects show 100%. No invented percentages.
- Screen 03, 04 and 05 remain the next sequential steps from the supplied plan.

## Android identity and updates
- Keep applicationId `com.bms.app`, label `My BMS`, minimum API 24 and target API 36.
- CI builds Android only: universal, ARM32, ARM64 and x86_64. Build metadata includes package, SDKs, native architectures and signing certificate fingerprints.
- All APKs from the same run share a version code; each new run increments it.
- In-place updates require the same applicationId AND certificate, plus a non-decreasing version code. The previous preview used an ephemeral debug key. The old private key is unavailable, so it cannot be guaranteed that a new release will update that installation.
- Release signing is wired to GitHub Actions repository secrets: `BMS_KEYSTORE_BASE64`, `BMS_STORE_PASSWORD`, `BMS_KEY_PASSWORD`, `BMS_KEY_ALIAS`. Without them the preview keeps debug signing and emits a warning; this does not provide stable future updates.
- Generate one private release keystore, keep an offline backup, and add its contents/passwords to repository secrets. Never commit a keystore or password. `*.jks`, `*.keystore` and `.signing/` are ignored.
- Example local key generation: `keytool -genkeypair -v -keystore bms-release.jks -alias bms -keyalg RSA -keysize 2048 -validity 10000`. Run interactively so passwords stay out of shell history.
- PowerShell encoding for the file secret: `[Convert]::ToBase64String([IO.File]::ReadAllBytes('bms-release.jks')) | Set-Clipboard`. Paste directly into GitHub's BMS_KEYSTORE_BASE64 secret, then clear the clipboard.
- The reported Android text matches the system deprecated-ABI warning. Prefer ARM64 on ARM64 devices; verify build-info.txt before attributing it to target SDK. Current target SDK is already 36.
