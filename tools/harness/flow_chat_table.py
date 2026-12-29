"""Flow: an addon prints from its OWN word table, which our module filled, and the chat's font has no Ukrainian letters
(docs/LESSONS18.md lesson 114): the printed keys give its English then, ours again when the font can draw them.

  * One step per module with a table (UADD/ChatTable.lua): the keys of its ChatKeys.lua with the client's chat, a Latin
    chat font, the key held, off, on, in a fight, the font back, a value the addon wrote itself; every other key as it was.
  * A second chat window with a Latin font: only the modules whose addon prints there ("all").
  * WHEN they turn (GatherMate2, WhatTheWhisper): in the call that gives a window its font, a window made later too, and that
    gives one to the object a window follows or to one above it. Where the client runs no hook on an object: within a
    quarter of a second, and in the same frame as a sweep over all font objects (FontObject.lua Swept).
  * Function gates: EllesmereUI's L, Dungeon Journal's /dj lang, Wuber's Print. TellMeWhen: a group's name in its lines, and
    the warnings it keeps and prints later. RareScanner: its own logger prints every key it is given in the code.
  * TomTom (its own functions, read from the pinned addon): the titles it gives a waypoint are English where it saves, prints
    and SENDS them, ours on its arrow and pin tooltip; titles UADD 1.6.3 saved in our words get TomTom's back at load,
    with the module off too; a typed title stays.
  * Mutants (--prove): each step fails with its part cut out.

Run alone: python3 tools/harness/flow_chat_table.py [--prove] [name ...]
"""
import contextlib
import gc
import os
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.dirname(HERE)]

import boxes  # noqa: E402
from flow import Check  # noqa: E402
from flow_chat_table_cuts import cuts as cuts_for  # noqa: E402
from flow_chat_table_games import GATES, TABLES, pin, real_code  # noqa: E402
from loader import Client, lua_str, read_text, txt  # noqa: E402

LUA = ("flow_button.lua", "flow_chat_table.lua", "flow_chat_table_more.lua", "flow_chat_table_object.lua",
       "flow_chat_table_tomtom.lua")
OWN = {"tomtomSaved": "saved"}                       # a switch of M set before that step's game starts: saved waypoints


@contextlib.contextmanager
def helpers(before):
    """The Lua of this flow in a game another flow makes: put in just before that game starts."""
    start = Client.start

    def first(self):
        for f in LUA:
            self.lua.execute(read_text(os.path.join(HERE, f)))
        self.H.glyphWidths = True
        before(self)
        return start(self)
    Client.start = first
    try:
        yield
    finally:
        Client.start = start


def game(name, cut=None, cuts=None, step=None):
    make = (TABLES.get(name) or GATES[name])[0]

    def before(c):
        M = c.H.btn
        for n, (file, old, new) in (cuts or {}).items():
            M.addCut(lua_str(n), lua_str(file), lua_str(old), lua_str(new))
        M.cut = lua_str(cut) if cut else None
        if step in OWN:
            M[OWN[step]] = True
        if cut:
            c.H.boxQuiet = True             # a mutant's boxes are its point, not a finding
        real_code(c, name)
    with helpers(before):
        c = make()
    M = c.H.btn
    M.module = name
    if name in TABLES:
        _, M.key, get, M.hash, M.all, M.min, _ = TABLES[name]
        M.table = c.ev("function() %s end" % get)
    elif name == "EllesmereUI":
        import extract_chat_keys
        ours = c.ev("function(s) return HARNESS.ns.UADD_EllesmereUI.chatKeys[UADD.Hash(s)] ~= nil and "
                    "(EllesmereUI.L(s):find('[\\208\\209\\210][\\128-\\191]')) ~= nil end")
        keys = [k for k in sorted(extract_chat_keys.module(name)[0]) if "%" not in k and ours(lua_str(k))]
        M.setEui(c.lua.table_from([lua_str(k) for k in keys]))
    elif name == "DungeonJournal":
        M.setDj()
    else:
        L = c.ev("function(k) return HARNESS.ns.Wuber.L[k] end")
        M.setWuber(c.lua.table_from([L(lua_str(k)) for k in ("alert",)]
                                    + [lua_str("The Wuber channel has a password; requests still work by whisper.")]))
    return c, M


# ── Steps ────────────────────────────────────────────────────────────────────────────────────────────────────────

