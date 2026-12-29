"""Step 10 of tools/harness/flow_rarescanner.py (run from flow_rarescanner_qtip.run): a rare's name line in a map
pin tooltip, on the installed RareScanner's own LibQTip-1.0RS (read only). RareScanner draws the name alone, in one
colour, in a cell; the owner's shot (2026-11-28) had every line Ukrainian but that name. UADD_RareScanner/Names.lua
asks UADD.UALL.Npc (stubbed here on UADD.UALL, lesson 20) and swaps the whole line.

  10 A fresh cell (more cells than ever in use before): the name is ours in the same call, before LibQTip
     measures it; next frame in our font with its record. A name no source has stays English as it is;
     RareScanner's own word for a nameless chest is never asked. Hold key: the English line; key up: ours.
     Off: the English line, not in our font; on: ours. A route that says "not now": English, ours on the next
     hover. A cell's own SetText (under our hook) draws our line, then throws: no Cyrillic in a Latin font, read
     at once. Our part throws: the line stays English, no error reaches the game.

`prove(run_checks)`: mutants `swap` (Decide never asks Names.lua), `cell` (no hook on the library's
InitializeCell), `own` (RareScanner's own words asked too), `back` (Sync never puts the English line back),
`guard` (no pcall around our part) and `drawn` (N.Swap's error branch never reads what shows) each want their step
to fail.
"""
import os

import flow_rarescanner_title     # step 12: the same name in the alert window's title
import session
from loader import txt

LUA = r"""
local H, M = HARNESS, HARNESS.rs
local function QT() return LibStub("LibQTip-1.0RS") end
local UK = { ["Greater Firebird"] = "Великий вогнекрил" }
M.npcWas, M.npcMode, M.npcAsked = UADD.UALL.Npc, "ok", {}
UADD.UALL.Npc = function(s)
    M.npcAsked[#M.npcAsked + 1] = s
    if M.npcMode == "throw" then error("flow: the route throws") end
    if M.npcMode == "wait" then return nil, true end
    if s == M.english("CONTAINER") then return "Скарб" end     -- a source might know it: never asked
    return UK[s]
end
function M.nameLine(name) return "|cff3399FF" .. name .. "|r" end
function M.ukLine(name) return M.nameLine(UK[name]) end
-- A pin whose last line (a fresh cell: n lines, more than ever in use) is a rare's name. True: no error.
function M.namePin(key, name, n)
    local n0 = #H.errors
    M.npcAsked = {}
    local ok = H.call("map pin with a rare's name", function()
        local tip = QT():Acquire(key, 2, "LEFT", "LEFT")
        tip:SetScript("OnLeave", function() end)
        for _ = 2, n do tip:SetCell(tip:AddLine(), 1, M.L("EXPLORER_SCAN_NOT_DONE"), nil, "LEFT", 2) end
        tip:SetCell(tip:AddLine(), 1, M.nameLine(name), nil, "LEFT", 2)
        tip:Show()
        M.qtip = tip
    end)
    return ok and #H.errors == n0
end
-- The same pin, its fresh cells' own SetText (the one under our hook) drawing our line, then throwing (lesson
-- 26), so our nested hook never runs. True: no error; and how many times it threw.
function M.drawThrowPin(key, name, n)
    local W = H.Widget
    local plain = W.SetText
    M.drawThrown = 0
    W.SetText = function(self, t)
        plain(self, t)
        if M.drawThrow and t == M.ukLine(name) then
            M.drawThrown = M.drawThrown + 1
            error("flow: drawn, then threw")
        end
    end
    M.drawThrow = true
    local ok = M.namePin(key, name, n)
    M.drawThrow = false
    W.SetText = plain
    return ok, M.drawThrown
end
function M.asked(s) for _, a in ipairs(M.npcAsked) do if a == s then return true end end return false end
function M.npcBack() UADD.UALL.Npc = M.npcWas end
"""

NAME, UNKNOWN = "Greater Firebird", "Wobbly Gizmo"
N = 14                     # more cells than flow_rarescanner_qtip ever had in use: the last ones are fresh
NAMES, FONTS = "UADD_RareScanner/Names.lua", "UADD_RareScanner/Fonts.lua"
NOCELL = (NAMES, "    hooksecurefunc(proto, \"InitializeCell\", function(cell) U.SafeCall(Cell, cell) end)",
          "    local _ = Cell")       # also in flow_rarescanner_qtip's look and timer mutants: cells made later
CUT = {"swap": [(FONTS, "    if t and ns.Names.Swap(fs, t) then return end", "    if false then return end")],
       "cell": [NOCELL],
       "own": [(NAMES, "        if name == ns.English(key) or", "        if false and")],
       "back": [(FONTS, "    U.SafeCall(ns.Names.Back)", "    local _ = ns.Names.Back")],
       "guard": [(NAMES, "    local ok, done = pcall(Swap, fs, t)", "    local ok, done = true, Swap(fs, t)")],
       "drawn": [(NAMES, "    if not (rec and now == rec[2]) then return false end", "    do return false end")]}
