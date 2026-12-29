"""/uadd selftest (UADD/SelfTest.lua, SelfTestWalk.lua, SelfTestKey.lua) with the real UADD_OneForAll recipe
(UADD_OneForAll/SelfTest.lua), on the OneForAll stand-in started by flow_ofa.game(widths=True); steps in
flow_selftest.lua, run in order in one game:

  st 1  a clean run: both pages the player sees (never the tab they hid), no boxes, cut or English, the hold key and
        off/on fine; then all back (the window hidden, the tab, its saved last tab, the module on, the key not shown);
        a module with no recipe and nothing shown listed "not shown"; one chat line; in combat the command refuses.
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
  st 8  (flow_selftest3.lua) modules with no recipe are swept (UADD/SelfTestSweep.lua): boxes in a window and in the
        list it opened, English it has words for (shown windows only), held and off faults; a text whose held English
        the module does not know is another's (no failure); a hidden window is "not shown", never turned off; a
        window found by its addon's name is swept.
  st 9  opt-in: no record saved without /uadd missed on, one saved with it; the name net reads nothing during a
        run; at login a cut-short run not opted in is put back and its record dropped.
  st 10 (flow_selftest4.lua) an "on" that throws is tried once more, else named in chat and kept for the next
        login; not opted in, the saved file holds only a mark mid-run, and a run cut short with nothing off is gone.
  st 11 (flow_selftest5.lua, family_member.lua) a label a game family draws in its Cyrillic member, never fonted
        by UADD: held, counted as never fonted, no failure (the owner's run of 2026-12-11); 11b one the core fonted
        once, its game object put back since while Ukrainian (the owner's run of 2026-12-14), the same; 11d our
        file pinned by hand, an object put on since and the member drawing it: not UADD's font (2026-12-16).
  st 12 (flow_selftest6.lua) /uadd audit (UADD/SelfTestAudit.lua): English with no words of ours listed with its frame
        path, a link, a value and the player's name not; a truncated label, one line past its box and a wrap flagged
        against a short English, one whose English is cut there too not; no list from a plain selftest; "shots": one
        screenshot per page, none without the word.
  st 13 (flow_selftest7.lua) the audit's own hold of the key: every text of the page exactly back (text, font) right
        after each hold; one the release leaves English listed (m.back); an error mid-hold lets the key go at once;
        a fight mid-hold never holds it in the fight and all is back after it; called in a fight, no hold at all.
  st 14 (flow_selftest8.lua) what the audit missed on the owner's run of 2026-12-20: English the module has words
        for listed and tagged; a button's tooltip read on hover (SelfTestTips.lua) with the button's path, an item's
        tip, a protected button and a plain selftest not hovered, a tip with no OnLeave hidden after; the audit's
        record kept in its own slot (UADD_DB.health.audits), so a later plain selftest leaves it.
  st 15 (flow_selftest9.lua) the owner's run of 2026-12-21 (three modules audited, the last one's run alone kept):
        each module's newest audit kept in its own entry with its run's time and version; another module's audit,
        a skipped (off) module's audit and a plain selftest leave it; the old one-run slot moves in once;
        /uadd missed clear drops the audits and the old slot ("clear <module>": only its own).

python3 tools/harness/flow_selftest.py           the checks
python3 tools/harness/flow_selftest.py --prove   each fix cut in memory (CUTS): its check must FAIL
shake(check, seed): the chaos recipe (chaos_more.py "selftest sweep")
"""
import gc
import os
import sys

