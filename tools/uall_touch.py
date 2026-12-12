"""Does UALL Forever or ClassicUA translate an addon we have a UADD module for?

UALLF added DialogueUIHooks.lua (a Dialogue UI layer) on 2026-11-20 and nobody noticed for 3 weeks. This scans
the pinned UALLF and ClassicUA Lua (tools/addons_path.py, lesson 58) for each module's addon and compares the
files that name it with tools/uall_touch.json (the allow-list: per addon a note, and per file a sha1).

Exit 1, one line per NEW addon, NEW file or CHANGED file (its sha1 moved); exit 0 when the list is current.
python3 tools/uall_touch.py            check
python3 tools/uall_touch.py --update   rewrite the list, keeping notes; a new addon needs --note ADDON=text
python3 tools/uall_touch.py --show     print every hit with the line that matched

A hit is a sign of a real layer, not a word in a label: the addon's name as a quoted string (not a
["Details"] = "Подробиці" dictionary key), its folder path (Interface/AddOns/<Name>/), a sub-addon name
(<Name>_...), a global that starts with a long name (DialogueUIAPI), or a SavedVariables name from its TOC.
Lesson 3 (docs/LESSONS*.md): leave to UALLF what it translates on purpose, use its words, write a note.
"""
import hashlib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import addons_path  # noqa: E402

LIST = os.path.join(HERE, "uall_touch.json")
PRESENCE_ONLY = ("UALLF/Settings.lua",)   # lists every option, changes with each UALLF: file seen, hash not kept
SOURCES = ("UALLF", "ClassicUA")
CYR = re.compile("[Ѐ-ӿ]")


def module_addons():
    """Each module's addon folder name, from tools/addon_versions.json."""
    with open(os.path.join(HERE, "addon_versions.json"), encoding="utf-8") as f:
        mods = json.load(f)["modules"]
    return sorted({v["addon"] for v in mods.values() if isinstance(v, dict) and v.get("addon")})


def saved_vars(base, addon):
    """SavedVariables names in the pinned addon's TOC (long ones only: few false hits)."""
    out = set()
    d = os.path.join(base, addon)
    if not os.path.isdir(d):
        return out
    for fn in os.listdir(d):
        if fn.lower().endswith(".toc"):
            with open(os.path.join(d, fn), encoding="utf-8", errors="replace") as f:
                for line in f:
                    m = re.match(r"##\s*SavedVariables(?:PerCharacter)?\s*:\s*(.*)", line)
                    if m:
                        out |= {v.strip() for v in m.group(1).split(",") if len(v.strip()) >= 6}
    return out


def patterns(base, addon):
    n = re.escape(addon)
    pats = [re.compile(r"""["']%s["'_]""" % n),
            re.compile(r"Interface[/\\]+AddOns[/\\]+%s[/\\]" % n, re.I)]
    if len(addon) >= 8:
        pats.append(re.compile(r"(?<![A-Za-z0-9_])%s(?=[A-Z_])" % n))
    for v in sorted(saved_vars(base, addon)):
        pats.append(re.compile(r"(?<![A-Za-z0-9_])%s(?![A-Za-z0-9_])" % re.escape(v)))
    lits = [addon] + sorted(saved_vars(base, addon))
    return lits, pats


def label_only(line, addon):
    """A dictionary row ["Details"] = "Подробиці": the English word as a key, not the addon."""
    m = re.search(r"""\[\s*["']%s["']\s*\]\s*=\s*(.*)""" % re.escape(addon), line)
    return bool(m and CYR.search(m.group(1)))


def hit(text, addon, lits, pats):
    """The first matching line (trimmed) or ''. Finds each literal with str.find (fast on 60 MB of data
    tables), then runs the regexes only on the text around it."""
    for lit in lits:
        i = text.find(lit)
        while i >= 0:
            s = max(text.rfind("\n", 0, i) + 1, i - 150)
            e = text.find("\n", i)
            e = min(len(text) if e < 0 else e, i + len(lit) + 150)
            seg = text[s:e]
            if any(p.search(seg) for p in pats) and not label_only(seg, addon):
                return seg.strip()[:110]
            i = text.find(lit, i + len(lit))
    return ""