STEPS = {"swap": "rs: 10 name: next frame, ours in our font with its record",
         "cell": "rs: 10 name: a fresh cell, the rare's name ours in the same call",
         "own": "rs: 10 name: unknown name English as it is; RareScanner's own chest word never asked",
         "back": "rs: 10 name: hold key down, the English line; up, ours",
         "guard": "rs: 10 name: our part throws, the line English, no error reaches the game",
         "drawn": "rs: 10 name: a SetText under ours draws our line, then throws: no Cyrillic in a Latin font"}
DRAWN = 20                 # fresh cells again: their SetText is the one the flow made throw


def _cell(M, i):
    t = tuple(M.pinText(i))
    return txt(t[0]), bool(t[1]), bool(t[2])


def run(check, c, M):
    c.lua.execute(LUA.encode("utf-8").decode("latin-1"))     # the runtime takes bytes as latin-1
    en, uk = txt(M.nameLine(NAME)), txt(M.ukLine(NAME))
    ok = M.namePin("RsFlowName1", NAME, N)
    now = _cell(M, N)[0]
    check(STEPS["cell"][4:], ok and now == uk, (ok, now))
    M.wait(0.05)
    got = _cell(M, N)
    check(STEPS["swap"][4:], got == (uk, True, True), got)
    M.key(True)
    held = _cell(M, N)[0]
    M.key(False)
    up = _cell(M, N)[0]
    check(STEPS["back"][4:], held == en and up == uk, (held, up))
    M.uadd("rarescanner off")
    off = _cell(M, N)
    M.uadd("rarescanner on")
    again = _cell(M, N)[0]
    check("10 name: off, the English line in its own font; on, ours", off[0] == en and not off[1] and again == uk,
          (off, again))
    M.pinRelease()
    unknown = txt(M.nameLine(UNKNOWN))
    M.namePin("RsFlowName2", UNKNOWN, 2)
    M.wait(0.05)
    a = _cell(M, 2)[0]
    M.pinRelease()
    chest = txt(M.nameLine(txt(M.english("CONTAINER"))))
    M.namePin("RsFlowName3", txt(M.english("CONTAINER")), 2)
    M.wait(0.05)
    b, asked = _cell(M, 2)[0], bool(M.asked(M.english("CONTAINER")))
    check(STEPS["own"][4:], a == unknown and b == chest and not asked, (a, b, asked))
    M.pinRelease()
    M.npcMode = "wait"
    M.namePin("RsFlowName4", NAME, 2)
    waited = _cell(M, 2)[0]
    M.pinRelease()
    M.npcMode = "ok"
    M.namePin("RsFlowName5", NAME, 2)
    check("10 name: the route says not now: English; the next hover ours", waited == en and _cell(M, 2)[0] == uk,
          (waited, _cell(M, 2)[0]))
    M.pinRelease()
    ok, thrown = M.drawThrowPin("RsFlowName7", NAME, DRAWN)
    got = _cell(M, DRAWN)                                     # at once: no next-frame look has healed it
    check(STEPS["drawn"][4:], ok and int(thrown) > 0 and (got[0] == en or (got[0] == uk and got[1])),
          (ok, thrown, got))
    M.pinRelease()
    M.npcMode = "throw"
    ok = M.namePin("RsFlowName6", NAME, 2)
    thrown = _cell(M, 2)[0]
    M.npcMode = "ok"
    check(STEPS["guard"][4:], ok and thrown == en, (ok, thrown))
    M.pinRelease()
    M.npcBack()
    flow_rarescanner_title.run(check, c, M)


def prove(run_checks):
    """Each mutant cuts one fix in memory (loader.read_text serves the cut copy; the file is never changed) and
    wants its step to fail. True when every one does."""
    import loader
    plain, good = loader.read_text, True
    title = flow_rarescanner_title
    todo = [(n, x, STEPS[n]) for n, x in CUT.items()] + [("title " + n, x, title.STEPS[n]) for n, x in title.CUT.items()]
    for name, cuts, step in todo:
        texts = {}
        for rel, old, new in cuts:
            if rel not in texts:
                with open(os.path.join(session.REPO, *rel.split("/")), encoding="utf-8") as f:
                    texts[rel] = f.read()
            assert texts[rel].count(old) == 1, (name, old, texts[rel].count(old))
            texts[rel] = texts[rel].replace(old, new)
        cut = {"/" + rel: t.encode("utf-8").decode("latin-1") for rel, t in texts.items()}

        def read(p, cut=cut):
            q = p.replace("\\", "/")
            return next((t for tail, t in cut.items() if q.endswith(tail)), None) or plain(p)
        loader.read_text = read
        try:
            cs, _ = run_checks()
        finally:
            loader.read_text = plain
        failed = [x for x in cs if x.name == step and not x.ok]
        detail = failed[0].detail[:200] if failed else ""
        print(("proof ok  " if failed else "PROOF BAD ") + f"rs name {name}: " + detail)
        good = good and bool(failed)
    return good
