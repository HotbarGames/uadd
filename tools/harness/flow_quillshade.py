"""UADD_OneForAll beside Quillshade, another Ukrainian addon that translates OneForAll (lesson 28; UADD_OneForAll/Family.lua),
on stand-ins for both (tools/harness/quillshade, tools/harness/ofa).

1 its OneForAll part on (no saved choice): the module changes nothing: Quillshade's texts stay in the windows, the chat
and the tooltips through its own redraws, our hold key, our off and on and its own UA / EN switch; no label is written
again and again; the status says why.  2 that part off, 3 an older version without it, 4 one
that names no optional dependencies at all: the module works as ever.
--prove: with Family.lua's answer or its use cut, step 1 fails; with its switch or version unread, 2 or 3 fails.
Its Questie part needs no step here: it sets Questie's own language override, UADD_Questie's "conflict" (flow_qtag.py).
"""
import os
import sys

import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402
import flow_ofa as FO  # noqa: E402

QUILL = Addon("Quillshade", os.path.join(FO.HERE, "quillshade", "Quillshade"), session.FLAVOR)
DEPS = 'C_AddOns.GetAddOnOptionalDependencies = function(n) if n == "Quillshade" then return %s end end'

RUN = r"""
local H = HARNESS
local M, Res, Uadd = H.ofa, H.ofa.h.Res, H.ofa.h.Uadd
H.quill = {}
local function Texts(S)
    return (S.title:GetText() or "") .. "|" .. (S.tab.fs:GetText() or "") .. "|" .. (S.button:GetText() or "")
end
local function Theirs(S, words)
    return (words[S.T.title] .. "|" .. words[S.T.tab] .. "|" .. words[S.T.button])
end
function H.quill.on()
    local out = {}
    local Q, S, ns = QuillshadeStandIn, OneForAllStandIn, H.ns.UADD_OneForAll
    M.inject()
    ns.Screen.Sync() M.wait(1)
    local want, T = Theirs(S, Q.WORDS), S.T
    Res(out, "its texts stay in the window", Q.installed == true and Texts(S) == want, Texts(S))
    Res(out, "the module is not on", ns.On() == false, "")
    Res(out, "the status names it", ns.Status():find("Quillshade", 1, true) ~= nil, ns.Status())
    local told = 0
    for _, line in ipairs(H.chat) do if tostring(line):find("Quillshade", 1, true) then told = told + 1 end end
    Res(out, "said once at login", told == 1, told)
    local calls = Q.calls
    M.wait(10)
    Res(out, "no label is written again while nothing changes", Q.calls == calls, Q.calls - calls)
    S.Redraw() M.wait(1)
    Res(out, "a redraw: each label once by the addon, once by it", Texts(S) == want and Q.calls - calls <= 6, Q.calls - calls)
    M.key(true)
    Res(out, "our hold key: its texts stay", Texts(S) == want, Texts(S))
    M.key(false)
    Res(out, "released: its texts stay", Texts(S) == want, Texts(S))
    Q.Switch(false) M.wait(1)
    Res(out, "its own switch to English: English, none of ours", Texts(S) == T.title .. "|" .. T.tab .. "|" .. T.button, Texts(S))
    Q.Switch(true) M.wait(1)
    Res(out, "its switch back: its texts", Texts(S) == want, Texts(S))
    local n = #H.chat
    Uadd("on")
    Res(out, "our \"on\" while on says why nothing is ours", tostring(H.chat[#H.chat]):find("Quillshade", 1, true) ~= nil and #H.chat > n,
        tostring(H.chat[#H.chat]))
    Uadd("off") M.wait(0.5)
    local off = Texts(S)
    Uadd("on") M.wait(1)
    Res(out, "our off and on change nothing", off == want and Texts(S) == want and ns.On() == false, Texts(S))
    Res(out, "a chat line is its", tostring(M.say(T.say)):find(Q.WORDS[T.say], 1, true) ~= nil, "")
    S.Tip()
    Res(out, "a tooltip line is its", GameTooltipTextLeft1:GetText() == Q.WORDS[T.tip], GameTooltipTextLeft1:GetText())
    GameTooltip:Hide()
    return out
end
function H.quill.off()
    local out = {}
    local ns = H.ns.UADD_OneForAll
    Res(out, "the module is on", ns.On() == true, ns.Status())
    for _, r in ipairs(M.R[1]()) do out[#out + 1] = r end
    for _, r in ipairs(M.R[2]()) do out[#out + 1] = r end
    return out
end
"""


def game(saved=None, deps='"Questie", "OneForAll"', cut=None):
    c = Client([FO.STAND_IN, QUILL, FO._addon("UADD"), FO._addon(FO.MODULE)], {"Quillshade": saved} if saved else None, "enUS")
    c.lua.execute(FO.CUT_LUA)
    box = c.H.ofacut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut)
    c.lua.execute(DEPS % deps + ("" if "OneForAll" in deps else " QuillshadeOld = true"))
    c.lua.execute(read_text(os.path.join(FO.HERE, "flow_ofa.lua")))
    c.lua.execute(RUN)
    c.start()
    c.H.pump(20)
    return c, box


CASES = {
    "1 its part on": (None, '"Questie", "OneForAll"', "on"),
    "2 its part off": ("QuillshadeDB = { mod_ofa = false }", '"Questie", "OneForAll"', "off"),
    "3 an older version": (None, '"UALLF", "Questie"', "off"),
    "4 one with no optional dependencies": (None, "nil", "off"),
}
# name: (file, old text, new text, the case that must fail)
MUTANTS = {
    "family": ("Family.lua", "return HasPart() and NAME or nil", "return nil", "1 its part on"),
    "use": ("Module.lua", "other = ns.Family.Other()", "other = nil", "1 its part on"),
    "switch": ("Family.lua", 'rawget(db, SWITCH) == false', "false", "2 its part off"),
    "version": ("Family.lua", "return HasPart() and NAME", "return NAME", "3 an older version"),
    "nodeps": ("Family.lua", "if not got[1] then return true end", "if not got[1] or #got < 2 then return true end",
               "4 one with no optional dependencies"),
    "onagain": ("Module.lua", 'return Say(other and Status() or ', 'return Say(', "1 its part on"),
}


def case(name, cut=None):
    """[(step name, ok, detail)], was the cut applied."""
    saved, deps, part = CASES[name]
    c, box = game(saved, deps, cut)
    try:
        # latin-1 in, so our letters come out as UTF-8 bytes: txt() reads them
        rows = [(txt(r[1]), bool(r[2]), txt(str(r[3])) if r[3] is not None else "") for r in c.H.quill[part]().values()]
    except Exception as e:  # noqa: BLE001
        rows = [("the step ran", False, str(e)[:300])]
    return rows, bool(box.wasCut)


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("quillshade: " + name, bool(ok), str(detail)))
    if not FO.module_there():
        checks.append(Check("quillshade: module", True, "SKIP: UADD_OneForAll folder missing"))
        return checks, {"module": False}
    for name in CASES:
        for step, ok, detail in case(name)[0]:
            check(f"{name}: {step}", ok, detail)
    if prove:
        for m, (f, old, new, name) in MUTANTS.items():
            n = read_text(os.path.join(session.REPO, FO.MODULE, f)).count(old)
            rows, was = case(name, (f, old, new)) if n == 1 else ([], False)
            bad = [r[0] for r in rows if not r[1]]
            check(f"mutant {m}: {f} fix cut, case {name[0]} fails", n == 1 and was and bad, f"found {n}, cut={was}: {bad[:3]}")
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_quillshade.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        print(("PASS  " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:300]}]" if x.detail and not x.ok else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
