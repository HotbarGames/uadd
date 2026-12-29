"""The chaos recipe of UADD_RareScanner (docs/LESSONS2.md lesson 21), with a shake of its wanted-rare wrap.

`_rs()` first shakes UADD_RareScanner/Wanted.lua's wrap of RARESCANNER_BUTTON.DisplayMessages in a game of its own,
then builds the module's chaos game as before (chaos_mods2._rs). A problem in the shake raises, so chaos.py shows it
as "chaos: UADD_RareScanner ran" FAIL with each problem and the seed.

The shake: 300 random acts (seed from CHAOS_SEED): calls with odd values (nil, numbers, a table, "", a 10 KB text,
colour codes, our title with a name, with another name, with two spaces, with a long name; a nil or numeric name),
/uadd rarescanner off and on, the hold key, our part throwing (to 5 errors: off for errors, then on), and another
addon that wraps the function after us and lets go. Each call goes to the wrapped function and to RareScanner's own:
the raid warning is RareScanner's own output, or, where the message is our title, a space and that name, its English
title and the name (whole English); while our wrap is on and not throwing, it must be the English. Then off/on 100
times: one wrap only (one warning per call), RareScanner's own function back on off. No Lua error of UADD's may reach
the game, and an alert after it all still works.
"""
import chaos_cases as K
import chaos_rarescanner_window      # its own settings window: the real one, shaken in a game of its own
from chaos_steps import SEED
from loader import lua_str, txt

LUA = r"""
local M = HARNESS.rs
local function S() return RareScannerStandIn end
local function NS() return HARNESS.ns.UADD_RareScanner end
local real
function M.cdm(id, name, msg, own)
    local s, odd = S(), M.codd
    if odd == "table" then msg = {} elseif odd == "nilname" then name = nil end
    local fn = own and s.ownDisplay or s.button.DisplayMessages
    local n0 = #s.warnings
    local ok = pcall(fn, s.button, id, name, msg, "x")
    local w = #s.warnings > n0 and s.warnings[#s.warnings] or nil
    if type(w) == "table" then w = "<table>" end           -- each call has its own table
    return ok, w ~= nil and tostring(w) or "<none>", #s.warnings - n0
end
function M.cthrow(on)
    local W = NS().Wanted
    if on and not real then real = W.English; W.English = function() error("chaos: Wanted throws") end
    elseif not on and real then W.English, real = real, nil end
end
function M.cforeign(on)
    local b = S().button
    if on and not M.under then
        M.under = b.DisplayMessages
        b.DisplayMessages = function(...) return M.under(...) end
    elseif not on and M.under then b.DisplayMessages, M.under = M.under, nil end
end
function M.cstate()
    local b = S().button
    return NS().Wanted.Wrapped() and true or false, b.DisplayMessages == S().ownDisplay, NS().On() and true or false
end
"""

NAME = "Quixwood Stalker"
ACTS = ["call"] * 6 + ["off", "on", "hold", "release", "throw", "unthrow", "foreign", "unforeign"]


def _messages(uk, en):
    """[(message, name, odd)]: odd values and real glued lines; uk/en: our and RareScanner's titles."""
    long = "Zorp " * 2000
    return [(None, NAME, ""), (0, NAME, ""), (42, 42, ""), (-1.5, NAME, ""), ("", NAME, ""), (long, NAME, ""),
            ("|cffff0000Wobbly|r gizmo", NAME, ""), (uk, NAME, ""), (uk + " " + NAME, NAME, ""),
            (uk + " " + "Other Name", NAME, ""), (uk + "  " + NAME, NAME, ""), (uk + " " + long, long, ""),
            (uk + " 42", 42, ""), (en + " " + NAME, NAME, ""), ("|cffff0000" + uk + " " + NAME + "|r", NAME, ""),
            (uk + " " + NAME, NAME, "nilname"), (uk + " " + NAME, NAME, "table"), ("%s %d %%", "%s", ""),
            (uk + " " + "Тіньовий Рись", "Тіньовий Рись", "")]


