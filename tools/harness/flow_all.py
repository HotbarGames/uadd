"""/uadd all off and /uadd all on (UADD/AllModules.lua): every module off or on at once. One English game with
UADD alone and five made-up modules (UADD_AllBad, UADD_AllA, UADD_AllB, UADD_AllMine, UADD_AllBroken, run as their
own files; AllBad is registered first and its off throws while ALLT.bad is set):

  * all 1  all off: the modules after AllBad still go off (its error stops none), each English in its own font,
           AllBad's error said once.
  * all 2  all off: one summary line, no module's own chat line.
  * all 3  remembered: UADD_DB.allOff holds the modules it turned off; a second all off keeps that list; all on
           turns them on, Ukrainian in UADD's font, and the one the player turned off before stays off.
  * all 4  a module Safe.lua turned off for errors is not turned on by all on, and the line says so.
  * all 5  all off while the show-original key is held: each font still goes back.
  * all 6  in combat: no error, off and on still work.
  * all 7  odd saved data (a string, mixed keys, a module not loaded): no error, list cleared.
  * all 8  /uadd all <other> and /uadd all: the help line; /uadd lists it too.
  * all 9  a module whose muted line asks for /reload is named in one more line.
  * all 10 a module whose on failed is not counted as turned on.

python3 tools/harness/flow_all.py           the checks
python3 tools/harness/flow_all.py --prove   each step again with its fix taken out: each must FAIL
"""
import collections
import os
import sys

import loader
import session
from loader import Addon, Client

ORDER = ["allbad", "alla", "allb", "allmine", "allbroken"]
FOLDER = {"allbad": "UADD_AllBad", "alla": "UADD_AllA", "allb": "UADD_AllB", "allmine": "UADD_AllMine",
          "allbroken": "UADD_AllBroken"}

MODULE = r'''
local U, A = UADD, ALLT
local KEY = "%s"
local db = U.DB(KEY)
if db.enabled == nil then db.enabled = true end
local f = CreateFrame("Frame", nil, UIParent)
local fs = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
local kept = {}
A.fs[KEY] = fs
local function On() U.CyrFix(fs, kept) fs:SetText("\208\159\209\128\208\184\208\178\209\150\209\130") end
local function Off() fs:SetText("Hello") U.CyrUnfix(fs, kept) end
if db.enabled ~= false then On() else Off() end
U.RegisterModule(KEY, { title = KEY, Status = function() return db.enabled ~= false and "on" or "off" end,
    Command = function(a)
        a = (a or ""):lower()
        local tail = (KEY == "allb" and A.reload) and " /reload" or ""
        if a == "on" then
            db.enabled = true On() U.Print("mod line " .. KEY .. " on" .. tail)
            if KEY == "allbad" and A.badOn then error("allbad on broke") end
        elseif a == "off" then
            if KEY == "allbad" and A.bad then error("allbad off broke") end
            db.enabled = false Off() U.Print("mod line " .. KEY .. " off" .. tail)
        end
    end })
'''


def _cut(cuts):
    """loader.read_text that serves `cuts` ({"AllModules.lua": text}) for UADD's own files."""
    plain = loader.read_text

    def read(path):
        p = path.replace("\\", "/")
        for name, text in cuts.items():
            if p.endswith("/UADD/" + name):
                return text.encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
        return plain(path)
    return plain, read


def run(check, facts, cuts=None):
    plain = None
    if cuts:
        plain, loader.read_text = _cut(cuts)
    try:
        _run(check, facts)
    finally:
        if plain:
            loader.read_text = plain


