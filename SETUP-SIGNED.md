# Signed install, no Mac (paid Apple Developer Program)

Two ways to get the signed app onto your iPhone, both from the same cloud build:
- **A. Link in Safari:** open the install page on your iPhone, tap Install.
- **B. USB-C from Windows:** download `Ner.ipa` from the build and install it with Sideloadly -> "Normal Install" (no re-signing).

Signing lasts about a year (until the profile/certificate expire). Renew the membership, re-run steps 3-4 for a new profile, and rebuild.
This is untested end to end. If a step fails, copy the exact error back to Claude.

I assumed your developer account is under your own name (Individual). A company account works the same way.

## 0. Pick your names (once)
In `project.yml` and `Shared/Models.swift` replace `com.yourname` with something unique, e.g. `com.shai.ner`:
- App ID: `com.shai.ner`
- Widget ID: `com.shai.ner.widgets`
- App Group: `group.com.shai.ner`

## 1. Get your iPhone's UDID
Windows: install **Apple Devices** (Microsoft Store) or iTunes, plug in the iPhone, click the device; click the serial number/"Model" line until the **UDID** appears; copy it. (Wording varies by app version.)

## 2. Certificate (Windows PowerShell)
1. `windows\1-make-key-and-csr.ps1` creates `keys\ner.key` and `keys\ner.csr`.
2. developer.apple.com -> Certificates, IDs & Profiles -> **Certificates -> +** -> **Apple Distribution** -> upload `ner.csr` -> download the `.cer`, save as `keys\distribution.cer`.

## 3. Identifiers, device, profiles (developer.apple.com, in a browser)
1. **Identifiers -> + -> App Groups**: `group.com.shai.ner`.
2. **Identifiers -> + -> App IDs -> App**: `com.shai.ner`; tick **App Groups** -> Configure -> select your group. Repeat for `com.shai.ner.widgets`.
3. **Devices -> +**: iOS, your name, the UDID.
4. **Profiles -> + -> Ad Hoc**: choose App ID `com.shai.ner`, the Apple Distribution certificate, your iPhone. Name it exactly **Ner AdHoc**. Download, save as `keys\Ner_AdHoc.mobileprovision`.
5. Same again for `com.shai.ner.widgets`, name **Ner Widgets AdHoc**, save as `keys\Ner_Widgets_AdHoc.mobileprovision`.

## 4. Secrets
Run `windows\2-make-secrets.ps1`. In your GitHub repo: Settings -> Secrets and variables -> Actions -> New repository secret, add the five from `keys\secrets.txt`:
`BUILD_CERT_P12_BASE64`, `BUILD_CERT_PASSWORD`, `PROFILE_APP_BASE64`, `PROFILE_WIDGET_BASE64`, `TEAM_ID`. Then delete `secrets.txt`.

## 5. Turn on the install page
Repo -> Settings -> Pages -> Source: **GitHub Actions**. (Free GitHub Pages needs a public repo; the IPA is then downloadable by anyone with the link but only installs on devices in your profile.)

## 6. Build
Actions tab -> **Build signed IPA + install page** -> Run workflow.
- **A:** open `https://<your-github-username-lowercase>.github.io/<repo>/` in Safari on the iPhone -> Install. First time: Settings -> General -> VPN & Device Management -> trust your developer certificate if asked; enable Developer Mode if asked.
- **B:** on the finished run, download artifact **Ner-signed-ipa**, unzip, open Sideloadly, plug in the iPhone, drag `Ner.ipa` in, choose **Normal Install** (not Apple ID Sideload).

## Later: app blocking
The paid account can request Apple's Family Controls entitlement (needed for Torah Lock-style app blocking). It is a separate request that Apple reviews and may refuse, so it is not part of this build.