def shake(seed=SEED):
    """[problem] of the wanted wrap under random odd calls and states (empty: all fine)."""
    import flow_rarescanner as F
    c, M = F._game([F.TARGET])
    # Its odd messages (our title alone, with another name, a Cyrillic name) go to RareScanner's own function
    # too, which draws them as they are in a font with no Cyrillic: those boxes are the feed's, compared above
    # call by call, not a finding (lesson 45). The module's own chaos game (build) keeps the boxes check.
    c.H.boxQuiet = True
    c.lua.execute(LUA)
    rnd, bad = K.seeded(seed, "rs wanted"), []
    titles = [(txt(M.want(k)), txt(M.english(k))) for k in ("WANTED_POPUP_TITLE", "WANTED_POPUP_TITLE_UNWANTED")]
    feed = [m for uk, en in titles for m in _messages(uk, en)]
    held = throwing = False

    def lua(v):
        return lua_str(v) if isinstance(v, str) else v
    for i in range(300):
        a = rnd.choice(ACTS)
        if a == "call":
            msg, name, odd = rnd.choice(feed)
            M.codd = odd
            wrapped = M.cstate()[0]
            ok, got, n = M.cdm(900001, lua(name), lua(msg), False)
            ok0, own, n0 = M.cdm(900001, lua(name), lua(msg), True)
            got, own = txt(got), txt(own)
            uk_glued = next((en + " " + name for uk, en in titles if isinstance(msg, str) and isinstance(name, str)
                             and odd == "" and msg == uk + " " + name), None)
            alarm = None                # our part threw on a Cyrillic message: RareScanner's own alarm line
            if throwing and isinstance(msg, str) and odd != "table" and any(
                    "Ѐ" <= ch <= "ӿ" for ch in msg):
                alarm = txt(M.cdm(900001, lua(name), None, True)[1])
            if (ok, n) != (ok0, n0) or got not in (own, uk_glued, alarm):
                bad.append(f"{i} {str(msg)[:40]!r}/{odd}: {got[:60]!r}, its own {own[:60]!r}")
            elif uk_glued and wrapped and not throwing and got != uk_glued:
                bad.append(f"{i} {msg[:40]!r}: our title stayed ({got[:60]!r})")
        elif a in ("off", "on"):
            M.uadd("rarescanner " + a)
        elif a in ("hold", "release") and held != (a == "hold"):
            held = a == "hold"
            M.key(held)
        elif a in ("throw", "unthrow"):
            throwing = a == "throw"
            M.cthrow(throwing)
        elif a in ("foreign", "unforeign"):
            M.cforeign(a == "foreign")
        c.H.pump(1)                     # U.TurnOff goes off on the next frame
    M.cthrow(False)
    M.cforeign(False)
    if held:
        M.key(False)
    M.codd = ""
    M.uadd("rarescanner on")
    c.H.pump(2)
    for n in range(100):
        M.uadd("rarescanner off")
        st_off = tuple(M.cstate())
        M.uadd("rarescanner on")
        st_on = tuple(M.cstate())
        if st_off[:2] != (False, True) or (st_on[2] and st_on[:2] != (True, False)):
            bad.append(f"off/on {n}: off {st_off}, on {st_on}")
            break
    ok, got, cnt = M.cdm(900001, lua(NAME), lua(titles[0][0] + " " + NAME), False)
    want = titles[0][1] + " " + NAME if M.cstate()[0] else titles[0][0] + " " + NAME
    if (ok, txt(got), cnt) != (True, want, 1):
        bad.append(f"after 100 off/on: {(ok, txt(got)[:60], cnt)}, want {want[:60]!r} once")
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad[:4] + [f"Lua error reached the game: {e}" for e in errs[:2]]


def _rs():
    from chaos_mods2 import _rs as build
    import flow_rarescanner as F
    if not F.installed():
        return None
    bad = shake()
    if bad:
        raise AssertionError(f"wanted wrap shake ({len(bad)}): " + "; ".join(bad))
    bad = chaos_rarescanner_window.shake()
    if bad:
        raise AssertionError(f"settings window shake ({len(bad)}): " + "; ".join(bad))
    return build()
