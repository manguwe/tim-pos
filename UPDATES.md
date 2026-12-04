# Updating TIM-POS without breaking shops

## Once only: make your release key (do this BEFORE real shops install)
Android only installs an update over an app signed with the same key. Make one and never lose it.

PowerShell (needs Java; Android Studio includes keytool):
    keytool -genkeypair -v -keystore timpos.jks -alias timpos -keyalg RSA -keysize 2048 -validity 10000
    [Convert]::ToBase64String([IO.File]::ReadAllBytes("timpos.jks")) | Set-Clipboard

On GitHub: Settings > Secrets and variables > Actions, add:
- KEYSTORE_BASE64 (paste the clipboard)
- KEYSTORE_PASSWORD, KEY_ALIAS (timpos), KEY_PASSWORD
Keep timpos.jks and its passwords backed up somewhere safe (not in the repo).

Caution: phones that have the old debug-signed APK must uninstall once when you first switch to this key. Sync them first. After that, updates never need an uninstall.

## Every update
1. Push to GitHub. The build number is the Actions run number (it rises on every build).
2. Download the APK from the Actions run. Upload it somewhere with an https link (Drive/Dropbox direct link, or your server).
3. Get its sha256 (PowerShell: Get-FileHash app-release.apk) and size.
4. Dashboard > Releases > publish: version (e.g. 1.1.0), build number = the run number, size, https link, sha256, notes (what is new).
5. Set "oldest allowed" only if old versions must be forced to update.

## What shops see
When the phone is online and the app is open (and every 6 hours), a banner shows "New version available" with your notes and an Update now button. It downloads the APK; the shop taps it and installs over the old app. Sales and data stay. If a phone is below "oldest allowed" it must update before carrying on.
