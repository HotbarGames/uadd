"""/uadd selftest (UADD/SelfTest.lua, SelfTestWalk.lua, SelfTestKey.lua) with the real UADD_OneForAll recipe
(UADD_OneForAll/SelfTest.lua), on the OneForAll stand-in started by flow_ofa.game(widths=True); steps in
flow_selftest.lua, run in order in one game:

  st 1  a clean run: both pages the player sees (never the tab they hid), no boxes, cut or English, the hold key and
        off/on fine; then all back (the window hidden, the tab, its saved last tab, the module on, the key not shown);
        a module with no recipe listed so; one chat line; in combat the command refuses.
  st 2  problems put in (under the module's map pin prefix, so they stay): a glyph our file lacks, Cyrillic in a Latin
        file, each found, a width-tied «Ч» (a real letter, lesson 75) not; a cut label found only when its English is
        not cut or ours is clearly wider; English the module has Ukrainian for; labels of the test's own that turn
        English only off, only held, never (the player's own: no failure, lessons 13, 28), or both 1 s late (waited
        for); held, one that loses UADD's font fails with its fonts before and held, one UADD never fonted does not.
  st 3  a fight in the middle of the off check: the window closes at once, the module stays off till the fight ends
        and is on again after it; the report says "combat".
  st 4  Recover: a module selftest left off (a logout in a fight) is on again at the next login, and the window's
        saved last tab is put back.
  st 5  (flow_selftest2.lua) the key and off/on run on the page with the most Ukrainian, not the last one visited.
  st 6  mid-run the record names the module while it is off and keeps the window's saved tab; at the end, neither.
  st 7  a new run first puts back what a run cut short left (its module off), then checks the module.

python3 tools/harness/flow_selftest.py           the checks
python3 tools/harness/flow_selftest.py --prove   each fix cut in memory (CUTS): its check must FAIL
"""
import gc
import os
import sys

import loader
import session
from loader import read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
STEPS = 7

# name: (file under the repo, its fix, the fix cut, the check that must fail)
CUTS = {
    "BoxChars": ("UADD/SelfTestWalk.lua", "pcall(U.BoxChars, fs, plain)", "pcall(function() return 0 end)",
                 "st 2 boxes: a glyph"),
    # the old detector: Glyphs.lua's raw `rec.boxes`, width ties included (the 13 false «Ч» of 2026-12-10)
    "tie rule": ("UADD/SelfTestWalk.lua", "pcall(U.BoxChars, fs, plain)",
                 r'pcall(function() local g = UADD_DB.health.glyphs and UADD_DB.health.glyphs.fonts[fs:GetFont()] '
                 r'local n = 0 for ch in plain:gmatch("[\194-\244][\128-\191]*") do local a, b = ch:byte(1, 2) '
                 r'if #ch == 2 and g and (" " .. g.boxes .. " "):find(" " .. ((a % 32) * 64 + b % 64) .. " ", 1, true) '
                 r'then n = n + 1 end end return n end)', "st 2 boxes: a tied"),
    "cut English": ("UADD/SelfTestKey.lua", "if (okT and not enCut) or wider then", "if okT or wider then",
                    "st 2 cut: a twin"),
    "cut wider": ("UADD/SelfTestKey.lua", "if (okT and not enCut) or wider then", "if okT and not enCut then",
                  "st 2 cut: ours clearly wider"),
    "hold before": ("UADD/SelfTestKey.lua", "if not b.was[fs] then r.never = r.never + 1 return end", "",
                    "st 2 hold: a text UADD never fonted"),
    "hold font": ("UADD/SelfTestKey.lua", "if Ours(fs) then return end", "do return end",
                  "st 2 hold: UADD's font lost"),
    "BoxesNow": ("UADD/SelfTestWalk.lua", "local boxed = U.BoxesNow and U.BoxesNow(fs) or false",
                 "local boxed = false", "st 2 boxes: Cyrillic drawn in a Latin file"),
    "sample letter": ("UADD/BoxGuard.lua", 'if b and b >= 128 and b < 192 then t = t:gsub("[\\192-\\255][\\128-\\191]*$", "") end',
                      't = t:gsub("[\\192-\\255][\\128-\\191]*$", "")', "st 2 boxes: a glyph"),
    "IsTruncated": ("UADD/SelfTestWalk.lua", "if fs.IsTruncated and fs:IsTruncated() then T.cuts[fs] = m end",
                    "", "st 2 cut: a cut Ukrainian"),
    "English test": ("UADD/SelfTestWalk.lua",
                     'if not (ctx.keep and ctx.keep(t, plain)) and ctx.test(t) then Note(m, "english", fs) end', "",
                     "st 2 English"),
    "hold judge": ("UADD/SelfTestKey.lua", 'Line(hold, "held, still ours", fs)', "", "st 2 hold"),
    "off judge": ("UADD/SelfTestKey.lua", 'Line(offon, "off, still ours", fs)', "", "st 2 off/on"),
    "judge both": ("UADD/SelfTestKey.lua", "if h == true and o == false then", "if h == true then",
                   "st 2 a text neither turns"),
    "settle wait": ("UADD/SelfTestKey.lua", "local SETTLE_MAX = 3 ", "local SETTLE_MAX = 0.3 ",
                    "st 2 a slow label"),
    "restore mark": ("UADD/SelfTestKey.lua", 'if type(st.rec) == "table" then st.rec.restore = key end', "",
                     "st 6 off: the record"),
    "best page": ("UADD/SelfTest.lua", "if best ~= nil and best ~= last then Page(best, state) end", "", "st 5"),
    "recover first": ("UADD/SelfTest.lua", "    Recover()                                         -- a run cut short",
                      "    -- a run cut short", "st 7"),
    "close ToggleUI": ("UADD_OneForAll/SelfTest.lua",
                       'if not state.shown and Shown() and type(F.ToggleUI) == "function" then pcall(F.ToggleUI, F) end',
                       "", "st 1 back: the window hidden"),
    "lastTab restore": ("UADD_OneForAll/SelfTest.lua",
                        "if d and state.saved and d.lastTab ~= state.last then d.lastTab = state.last end", "",
                        "st 1 back: its saved last tab"),
    "hidden-tab filter": ("UADD_OneForAll/SelfTest.lua",
                          'if type(key) == "string" and Visible(UI, key) then out[#out + 1] = key end',
                          'if type(key) == "string" then out[#out + 1] = key end', "st 1 pages"),
    "on after the fight": ("UADD/SelfTest.lua",
                           'if Command(key, "on") and type(st.rec) == "table" then st.rec.restore = nil end', "",
                           "st 3 the module on again"),
    "combat abort": ("UADD/SelfTest.lua",
                     'if not run.stopping then run.rec.stopped = "combat" end\n            pcall(Finish)',
                     'if not run.stopping then run.rec.stopped = "combat" end', "st 3 the window closes at once"),
    "Recover": ("UADD/SelfTest.lua", 'if type(key) == "string" and U.modules[key] then Command(key, "on") end', "",
                "st 4 Recover: the module"),
    "Recover back": ("UADD/SelfTest.lua", "if r and type(r.recover) == \"function\" then pcall(r.recover, back.data) end",
                     "", "st 4 Recover: the window"),
}


