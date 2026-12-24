"""UADD_Wuber on the REAL pinned Wuber (GPL-3.0; read from the pin at run time, never copied) in the harness client.
Words: "fake" turns every key's own letters into Cyrillic (slots, codes, {places}, /commands kept), so each line is all
ours, all English or a visible mix; "part" does that for every other key; "real" leaves UADD_Wuber/data as it is (it may
be empty or partly filled). The deep steps run on "fake", the safety steps (no box, English back, nothing Ukrainian sent)
on all three. Steps: flow_wub.lua, flow_wub2.lua (popups, settings, block list, "free", half lines), flow_wub3.lua
(everything sent or saved, errors, another wrap, the audit recipe), flow_wub4.lua (search words, late hover tips),
flow_wub5.lua and 6 (alerts, share lines, kept texts on, held and off), flow_wub7.lua (players called like our words: all
sent as Wuber alone sends it, flow_wub_names.py); after every step: no Cyrillic was sent. Then a Wuber without one
of the send functions, halves_wub.py and boxes.py. --prove: each guard cut out (flow_wub_cuts.py) must fail its step.
new_module: UADD_Wuber short=wub licence=gpl key=wub target=Wuber"""
import functools
import gc
import os
import re
import sys

import boxes
import halves_mods
import session
from loader import Addon, Client, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import flow_wub_names as N  # noqa: E402
import wub_source as S  # noqa: E402
from flow import Check  # noqa: E402
from flow_wub_cuts import BROKEN, MUTANTS, OFF_LEFT, SPIES, alerts, missing  # noqa: E402

MODULE, TARGET = "UADD_Wuber", "Wuber"
FILES = ("flow_wub.lua", *(f"flow_wub{i}.lua" for i in range(2, 8)))
LOW = dict(zip("abcdefghijklmnopqrstuvwxyz", "абцдефгґійклмнопярстувшхиз"))
KEEP = re.compile(r"%%|%[\d$.]*[a-zA-Z]|\|c[0-9a-fA-F]{8}|\|r|\|T.*?\|t|\|A.*?\|a|\|H.*?\|h|\|h|\{\w+\}|/\w+|"
                  r"\bWuber\b|\\n")


@functools.lru_cache(maxsize=None)
def addon_there():
    return (S.addon_dir() / S.TOC).is_file()


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _turn(s):
    return "".join(LOW[c] if c in LOW else LOW[c.lower()].upper() if c.lower() in LOW else c for c in s)


def ukr(text):
    out, at = [], 0
    for m in KEEP.finditer(text):
        out += [_turn(text[at:m.start()]), m.group()]
        at = m.end()
    return "".join(out + [_turn(text[at:])])


def quote(s):
    return '"' + "".join("\\%03d" % b if b < 32 or b > 126 or b in (34, 92) else chr(b) for b in s.encode("utf-8")) + '"'


@functools.lru_cache(maxsize=None)
def contexts():
    back = read_text(os.path.join(session.REPO, MODULE, "Back.lua")).encode("latin-1").decode("utf-8", "replace")
    return set(re.findall(r'"([^"\n]+)"', back[back.index("local CTX"):back.index("ns.CONTEXTS")])) | {"plural few"}


@functools.lru_cache(maxsize=None)
def fake(mode):
    """The Lua of data/text01.lua with made-up words."""
    rows, why = S.source(S.addon_dir())
    if not rows:
        raise AssertionError(f"Wuber is there but gives no text: {why}")   # lesson 63
    out = ["local _, ns = ... local T = ns.T or {} ns.T = T"]
    for i, r in enumerate(rows):
        if mode == "part" and i % 2:
            continue
        key = r[1]
        ctx, sep, rest = key.partition(": ")
        en = rest if sep and ctx in contexts() else key
        uk = ukr(en)
        if sep and ctx == "plural few":                 # another text than the many form, its full stop still last
            uk = uk[:-1] + "и." if uk.endswith(".") else uk + "и"
        out.append("T[%s] = %s" % (quote(key), quote(uk)))
    return "\n".join(out)


