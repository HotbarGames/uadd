"""Chaos for ClassicUA's public API as UADD's first way to a game name (UADD/cua_api.lua, lesson 103), on the
stand-in API (cua_api_stub.lua: made-up names) with ClassicUA marked loaded and no UALL Forever. Seeded.

  versions    the API missing, a function missing, version 0, "1", 2 (with the functions: used), a secret version
  odd         every function answers a number, a table, "", Latin text, "{1} ...", a "#", a colour code, 500 bytes,
              a secret value, two values
  throw       every call throws: after 5 the API is off (no more calls), no UADD error report beyond one, no game error
  late        the API set only after login: used from then on
  x100        ClassicUA_API replaced (any version) or removed, ClassicUA's options off/on, ClassicUA off/on, odd
              answers and combat, 100 rounds, every name asked each round

Each name ends whole: nil (the English stays) or a whole Ukrainian name (Cyrillic, no Latin letter, none of
{ # | }, at most 200 bytes); with a plain API, exactly its word. Never an error out of a route.
chaos_more.py runs it as the case "ClassicUA API"; alone: python3 tools/harness/chaos_cua_api.py [seed]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import session  # noqa: E402
from loader import Addon, Client, read_text, txt  # noqa: E402

LUA = r'''
local U, S = UADD.UALL, CUA_STUB
CH = {}
-- (route, English, id, kind, key): made-up names (cua_api_stub.lua's words)
local ASK = { { "Zone", "Wobbly Gizmo Vale", nil, "zone", "Wobbly Gizmo Vale" }, { "Npc", "Gizmo Grump", 101, "npc", 101 },
    { "Item", "Wobbly Gadget", 201, "item", 201 }, { "Item", "Creaky Lever (Rank 2)", 202, "item", 202 },
    { "Spell", "Rusty Spark", 301, "spell", 301 }, { "Quest", "Gadget Hunt", 401, "quest", 401 },
    { "Item", "Unknown Thing", 999, "item", 999 }, { "Zone", "Nowhere Qq", nil, "zone", "Nowhere Qq" } }
local function Whole(v)
    if v == nil then return true end
    if type(v) ~= "string" or issecretvalue and issecretvalue(v) then return false end
    return #v > 0 and #v <= 200 and v:find("[\208\209]") ~= nil and not v:find("[%a{#|]")
end
-- Every name asked once: returns how many were not whole, how many got exactly the stub's word, and the first bad.
function CH.Round(exact)
    local bad, ours, first = 0, 0, nil
    for _, a in ipairs(ASK) do
        local ok, ua
        if a[1] == "Quest" then ok, ua = pcall(U.Quest, a[3], a[2]) else ok, ua = pcall(U[a[1]], a[2], a[3]) end
        local want = S.WORDS[a[4]][a[5]]
        local good = ok and Whole(ua) and (not exact or ua == nil or ua == want)
        if exact == "must" then good = good and ua == want end
        if not good then bad = bad + 1 first = first or (a[1] .. " " .. a[2] .. " -> " .. tostring(ua)) end
        if ok and ua ~= nil and ua == want then ours = ours + 1 end
    end
    return bad, ours, first
end
function CH.Api(v, drop)
    local t = S.Make(v)
    if drop then t[drop] = nil end
    ClassicUA_API = t
end
function CH.Secret() return HARNESS.SecretValue() end
'''


def game(api=True):
    """UADD with ClassicUA marked loaded (its options a table) and the stub API; no UALL Forever, no probe hook."""
    c = Client([Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    L = c.lua
    c.H.addons["ClassicUA"] = L.table_from({"meta": L.table_from({"Version": "7.2"}), "loaded": True})
    L.execute("ClassicUA_Options = { translate_zone = true, translate_npc = true, translate_item = true, "
              "translate_spell = true, translate_quest = true }")       # ClassicUA's defaults (scripts/options.lua)
    L.execute(read_text(os.path.join(HERE, "cua_api_stub.lua")))
    c.start()
    L.execute(LUA)
    if api:
        L.globals().CH.Api(1)
    c.H.pump(2)
    return c


def _state(c):
    dead, errors, calls = c.lua.globals().UADD.UALL.cua.api.State()
    return bool(dead), int(errors), int(calls)


def shake(check, seed):
    import random
    rnd = random.Random(seed)
    c = game()
    L, CH, S = c.lua, c.lua.globals().CH, c.lua.globals().CUA_STUB
    out = {}

    def rnd_(name, exact=True, must_ours=None):
        bad, ours, first = CH.Round(exact)
        out[name] = (int(bad), int(ours), txt(first) if first else "")
        return int(bad) == 0 and (must_ours is None or (int(ours) > 0) == must_ours)
    ok = rnd_("plain", "must")
    for name, v, drop, used in (("missing", None, "all", False), ("no GetItemName", 1, "GetItemName", True),
                                ("version 0", 0, None, False), ('version "1"', "1", None, False),
                                ("version 2", 2, None, True), ("a secret version", "secret", None, False)):
        if drop == "all":
            L.execute("ClassicUA_API = nil")
        else:
            CH.Api(CH.Secret() if v == "secret" else v, drop)
        ok = rnd_(name, True, used) and ok
    CH.Api(1)
    for odd in ("number", "table", "empty", "latin", "template", "hash", "pipe", "long", "secret", "two"):
        S.odd = odd
        ok = rnd_("odd " + odd, False) and ok
    S.odd = None
    check("chaos: ClassicUA API: missing, a function missing, versions 0 / \"1\" / 2 / secret, odd answers: each name"
          " whole (nil or whole Ukrainian; the stub's word where plain), used only when it should be",
          ok and _state(c)[0] is False and not c.errors(), f"{out} {_state(c)} {c.errors()[:1]}")

    c = game()
    L, CH, S = c.lua, c.lua.globals().CH, c.lua.globals().CUA_STUB
    reported = int(L.globals().UADD.ReportedCount())
    S.odd = "throw"
    bads = [int(CH.Round(False)[0]) for _ in range(3)]
    dead, errors, _ = _state(c)
    more = int(L.globals().UADD.ReportedCount()) - reported
    check("chaos: ClassicUA API: every call throws: off after 5, never asked again, no UADD report beyond one, "
          "no game error, each name whole", dead and errors == 5 and int(S.throws) == 5 and more <= 1
          and bads == [0, 0, 0] and not c.errors(),
          f"dead {dead} errors {errors} throws {int(S.throws)} reports +{more} bad {bads} {c.errors()[:1]}")

    c = game(api=False)
    CH, S = c.lua.globals().CH, c.lua.globals().CUA_STUB
    before = CH.Round("must")[1]
    CH.Api(1)
    bad, ours, first = CH.Round("must")
    check("chaos: ClassicUA API set late, after login: no word before, its words from then on",
          int(before) == 0 and int(bad) == 0 and not c.errors(), f"before {int(before)} after bad {int(bad)} {first}")

    c = game()
    L, CH, S, H = c.lua, c.lua.globals().CH, c.lua.globals().CUA_STUB, c.H
    G = L.globals()
    odds = [None] * 6 + ["number", "latin", "template", "long", "secret", "two", "empty"]
    bad_rounds, ours_n, firsts = 0, 0, []
    for _ in range(100):
        r = rnd.randrange(8)
        if r == 0:
            L.execute("ClassicUA_API = nil")
        elif r == 1:
            v = rnd.choice([1, 1, 2, 0, "1", "secret"])
            CH.Api(CH.Secret() if v == "secret" else v, rnd.choice([None, None, "GetZoneName", "GetNpcName"]))
        elif r == 2:
            G.ClassicUA_Options.disable_all_translation = rnd.choice([True, None])
        elif r == 3:
            G.ClassicUA_Options[rnd.choice(["translate_zone", "translate_item", "translate_npc"])] = \
                rnd.choice([False, True, None])
        elif r == 4:
            H.addons["ClassicUA"].loaded = rnd.choice([True, False])
        elif r == 5:
            S.odd = rnd.choice(odds)
        elif r == 6:
            H.combat = rnd.choice([True, False])
        else:
            H.pump(0.5)
        bad, ours, first = CH.Round(S.odd is None)
        bad_rounds += int(bad) > 0
        ours_n += int(ours)
        if first:
            firsts.append(txt(first))
    H.combat = False
    check("chaos: ClassicUA API replaced, removed, options and ClassicUA off/on, odd answers, combat, x100: each "
          "name whole, never an error", bad_rounds == 0 and ours_n > 0 and not c.errors(),
          f"bad rounds {bad_rounds}, its words {ours_n}, {firsts[:2]} {c.errors()[:1]}")


if __name__ == "__main__":
    got = []
    shake(lambda n, ok, d="": got.append((n, ok, d)), int(sys.argv[1]) if len(sys.argv) > 1 else 1)
    for n, ok, d in got:
        print(("ok    " if ok else "FAIL  ") + n + f"  [{d}]"[:600])
    sys.exit(0 if all(ok for _, ok, _ in got) else 1)
