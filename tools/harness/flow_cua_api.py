"""ClassicUA's public API as the first way to a game name (UADD/cua_api.lua; docs/LESSONS2.md lesson 25, lesson 103).

The harness loads the pinned ClassicUA (its Camelot TOC), whose scripts/api.lua sets ClassicUA_API at PLAYER_LOGIN,
the real UALL Forever (UALLF) and UADD. The probe asks through flow_classicua.py's stand-in zone hook (ClassicUA's
real options and glossary). flow_classicua.py runs the probe's own cases with the API hidden (an old ClassicUA).
"Before login" is read right after UADD's ADDON_LOADED, where a module checks its saved cache.

Games (steps in flow_cua_api_steps.py):
  both            before login "not now" (dev_mode too), Settled false; zones and names by id from the API before
                  the probe is ready and in combat; a "(Rank N)" name and a name with "(" by id (the probe refuses
                  them); by id the word of that very item; API miss -> probe -> UALLF; translate_item /
                  translate_zone off -> UALLF's word, nothing kept; dev_mode -> the API answers, the probe is not
                  asked; disable_all; ProviderSig "+api1"; the game's zone text never written; no UADD error;
                  an item " of ..." by id: ClassicUA's bare name refused, a fuller word used; a spell "(Rank N)"
                  by id: a word without the rank refused, a whole one used; an item link's id
                  reaches GetItemName, a spell link's never (UADD/Names.lua)
  second session  ProviderSig at UADD's ADDON_LOADED (before PLAYER_LOGIN) equals the one after login
  zone option off ClassicUA's translate_zone off (the probe off): with last session's API saved (UADD_DB.cuaApi) a
                  name by id is "not now" before login and ProviderSig is the one after login; in a first session
                  (nothing saved) UALL Forever answers at once, the signature may change once
  ClassicUA only, UALLF only and neither (a stray ClassicUA_API is never asked), an old ClassicUA (no API)

python3 tools/harness/flow_cua_api.py            the steps
python3 tools/harness/flow_cua_api.py --prove    each cut (CUTS) takes a fix out in memory: its step must FAIL
"""
import collections
import gc
import os
import sys

import flow_classicua as F
import flow_cua_api_steps as S
import loader
import session
from loader import Addon, Client, lua_str

# Right after UADD's ADDON_LOADED (before PLAYER_LOGIN): what a module would read there. CUAT.hide: an old ClassicUA.
LOGIN = r'''
local fire = HARNESS.fire
CUAT = {}
function CUAT.Ask(r, en, id)
    local U, ok, ua, w = UADD.UALL
    if r == "Quest" then ok, ua, w = pcall(U.Quest, id, en) else ok, ua, w = pcall(U[r], en, id) end
    if not ok then return "ERROR " .. tostring(ua), false end
    return ua, w and true or false
end
local function Pair(...) local ua, w = CUAT.Ask(...) return { ua = ua, wait = w } end
function CUAT.Pre()
    if CUAT.setup then CUAT.setup() end
    local U, P = UADD.UALL, {}
    P.npc, P.apiOn = Pair("Npc", "Thrall", 4949), U.cua.api.On()
    P.loggedIn = IsLoggedIn() and true or false
    P.sig, P.waiting, P.settled = U.ProviderSig(), U.cua.api.Waiting(), U.cua.Settled()
    P.zone, P.item = Pair("Zone", "Elwynn Forest"), Pair("Item", "Remote Detonator (Red)", 5692)
    local o = ClassicUA_Options
    if type(o) == "table" then
        local old = o.dev_mode
        o.dev_mode = true
        P.devZone, P.devSettled = Pair("Zone", "Elwynn Forest"), U.cua.Settled()
        o.dev_mode = old
    end
    CUAT.P = P
end
HARNESS.fire = function(ev, a1, ...)
    local ns = HARNESS.ns.ClassicUA
    if ev == "PLAYER_LOGIN" and CUAT.hide and ns and ns.use then
        ns.use("api").prepare = function() end           -- an old ClassicUA: it never sets ClassicUA_API
    end
    fire(ev, a1, ...)
    if ev == "ADDON_LOADED" and a1 == "UADD" then CUAT.Pre() end
end
'''

