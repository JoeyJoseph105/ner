# Ner (working title) — free Shabbat times, tefillah & Tehillim app

A personal-use iOS app (SwiftUI + WidgetKit) in the spirit of Torah Lock, with no subscription.

## What's in this starter
| Area | Status |
|---|---|
| Shabbat candle lighting / Havdalah / parasha from Hebcal, cached 8 weeks ahead | written, **not compiled or run** |
| Lock Screen + Home widgets (Shabbat times, rotating Tehillim verse) | written, not compiled |
| Morning flow: Modeh Ani → Shema (HE/EN toggle, Continue, streak) | written, not compiled |
| Tehillim categories screen | UI shell only |
| Wallpaper generator (renders image → Photos) | written, not compiled |
| "Candle lighting in 45 min" reminders | written, not compiled |
| Sefaria text download script for full siddur / Tehillim | untested |

I had no Mac/Xcode or network access to Hebcal/Sefaria in my sandbox, so expect a few compile errors on first build. Paste them back to me and I'll fix them.

## Run it (Mac + Xcode + free Apple ID)
1. `brew install xcodegen`
2. Edit `project.yml`: replace `com.yourname` (bundle ids and app group) with your own; make the same change to `AppGroup.id` in `Shared/Models.swift`.
3. `xcodegen generate && open Ner.xcodeproj`
4. In Xcode → Signing & Capabilities, choose your Personal Team for both targets, plug in your iPhone, Run.
5. Free-account limits: the app stops opening after **7 days** (re-run from Xcode), max 3 apps installed this way.

## Zmanim sources
- **Hebcal** (free, CC BY 4.0, keep the attribution): candle lighting minutes before sunset (`b`) and Havdalah by tzeit (`M=on`) or minutes after sunset (`m=`). The `chabad` preset in `Models.swift` is a placeholder (50 min): check it against your local Chabad luach.
- **Chabad.org**: I found no documented public API, so I haven't scraped it. Compare Hebcal with their page for your city, then tune the preset.
- Differences of 1–2 minutes between sources are normal.

## Roadmap
1. Build & run, confirm Shabbat times match your local luach.
2. Run `tools/fetch_sefaria.py`; load full Tehillim 1-150 with HE/EN and categories (Calm, Strength, Hope, Gratitude, Guidance, Healing).
3. Siddur: Shacharit / Mincha / Maariv (Ashkenaz or Sefard nusach) from Sefaria export; Birkot HaShachar, Netilat Yadayim, Asher Yatzar, Aleinu, Birkat HaMazon as optional "daily flow" blocks.
4. Torah learning: Parashat HaShavua summary, Daf Yomi, Pirkei Avot, short daily "Key takeaway / Apply it" cards.
5. Polish: bundled Hebrew font, dark mode, widget variety, Hebrew date, Yom Tov handling.
6. Optional "return to love of Judaism" layer: small daily mitzvah suggestions, tiny gentle goals, no streak guilt.

## Things iOS won't let a free app do
- **App blocking** (Torah Lock's "pray to unlock"): needs Apple's Family Controls entitlement. Apple's forums say Personal Teams can't use it; it needs the paid Developer Program ($99/yr) plus Apple's approval. Free alternative: a Shortcuts automation that opens the app at set times.
- **Setting wallpaper automatically**: not allowed; the app saves an image and you set it from Photos.
- **Shabbat mode that locks other apps**: same entitlement as blocking.

## No Mac? Build in the cloud, install from Windows
1. Create a GitHub repo (public = free macOS build minutes), upload this folder (including `.github/workflows/build-ipa.yml`).
2. Edit `project.yml` bundle ids / app group first (see above).
3. Actions tab -> "Build unsigned IPA" -> Run workflow. Compile errors show in the log; paste them to Claude.
4. Download the `Ner-unsigned-ipa` artifact, unzip, drag `Ner.ipa` into Sideloadly (Windows, free Apple ID, iTunes from apple.com installed, iPhone on USB). Trust the developer in Settings, enable Developer Mode.
5. Free-Apple-ID installs expire every 7 days: re-sign with Sideloadly, or look at AltStore / SideStore for automatic refresh.
Unverified: whether Sideloadly keeps the App Group (needed for the widgets to read the app's data) on a free Apple ID. If widgets show "Open Ner to set your location", that's the symptom; tell me and I'll switch the widgets to fetch on their own.

## Paid Apple Developer account? Signed install (no Mac)
See `SETUP-SIGNED.md`: Safari install link, or USB-C from Windows with Sideloadly "Normal Install". Windows PowerShell helpers are in `windows/`.
