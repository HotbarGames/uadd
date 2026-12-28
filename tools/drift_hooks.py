"""Hook targets: the names each UADD_* module relies on in its addon, and whether the pinned addon still has them.

A module hooks its addon by name: hooksecurefunc(Obj, "Method"), hooksecurefunc("Func"), rawget(_G, "Frame"),
_G.Name, Obj.field, rawget(obj, "field"), GetAddon/ImportModule("Name"). When an update renames or drops one, the
module skips it in silence and its window goes English, while every text check passes (drift.py compares texts).
This finds such names offline, in the pin (tools/addons_path.py, lesson 58). Lesson 64.

How (static and cheap; no Lua runs):
- the module side: tools/drift_hooks_scan.py (its Lua tokens, no comments);
- the addon's words: every identifier in its .lua/.xml files (Libs and comments too) and every quoted string,
  plus its folder names. A target the addon has is fine; so is one built from an addon string and addon words
  ("AuctionatorTabs_" .. name), and a listed name that starts an addon word (a prefix the module compares);
- else a game, Lua or UADD name is fine: the harness stand-ins (tools/harness/wow_*.lua), UADD/*.lua, and the
  words of the other pinned addons (game API they use; not UALLF, ClassicUA, QuestieDB: they name other addons'
  insides). Never a name holding the first 6 letters of the addon's folder (the harness has a few of those);
- a field the module sets itself (rawset, t.x =) is ours;
- what is left is "missing". ALLOW holds the false ones per module, each with a reason; an entry found again
  is stale and fails too.

python3 tools/drift_hooks.py [--module NAME] [--all] [--no-cache]   missing targets, exit 1; else exit 0.
--all prints every target with its verdict. Output holds identifiers only (no addon English).
Cache: tools/.cache/drift_hooks.json, by the stats of every file read and of these tools.
"""
import argparse
import hashlib
import json
import os
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import copy_scan as C  # noqa: E402
import drift_hooks_scan as S  # noqa: E402
import luatok  # noqa: E402
from drift_sources import MODULES, VERSION_FROM, code_files, toc  # noqa: E402

REPO = HERE.parent
CACHE = HERE / ".cache" / "drift_hooks.json"
WORDS = re.compile(rb"[A-Za-z_][A-Za-z0-9_]*")
QUOTED = re.compile(rb"\"([^\"\\\n]*)\"|'([^'\\\n]*)'")
EXTRA = {"UADD_Bagnon": ("Bagnon", "Bagnon_Config"), "UADD_Scrap": ("Scrap_Config", "Scrap_Merchant")}
NOT_GAME = {"UALLF", "ClassicUA", "QuestieDB"}   # translators and data: they name other addons' insides

# Missing targets that are not bugs, per module: name -> why. Identifiers only, never the addon's English.
ALLOW = {
    "UADD_EllesmereUI": {"ukUA": "a check that its language list has no Ukrainian of its own yet; found again = "
                                 "it got one, and Language.lua steps aside (lesson 101)"},
    "UADD_LeatrixPlus": {"ActionStatusText": "game frame (the action bar status line), not Leatrix Plus's"},
    "UADD_Questie": {"UpdateScrollLayout": "the canvas field before Questie 12.16: the wait accepts both names "
                                           "(HeaderFont.lua, lesson 2 again in part 7)"},
    "UADD_FlightPathFitness": {n: "a dropdown named at run time from its flight length key (\"FPF\"..key..\"Difficulty\")"
                               for n in ("FPFshortDifficulty", "FPFmediumDifficulty", "FPFlongDifficulty",
                                         "FPFextraLongDifficulty")},
    "UADD_BetterBlizzFrames": {f"BBF_{n}CastBarTimerOptionsFrame": "a window named at run time (\"BBF_\"..key.."
                               "\"OptionsFrame\", forever/gui.lua:2506)" for n in ("player", "target", "focus", "party")},
    "UADD_TomTom": {"SwapOut": "our own function, named in the list U.ChatTable wraps (UADD/ChatTable.lua)"},
}


def game_words():
    """Names the game, Lua or UADD core own, from the harness stand-ins and UADD/*.lua."""
    out = set(S.LUA)
    for p in sorted((HERE / "harness").glob("wow_*.lua")) + sorted((REPO / "UADD").glob("*.lua")):
        for kind, val, _ in luatok.tokens(luatok.read(p)):
            out.update([val] if kind == S.NAME else S.IDENT.findall(val) if kind == S.STR else ())
    return out