def scan(root):
    """{addon: {"UALLF/File.lua": (sha1, first matching line)}} over the pinned UALLF and ClassicUA."""
    addons = module_addons()
    res = {}
    for src in SOURCES:
        base = os.path.join(root, src)
        if not os.path.isdir(base):
            continue
        pats = {a: patterns(root, a) for a in addons}
        for d, _, fs in os.walk(base):
            for fn in sorted(fs):
                if not fn.endswith(".lua"):
                    continue
                p = os.path.join(d, fn)
                with open(p, "rb") as f:
                    raw = f.read()
                text = raw.decode("utf-8", "replace")
                rel = src + "/" + os.path.relpath(p, base).replace(os.sep, "/")
                for a in addons:
                    line = hit(text, a, *pats[a])
                    if not line and len(a) >= 6 and fn.startswith(a):    # QuestieHooks.lua: its file is named for it
                        line = "(file name)"
                    if line:
                        res.setdefault(a, {})[rel] = (hashlib.sha1(raw).hexdigest(), line)
    return res


def load_list():
    if not os.path.exists(LIST):
        return {}
    with open(LIST, encoding="utf-8") as f:
        return json.load(f).get("addons", {})


def compare(found, known):
    """One line per new addon, new file, changed file; (also stale: a listed file that no longer hits)."""
    out = []
    for a in sorted(found):
        if a not in known:
            out.append("NEW ADDON: %s: %s name it; read them, make the module live with them, put an item on "
                       "the owner's check list, then --update --note %s=<text>" % (a, ", ".join(sorted(found[a])), a))
            continue
        files = known[a].get("files", {})
        for f in sorted(found[a]):
            if f not in files:
                out.append("NEW file for %s: %s (read it, note it, --update)" % (a, f))
            elif f not in PRESENCE_ONLY and files[f] != found[a][f][0]:
                out.append("CHANGED file for %s: %s (sha1 moved; read what changed, --update)" % (a, f))
        for f in sorted(set(files) - set(found[a])):
            out.append("GONE file for %s: %s no longer names it (--update)" % (a, f))
    for a in sorted(set(known) - set(found)):
        out.append("GONE addon %s: no UALLF/ClassicUA file names it any more (--update)" % a)
    return out


def main(argv):
    root = addons_path.pin_dir()
    if os.environ.get("UADD_ADDONS_DIR"):
        root = type(addons_path.REPO)(os.environ["UADD_ADDONS_DIR"])
    if root is None or not (root / "UALLF").is_dir():
        print("NOT CHECKED: no UALLF in the pin or $UADD_ADDONS_DIR (python3 tools/pin_addons.py --only UALLF)")
        return 0
    found = scan(str(root))
    known = load_list()
    if "--show" in argv:
        for a in sorted(found):
            for f, (h, line) in sorted(found[a].items()):
                print("%s: %s: %s" % (a, f, line))
    if "--update" in argv:
        notes = {}
        for i, arg in enumerate(argv):
            if arg == "--note" and i + 1 < len(argv) and "=" in argv[i + 1]:
                k, v = argv[i + 1].split("=", 1)
                notes[k] = v
        new = {}
        for a in sorted(found):
            note = notes.get(a) or known.get(a, {}).get("note", "")
            if not note.strip():
                print("refused: %s has no note (--note %s='what they do there and how our module lives with it')"
                      % (a, a))
                return 1
            new[a] = {"note": note, "files": {f: ("-" if f in PRESENCE_ONLY else h) for f, (h, _) in sorted(found[a].items())}}
        with open(LIST, "w", encoding="utf-8", newline="\n") as f:
            json.dump({"note": "Made by tools/uall_touch.py: UALLF/ClassicUA files that name an addon we have a "
                               "module for (sha1 each). A new or changed entry fails the check until read and noted.",
                       "addons": new}, f, ensure_ascii=False, indent=1, sort_keys=True)
            f.write("\n")
        print("wrote %s (%d addons)" % (os.path.basename(LIST), len(new)))
        return 0
    lines = compare(found, known)
    for l in lines:
        print(l)
    if not lines:
        print("uall_touch: ok (%d addons, %d files named by UALLF/ClassicUA)"
              % (len(found), sum(len(v) for v in found.values())))
    return 1 if lines else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
