"""Mutants for UADD_LootTriage (flow_lt.py): each cuts one fix out of one module file, in memory only, on a
fresh game, and wants a named step to FAIL; without the cut that step passes. Steps flow_lt.steps lacks are in
flow_lt_mut_steps.py (names "m..."). A mutant whose step fails even without the cut is reported as "base fails now"
and not counted.
No English of LootTriage here (no licence): every text is read at run time, as flow_lt.py does.
Alone: python3 tools/harness/flow_lt_mut.py
"""
import gc
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import flow_lt as F  # noqa: E402
from flow_lt_mut_steps import NEW  # noqa: E402
from loader import lua_str  # noqa: E402

# The cut lives in the Lua state from the start: H.runFile runs one module file without one fix.
CUT_LUA = r"""
local H = HARNESS
local cut = { wasCut = false }
H.ltcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if cut.file and (addon == "UADD_LootTriage" and path == cut.file or addon .. "/" .. path == cut.file) then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""


def game(cut=None):
    """flow_lt.game() with one fix cut out (file, old, new), or a plain game. Returns (c, M, cut table)."""
    real = F.Client
    box = {}

    def client(*a, **k):
        c = real(*a, **k)
        c.lua.execute(CUT_LUA)
        t = c.H.ltcut
        if cut:
            t.file, t.old, t.new = (lua_str(x) for x in cut)
            c.H.boxQuiet = True          # a mutant's boxes are wanted (its step fails), not in the segment's check
        box["t"] = t
        return c
    F.Client = client
    try:
        c, M = F.game()
    finally:
        F.Client = real
    return c, M, box["t"]


# cut -> (file, the fix as it is, without it, the step it must break: flow_lt.steps's name or a NEW key).
MUTANTS = {
    "link": ("Slots.lua", 'if k == "link" then return Link(sl.en) end', 'if k == "link" then return sl.en end', "m1"),
    "named": ("UADD/CodeText.lua", "e = ColourEnd(s, p) or p + 9", "e = p + 9", "m1"),
    "quest": ("Words.lua", '        local uk = R.Quest(nil, title)\n        if type(uk) ~= "string" or not find(uk, CYR) '
              'then return nil end\n        return "  " .. uk .. suffix', '        return "  " .. title .. suffix',
              "3 quest line by UALL's name"),
    "questmiss": ("Words.lua", 'if type(uk) ~= "string" or not find(uk, CYR) then return nil end\n        return "  " .. uk',
                  'return "  " .. (type(uk) == "string" and find(uk, CYR) and uk or title)', "m2"),
    "maybe": ("Words.lua", 'function W.Maybe(s)\n    if type(s) ~= "string" then return false end',
              "function W.Maybe(s)\n    do return true end", "4 lines not its own cost nothing"),
    "font": ("Screen.lua", "if Font(fs) then rec[fs] = { en = t, uk = uk }", "if true then rec[fs] = { en = t, uk = uk }", "m4"),
    "refresh": ("Screen.lua", 'hooksecurefunc(c, "Refresh", ns.Guard(WalkAll))', 'hooksecurefunc(c, "Refresh", U.Safe("lt", WalkAll))',
                "m12"),
    "renamed": ("Screen.lua", "        if r and t == r.uk then fs:SetText(r.en) end", "        if r then fs:SetText(r.en) end",
                "7 a text it renamed itself stays (lesson 23)"),
    "values": ("Screen.lua", "for k, v in pairs(c) do e[k] = v end", "", "8 choices ours, values the same"),
    "choices": ("Screen.lua", "if row.choices == r.mine then row.choices = r.orig end", "", "8 off: its own choices back"),
    "blocks": ("Words.lua", "if not hit then return nil end", "if not hit then hit, to = parts[a], a end", "m8"),
    "asked": ("Words.lua", "    if not P.asked then", "    if true then", "m9"),
    "ends": ("Slots.lua", "if c[3] then table.insert(ends, 1, c[2] + 1) end", "", "m10"),
    "panel": ("Screen.lua", '\n        elseif d[k] ~= v and type(d[k]) == "string" and d[k]:find(CYR) then d[k] = v end',
              " end", "6 off: English as without it"),
    "row": ("Screen.lua", "if t == uk then fs:SetText(e) end", "if false then fs:SetText(e) end", "m11"),
    "forbidden": ("Screen.lua", "return not Forbidden(c) and type(c.Refresh)", "return type(c.Refresh)", "1 its window ours"),
    "menu": ("Menu.lua", "    if installed then return end\n", "    do return end\n",
             "14 its dropdown's menu: our names in our Cyrillic font"),
    "canfont": ("Screen.lua", "if not ns.Menu.CanFont() then return list end", "", "m4"),
    # both of its guards out: the question, and the climb by U.ParentOf (it answers nil where a call throws)
    "owner": ("Screen.lua", "        if Forbidden(o) then break end                -- any call on one throws (as in Walk and Find)\n"
              "        if o == delete or (win and o == win) then yes = true break end\n        o = U.ParentOf(o)\n",
              "        if o == delete or (win and o == win) then yes = true break end\n        o = o:GetParent()\n",
              "15 a tooltip with a forbidden owner: no error, no fault"),
    "newslabel": ("NewButton.lua","if t == en then l.en = en lab:SetText(NEW_UK) end", "",
                  "16 its New buttons: ours in our font, the button sized to it, the global not written"),
    "newsrefont": ("NewButton.lua", '        hooksecurefunc(lab, "SetFontObject", Relabel)\n', "",
                   "16 New button hover sets its font object: ours stays"),
    # its font back on the hold key too (the old rule): the held looks must fail (owner, 2026-11-27)
    "holdback": ("Font.lua", "if type(was) == \"table\" and IsCyr(fs) then pcall(U.FontBack, fs, was) end",
                 "if type(was) == \"table\" and IsCyr(fs) then pcall(U.FontsForced, U.FontBack, fs, was) end",
                 "14 menu, hold key: English in our font, every record kept; released: ours"),
    "newsheld": ("Font.lua", "if type(was) == \"table\" and IsCyr(fs) then pcall(U.FontBack, fs, was) end",
                 "if type(was) == \"table\" and IsCyr(fs) then pcall(U.FontsForced, U.FontBack, fs, was) end",
                 "16 New buttons, hold key: English in our font, records kept; released: ours"),
    # the pooled menu hidden while held kept our font (not forced): the next menu's rows in our file
    "menuhide": ("Menu.lua", "    U.FontsForced(Unfonts, r)\n", "    Unfonts(r)\n",
                 "14 menu, off while held: English, the game's font object, no record; hidden while held: none kept; "
                 "opened again held: English"),
    "newsglobal": ("NewButton.lua",'if type(g) ~= "string" or g == "" or find(g, CYR) then', 'if type(g) ~= "string" or g == "" then',
                   "16 the game's word already Cyrillic: left as it is, the global too"),
    # off while held: the English already shows, so nothing gave its own font back and sized the button again
    "newsoffheld": ("NewButton.lua", "    elseif t ~= nil and t == (l.en or en) then", "    elseif false then",
                    "16 New buttons, off while held: English in its own font, the button sized back, no record; on: ours"),
}


def reach(step, cut, E, en):
    """Runs the step on a fresh game (with the cut, or none): (its result True/False/None, detail, was it cut)."""
    got = {}

    def q(name, ok, detail=""):
        got.setdefault(name, (bool(ok), str(detail)))
    c, M, t = game(cut)
    try:
        if step in NEW:
            NEW[step](q, c, M, E, en)
        else:
            F.steps(q, c, M, E, F.snap(M), en)
    except Exception as e:                       # a Lua error in the step: it did not pass
        got.setdefault("__error", (False, str(e)[:200]))
    name = next(iter(got)) if step in NEW else step
    ok, detail = got.get(name, got.get("__error", (None, "not reached")))
    was = bool(t.wasCut)
    del c, M, t
    gc.collect()
    return ok, detail, was


def mutants(check, E=None, en=None):
    if not F.module_there() or not F.installed():
        return check("mutants (skipped: LootTriage or the module not there)", True, "")
    en = en if en is not None else F.english()
    if E is None:
        c, M = F.game(module=False)
        E = F.snap(M)
        del c, M
    base = {}
    for step in dict.fromkeys(m[3] for m in MUTANTS.values()):
        base[step] = reach(step, None, E, en)[:2]
        if step in NEW:
            check(f"mutant base: step '{step}' passes without a cut", base[step][0],
                  "" if base[step][0] else base[step][1][:300])
    for cut, (path, old, new, step) in MUTANTS.items():
        name = f"mutant {cut} ({path} without that fix, in memory only): step '{step}' fails"
        if base[step][0] is not True:
            check(name + " - base fails now (H2), not counted", True, "base: " + base[step][1][:200])
            continue
        ok, detail, was = reach(step, (path, old, new), E, en)
        check(name, was and ok is False, "cut not found" if not was else "it passed" if ok else
              "not reached: " + detail[:200] if ok is None else "")


def run_checks():
    checks = []

    def check(name, ok, detail=""):
        checks.append(F.Check("lt: " + name, bool(ok), str(detail)))
    mutants(check)
    return checks


if __name__ == "__main__":       # alone: python3 tools/harness/flow_lt_mut.py
    cs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:300]}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
