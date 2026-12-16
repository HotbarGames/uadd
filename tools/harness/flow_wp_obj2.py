"""Waypoint UI's pinpoint objectives, more steps (flow_wp_obj.py is full; the same stand-ins, names made up).
Steps: obj 13 a 40 s fight, then out of combat: ours (UADD_WaypointUI/Screen.lua Later: one try for the whole
fight, U.AfterCombat, lesson 36); 14 the 10 tries used up by a map name that waits, then a new pinpoint text is
asked again (the tries start again); 15 a header hook and another addon's hook come first in the tracker: neither
is called, and the first ask answers (UADD/uall_obj.lua Owned: only a quest block's objective line).
python3 tools/harness/flow_wp_obj2.py [--prove]   the checks [each step with its fix cut in memory: each must FAIL]
"""
import os
import sys

import flow_wp
import flow_wp_obj as O
import loader
import session
from flow_wp_texts import module_there, picks, rows, shipped
from loader import lua_str, txt

NEW = ("0/3 Zorbel Hunter slain", "1/3 Zorbel Mage slain")
NEW_UA = ("0/3 убито: Зорбельський мисливець", "1/3 убито: Зорбельський маг")


def _pin(M, lines):
    flow_wp.S.put(M, "pin", "Quix")                        # the frame's own memo forgets the last text
    return flow_wp.S.put(M, "pin", "\n".join(lines))


def tries(check, p):
    c, M = flow_wp._game(p)
    L = c.lua
    L.execute(O.UALLF.encode("utf-8"))
    G = L.globals()
    M.track(O.QID, lua_str("Zorbel Errand"))
    G.WPOBJ.quest(L.table_from([lua_str(x) for x in O.EN]))
    en, ua = "\n".join(O.EN), "\n".join(O.UA)
    c.H.combat = True
    w0 = _pin(M, O.EN)
    M.wait(40)
    w1 = flow_wp.S.t(M, "pin")
    c.H.combat = False
    M.wait(2)
    w2 = flow_wp.S.t(M, "pin")
    check("obj 13: a 40 s fight, then out of combat gives Ukrainian", (w0, w1, w2) == (en, en, ua), (w0, w1, w2))
    M.place(7001)                                          # a pin named after its map, whose name "waits"
    M.wait4(True)
    p0 = flow_wp.S.put(M, "pin", "Zorpwood Vale")
    M.wait(35)
    M.wait4(False)
    G.WPOBJ.quest(L.table_from([lua_str(x) for x in NEW]))
    c.H.combat = True                                      # not asked now: a wait, so a try is needed
    a = _pin(M, NEW)
    M.wait(1)
    c.H.combat = False
    M.wait(3)
    b = flow_wp.S.t(M, "pin")
    check("obj 14: 10 tries used up by a map name that waits: a new pinpoint text is asked again",
          (p0, a, b) == ("Zorpwood Vale", "\n".join(NEW), "\n".join(NEW_UA)), (p0, a, b))
    errs = c.errors()
    check("obj 13: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))


HEADS = r"""
WPOBJ2 = { calls = 0 }
local function Foreign() WPOBJ2.calls = WPOBJ2.calls + 1 end
local h = CreateFrame("Frame", nil, ObjectiveTrackerFrame)        -- the tracker's header (UALLF's PinHeader)
ObjectiveTrackerFrame.Header = h
h.Text = h:CreateFontString(nil, "ARTWORK", "GameFontNormal")
hooksecurefunc(h.Text, "SetText", Foreign)
local b = CreateFrame("Frame", nil, ObjectiveTrackerFrame)        -- a quest block's title: another addon's hook
b.id = 55
b.HeaderText = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
hooksecurefunc(b.HeaderText, "SetText", Foreign)
local n = CreateFrame("Frame", nil, ObjectiveTrackerFrame)        -- a tracker string outside any quest block
hooksecurefunc(n:CreateFontString(nil, "ARTWORK", "GameFontNormal"), "SetText", Foreign)
"""


def heads(check):
    c = loader.Client([loader.Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.start()
    c.H.pump(60)
    c.lua.execute(HEADS)
    c.lua.execute(O.UALLF.encode("utf-8"))
    G = c.lua.globals()
    got = G.UADD.UALL.Objective(lua_str(O.EN[0]))
    got = txt(got[0] if isinstance(got, tuple) else got)
    calls = int(G.WPOBJ2.calls)
    check("obj 15: a header hook and another addon's hook come first: never called, the first ask answers",
          got == O.UA[0] and calls == 0, (got, calls))


def run(check, facts=None, cuts=None):
    if not module_there():
        return check("obj: UADD_WaypointUI is there", False, "no UADD_WaypointUI/UADD_WaypointUI.toc")
    src = rows()
    p = src and picks(src, *shipped())
    if not p:
        return check("obj: skipped (Waypoint UI is not installed or too little shipped)", True, "")
    plain = None
    if cuts:
        plain, loader.read_text = O._cut(cuts)
    try:
        tries(check, p)
        heads(check)
    finally:
        if plain:
            loader.read_text = plain


def run_checks(cuts=None):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        checks.append(O.Check("wp: " + name, bool(ok), str(detail)))
    run(check, None, cuts)
    return checks, {}


SC, OBJ = "UADD_WaypointUI/Screen.lua", "UADD/uall_obj.lua"


def proofs():
    """(step, cuts): each step with its fix taken out, in memory only."""
    return [("obj 13", {SC: ("    if U.AfterCombat(Retry) then return end\n", "")}),             # a try each 3 s
            ("obj 14", {SC: ("    if fresh or q ~= triesFor then tries, triesFor = 0, q end\n", "")}),   # no reset
            ("obj 15", {OBJ: ("return ok and UADD.Yes(isFS) and Owned(fs)", "return ok and UADD.Yes(isFS)")}),     # any hooked string
            ("obj 15", {OBJ: ('return Field(p, "HeaderText") ~= fs end', "return true end")})]  # a block's title


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for step, cuts in proofs():
            try:
                cs, _ = run_checks(cuts)
                failed = [x.name for x in cs if x.name.startswith("wp: " + step + ":") and not x.ok]
            except Exception as e:                      # the cut itself broke the flow: no proof
                failed = []
                print(f"  flow stopped: {e!r}"[:300])
            print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
            bad += not failed
        sys.exit(1 if bad else 0)
    cs, _ = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