import loader
import session
from loader import read_text, txt
from selftest_cuts_audit import AUDIT_CUTS

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
STEPS = 15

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
                     "known = not (ctx.keep and ctx.keep(t, plain)) and ctx.test(t) and true or false",
                     "known = false",
                     "st 2 English"),
    "hold judge": ("UADD/SelfTestKey.lua", 'Line(hold, "held, still ours", fs)', "", "st 2 hold"),
    "off judge": ("UADD/SelfTestKey.lua", 'Line(offon, "off, still ours", fs)', "", "st 2 off/on"),
    "judge both": ("UADD/SelfTestKey.lua", "if h == true and o == false then", "if h == true then",
                   "st 2 a text neither turns"),
    "settle wait": ("UADD/SelfTestKey.lua", "local SETTLE_MAX = 3 ", "local SETTLE_MAX = 0.3 ",
                    "st 2 a slow label"),
    "restore mark": ("UADD/SelfTestKey.lua", 'if type(st.rec) == "table" then st.rec.restore = key end', "",
                     "st 6 off: the record"),
    "names told": ("UADD/SelfTestTold.lua",'#t.names > 0 and (" (" .. table.concat(t.names, ", ") .. ")") or ""', '""',
                   "st 1 one closing chat line"),
    "scanner left out": ("UADD/SelfTestWalk.lua", "if okV and U.Yes(shown) and not Nowhere(f) then",
                         "if okV and U.Yes(shown) then",
                         "st 8 sweep: a tooltip drawn nowhere"),
    "member Ours": ("UADD/SelfTestKey.lua",
                    "return fs:GetFontObject() ~= nil or (U.FontWatched and U.FontWatched(fs)) or false",
                    "return true", "st 11 a label its game family draws"),
    # the owner's run of 2026-12-14: U.FontWatched was the bare mark, stale once a game object went back on the label
    "watched stale": ("UADD/FontReadBack.lua",
                      "    if oursOn[fs] ~= true then return false end\n    local o = fs.GetFontObject and fs:GetFontObject() or nil\n"
                      "    return o ~= nil and (U.OurObject(o) or U.FontBase(o) ~= o)\n",
                      "    return oursOn[fs] == true\n", "st 11b a label ours left"),
    "pinned ours": ("UADD/FontReadBack.lua", "    Hand(fs, U.IsCyrFont(path))                          -- ours", "    -- ours",
                    "st 11c our file pinned"),
    # the owner's run of 2026-12-16: `hand` stayed after an object went on, the member drawing our file
    "hand object": ("UADD/FontReadBack.lua", '    pcall(hooksecurefunc, fs, "SetFontObject", U.FontHandOff)\n', "",
                    "st 11d an object put on since"),
    "hooks hand": ("UADD/Hooks.lua", "    if o ~= nil and U.FontHandOff then U.FontHandOff(fs, o) end\n", "",
                   "st 11e a take's hand-set file"),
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
                           'local ok = Command(key, "on") or Command(key, "on")', "local ok = false",
                           "st 3 the module on again"),
    "combat abort": ("UADD/SelfTest.lua",
                     'if not run.stopping then run.rec.stopped = "combat" end\n            pcall(Finish)',
                     'if not run.stopping then run.rec.stopped = "combat" end', "st 3 the window closes at once"),
    "Recover": ("UADD/SelfTest.lua", 'if type(key) == "string" and U.modules[key] then Command(key, "on") end', "",
                "st 4 Recover: the module"),
    "Recover back": ("UADD/SelfTest.lua", "if r and type(r.recover) == \"function\" then pcall(r.recover, back.data) end",
                     "", "st 4 Recover: the window"),
    # piece 7: the sweep of modules with no recipe (UADD/SelfTestSweep.lua)
    "sweep": ("UADD/SelfTest.lua", "if recipe then Module(r.st, key, recipe, m) else T.Sweep(r.st, key, m) end",
              "if recipe then Module(r.st, key, recipe, m) end", "st 8 a module with no recipe is swept"),
    "sweep lent": ("UADD/SelfTestSweep.lua", "if k == key then Add(f) end", "", "st 8 sweep: boxes"),
    "sweep shown roots": ("UADD/SelfTestSweep.lua", "not U.WalkFrames.Forbidden(f) and Shown(f) then",
                          "not U.WalkFrames.Forbidden(f) then", "st 8 a module whose only window is hidden"),
    "sweep by name": ("UADD/SelfTestSweep.lua", "pcall(I.ByName, U.MissedSpecs())", "pcall(type, nil)",
                      "st 8 a window found by its addon's name"),
    "sweep mine": ("UADD/SelfTestKey.lua", "if mine then okM, yes = pcall(mine, fs) end", "",
                   "st 8 sweep: a text whose held English"),
    "sweep held English": ("UADD/SelfTestKey.lua", "T.heldEn[fs] = U.Plain(fs:GetText())", "",
                           "st 8 sweep: off leaves a text"),
    "opt-in": ("UADD/SelfTest.lua", "db.health.selftest = notOn and { at = r.rec.at, done = true, restore = notOn } or nil",
               "db.health.selftest = r.rec", "st 9 without /uadd missed on"),
    "opt-in at login": ("UADD/SelfTest.lua", "if not Saving() then Drop(rec) end", "", "st 9 at login"),
    "net waits": ("UADD/NameNet.lua", "U.originalShown or (U.SelfTestBusy and U.SelfTestBusy())", "U.originalShown",
                  "st 9 the name net reads nothing"),
    # piece 7's review: an "on" that throws; no samples saved without opt-in
    "off kept": ("UADD/SelfTestKey.lua", "if ok then st.off = nil end", "st.off = nil",
                 "st 10 an \"on\" that throws twice"),
    "on retry": ("UADD/SelfTest.lua", "local ok = Command(key, \"on\") or Command(key, \"on\")",
                 "local ok = Command(key, \"on\")", "st 10 an \"on\" that throws twice"),
    "not on named": ("UADD/SelfTest.lua", "else st.notOn = key end", "end", "st 10 an \"on\" that keeps throwing"),
    "mark only": ("UADD/SelfTest.lua", "local mark = Saving() and rec or { at = rec.at, done = false }",
                  "local mark = rec", "st 10 not opted in: mid-run"),
    "cut-short drop": ("UADD/SelfTest.lua", "if not Saving() and rec.done ~= true then Drop(rec) end", "",
                       "st 10 at login a run cut short with nothing off"),
}
CUTS.update(AUDIT_CUTS)          # steps 12 and 13, /uadd audit (selftest_cuts_audit.py)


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