def folders(mod, addons):
    addons = Path(addons)
    return [addons / f for f in (MODULES[mod][0],) + EXTRA.get(mod, ()) if (addons / f).is_dir()]


def _files(dirs):
    out = []
    for d in dirs:
        for top, subdirs, names in os.walk(d):
            subdirs[:] = sorted(s for s in subdirs if not s.startswith("."))
            out += [os.path.join(top, f) for f in sorted(names) if f.lower().endswith((".lua", ".xml"))]
    return out


def addon_words(dirs):
    """(words, strings) of the addon's .lua/.xml files; its folder names count as words."""
    words, strings = {d.name for d in dirs}, set()
    for f in _files(dirs):
        raw = Path(f).read_bytes()
        words.update(w.decode() for w in WORDS.findall(raw))
        strings.update((a or b).decode("utf-8", "replace") for a, b in QUOTED.findall(raw))
    return words, strings


def code_hash(folder):
    """sha1 of the addon's code files as drift.py records them (names and bytes; Libs and other locales out)."""
    folder, h = Path(folder), hashlib.sha1()
    for rel in code_files(folder, C.addon_files(str(folder))):
        h.update(rel.encode() + b"\0" + (folder / rel).read_bytes() + b"\0")
    return h.hexdigest()


def _stamp(paths):
    h = hashlib.sha1()
    for p in paths:
        try:
            st = os.stat(p)
            h.update(f"{p}\0{st.st_size}\0{st.st_mtime_ns}\n".encode("utf-8", "replace"))
        except OSError:
            h.update(f"{p}\0-\n".encode("utf-8", "replace"))
    return h.hexdigest()


def _built(name, words, strings):
    """A name the addon builds: an addon string it starts with, then addon words joined by '_'."""
    for cut in range(len(name) - 1, 3, -1):
        if name[:cut] in strings:
            rest = [p for p in name[cut:].split("_") if p]
            if rest and all(p in words for p in rest):
                return True
    return False


def judge(targets, writes, words, strings, game, addon_name):
    """[[kind, name, shown, where, verdict]]: verdict addon, game, ours or missing."""
    own, heads, out = addon_name.lower()[:6], {}, []

    def is_game(name):
        return name in game and own not in name.lower()

    for kind, name, shown, where in targets:
        if kind == "free":
            if name not in heads:
                heads[name] = "game" if is_game(name) else "addon" if name in words else "missing"
                if heads[name] != "game":
                    out.append(["global", name, shown, where, heads[name]])
            continue
        if kind == "member" and heads.get(re.split(r"[.:\[]", shown)[0]) != "addon":
            continue   # members only of the addon's own globals
        if kind == "alias":
            where, src = where.split("|", 1)
            root = re.sub(r"^=|^_G\.", "", src).split(".")[0]
            if src.startswith("=") and not (root in words and not is_game(root)):
                continue   # an alias of a game table or of our own
        if name in words or name in strings or _built(name, words, strings):
            verdict = "addon"
        elif kind in ("prefix", "listed") and (any(w.startswith(name) for w in words)
                                               or any(w.startswith(name) for w in strings)):
            verdict = "addon"
        elif is_game(name):
            verdict = "game"
        elif kind in ("member", "alias", "field") and name in writes:
            verdict = "ours"
        else:
            verdict = "missing"
        out.append([{"member": "field", "alias": "field"}.get(kind, kind), name, shown, where, verdict])
    return out


def check(mod, addons, cache=None, game=None, root=REPO):
    """{addon, version, code, rows} of one module (rows before ALLOW and the other addons), or None when its
    addon is not in the pin."""
    dirs = folders(mod, addons)
    if not dirs or dirs[0].name != MODULES[mod][0]:
        return None
    mine = sorted(str(p) for p in (Path(root) / mod).rglob("*.lua"))
    ours = sorted(str(p) for p in list((HERE / "harness").glob("wow_*.lua")) + list((REPO / "UADD").glob("*.lua")))
    vdir = Path(addons) / VERSION_FROM[mod] if mod in VERSION_FROM else dirs[0]
    stamp = _stamp(_files(dirs) + mine + ours + list(map(str, vdir.glob("*.toc")))
                   + [__file__, S.__file__, luatok.__file__])
    hit = (cache or {}).get(mod)
    if hit and hit.get("stamp") == stamp:
        return hit
    words, strings = addon_words(dirs)
    targets, writes = S.module_targets(mod, root)
    got = {"stamp": stamp, "addon": MODULES[mod][0], "version": toc(dirs[0])[0] or toc(vdir)[0],
           "code": code_hash(dirs[0]), "folders": [d.name for d in dirs],
           "rows": judge(targets, writes, words, strings, game_words() if game is None else game, MODULES[mod][0])}
    if cache is not None:
        cache[mod] = got
    return got


