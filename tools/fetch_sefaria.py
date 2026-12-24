#!/usr/bin/env python3
"""Runs on the GitHub build machine (it has internet). Writes App/Resources/{tehillim,siddur}.json.
Hebrew: Tanach with Nikkud (public domain). English psalms: JPS 1917 (public domain).
Siddur: Sefaria's Siddur Ashkenaz, weekday Shacharit / Minchah / Maariv, plus Birkat Hamazon. Whatever fails is skipped
and the app falls back to live loading, so a Sefaria hiccup never breaks the build."""
import json, pathlib, re, sys, time, urllib.parse, urllib.request

OUT = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "App/Resources")
OUT.mkdir(parents=True, exist_ok=True)
API = "https://www.sefaria.org/api/"
UA = {"User-Agent": "Ner-personal-app/1.0"}

KILL = [re.compile(p, re.S) for p in (r"<sup.*?</sup>", r"<i class=.footnote.*?</i>", r"<[^>]+>")]
def clean(s):
    for k in KILL: s = k.sub("", s)
    return re.sub(r"\s+", " ", s.replace("&nbsp;", " ").replace("&thinsp;", " ")).strip()

def flat(x):
    if isinstance(x, str): return [t for t in [clean(x)] if t]
    if isinstance(x, list): return [t for i in x for t in flat(i)]
    return []

def get(url, tries=3):
    for i in range(tries):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=40) as r:
                return json.load(r)
        except Exception as e:
            err = e; time.sleep(1.5 * (i + 1))
    raise err

def text(ref, he_ver=None, en_ver=None):
    q = urllib.parse.quote(ref)
    attempts = []
    if he_ver and en_ver:
        attempts.append(f"?version=hebrew%7C{urllib.parse.quote(he_ver)}&version=english%7C{urllib.parse.quote(en_ver)}")
    attempts.append("?version=hebrew&version=english")
    for a in attempts:
        try:
            d = get(f"{API}v3/texts/{q}{a}")
            he, en = [], []
            for v in d.get("versions", []):
                lang = v.get("language") or v.get("actualLanguage")
                (he if lang == "he" else en).extend(flat(v.get("text")))
            if he: return he, en
        except Exception as e:
            print("  retry plain:", ref, e)
    return [], []

# ---------- Tehillim ----------
psalms = []
for n in range(1, 151):
    he, en = text(f"Psalms.{n}", "Tanach with Nikkud", "The Holy Scriptures: A New Translation (JPS 1917)")
    if he:
        psalms.append({"n": n, "he": he, "en": en})
    time.sleep(0.15)
print("psalms", len(psalms))
(OUT / "tehillim.json").write_text(json.dumps(psalms, ensure_ascii=False), encoding="utf-8")

# ---------- Siddur ----------
def title(node, lang):
    for t in node.get("titles", []):
        if t.get("lang") == lang and t.get("primary"): return t["text"]
    for t in node.get("titles", []):
        if t.get("lang") == lang: return t["text"]
    return node.get("title") if lang == "en" else node.get("heTitle", "")

def leaves(node, path, hpath):
    kids = node.get("nodes")
    if kids:
        for k in kids:
            kt = title(k, "en") or ""
            kh = title(k, "he") or ""
            if k.get("default") and not kt:
                yield from leaves(k, path, hpath)
            else:
                yield from leaves(k, path + [kt], hpath + [kh])
    else:
        yield path, hpath

sections = []
try:
    idx = get(API + "v2/raw/index/Siddur_Ashkenaz")
    root = idx["schema"]
    base = root.get("title") or "Siddur Ashkenaz"
    wanted = [("Shacharit", "שחרית", ["Weekday", "Shacharit"]),
              ("Minchah", "מנחה", ["Weekday", "Minchah"]),
              ("Maariv", "מעריב", ["Weekday", "Maariv"]),
              ("Birkat Hamazon", "ברכת המזון", ["Berakhot", "Birkat HaMazon"])]
    def find(path):
        node = root
        for p in path:
            nxt = None
            for c in node.get("nodes", []):
                if title(c, "en") == p: nxt = c; break
            if not nxt: return None
            node = nxt
        return node
    for sname, shname, path in wanted:
        node = find(path)
        if not node:
            print("siddur: not found", path); continue
        for lpath, hpath in leaves(node, [], []):
            ref = ", ".join([base] + path + lpath)
            he, en = text(ref)
            if he:
                sections.append({"service": sname, "serviceHe": shname,
                                 "group": lpath[0] if len(lpath) > 1 else sname,
                                 "title": lpath[-1] if lpath else sname,
                                 "heTitle": hpath[-1] if hpath else shname, "he": he, "en": en})
            else:
                print("siddur: empty", ref)
            time.sleep(0.15)
except Exception as e:
    print("siddur FAILED:", e)
print("siddur sections", len(sections))
(OUT / "siddur.json").write_text(json.dumps(sections, ensure_ascii=False), encoding="utf-8")

# ---------- Other nusachim (Sefard, Edot HaMizrach) ----------
def other_nusach(slug, index, wants):
    out = []
    try:
        root = get(API + "v2/raw/index/" + index)["schema"]
        base = root.get("title") or index.replace("_", " ")
        tops = root.get("nodes", [])
        for sname, shname, keys in wants:
            node = None
            for c in tops:
                t = (title(c, "en") or "").lower()
                if any(k in t for k in keys):
                    node = c
                    break
            if not node:
                print(slug, "missing", sname)
                continue
            ntitle = title(node, "en")
            for lpath, hpath in leaves(node, [], []):
                ref = ", ".join([base, ntitle] + lpath)
                he, en = text(ref)
                if he:
                    out.append({"service": sname, "serviceHe": shname,
                                "group": lpath[0] if len(lpath) > 1 else sname,
                                "title": lpath[-1] if lpath else sname,
                                "heTitle": hpath[-1] if hpath else shname, "he": he, "en": en})
                else:
                    print(slug, "empty", ref)
                time.sleep(0.15)
    except Exception as e:
        print(slug, "FAILED:", e)
    print(slug, "sections", len(out))
    (OUT / ("siddur_" + slug + ".json")).write_text(json.dumps(out, ensure_ascii=False), encoding="utf-8")

WANTS = [("Shacharit", "שחרית", ["weekday shacharit"]),
         ("Minchah", "מנחה", ["weekday mincha"]),
         ("Maariv", "מעריב", ["weekday maariv", "weekday arvit"]),
         ("Birkat Hamazon", "ברכת המזון", ["birchat hamazon", "post meal"])]
other_nusach("sefard", "Siddur_Sefard", WANTS)
other_nusach("edot", "Siddur_Edot_HaMizrach", WANTS)