def _game(cut=None):
    """The OneForAll game with the three step files loaded; cut boxes stay quiet."""
    import flow_ofa
    c, _, _ = flow_ofa.game(widths=True)
    if cut:
        c.H.boxQuiet = True              # a mutant's boxes are wanted (its step fails), not in the segment's check
    for name in ("flow_selftest.lua", "flow_selftest2.lua", "flow_selftest3.lua", "flow_selftest4.lua",
                 "family_member.lua", "flow_selftest5.lua", "flow_selftest6.lua", "flow_selftest7.lua",
                 "flow_selftest8.lua", "flow_selftest9.lua"):
        c.lua.execute(read_text(os.path.join(HERE, name)))
    return c


def play(check, cut=None):
    """One game, the steps in order. cut: (file, old, new) taken out in memory."""
    plain = None
    if cut:
        plain, loader.read_text = _reader({cut[0]: _source(cut[0]).replace(cut[1], cut[2])})
    try:
        c = _game(cut)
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


def shake(check, seed):
    """The chaos recipe (lesson 21): odd modules, texts and frames, fights mid-run (flow_selftest3.lua M.shake)."""
    if not module_there():
        return
    c = _game()
    c.H.st.setup()
    bad = c.H.st.shake(seed)
    errs = c.errors()
    check(f"chaos: selftest sweep, odd modules and windows, fights mid-run: all back (seed {seed})",
          bad is None and not errs, (txt(bad) if bad is not None else "") + "; ".join(m for _, m, _ in errs)[:300])
    del c
    gc.collect()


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
