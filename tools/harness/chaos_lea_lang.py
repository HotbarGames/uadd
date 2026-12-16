"""The chaos shake of «Українська» in the Language drop-down of Leatrix Plus, Maps and Sounds (docs/LESSONS2.md lesson
21; Lang.lua and LangRow.lua in each module, lesson 101), on the drop-down stand-in of flow_lea_lang.py.

`shake()`: for each addon whose module has the picker, 200 random acts (seed from CHAOS_SEED): the button clicked
(list opened or closed), ours picked, its row 5 or its English row picked, the mouse wheel either way, the module off
and on, combat in and out, and our redraw throwing. After each act: its text is whole English or whole ours, never a
mix; its saved language is a number 1..12; another language chosen means no Cyrillic and the module off; out of
combat, the module on means ours shown. Then off and on 100 times: our row once in the list, never twice. No Lua
error of UADD's may reach the game. chaos_mods3._lp runs it first; a problem raises, so chaos.py shows it as FAIL.
"""
import chaos_cases as K
import flow_lea_lang as F
from chaos_steps import SEED
from loader import txt

ACTS = ["press", "ours", "ours", "row5", "row2", "wheel-", "wheel+", "off", "on", "combat", "peace", "throw", "unthrow"]
LUA = r"""
local M = HARNESS.lea
local real
function M.throw(on)
    local P = HARNESS.ns[M.module()].Pick
    if on and not real then real = P.Redraw P.Redraw = function() error("chaos: Pick.Redraw throws") end
    elseif not on and real then P.Redraw, real = real, nil end
end
"""


def _ours(M, partway):
    """Ours picked. In an install that failed part-way our row may be missing (that hook refused): then nothing to pick."""
    M.open()
    if not partway or M.entry():
        M.pickOurs()


def _one(kind, seed):
    bad = []
    c, M = F.maker(kind)()
    C = c.lua.globals().CHAOS
    # chaos_more.install_partway builds _lp again with a hook of ours refused (CHAOS.hookFail, in this game too): our
    # row or our redraw may then be missing, which leaves its English (lessons 19, 37). Its own rows must still pick,
    # its text stay whole and no error of ours reach the game; "on means ours shown" and "our row once" are not owed.
    partway = bool(C and C.hookFail)
    c.lua.execute("HARNESS.lea.module = function() return %r end" % F.KINDS[kind][0])
    c.lua.execute(LUA)
    M.inject()
    rnd = K.seeded(seed, "lea lang " + kind)
    fight = False
    for i in range(200):
        a = rnd.choice(ACTS)
        if a == "press":
            M.press()
        elif a == "ours":
            _ours(M, partway)
        elif a.startswith("row"):
            M.pickRow(int(a[3:]))
        elif a.startswith("wheel"):
            M.wheel(-1 if a.endswith("-") else 1)
        elif a in ("off", "on"):
            M.uadd(a)
        elif a in ("combat", "peace") and fight != (a == "combat"):
            fight = a == "combat"
            M.combat(fight)
        elif a in ("throw", "unthrow"):
            M.throw(a == "throw")
        c.H.pump(1)
        M.inject()
        title, other = txt(M.title()), txt(M.choice()) == "other"
        ws = [int(x) for x in txt(M.writes()).split(",") if x]
        if not (M.titleUk() or M.titleEn()):
            bad.append(f"{kind} {i} {a}: a mix {title!r}")
        elif ws and not all(1 <= w <= 12 for w in ws):
            bad.append(f"{kind} {i} {a}: it saved {ws}")
        elif other and (M.on() or M.cyr() > 0):
            bad.append(f"{kind} {i} {a}: another language chosen, on {M.on()}, Cyrillic {M.cyr()}")
        elif not fight and not partway and M.on() and not M.titleUk():
            bad.append(f"{kind} {i} {a}: on, shown {title!r}")
        if len(bad) >= 3:
            break
    M.throw(False)
    if fight:
        M.combat(False)
    M.uadd("on")
    if partway:                                 # its own row still picks: its code saves that row's number
        got = []
        for row in (5, 2):
            M.pickRow(row)
            got.append((int(M.value()), txt(M.writes()).split(",")[-1]))
        if got[0][0] == got[1][0] or any(str(v) != w for v, w in got):
            bad.append(f"{kind} install part-way: its rows 5 and 2 picked: (value, last saved) {got}")
    _ours(M, partway)
    for n in range(100):
        M.uadd("off")
        M.uadd("on")
        M.press()
        M.press()
        if M.extra() != (1 if not partway or M.entry() else 0):
            bad.append(f"{kind} off/on {n}: {M.extra()} rows of ours")
            break
    errs = [f"{w}: {m[:120]}" for w, m, tb in c.errors() if "UADD" in (w + m + tb)]
    return bad[:3] + [f"{kind}: Lua error reached the game: {e}" for e in errs[:2]]


def shake(seed=SEED):
    """[problem] of the language drop-down under random acts, in each addon that has the picker (empty: all fine)."""
    bad = []
    for kind in F.KINDS:
        if F.ready(kind):
            bad += _one(kind, seed)
    return bad