def _reader(cuts):
    """loader.read_text that serves `cuts` ({"UADD/SelfTest.lua": text}) for those files, matched with their folder
    ("SelfTest.lua" alone is in two addons)."""
    plain = loader.read_text

    def read(path):
        p = path.replace("\\", "/")
        for name, text in cuts.items():
            if p.endswith("/" + name):
                return text.encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
        return plain(path)
    return plain, read


def _source(name):
    with open(os.path.join(session.REPO, name), encoding="utf-8") as f:
        return f.read()


def play(check, cut=None):
    """One game, the steps in order. cut: (file, old, new) taken out in memory."""
    import flow_ofa
    plain = None
    if cut:
        plain, loader.read_text = _reader({cut[0]: _source(cut[0]).replace(cut[1], cut[2])})
    try:
        c, _, _ = flow_ofa.game(widths=True)
        if cut:
            c.H.boxQuiet = True          # a mutant's boxes are wanted (its step fails), not in the segment's check
        c.lua.execute(read_text(os.path.join(HERE, "flow_selftest.lua")))
        c.lua.execute(read_text(os.path.join(HERE, "flow_selftest2.lua")))
        M = c.H.st
        M.setup()
        for n in range(1, STEPS + 1):
            try:
                res = M.R[n]()
            except Exception as e:  # noqa: BLE001
                check(f"st {n} the step ran", False, str(e)[:300])
                continue
            for r in res.values():
                check(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "")
        del c
        gc.collect()
    finally:
        if plain:
            loader.read_text = plain


def module_there():
    return os.path.isfile(os.path.join(session.REPO, "UADD_OneForAll", "SelfTest.lua"))


def run_checks():
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("selftest: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("recipe", None, "SKIP: UADD_OneForAll/SelfTest.lua missing")
        return checks, {"selftest": False}
    play(check)
    return checks, {"selftest": True}


def prove():
    """Each fix cut: its check must fail. Returns the number of cuts that broke nothing."""
    bad = 0
    for name, (f, old, new, want) in CUTS.items():
        n = _source(f).count(old)
        if n != 1:
            print(f"PROOF BAD {name}: its fix is in {f} {n} times, not once")
            bad += 1
            continue
        got = []

        def check(cname, ok, detail="", got=got):
            if not ok:
                got.append(cname)
        try:
            play(check, (f, old, new))
        except Exception as e:  # noqa: BLE001
            got.append(f"the flow stopped: {e!r}"[:200])
        hit = [g for g in got if g.startswith(want)]
        print(("proof ok  " if hit else "PROOF BAD ") + name + ": " + "; ".join(hit or got)[:300])
        bad += not hit
    print(f"{len(CUTS) - bad}/{len(CUTS)} cuts break their step")
    return bad


if __name__ == "__main__":       # alone: python3 tools/harness/flow_selftest.py [--prove]
    cs, fs = run_checks()
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    if not all(x.ok for x in cs):
        sys.exit(1)
    if "--prove" in sys.argv:
        sys.exit(1 if prove() else 0)