def elsewhere(got, addons, cache):
    """Missing names the other pinned addons use (game API, a shared library): marked 'other' in got's rows."""
    want = {r[1] for g in got.values() for r in g["rows"] if r[4] == "missing"}
    if not want:
        return
    top = Path(addons)
    dirs = sorted(d for d in top.iterdir() if d.is_dir() and d.name not in NOT_GAME)
    stamp = _stamp(_files(dirs) + sorted(want))
    hit = cache.get("_elsewhere")
    if not (hit and hit.get("stamp") == stamp):
        pats, seen = {w: re.compile(rb"\b" + re.escape(w.encode()) + rb"\b") for w in want}, {}
        for d in dirs:
            for f in _files([d]):
                raw = Path(f).read_bytes()   # a plain find first: one regex per hit only
                for w in [w for w in want if w.encode() in raw and pats[w].search(raw)]:
                    seen.setdefault(w, set()).add(d.name)
        hit = cache["_elsewhere"] = {"stamp": stamp, "names": {k: sorted(v) for k, v in seen.items()}}
    for mod, g in got.items():
        own = MODULES[mod][0].lower()[:6]
        for r in g["rows"]:
            other = set(hit["names"].get(r[1], ())) - set(g.get("folders", ()))
            if r[4] == "missing" and other and own not in r[1].lower():
                r[4] = "other"


def missing(mod, got, allow=None):
    """[(shown, where)] missing and not allowed, one per name (its first place)."""
    allow = ALLOW.get(mod, {}) if allow is None else allow
    seen, out = set(), []
    for kind, name, shown, where, verdict in got["rows"]:
        if verdict == "missing" and name not in allow and name not in seen:
            seen.add(name)
            out.append((shown, where))
    return out


def stale_allow(mod, got, allow=None):
    """ALLOW names of the module that its own addon has now. One that only another pinned addon has ("other") is still
    missing there: Last Target's list of flags holds "ukUA" (2026-12-28), EllesmereUI's languages do not."""
    allow = ALLOW.get(mod, {}) if allow is None else allow
    return sorted(set(allow) - {r[1] for r in got["rows"] if r[4] in ("missing", "other")})


def problems(got):
    """The lines to show: each missing target, each stale ALLOW entry."""
    out = []
    for mod, g in got.items():
        out += [f"{mod}: {shown} not found in {g['addon']} {g['version']} ({where})" for shown, where in missing(mod, g)]
        out += [f"{mod}: ALLOW entry {n!r} in tools/drift_hooks.py is found now: remove it" for n in stale_allow(mod, g)]
    return out


def run(mods, addons, use_cache=True):
    """{mod: got} for the modules whose addon is in the pin."""
    cache = _load() if use_cache else {}
    game, out = None, {}
    for mod in mods:
        if game is None and mod not in cache:
            game = game_words()
        got = check(mod, addons, cache, game)
        if got is not None:
            out[mod] = json.loads(json.dumps(got))   # elsewhere() marks a copy, never the cached rows
    elsewhere(out, addons, cache)
    if use_cache:
        CACHE.parent.mkdir(parents=True, exist_ok=True)
        CACHE.write_text(json.dumps(cache) + "\n", encoding="utf-8")
    return out


def _load():
    try:
        return json.loads(CACHE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--module", action="append")
    ap.add_argument("--addons", default=None)
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--no-cache", action="store_true")
    a = ap.parse_args(argv)
    mods = [m if m.startswith("UADD_") else "UADD_" + m for m in a.module or MODULES]
    got = run(mods, a.addons or C.addons_dir(), not a.no_cache)
    if a.all:
        for mod, g in got.items():
            print("\n".join(f"{mod}\t{r[4]}\t{r[0]}\t{r[2]}\t{r[3]}" for r in g["rows"]))
    bad = problems(got)
    print("\n".join(bad) if bad else f"hook targets: all found ({len(got)} modules)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
