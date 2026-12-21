"""/uadd audit with the real Mastercraft recipe (UADD_Mastercraft/SelfTest.lua) on the Mastercraft stand-in
(tools/harness/mastercraft), steps in flow_selftest_mc.lua, one game:

  1 a full audit from a closed window whose last page was "codex": every allowed page of the main window (its menu
    rows' clicks), "suggestions" and the trade board (its slash words) opened and really shown; the row outside the
    allow-list never clicked; the slash command given no other word; a planted English on a later page listed with
    its frame path; a planted cut Ukrainian on another later page flagged against its English; the recipe panel and
    the item tracker listed as not opened; then all back (window and board hidden, the player's page), its saved
    settings untouched, the module on and the key let go.
  2 the window open on the player's page stays open there; a trade board its settings turn off is not opened (said).
  3 the compact view on: nothing opened, its saved switch kept, said why.
  4 a page that throws: its error in the record, all put back all the same.

Run alone: python3 tools/harness/flow_selftest_mc.py [--prove]. flow_mastercraft.py runs it (run, mutants).
--prove: each recipe fix cut out in memory (CUTS) must make its check FAIL.
"""
import gc
import os
import sys

from loader import lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
FILE = "SelfTest.lua"

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.mcsxcut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if addon == "UADD_Mastercraft" and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

STEPS = ("sxFull", "sxShown", "sxCompact", "sxError")

# name: (old text in UADD_Mastercraft/SelfTest.lua, new text, a check that must fail)
CUTS = {
    "no restore": ("if not state.shown and Shown(f) then pcall(f.Hide, f) end", "",
                   "audit: all back"),
    "no page back": ("if Shown(Main()) and state.tab ~= nil and Current() ~= state.tab then Go(state.tab) end", "",
                     "audit: all back"),
    "no board back": ("if not state.board and Shown(Board()) then pcall(Board().Hide, Board()) end", "",
                      "audit: all back"),
    "click outside the allow-list": ('if type(id) == "string" and (all or ALLOW[id]) then',
                                     'if type(id) == "string" then', "audit: a row outside the allow-list"),
    "page skipped": ("    out[#out + 1] = SUGGEST\n", "", "audit: every page"),
    # the planted English sits only on the gold page: with that page skipped the audit must not see it
    "gold page skipped": ("                gold = true, ", "                ", "audit: the planted English"),
    "settings page skipped": ("professions = true, settings = true }", "professions = true }",
                              "audit: the planted cut"),
    "compact opened": ("if state.compact then return state, function() return true end end", "",
                       "compact: no slash command"),
    "board when off": ("if not (s and s.tradeBoard == false) then out[#out + 1] = TRADE end",
                       "out[#out + 1] = TRADE", "shown: the trade board off"),
}


def game(F, cut=None):
    """The stand-in, UADD and UADD_Mastercraft started (flow_mastercraft's game), this flow's Lua on it."""
    def pre(c):
        c.lua.execute(CUT_LUA)
        if cut:
            box = c.H.mcsxcut
            box.file, box.old, box.new = lua_str(FILE), lua_str(cut[0]), lua_str(cut[1])
    c, M = F._game([F._stand_in(), F._addon("UADD"), F._addon(F.MODULE)], "enUS", None, pre)
    c.lua.execute(read_text(os.path.join(HERE, "flow_selftest_mc.lua")))
    return c, M


def results(c, M):
    """[(name, ok, detail)] of every step, in order; a step that throws is a failing line."""
    out = []
    for name in STEPS:
        try:
            res = M[name]()
            for r in res.values():
                out.append((txt(r[1]), bool(r[2]), txt(r[3]) if r[3] is not None else ""))
        except Exception as e:  # noqa: BLE001
            out.append((f"{name} ran", False, str(e)[:300]))
    errs = c.errors()
    out.append(("audit: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3])))
    return out


def run(check, F, src=None):
    c, M = game(F)
    for name, ok, detail in results(c, M):
        check("selftest mc: " + name, ok, detail)
    del c, M
    gc.collect()


def mutants(check, F, src=None):
    code = read_text(os.path.join(os.path.dirname(os.path.dirname(HERE)), F.MODULE, FILE))
    for name, (old, new, want) in CUTS.items():
        n = code.count(old)
        if n != 1:
            check(f"selftest mc: mutant {name}: its fix is in {FILE} once", False, f"found {n} times")
            continue
        c, M = game(F, (old, new))
        was = bool(c.H.mcsxcut.wasCut)
        bad = [nm for nm, ok, _ in results(c, M) if not ok]
        caught = any(b.startswith(want) for b in bad)
        check(f"selftest mc: mutant {name}: cut, '{want}' fails", was and caught, f"cut={was}; failing: {bad[:3]}")
        del c, M
        gc.collect()


if __name__ == "__main__":
    import flow_mastercraft as F
    checks = []

    def check(name, ok, detail=""):
        checks.append((name, bool(ok), str(detail)))
    if not F.module_there():
        print("skipped: UADD_Mastercraft folder missing")
        sys.exit(0)
    run(check, F)
    if "--prove" in sys.argv:
        mutants(check, F)
    for name, ok, detail in checks:
        print(("PASS  " if ok else "FAIL  ") + name + (f"  [{detail}]" if detail and not ok else ""))
    cuts = [x for x in checks if "mutant" in x[0]]
    if cuts:
        print(f"{sum(ok for _, ok, _ in cuts)}/{len(cuts)} cuts break their step")
    print(f"{sum(ok for _, ok, _ in checks)}/{len(checks)} passed")
    sys.exit(0 if all(ok for _, ok, _ in checks) else 1)
