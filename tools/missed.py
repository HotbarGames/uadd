"""Lists the texts the modules showed in English because we have no Ukrainian for them yet.

Turn the recorder on in the game with /uadd missed on (UADD/Missed.lua); log out (the game writes the
file then), run python3 tools/missed.py. It reads WTF/Account/*/SavedVariables/UADD.lua under the WoW _forever_ folder ($UADD_WTF_DIR: another WTF
folder; or give the UADD.lua path as an argument), prints per module the missed texts (most shown first)
and writes all of them to local/missed/<module>.txt (git-ignored: it holds the addons' English).
First of all it prints the DEAD OR OFF MODULES block (tools/health_dead.py: a module that saved a "refused" note, or
that its kill switch turned off in the installed UADD), and again at the very end. Then, loudly, what UADD's guard
repaired in the game (tools/health_report.py): each kind with when, in which UADD version, and a sample. A kind last
seen in an older UADD than the installed one is quiet.
Exit code: 3 when a module is dead or off, else 1 when it lists missed texts or guard repairs, 0 with
"nothing missed." when none, 2: no file read.
  * Kept quiet: a module's STAY texts (English on purpose; a STAY template "%s ..." also hides its filled
    lines; a STAY hash's English is read from the installed addon at run time, never written to a tracked
    file; without the addon only exact texts are dropped), STAY patterns (a diagnostic print), and a colour-
    wrapped number alone (a value).
  * "game names shown English": names a route knows (an item, an NPC, a zone, a spell, a quest title) that a
    module's window showed in English, from the name net (UADD/NameNet.lua) and the miss path; each with its
    kind, the frame path it was read on and the whole line it was part of. They count as listed (exit 1).
  * "maybe names": texts the game noted as a name (1 to 5 capitalised words), or a comma list of such names.
  * "older version": noted while an older version of the addon was installed; it may be gone now.
  * In a text, <link> is an item or player link and "<name>" a quoted name; %s a slot that held a name.
Account folders are never printed ("account 1", "account 2"). Standard library only.
"""
import glob
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
OUT = os.path.join(REPO, "local", "missed")
SHOW = 15            # texts per module on screen; the file has all
NAME = re.compile(r"^[A-Z][\w'-]*( (of|the|de|[A-Z][\w'-]*)){0,2}$")
# VALUE: a colour-wrapped number only (a value). NAME_LIST: a comma list of names (maybe names).
VALUE = re.compile(r"^\|c(?:[0-9a-fA-F]{8}|n\w+:)[-+]?\d[\d,.]*%?(?:\|r)?$")
NAME_LIST = re.compile(r"^%s(?:, ?%s)+$" % ((NAME.pattern[1:-1],) * 2))
sys.path.insert(0, HERE)
import hashtext  # noqa: E402
import health_dead  # noqa: E402
import health_report  # noqa: E402
from svread import parse  # noqa: E402,F401  (tests and callers use missed.parse)
# Finding and reading the files (tests and callers use missed.find_files, collect, collect_db).
from missed_read import DEFAULT_WTF, collect, collect_db, find_files  # noqa: E402,F401


# ── STAY: English on purpose, for every module ──────────────────────────────────────────────────

def _attr(module, name, default=()):
    try:
        return getattr(__import__(module), name, default)
    except Exception:      # noqa: BLE001 - a missing tool: nothing from it
        return default


def _att_never(path):
    import make_att_text as A
    en = A.enus(path)[0]
    return {en[k] for k in _attr("make_att_text", "NEVER") if isinstance(en.get(k), str)}


# module key: (addon folder, hash keys, English texts, function(addon path) -> more English texts)
STAY_LISTS = {
    "attune": ("Attune", lambda: (), lambda: (), _att_never),
    "autopotion": ("AutoPotion", lambda: (), lambda: _attr("make_ap_text", "STAY_ENGLISH"), None),
    "fxpb": ("ForeverXPbar", lambda: _attr("test_fxpb_strings", "STAY"), lambda: _attr("fxpb_rules", "STAY_ENGLISH"),
             None),
    "layerswap": ("LayerSwap", lambda: _attr("test_lsw_strings", "STAY"), lambda: _attr("lsw_rules", "STAY_ENGLISH"),
                  None),
    "openmap": ("OpenMap", lambda: (), lambda: set(_attr("test_openmap_strings", "SKIP_NAMES"))
                | set(_attr("test_openmap_strings", "SKIP_OTHER")), None),
}
# These keep their STAY texts quiet in Lua (Keep in Module.lua, or ns.NotOurs): nothing more to read here.
STAY_LISTS.update({k: (f, lambda: (), lambda: (), None) for k, f in (
    ("auctionator", "Auctionator"), ("bagnon", "BagBrother"), ("dialogueui", "DialogueUI"),
    ("mastercraft", "Mastercraft"), ("whatstraining", "WhatsTraining"), ("tomtom", "TomTom"),
    ("rarescanner", "RareScanner"), ("pawn", "Pawn"), ("gathermate2", "GatherMate2"), ("scrap", "Scrap"))})
