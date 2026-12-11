#!/usr/bin/env python3
"""Download Hebrew + English text from Sefaria into JSON files you bundle with the app.

UNTESTED: my sandbox couldn't reach sefaria.org, so run this on your Mac and check the output.
Sefaria asks developers not to hammer the API: this fetches each text once, with a pause.
For the whole siddur use their bulk export instead: https://github.com/Sefaria/Sefaria-Export

Usage:  python3 tools/fetch_sefaria.py            -> App/Resources/texts/*.json
"""
import json, pathlib, re, time, urllib.parse, urllib.request

OUT = pathlib.Path(__file__).resolve().parent.parent / "App" / "Resources" / "texts"
OUT.mkdir(parents=True, exist_ok=True)

# Ref -> output file. Add more (check refs on sefaria.org; siddur refs look like "Siddur Ashkenaz, Weekday, Shacharit, ...").
REFS = {f"Psalms.{n}": f"psalms_{n}.json" for n in (23, 27, 34, 37, 51, 118, 121)}
REFS["Deuteronomy.6.4-9"] = "shema_1.json"

TAG = re.compile(r"<[^>]+>")

def clean(s):
    return TAG.sub("", s).replace("&nbsp;", " ").strip() if isinstance(s, str) else s

def fetch(ref):
    url = ("https://www.sefaria.org/api/v3/texts/" + urllib.parse.quote(ref) +
           "?version=hebrew&version=english")
    with urllib.request.urlopen(url, timeout=30) as r:
        data = json.load(r)
    out = {"ref": ref}
    for v in data.get("versions", []):
        lang = v.get("actualLanguage") or v.get("language")
        text = v["text"]
        text = [clean(t) for t in text] if isinstance(text, list) else clean(text)
        out[lang] = {"title": v.get("versionTitle"), "license": v.get("license"), "text": text}
    return out

for ref, name in REFS.items():
    try:
        (OUT / name).write_text(json.dumps(fetch(ref), ensure_ascii=False, indent=1), encoding="utf-8")
        print("ok", ref)
    except Exception as e:
        print("FAILED", ref, e)
    time.sleep(1)
# NOTE: check each version's "license" field. Some English translations are CC-BY-NC / CC-BY-SA: fine for personal use,
# but check before sharing the app publicly.