# name: (file, its fix, the fix cut, the step that must fail)
CUTS = {
    "api path removed": ("UADD/cua_api.lua", "    if dead or not fn then return false end\n",
                         "    if true then return false end\n",
                         "cuaapi: both: before the probe is ready, zones and names by id"),
    "probe forced": ("UADD/uall_cua.lua", "local function Word(kind, en, id)\n    local a = Api()\n",
                     "local function Word(kind, en, id)\n    local a = nil\n",
                     "cuaapi: both: before the probe is ready, zones and names by id"),
    "no wait": ("UADD/cua_api.lua",
                "    return not dead and not LoggedIn() and Loaded() and OptionsOk() and Api() == nil\n",
                "    return false\n", "cuaapi: both: before login, dev_mode on"),
    "cached": ("UADD/cua_api.lua", "    local ok, ua = pcall(Call, kind, f, en, id)\n",
               "    cua.kept = cua.kept or {}\n    local key = kind .. tostring(id) .. tostring(en)\n"
               "    local ok, ua = true, cua.kept[key]\n"
               "    if ua == nil then ok, ua = pcall(Call, kind, f, en, id) if ok then cua.kept[key] = ua end end\n",
               "cuaapi: both: translate_zone off"),
    "expected": ("UADD/cua_api.lua",
                 "    return type(db) == \"table\" and db.cuaApi ~= nil and db.cuaApi == Version()\n",
                 "    return false\n", "cuaapi: zone option off, second session: before login"),
    "option": ("UADD/cua_api.lua",
               '    if OPT[kind] and type(o) == "table" and not A.Yes(o[OPT[kind]]) then return true, nil end\n', "",
               "cuaapi: both: translate_item off: an item the probe knows by English"),
    "rank": ("UADD/cua_api.lua",
             '    if en then\n        if en:find("(", 1, true) and not ua:find("(", 1, true) then return false end\n'
             '        for d in en:gmatch("%d+") do\n            if not ua:find(d, 1, true) then return false end\n'
             '        end\n    end\n', "", "cuaapi: both: a spell '(Rank N)' by id"),
    "suffix": ("UADD/cua_api.lua", '    if kind == "item" and en and en:find(" of ", 1, true) then\n',
               "    if false then\n", "cuaapi: both: an item ' of ...' by id"),
    "town": ("UADD/uall_cua.lua", 'if kind == "zone" then ua, wait = U.TownZone(en, Word, uallf) end', "",
             "cuaapi: both: '<town>, <zone>'"),
}


def game(cua=True, uallf=True, hide=False, saved=None, pump=0.0, setup=None):
    """setup: Lua run at UADD's ADDON_LOADED, before the "before login" reads (CUAT.setup)."""
    d = session.addons_dir()
    ads = ([Addon("ClassicUA", os.path.join(d, "ClassicUA"), "Camelot")] if cua else []) + \
          ([Addon("UALLF", os.path.join(d, "UALLF"), session.FLAVOR)] if uallf else []) + \
          [Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)]
    c = Client(ads, saved, "enUS")
    c.lua.execute(LOGIN)
    if setup:
        c.lua.execute(setup)
    c.lua.globals().CUAT.hide = hide
    c.start()
    if cua:
        F.run_as(c, "ClassicUA", F.HOOK, False)
    F.run_as(c, "Spy", F.SPY)
    zs = c.lua.globals().ZoneTextString
    zs.SetText(zs, lua_str("Spy Zone"))
    c.lua.execute("SPY.n = 0")
    if pump:
        F.wait(c, pump)
    return c


def play(check, facts, only_both=False):
    ref = game(cua=False, pump=2)                             # UALLF alone: its words, the wanted fallback
    answers = {k: S.ask(ref, *k)[0] for k in S.REF}
    facts["uallf"] = {f"{r} {en}": v for (r, en), v in answers.items()}
    if not only_both:
        S.no_cua(ref, answers, check, "UALLF only")
    del ref
    c = game()
    first = S.both(c, answers, check, facts)
    S.suffix_and_links(c, check)
    saved = c.dump_saved()
    del c
    c = game(saved=saved)
    S.second(c, first, check)
    del c
    for again in (True, False):         # ClassicUA's zone option off (the probe off): last session's API expected
        c = game(saved=saved if again else None, setup=S.ZONE_OFF)
        S.expected(c, again, check)
        del c
    gc.collect()
    if only_both:
        return
    c = game(uallf=False, pump=2)
    S.cua_only(c, check)
    del c
    c = game(cua=False, uallf=False)
    S.no_cua(c, None, check, "neither")
    del c
    c = game(hide=True, saved=saved)
    S.old_cua(c, answers, check)
    del c
    gc.collect()


Check = collections.namedtuple("Check", "name ok detail")


def run_checks():
    """Every check of this file. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check("cuaapi: " + name, bool(ok), str(detail)))
    gone = F.missing()
    if gone:
        facts["skipped"] = "not installed: " + ", ".join(gone)
        return checks, facts
    play(check, facts)
    return checks, facts


def _reader(name, text):
    plain = loader.read_text

    def read(path):
        if path.replace("\\", "/").endswith("/" + name):
            return text.encode("utf-8").decode("latin-1")
        return plain(path)
    return plain, read


def prove():
    bad = 0
    for name, (f, old, new, want) in CUTS.items():
        with open(os.path.join(session.REPO, f), encoding="utf-8") as fh:
            src = fh.read()
        if src.count(old) != 1:
            print(f"PROOF BAD {name}: its fix is in {f} {src.count(old)} times, not once")
            bad += 1
            continue
        got = []
        plain, loader.read_text = _reader(f, src.replace(old, new))
        try:
            play(lambda n, ok, d="": got.append("cuaapi: " + n) if not ok else None, {}, only_both=True)
        except Exception as e:  # noqa: BLE001
            got.append(f"the flow stopped: {e!r}"[:200])
        finally:
            loader.read_text = plain
        hit = [g for g in got if g.startswith(want)]
        print(("proof ok  " if hit else "PROOF BAD ") + name + ": " + "; ".join(hit or got)[:300])
        bad += not hit
    print(f"{len(CUTS) - bad}/{len(CUTS)} cuts break their step")
    return bad


if __name__ == "__main__":       # alone: python3 tools/harness/flow_cua_api.py [--prove]
    if "--prove" in sys.argv:
        if F.missing():
            print("skipped: not installed: " + ", ".join(F.missing()))
            sys.exit(0)
        sys.exit(1 if prove() else 0)
    cs, fs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    for k, v in fs.items():
        print(f"{k}: {v}")
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
