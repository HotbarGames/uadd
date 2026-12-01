"""Step 9 of tools/harness/flow_rarescanner.py: RareScanner's map pin tooltips, on the installed RareScanner's own
LibQTip-1.0RS (run read only, as its other libraries: flow_rarescanner.REAL). Its tooltips refuse HookScript: the
library reports it to the error handler itself, so a pcall around it does not help (docs/LESSONS6.md lesson 49).

  9 A pin hovered (as RareScanner's ShowSimpleTooltip: Acquire, its own OnLeave script, a cell with its word, Show):
    no error from our post-hook on Acquire. On the next frame the cell's text is ours, in our font, with a record of
    its own font. The pin left (the tooltip hidden while our font is watched) and the tooltip released and hovered
    again under another key (the pooled frame reused): no error, ours in our font. Our part throws inside the
    post-hook: Acquire still gives RareScanner its tooltip, the pin is drawn, nothing reaches its call. Each case
    below has more lines than any before it, so new cells (never hooked) are in it: released and acquired again
    under another key in the same frame; filled now and shown a moment later; hovered again after our part threw.

`prove(run_checks)` (from `flow_rarescanner.py --prove`): mutants `addroot` (the old hook: AddRoot on the tooltip,
HookScript on it), `look` (no look on the next frame), `guard` (the post-hook's body not under U.SafeCall), `sleep`
(core BoxGuard hooks the hidden tooltip's OnShow by a plain pcall), `key` (the timer compares the key it saw),
`retry` (no try again while not shown) and `pending` (marked pending before C_Timer.After) each want their step
to fail.
"""
import os

import flow_rarescanner_explorer  # step 11: the Explorer's search hint and its rows' names
import flow_rarescanner_names     # step 10: a rare's name line in the same tooltips
import session
from loader import txt

LUA = r"""
local H, M = HARNESS, HARNESS.rs
local function NS() return H.ns.UADD_RareScanner end
local function QT() return LibStub("LibQTip-1.0RS") end
-- Backdrop calls LibQTip makes on its frames: no-ops here, as the harness's own SetBackdrop.
for _, n in ipairs({ "GetBackdrop", "SetBackdropColor", "SetBackdropBorderColor", "GetBackdropColor",
    "GetBackdropBorderColor" }) do
    if H.Widget[n] == nil then H.Widget[n] = function() end end
end
local function Fill(key, word, n, show)
    local tip = QT():Acquire(key, 2, "LEFT", "LEFT")
    tip:SetScript("OnLeave", function() end)
    for _ = 1, n do tip:SetCell(tip:AddLine(), 1, M.L(word), nil, "LEFT", 2) end
    if show then tip:Show() end
    return tip
end
-- A map pin hovered (n lines; how: "swap" released and acquired again under key in the same frame, "late" not
-- shown yet): true when the call ran through and no error was reported during it.
function M.pin(key, word, throw, n, how)
    local n0, after = #H.errors, C_Timer.After
    M.qtip, M.same = nil, nil
    if throw then C_Timer.After = function() error("flow: our timer throws") end end
    local ok = H.call("map pin hover", function()
        local old = how == "swap" and Fill(key .. "Old", word, 1, true)
        if old then QT():Release(old) end
        M.qtip = Fill(key, word, n or 1, how ~= "late")
        M.same = old == M.qtip
    end)
    C_Timer.After = after
    return ok and #H.errors == n0 and M.qtip ~= nil and M.qtip.key == key
end
-- The pin's cell on line i: its text, our font on it?, a record of its own font kept?
function M.pinText(i)
    if not M.qtip then return "", false, false end
    local fs = M.qtip.lines[i or 1].cells[1].fontString
    return fs:GetText() or "", UADD.IsCyrFont((fs:GetFont())) and true or false, NS().Fonts.Has(fs) and true or false
end
function M.pinLines() return M.qtip and #M.qtip.lines or 0 end
function M.pinShow() if M.qtip then M.qtip:Show() end end
function M.pinHide() if M.qtip then M.qtip:Hide() end end
function M.pinRelease() if M.qtip then QT():Release(M.qtip) end end
function M.errors() return #H.errors end
"""