SLOT_RE = {"d": r"-?\d[\d,.]*", "f": r"-?\d[\d,.]*", "x": r"[0-9a-fA-F]+", "x2": r"[0-9a-fA-F]{2}"}


def matcher(en):
    """A regex that a recorded text of the English template `en` matches in full (the raw line, its plain
    form, or the recorder's form with %s in a slot); None for a plain text or one with under 3 letters."""
    toks = hashtext.tokens(en)
    if not any(t[0] == "slot" for t in toks) or len(re.findall(r"[A-Za-z]", "".join(
            t[1] for t in toks if t[0] == "lit"))) < 3:
        return None
    parts = [re.escape(t[1]) if t[0] == "lit" else "(?:%%s|%s)" % SLOT_RE.get(t[1], ".*?") for t in toks]
    return re.compile("".join(parts), re.S)


def _addon_strings(folder):
    """Every Lua string in the installed addon's .lua files, or None when it is not installed."""
    import copy_scan as C
    import luatok
    root = os.path.join(C.addons_dir(), folder)
    if not os.path.isdir(root):
        return None
    found = set()
    for path in glob.glob(os.path.join(root, "**", "*.lua"), recursive=True):
        try:
            found.update(v for k, v, _ in luatok.tokens(luatok.read(path)) if k == luatok.STR)
        except OSError:
            pass
    return found


def stay_sets():
    """{module key: {"keys", "texts", "templates": [regex], "note": str or None}}."""
    out = {}
    for key, (folder, keys, texts, more) in STAY_LISTS.items():
        keys, texts, note = set(keys()), set(texts()), None
        if keys or more:
            import copy_scan as C
            path = os.path.join(C.addons_dir(), folder)
            strings = _addon_strings(folder) if keys else set()
            if strings is None or not os.path.isdir(path):
                note = "%s not installed: only exact STAY texts dropped" % folder
            else:
                texts |= {s for s in strings if hashtext.key(s) in keys}
                if more:
                    try:
                        texts |= set(more(path))
                    except Exception as e:      # noqa: BLE001
                        note = "STAY of %s not read (%s)" % (folder, type(e).__name__)
        templates = [m for m in map(matcher, sorted(texts)) if m]
        pats = [p for p in [_attr("fxpb_rules", "DEBUG_TEXT", None)] if p] if key == "fxpb" else []   # diagnostic prints
        out[key] = {"keys": keys, "texts": texts, "templates": templates, "patterns": pats, "note": note}
    return out


def plain(t):
    return re.sub(r"\|c[0-9a-fA-F]{8}|\|r|\|T.*?\|t", "", t).strip()


def is_stay(t, s):
    if VALUE.match(t):
        return True
    if not s:
        return False
    if any(p.search(plain(t)) for p in s.get("patterns", ())):
        return True
    if hashtext.key(t) in s["keys"] or t in s["texts"] or plain(t) in s["texts"]:
        return True
    return any(m.fullmatch(t) or m.fullmatch(plain(t)) for m in s["templates"])


def sort_out(key, mod, stay):
    """(texts, names, older, stayed): lists of (text, entry), most shown first."""
    s = stay.get(key)
    texts, names, older, stayed = [], [], [], 0
    rows = [(t, e, False) for t, e in mod["texts"].items()] + [(t, e, True) for t, e in mod.get("names", {}).items()]
    for t, e, name in sorted(rows, key=lambda x: (-x[1]["n"], x[0])):
        if is_stay(t, s):
            stayed += 1
        elif mod["v"] and e["v"] and e["v"] != mod["v"]:
            older.append((t, e))
        elif name or NAME.match(plain(t)) or NAME_LIST.match(plain(t)):
            names.append((t, e))
        else:
            texts.append((t, e))
    return texts, names, older, stayed