HOOK = r"""
local H = HARNESS
local cut = { wasCut = false }
H.wubcut = cut
for _, name in ipairs({ "SetClampRectInsets", "Raise" }) do
    if not H.Widget[name] then H.Widget[name] = function() end end
end
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_Wuber" then
        if H.wubBreak and not H.wubBroke then H.wubBroke = true assert(loadstring(H.wubBreak))() end
        local n = path:match("data[/\\]text(%d%d)%.lua$")
        if n and H.wubMode ~= "real" then code = n == "01" and H.wubFake or "" end
        if cut.file and path:sub(-#cut.file) == cut.file then
            local a, b = code:find(cut.old, 1, true)
            if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
        end
    end
    return runFile(addon, path, code)
end
"""


def game(mode="fake", cut=None, spies=True, broken=None):
    """The pinned Wuber, UADD and the module, started. Returns (c, M, cut box). broken: Lua run on Wuber's tables
    before the module loads (a Wuber with missing or changed fields)."""
    plain = N.plain() if mode == "real" else ()        # before this game: one at a time in memory
    addons = [Addon(TARGET, str(S.addon_dir()), session.FLAVOR)] + [
        Addon(n, os.path.join(session.REPO, n), session.FLAVOR) for n in ("UADD", MODULE)]
    c = Client(addons, {TARGET: ""}, "enUS")
    g = c.lua.globals()
    g.HARNESS.wubMode = mode
    if mode != "real":
        g.HARNESS.wubFake = lua_str(fake(mode).encode("utf-8").decode("utf-8"))
    if spies:
        c.lua.execute(read_text(os.path.join(HERE, "wub", "before.lua")))
        c.lua.execute(SPIES)
    c.lua.execute(alerts() + N.titles())
    g.HARNESS.wubPlain = c.lua.table_from([c.lua.table_from([lua_str(x) for x in rows]) for rows in plain])
    c.lua.execute(HOOK)
    if broken:
        g.HARNESS.wubBreak = broken
    box = c.H.wubcut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.start()
    c.H.pump(20)
    for f in FILES:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    c.H.wub.init()
    return c, c.H.wub, box


def shown():
    """For the chaos recipe: the game with the made-up Ukrainian shown in its windows."""
    if not (module_there() and addon_there()):
        return None
    c, M, _ = game()
    M.tour()
    return c


def results(M, name):
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in M.R[name]().values()]


# (game, words, its steps in order)
PLAN = (("fake", ("start", "hold", "off", "cycle", "combat", "popups", "settings", "index", "blocked", "free", "halves")),
        ("fake", ("sends", "wrapped", "errors")),
        ("fake", ("audit",)),
        ("fake", ("built_held", "tips")),
        ("fake", ("bell", "kept", "once", "story")),
        ("part", ("start", "hold", "off", "sends", "bell", "kept", "story")),
        ("real", ("start", "hold", "off", "sends", "bell", "kept", "story")),
        ("real", ("names",)))


def run_step(check, c, M, name, tag):
    base = len(c.errors())
    try:
        for n, ok, detail in results(M, name):
            check(f"{tag}{name}: {n}", ok, detail)
    except Exception as e:  # noqa: BLE001
        check(f"{tag}{name}: the step ran", False, str(e)[:400])
    n, first = M.cyrSent()
    check(f"{tag}{name}: no Cyrillic went out", n == 0, f"{n}: {txt(first)}")
    errs = c.errors()[base:]
    check(f"{tag}{name}: no Lua error", not errs, "; ".join(f"{e[0]}: {e[1][:200]}" for e in errs[:2]))


def steps(check):
    normal = None
    for mode, names in PLAN:
        c, M, _ = game(mode)
        errs = c.errors()
        check(f"{mode} words: login with no Lua error", not errs, "; ".join(f"{e[0]}: {e[1][:200]}" for e in errs[:2]))
        if names[0] == "built_held" and normal is not None:
            c.H.wubNormal = c.lua.table_from({k: True for k in normal})
        for name in names:
            run_step(check, c, M, name, f"{mode} " if mode != "fake" else "")
        if names[0] == "audit":
            normal = [k for k in M.latin().keys()]
        c = M = None
        gc.collect()
    rows = sum(len(re.findall(r'^T\[', read_text(os.path.join(session.REPO, MODULE, "data", f)), re.M))
               for f in os.listdir(os.path.join(session.REPO, MODULE, "data")))
    check("the data rows the 'real' game ran with", True, f"{rows} rows in UADD_Wuber/data")


