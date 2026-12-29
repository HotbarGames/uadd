"""Did ClassicUA's public API change, and does a ClassicUA-family addon now translate an addon we have a module for?

Two notes for the update-translations skill (like tools/uall_touch.py: lines, exit 1 when there is one, 0 when
quiet). A note is never a reason to fail a push: the addon is allowed to change; we only have to read it.

1. API (UADD/cua_api.lua uses ClassicUA_API): the pinned ClassicUA's scripts/api.lua, its `version = N` and the
   function names of the ClassicUA_API table, against KNOWN_VERSION and KNOWN_FUNCS below. api.lua gone is a note.
2. FAMILY: a folder (the pin, and the live game folder: a new addon is first there) whose TOC names ClassicUA or
   Ukrainian and depends (Dependencies, RequiredDeps, OptionalDeps) on an addon we have a module for, e.g.
   "Questie translation - Ukrainian" (QuestieUkrainianTranslation, needs Questie). Read it, make our module live with
   it (lesson 3), then put it in FAMILY_KNOWN with a note.

python3 tools/cua_api_drift.py
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import addons_path  # noqa: E402
import uall_touch  # noqa: E402

API_FILE = os.path.join("ClassicUA", "scripts", "api.lua")
KNOWN_VERSION = 1   # the version UADD/cua_api.lua was written against ("increments when the API changes")
KNOWN_FUNCS = frozenset("""GetQuestTitle GetQuestDescription GetQuestObjective GetQuestProgress GetQuestCompletion
    GetQuestObjectiveLine GetGossipText GetGossipOption GetNpcName GetItemName GetSpellName GetZoneName
    GetObjectName""".split())   # the 13 names in api.lua on 2026-12-17
USED = frozenset("""GetZoneName GetNpcName GetItemName GetSpellName GetQuestTitle GetQuestObjective
    GetQuestObjectiveLine""".split())   # UADD calls these
# folders that are not a foreign translation: ours, or the translators themselves
FAMILY_SKIP = ("UADD", "UALLF", "ClassicUA", "DialogueUI_UALL")   # prefixes; DialogueUI_UALL is our own
# family addons already read and lived with: {folder: why}
FAMILY_KNOWN = {
    "QuestieUkrainianTranslation": "sets QUESTIE_LOCALES_OVERRIDE at file load, before UADD_Questie's Init: "
    "L.Prepare sees it, state 'conflict', UADD_Questie changes nothing; only the tag-letter box guard stays "
    "(Tracker.lua, flow_qtag's override stand-in). Questie stays theirs (owner, 2026-12-17)",
    "Quillshade": "1.5.0 wraps OneForAll's label maker, chat line and names at login (its mod_ofa switch): "
    "UADD_OneForAll/Family.lua sees it and the module changes nothing that session (flow_quillshade.py). Its Questie "
    "part sets QUESTIE_LOCALES_OVERRIDE: UADD_Questie's state 'conflict', as in the row above",
}
DEP_KEYS = ("dependencies", "requireddeps", "optionaldeps", "deps")


def parse_api(text):
    """(version or None, set of function names) of the ClassicUA_API table in api.lua."""
    m = re.search(r"ClassicUA_API\s*=\s*\{(.*?)^\}", text, re.S | re.M)
    body = m.group(1) if m else ""
    v = re.search(r"^\s*version\s*=\s*(\d+)", body, re.M)
    return (int(v.group(1)) if v else None), set(re.findall(r"^\s*([A-Za-z_]\w*)\s*=\s*", body, re.M)) - {"version"}


def api_notes(text):
    """Notes for the text of api.lua, or one for None (file gone)."""
    if text is None:
        return ["API GONE: ClassicUA/scripts/api.lua is not there: UADD/cua_api.lua has nothing to call; read "
                "ClassicUA's new code, then update cua_api.lua and this tool"]
    version, funcs = parse_api(text)
    out = []
    if version != KNOWN_VERSION:
        out.append("API VERSION: ClassicUA_API version is %s, UADD knows %s: read what changed in api.lua, adapt "
                   "UADD/cua_api.lua, then set KNOWN_VERSION in tools/cua_api_drift.py" % (version, KNOWN_VERSION))
    for f in sorted(KNOWN_FUNCS - funcs):
        out.append("API REMOVED%s: ClassicUA_API.%s is gone%s" % (
            " (UADD USES IT)" if f in USED else "", f,
            ": UADD/cua_api.lua calls it, fix that first" if f in USED else ": update KNOWN_FUNCS"))
    for f in sorted(funcs - KNOWN_FUNCS):
        out.append("API ADDED: ClassicUA_API.%s is new: read it, use it where UADD has English, add it to KNOWN_FUNCS"
                   % f)
    return out


def toc_facts(folder):
    """(titles, dependency names, text) over every TOC of a folder; names lower-cased where compared."""
    titles, deps, text = [], set(), ""
    for fn in sorted(os.listdir(folder)):
        if not fn.lower().endswith(".toc"):
            continue
        with open(os.path.join(folder, fn), encoding="utf-8", errors="replace") as f:
            for line in f:
                m = re.match(r"##\s*([A-Za-z-]+)\s*:\s*(.*)", line)
                if not m:
                    continue
                key, val = m.group(1).lower(), m.group(2).strip()
                if key == "title":
                    titles.append(val)
                if key in DEP_KEYS:
                    deps |= {d.strip() for d in val.split(",") if d.strip()}
                if key in ("title", "notes") or key in DEP_KEYS:
                    text += " " + val
    return titles, deps, text


def family_notes(base, addons, label):
    """One note per folder in base that is a Ukrainian/ClassicUA addon depending on one of `addons`."""
    out = []
    if not os.path.isdir(base):
        return out
    for name in sorted(os.listdir(base)):
        d = os.path.join(base, name)
        if not os.path.isdir(d) or name.startswith(FAMILY_SKIP) or name in FAMILY_KNOWN:
            continue
        titles, deps, text = toc_facts(d)
        hit = sorted(deps & set(addons))
        if hit and re.search(r"classicua|ukrain|укра", text + " " + name, re.I):
            out.append("NEW ADDON: %s (%s: \"%s\") translates %s, which we have a module for: read it, make the "
                       "module live with it, put an item on the owner's check list, then add it to FAMILY_KNOWN in "
                       "tools/cua_api_drift.py with a note" % (name, label, (titles or ["?"])[0], ", ".join(hit)))
    return out


def check(root, live=None, addons=None):
    """All notes. root: the pin (or $UADD_ADDONS_DIR); live: the game folder or None."""
    addons = addons if addons is not None else uall_touch.module_addons()
    out = []
    if not os.path.isdir(os.path.join(root, "ClassicUA")):
        print("NOT CHECKED: no ClassicUA in the pin or $UADD_ADDONS_DIR (python3 tools/pin_addons.py --only ClassicUA)")
    else:
        p = os.path.join(root, API_FILE)
        text = None
        if os.path.isfile(p):
            with open(p, encoding="utf-8", errors="replace") as f:
                text = f.read()
        out += api_notes(text)
    out += family_notes(root, addons, "pin")
    if live and os.path.abspath(live) != os.path.abspath(root):
        out += family_notes(live, addons, "game folder")
    return out


def main(argv):
    root = os.environ.get("UADD_ADDONS_DIR") or (str(addons_path.pin_dir()) if addons_path.pin_dir() else None)
    if not root:
        print("NOT CHECKED: no pin and no $UADD_ADDONS_DIR (python3 tools/pin_addons.py)")
        return 0
    lines = check(root, addons_path.live_dir())
    for l in lines:
        print(l)
    if not lines:
        print("cua_api_drift: ok (ClassicUA_API version %d, %d functions, no new family addon)"
              % (KNOWN_VERSION, len(KNOWN_FUNCS)))
    return 1 if lines else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