def _run(check, facts):
    c = Client([Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    L = c.lua
    L.execute("ALLT = { fs = {}, bad = true }")
    c.start()

    def pump(frames, dt=0.05):
        L.execute(f"HARNESS.pump({frames}, function() return false end, {dt})")

    pump(100)                                              # 5 s: the game has settled after login
    for key in ORDER:
        c.H.runFile(FOLDER[key], "Module.lua", MODULE % key)
    A = L.globals().ALLT
    state = L.eval('''function(k)
        local fs = ALLT.fs[k]
        local m = UADD_DB.modules[k]
        return fs:GetText(), UADD.IsCyrFont((fs:GetFont())), fs:GetFontObject() == GameFontNormal,
            not (m and m.enabled == false)
    end''')

    def english(k):            # English in its own font, off
        text, cyr, obj, on = state(k)
        return text == "Hello" and not cyr and obj and not on

    def ukrainian(k):          # Ukrainian in a Cyrillic font, on
        text, cyr, _obj, on = state(k)
        return loader.txt(text) == "Привіт" and cyr and on

    def show(*keys):
        return {k: (loader.txt(s[0]),) + tuple(s[1:]) for k in keys for s in [state(k)]}

    def listed():
        return L.eval('''(function() local l = UADD_DB.allOff
            if type(l) ~= "table" then return tostring(l) end
            local t = {} for k in pairs(l) do t[#t + 1] = tostring(k) end table.sort(t)
            return table.concat(t, ",") end)()''')

    def run_slash(text):
        n = len(c.chat())
        c.slash(text)
        pump(2)
        return c.chat()[n:]

    def errors(lines):
        return [x for x in lines if "помилка" in x]

    start_ok = all(ukrainian(k) for k in ORDER)
    check("all 0: the made-up modules start on, Ukrainian in a Cyrillic font", start_ok, show(*ORDER))

    run_slash("allmine off")                               # the player turned it off before
    mine_off = english("allmine")

    # all off, AllBad throws
    out = run_slash("all off")
    check("all 1: all off: the modules after a failing one go off, each English in its own font",
          mine_off and all(english(k) for k in ("alla", "allb", "allbroken")) and state("allbad")[3],
          show(*ORDER))
    check("all 1: all off: the failing module's error said once, unmuted",
          len([x for x in out if "allbad off broke" in x]) == 1, out)
    summary = [x for x in out if "Вимкнено модулів" in x]
    check("all 2: all off: one summary line, no module's own line",
          len(summary) == 1 and "Вимкнено модулів: 3 — їхні вікна знову англійською. З помилкою: 1. "
          "Увімкнути: /uadd all on" in summary[0] and not [x for x in out if "mod line" in x], out)
    first = listed()
    check("all 3: all off remembers the modules it turned off (not the player's, not the failed one)",
          first == "alla,allb,allbroken", first)

    out = run_slash("all off")                             # again: nothing on but the failing one
    check("all 3: a second all off keeps the list and says nothing is on",
          listed() == first and any("Увімкнених модулів немає. З помилкою: 1. Увімкнути всі: /uadd all on" in x
                                    for x in out), (listed(), out))
    A.bad = False

    L.execute('UADD.TurnOff("allbroken", "test")')        # off for errors this session
    pump(3)
    out = run_slash("all on")
    check("all 3: all on: the remembered modules on again, Ukrainian in a Cyrillic font",
          ukrainian("alla") and ukrainian("allb") and ukrainian("allbad"), show(*ORDER))
    check("all 3: all on: the module the player turned off before stays off, English", english("allmine"),
          show("allmine"))
    check("all 3: all on clears the list", listed() == "nil", listed())
    check("all 4: all on: a module off for errors stays off, the line says so",
          english("allbroken") and any("Увімкнено модулів: 2. Лишаються вимкненими через помилки: 1. "
                                       "Вимкнути: /uadd all off" in x for x in out), (show("allbroken"), out))
    check("all 2: all on: one summary line, no module's own line",
          len([x for x in out if "модулів" in x]) == 1 and not [x for x in out if "mod line" in x], out)

    out = run_slash("all on")                              # no list: every module the player turned off
    check("all 3: all on with no list turns on the player's off modules, not the one off for errors",
          ukrainian("allmine") and english("allbroken") and not errors(out), (show("allmine", "allbroken"), out))
    out = run_slash("all on")
    check("all 3: all on with nothing off: says so, no error",
          any("Вимкнених модулів немає. Лишаються вимкненими через помилки: 1. Вимкнути всі: /uadd all off" in x
              for x in out) and not errors(out), out)

    # all 5: the show-original key held
    L.execute("UADD.originalShown = true")
    run_slash("all off")
    held = all(english(k) for k in ("allbad", "alla", "allb", "allmine"))
    L.execute("UADD.originalShown = nil")
    check("all 5: all off while the show-original key is held: each font goes back", held,
          show("allbad", "alla", "allb", "allmine"))
    run_slash("all on")

    # all 6: combat
    L.execute("HARNESS.combat = true")
    out = run_slash("all off") + run_slash("all on")
    L.execute("HARNESS.combat = false")
    check("all 6: in combat: off and on work, no error",
          all(ukrainian(k) for k in ("allbad", "alla", "allb", "allmine")) and not errors(out), out)

    # all 7: odd saved data
    out = []
    L.execute('UADD_DB.allOff = "junk"')
    out += run_slash("all on")
    junk = listed()
    run_slash("alla off")
    L.execute('''UADD_DB.allOff = { alla = true, [1] = "x", allb = "yes", [true] = true, gone = true }
        UADD_DB.modules.gone = { enabled = false }''')
    out += run_slash("all on")
    gone = L.eval("UADD_DB.modules.gone.enabled")
    L.execute("UADD_DB.allOff = 42")
    out += run_slash("all off")
    fresh = listed()
    out += run_slash("all on")
    check("all 7: odd saved data: no error, a module not loaded gets its setting back, the list cleared",
          junk == "nil" and gone is True and ukrainian("alla") and fresh == "alla,allb,allbad,allmine"
          and listed() == "nil" and not errors(out), (junk, gone, fresh, listed(), out))

    # all 8: help
    out = run_slash("all xyz") + run_slash("all")
    help_line = "/uadd all off|on — вимкнути / увімкнути всі модулі разом"
    listing = run_slash("")
    check("all 8: /uadd all xyz and /uadd all print the help line; /uadd lists it",
          len([x for x in out if help_line in x]) == 2 and any(help_line in x for x in listing)
          and ukrainian("alla"), (out, listing[-6:]))

    # all 9: a module's muted line asks for /reload
    A.reload = True
    out = run_slash("all off") + run_slash("all on")
    A.reload = False
    check("all 9: a module whose muted line asks for /reload is named in one more line, off and on",
          len([x for x in out if "Зміняться лише після /reload: allb." in x]) == 2
          and not [x for x in out if "mod line" in x], out)

    # all 10: an on-call that throws is not counted as on
    run_slash("all off")
    A.badOn = True
    out = run_slash("all on")
    check("all 10: all on: a module whose on failed is not counted",
          any("Увімкнено модулів: 3. З помилкою: 1. Вимкнути: /uadd all off" in x for x in out), out)
    facts["chat"] = len(c.chat())


Check = collections.namedtuple("Check", "name ok detail")


def run_checks(cuts=None):
    """Every check of this file. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check(name, bool(ok), str(detail)))
    run(check, facts, cuts)
    return checks, facts


def _replace(name, *pairs):
    """UADD/<name> with each fix cut in memory: pairs are old, new, ...; each old must be there exactly once."""
    with open(os.path.join(session.REPO, "UADD", name), encoding="utf-8") as f:
        text = f.read()
    for o, n in zip(pairs[::2], pairs[1::2]):
        assert text.count(o) == 1, (name, o, text.count(o))
        text = text.replace(o, n)
    return text


def proofs():
    """(step, cuts): each step with its fix taken out."""
    one = "local ok, err = pcall(U.FontsForced, spec.Command, arg)"
    return [("all 1", {"AllModules.lua": _replace("AllModules.lua", one,    # unguarded: one error stops the rest
                                                  "local ok, err = true, U.FontsForced(spec.Command, arg)")}),
            ("all 2", {"AllModules.lua": _replace("AllModules.lua", "U.quiet = true", "U.quiet = was")}),
            ("all 3", {"AllModules.lua": _replace("AllModules.lua", "list[key] = true", "local _ = key")}),
            ("all 4", {"AllModules.lua": _replace("AllModules.lua", "if U.IsTurnedOff and U.IsTurnedOff(key) then",
                                                  "if false then")}),
            ("all 5", {"AllModules.lua": _replace("AllModules.lua", one, "local ok, err = pcall(spec.Command, arg)")}),
            ("all 9", {"AllModules.lua": _replace("AllModules.lua", "U.quietSink = Sink", "U.quietSink = sink")}),
            ("all 10", {"AllModules.lua": _replace("AllModules.lua", "            elseif IsOn(key) then\n",
                                                   "            end\n            if IsOn(key) then\n")})]


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for step, cuts in proofs():
            try:
                cs, _ = run_checks(cuts)
                failed = [x.name for x in cs if x.name.startswith(step + ":") and not x.ok]
            except Exception as e:                      # the cut itself broke the flow: no proof
                failed = []
                print(f"  flow stopped: {e!r}"[:300])
            print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
            bad += not failed
        sys.exit(1 if bad else 0)
    cs, fs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