FONTS = "UADD_RareScanner/Fonts.lua"
CUT = {"addroot": [(FONTS, "function(_, key) U.SafeCall(Acquired, qt, key) end",
                    "function(_, key) AddRoot(qt.activeTooltips[key]) end"),
                   (FONTS, "hookedRoot[f] = U.HookScript(f, \"OnShow\", OnRoot) or false",
                    "hookedRoot[f] = true f:HookScript(\"OnShow\", OnRoot)")],
       "look": [(FONTS, "    Look(tip) return true\n", "    return true\n")],
       "guard": [(FONTS, "U.SafeCall(Acquired, qt, key)", "Acquired(qt, key)")],
       "sleep": [("UADD/BoxGuard.lua", "U.HookScript(p, \"OnShow\", Shown)",
                  "pcall(p.HookScript, p, \"OnShow\", Shown)")],
       "key": [(FONTS, "    if pending[tip] then return end\n",
                "    if pending[tip] then return end\n    local seen = tips[tip]\n"),
               (FONTS, "local ok, r = U.SafeCall(TipNow, tip)",
                "local ok, r = seen == tips[tip] and U.SafeCall(TipNow, tip)")],
       "retry": [(FONTS, "and tries > 0 then", "and tries < 0 then")],
       "pending": [(FONTS, "    C_Timer.After(wait, function()\n",
                    "    pending[tip] = true\n    C_Timer.After(wait, function()\n")]}
STEPS = {"addroot": "rs: 9 qtip: a map pin hovered, no error from our hook on Acquire",
         "look": "rs: 9 qtip: next frame, the pin's text ours in our font",
         "guard": "rs: 9 qtip: our part throws in the hook, RareScanner's pin still drawn, no error",
         "sleep": "rs: 9 qtip: the pin left, the tooltip hidden a while: no error",
         "key": "rs: 9 qtip: released and acquired again under another key in the same frame: every line ours",
         "retry": "rs: 9 qtip: filled now, shown a moment later: every line ours",
         "pending": "rs: 9 qtip: hovered again after our part threw: every line ours"}
for _m in ("look", "key", "retry", "pending"):   # Names.lua hooks cells made later: without it the look must do it
    CUT[_m].append(flow_rarescanner_names.NOCELL)
WORD = "EXPLORER_SCAN_NOT_DONE"


def _cell(M, i=1):
    t = tuple(M.pinText(i))
    return txt(t[0]), bool(t[1]), bool(t[2])


def _bad(M, want):
    """Lines of the pin whose cell is not ours in our font with its record."""
    return [i for i in range(1, int(M.pinLines()) + 1) if _cell(M, i) != (want, True, True)]


def run(check, c, M):
    c.lua.execute(LUA)
    want = txt(M.want(WORD))
    ok = M.pin("RsFlowPin", WORD)
    check(STEPS["addroot"][4:], ok, M.errors())
    M.wait(0.05)
    got = _cell(M)
    check(STEPS["look"][4:], got == (want, True, True), got)
    n0 = M.errors()
    M.pinHide()
    M.wait(2)
    check(STEPS["sleep"][4:], M.errors() == n0, M.errors() - n0)
    M.pinRelease()
    ok = M.pin("RsFlowPin2", WORD)
    M.wait(0.05)
    again = _cell(M)
    check("9 qtip: released and hovered again under another key: no error, ours in our font",
          ok and again == (want, True, True), (ok, again))
    M.pinRelease()
    ok = M.pin("RsFlowPin3", WORD, True)
    drawn = _cell(M)[0]
    M.wait(0.05)
    check(STEPS["guard"][4:], ok and drawn == want, (ok, drawn))
    M.pinRelease()
    ok = M.pin("RsFlowPin4", WORD, False, 3, "swap")
    same = bool(M.same)
    M.wait(0.05)
    check(STEPS["key"][4:], ok and same and not _bad(M, want), (ok, same, _bad(M, want)))
    M.pinRelease()
    ok = M.pin("RsFlowPin5", WORD, False, 5, "late")
    M.wait(0.05)
    M.pinShow()
    M.wait(0.5)
    check(STEPS["retry"][4:], ok and not _bad(M, want), (ok, _bad(M, want)))
    M.pinRelease()
    M.pin("RsFlowPin6", WORD, True, 1)
    M.pinRelease()
    ok = M.pin("RsFlowPin7", WORD, False, 8)
    M.wait(0.05)
    check(STEPS["pending"][4:], ok and not _bad(M, want), (ok, _bad(M, want)))
    M.pinRelease()
    flow_rarescanner_names.run(check, c, M)
    flow_rarescanner_explorer.run(check, c, M)


def prove(run_checks):
    """Each mutant cuts one fix in memory (loader.read_text serves the cut copy; the file is never changed) and
    wants its step to fail. True when every one does."""
    import loader
    plain, good = loader.read_text, True
    for name, cuts in CUT.items():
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
        failed = [x for x in cs if x.name == STEPS[name] and not x.ok]
        detail = failed[0].detail[:200] if failed else ""
        print(("proof ok  " if failed else "PROOF BAD ") + f"rs qtip {name}: " + detail)
        good = good and bool(failed)
    names = flow_rarescanner_names.prove(run_checks)
    return flow_rarescanner_explorer.prove(run_checks) and names and good