def line(t, e):
    return "%5d x  %s  (%s%s)" % (e["n"], t.replace("\n", "\\n"), e["d"], ", version " + str(e["v"]) if e["v"] else "")


def game_names(key, mod, stay):
    """[(name, entry)]: game names the module's frames showed in English (the name net, UADD/NameNet.lua, and
    Missed.lua's name check), most shown first; STAY names (English on purpose) left out."""
    s = stay.get(key)
    rows = [(t, e) for t, e in mod.get("game", {}).items() if not is_stay(t, s)]
    return sorted(rows, key=lambda x: (-x[1]["n"], x[0]))


def game_line(t, e):
    where = "  [%s]" % (e.get("k") or "?") + ("  at %s" % e["p"] if e.get("p") else "")
    whole = "  in: %s" % e["w"].replace("\n", "\\n") if e.get("w") else ""
    return line(t, e) + where + whole


def report(mods, stay, out_dir, show=SHOW):
    """Prints the summary and writes out_dir/<module>.txt. Returns the number of texts listed."""
    total = 0
    os.makedirs(out_dir, exist_ok=True)
    for old in glob.glob(os.path.join(out_dir, "*.txt")):
        os.remove(old)
    for key in sorted(mods):
        mod = mods[key]
        texts, names, older, stayed = sort_out(key, mod, stay)
        game = game_names(key, mod, stay)
        n = len(texts) + len(names) + len(older) + len(game)
        if n == 0:
            continue
        total += n
        head = "%s: %d missed" % (key, n) + (" (addon version %s)" % mod["v"] if mod["v"] else "")
        over = mod["dropped"] + mod.get("namesDropped", 0) + mod.get("gameDropped", 0)
        extra = [x for x in ("%d game names shown English" % len(game) if game else "",
                             "%d maybe names" % len(names) if names else "",
                             "%d from an older version" % len(older) if older else "",
                             "%d over the limit, not kept" % over if over else "",
                             "%d STAY not shown" % stayed if stayed else "",
                             (stay.get(key) or {}).get("note") or "") if x]
        print(head + ("; " + ", ".join(extra) if extra else ""))
        for t, e in texts[:show]:
            print("  " + line(t, e))
        if len(texts) > show:
            print("  ... %d more" % (len(texts) - show))
        if game:
            print("  game names shown English (%d):" % len(game))
            for t, e in game[:show]:
                print("  " + game_line(t, e))
            if len(game) > show:
                print("  ... %d more" % (len(game) - show))
        path = os.path.join(out_dir, key + ".txt")
        with open(path, "w", encoding="utf-8") as f:
            if game:
                f.write("# game names shown English (%d)\n" % len(game))
                f.writelines(game_line(t, e) + "\n" for t, e in game)
            for title, group in (("missed", texts), ("maybe names", names), ("from an older version", older)):
                if group:
                    f.write("# %s (%d)\n" % (title, len(group)))
                    f.writelines(line(t, e) + "\n" for t, e in group)
        print("  all: " + os.path.relpath(path, REPO))
    return total


def main(argv):
    files = find_files(argv)
    if not files:
        print("No UADD.lua found under WTF/Account/*/SavedVariables. Log out of the game first, "
              "or set UADD_WTF_DIR to the WTF folder.")
        return 2
    print("Read: " + ", ".join(label for label, _ in files))
    problems = []
    mods = collect(files, problems)
    for p in problems:
        print(p)
    if len(problems) == len(files):
        return 2
    parsed = list(_parsed(files))
    current, game = health_dead.installed(), health_dead.game_dir()
    dead = health_dead.report(parsed, current, game=game)   # game: a kill switch whose error is fixed there is quiet
    repairs = health_report.game_health(parsed)
    listed = report(mods, stay_sets(), OUT)
    if listed == 0:
        print("nothing missed.")
    if dead:                        # again last: a caller that reads only the tail sees it too
        health_dead.report(parsed, current, quiet_too=False, game=game)
        return 3
    return 1 if listed or repairs else 0


def _parsed(files):
    """Each readable file parsed again, for the game-health report (tools/health_report.py)."""
    for _, path in files:
        try:
            with open(path, "rb") as f:
                yield parse(f.read())
        except Exception:           # noqa: BLE001 - already reported by collect()
            continue


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