MORE = {
    "GatherMate2": [("the font changed only on the object the chat follows, or on one above it: in that call", "followed"),
                    ("the words turn in the call that gives the chat its font; the net; nothing is written to it", "atOnce")],
    "WhatTheWhisper": [("a chat window made later is looked at too", "lateWindow"),
              ("the picked window counts, also a whisper's own", "picked")],
    "LiteMount": [("the rules it compiled, with their error lines, are made again at a turn", "rules")],
    "RareScanner": [("its own logger: every key its code gives it, the main window and its own", "rsLogger"),
                    ("a value the addon wrote before any turn stays; off: no look at the fonts", "known")],
    "OpenMap": [("a word of ours from the table's metatable; a module's function that throws", "made"),
                ("a value the addon wrote itself in a Latin chat stays: off, on, held", "kept"),
                ("a turn that sets the chat's font again: no loop", "reentry"),
                ("a module that fails at every look: the others turn, no error reaches the game", "fails"),
                ("a function of the addon's, stopped twice and started", "twice")],
    "TellMeWhen": [("a group's name inside a printed line", "tmwPrint"),
                   ("warnings made before the font changed, printed after it", "tmwQueue")],
    "TomTom": [("a new waypoint: English where it is saved and sent, ours where it is drawn; typed words stay", "tomtomTitles")],
}
ALONE = {                                            # a step in a game of its own
    "GatherMate2": ("one font on every font object: the words turn in the same frame", "swept"),
    "TomTom": ("waypoints saved in our words, the module off, a Latin chat: TomTom's own titles again", "tomtomSaved"),
}


def steps(name):
    """(what it is, the Lua step) for a module. followed and atOnce are first: a font set by hand stays over any object after it."""
    if name in GATES:
        return [("what it prints follows the chat's font at each call", "gate")]
    out = [("printed keys: English in a Latin chat, ours else; held, off, on, a fight, its own value", "tableTurns"),
           ("a second window with a Latin font", "otherWindow")]
    more = MORE.get(name, [])
    return more + out if name in ("GatherMate2", "WhatTheWhisper") else out + more


def play(M, fn):
    return [txt(x) for x in getattr(M, fn)().values()]


def run_checks(only=()):
    """Every check of this file, a game per module. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check("chattable: " + name, bool(ok), str(detail)))

    def run(name, todo, step=None):
        c, M = game(name, step=step)
        old = [e for e in c.errors() if "UADD" not in f"{e[0]} {e[1]}"]      # a stand-in's own, its flow knows them
        for what, fn in todo:
            bad = play(M, fn)
            check(f"{name}: {what}", not bad, "; ".join(bad[:4]))
        if not step:
            facts[name] = int(M.count if name in TABLES else M.says)
        new = [e for e in c.errors() if e not in old]
        check(f"{name}: no Lua errors", not new, "; ".join(f"{e[0]}: {e[1][:160]}" for e in new[:3]))

    for name, row in {**TABLES, **GATES}.items():
        if only and name not in only:
            continue
        gone = [a for a in row[-1] if not os.path.isdir(pin(a))]
        if gone:
            facts.setdefault("skipped, not installed", []).append(f"{name}: {', '.join(gone)}")
            continue
        run(name, steps(name))
        gc.collect()
        if name in ALONE:
            run(name, [ALONE[name]], step=ALONE[name][1])
            gc.collect()
    return checks, facts


# ── Mutants: each cuts one part of the fix; its step must fail ───────────────────────────────────────────────────

CUTS = cuts_for(TABLES)


def prove_one(name):
    """One cut: a fresh game without that part; its step must fail. Returns (good, the line to print)."""
    module, step = CUTS[name][3:]
    c, M = game(module, cut=name, cuts={k: v[:3] for k, v in CUTS.items()}, step=step)
    try:
        said = play(M, step)
    except Exception as e:                                       # the step itself broke on the cut: it noticed
        said = [str(e)]
    good = bool(M.wasCut) and bool(said)
    return good, ("ok    " if good else "FAIL  ") + f"cut {name}: cut={bool(M.wasCut)}  " + "; ".join(said)[:150]


def prove(only=()):
    """The cuts, 4 at a time (a real game each; tools/test_prove.py limits their CPU time). Returns the exit code."""
    run = [k for k in CUTS if not only or {k, *CUTS[k][3:]} & set(only)]
    with ProcessPoolExecutor(max_workers=4) as ex:
        res = list(ex.map(prove_one, run))
    for _, line in res:
        print(line)
    good = sum(1 for g, _ in res if g)
    print(f"{good}/{len(run)} cuts break their step")
    return 0 if good == len(run) else 1


if __name__ == "__main__":       # alone: python3 tools/harness/flow_chat_table.py [--prove] [name ...]
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    if "--prove" in sys.argv:
        sys.exit(prove(names))
    cs, fs = run_checks(names)
    cs += boxes.segment("chattable", lambda n, ok, detail="": Check("chattable: " + n, bool(ok), str(detail)))  # lesson 96
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:1200]}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