def broken(check):
    for what, lua, opens in BROKEN:
        c, _, _ = game("fake", broken=lua)
        got = c.lua.eval(OFF_LEFT)(opens)
        ours = [e for e in c.errors() if "UADD" in f"{e[0]} {e[1]}"]
        check(f"a Wuber with {what}: no Lua error of ours", not ours, "; ".join(f"{e[0]}: {e[1][:200]}" for e in ours[:2]))
        check(f"a Wuber with {what}: off leaves no Ukrainian shown", got == 0, f"{got} texts")
        c = None
        gc.collect()


def without(check, cut=None, only=None):
    """Wuber without one of the send functions we guard: the module stays out, says so once, all English."""
    gone = missing()
    check("the send guards were found in Sends.lua", len(gone) >= 10, f"{len(gone)} guards")
    for what, lua in gone:
        if only and what != only:
            continue
        c, M, _ = game("fake", cut, broken=lua)
        said = sum(f"UADD_Wuber: Wuber has changed ({what})" in x for x in c.chat())
        bad = txt(M.stepsAside())
        n, first = M.cyrSent()
        check(f"a Wuber without {what}: all English", not bad and n == 0, f"{bad}; sent {n}: {txt(first)}")
        check(f"a Wuber without {what}: said once", said == 1, f"{said} times")
        ours = [e for e in c.errors() if "UADD" in f"{e[0]} {e[1]}"]
        check(f"a Wuber without {what}: no Lua error of ours", not ours, str(ours[:1])[:200])
        c = M = None
        gc.collect()


def reach(step, cut=None):
    """One step on a fresh game; returns (all passed, cut applied, failing names)."""
    bad = []
    if step == "without":
        without(lambda n, ok, d="": ok or bad.append(f"{n} [{d}]"), cut, "W.Drive.Ring")
        return not bad, True, bad
    c, M, box = game("real" if step == "names" else "fake", cut)
    try:
        first = ("start",) if step not in ("start", "names") else ()
        for name in first + (step,):
            got = [f"{name}: {n} [{d[:120]}]" for n, ok, d in results(M, name) if not ok]
            if name == step:
                bad += got
    except Exception as e:  # noqa: BLE001
        bad.append(str(e)[:200])
    if c.errors():
        bad.append("Lua error: " + c.errors()[0][1][:120])
    was = bool(box.wasCut)
    c = M = None
    gc.collect()
    return not bad, was, bad


def mutants(check):
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        n = read_text(os.path.join(session.REPO, MODULE, f)).count(old)
        if n != 1:
            check(f"mutant '{name}': its fix is in {f} once", False, f"found {n} times")
            continue
        if step not in base:
            base[step] = reach(step)
        ok, was, bad = reach(step, (f, old, new))
        # caught: the cut breaks a check the module's own code passes (by the check's name, without its detail)
        key = lambda b: re.sub(r"( tips \d+).*", r"\1", b) if " copies " in b else b.split(" [")[0]  # noqa: E731
        fresh = sorted({key(b) for b in bad} - {key(b) for b in base[step][2]})
        check(f"mutant '{name}': step {step} fails", was and bool(fresh), f"cut={was}; newly failing: {fresh[:2]}")
    boxes.take()


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("wub: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    missing = f"{MODULE} folder" if not module_there() else "" if addon_there() else f"Wuber at {S.addon_dir()}"
    if missing:
        check("the flow", None, f"skipped: {missing} missing; nothing of Wuber was checked")
        halves_mods.wub(check, None, f"skipped: {missing} missing")
        return checks, {"module": False}
    N.drift(check)
    steps(check)
    broken(check)
    without(check)
    c, _, _ = game("fake")
    halves_mods.wub(check, c)
    if __name__ == "__main__":         # under run.py, jobs.py adds the box check itself
        checks.extend(boxes.segment("wub", Check))
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_wub.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:int(os.environ.get('WUB_W', '300'))]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
