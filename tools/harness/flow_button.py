"""Flow: the core's button fonts and box guard alone (docs/LESSONS4.md lesson 46), no module.

  1. U.ButtonCyr puts our Cyrillic copy on each state object of a button (font and size of its own, colour too),
     one copy per object; U.ButtonBack puts the button's own objects back. look=true changes nothing.
  2. A state object the addon set since stays (off and on).
  3. Protected and forbidden buttons are never touched (nor their labels).
  4. The client's own state switches (hover, Disable, Enable, SetEnabled, LockHighlight) keep the label in Cyrillic.
  5. U.SaveFont never takes a label's font for one set by hand (the client changes it with the state), so going
     back never pins a Latin file on it.
  6. A font saved while our copy is on is the button's own object, never our copy.
  7. The box guard (by width, H.glyphWidths) leaves alone a Cyrillic file it does not know by name, a family on a
     plain text, and a known Cyrillic file.
  8. It finds boxes on a watched text and repairs them, once; guardLast.box keeps date, version and sample.
  9. A repair that does not take: English, marked, our font not put on again; guardLast.boxfail.
 10. The cap of 64 copies holds; a button that would pass it stays as it was (whole or nothing).
 11. A state object the addon set while the label was empty is our copy before our text goes on (no later look).
 12. Back on a label the addon gave a new object while ours was on: the addon's newer object (U.FontBase).
 13. The cap reached while ours is on, the addon sets a new state object: English (U.BoxGiveUp), never boxes.
 14. An addon's SetFont of our file read back (lesson 48): a label set by hand gets back its own file at its latest
     size and flags; a game tooltip line its object, never a Latin file by path; UADD's own call leaves the record,
     the stack read once per size; no stack counts as the addon's; a hook that keeps failing goes quiet after 5.
 15. The hold key keeps our font (owner, 2026-11-27): a stand-in module's labels (an object, a file set by hand, a
     button) show the English in ours and keep their records; release: Ukrainian in ours, the record its own. Off
     while held (/uadd, off for errors) and a box guard give-up while held: each its own font (U.FontsForced).
 16. Our object under a label's own file (lesson 32 again): ours counts only by the file drawn (U.FontOursOn); ours
     that did not take is taken off again (U.FontUndo); U.SaveFont never saves our object as a line's own.
 17. The box guard's slow sweep reaches every shown text, also past 64 (lesson 61): 100 texts turn to boxes with no
     Lua call on them; each is repaired within two sweep periods.
 18. The box guard tries a file again that did not take at first (it threw, then did not take, then works): after
     the width cache's flush a box on that file is found and repaired.
 19. A button's label whose Ukrainian the game family's Cyrillic member drew before our font (family_member.lua):
     U.SaveFont keeps the button's state object, so the hold key keeps the record and off gives the button its own
     objects back (GTFO's and Auto Potion's buttons, the self-test of 2026-12-14).
 20. The same with the member reported with its object, and a save while our copy is on: the object's file is saved,
     never ours, so the hold keeps the record and off gives each label its own back (the self-test of 2026-12-16).
  * Mutants (--prove): each step fails with its fix cut out of the core.

Run alone: python3 tools/harness/flow_button.py [--prove]
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import session  # noqa: E402
from flow import Check  # noqa: E402
from flow_pawn_game import errors  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402


def game(cut=None, cuts=None, quiet=False):
    c = Client([Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.H.glyphWidths = True              # before the start: the box guard measures each file once
    if quiet:
        c.H.boxQuiet = True             # a mutant's boxes are its point, not a finding
    for f in ("flow_button.lua", "flow_button_guard.lua", "flow_button_read.lua", "flow_button_hold.lua",
              "flow_button_own.lua", "family_member.lua", "flow_button_member.lua"):
        c.lua.execute(read_text(os.path.join(HERE, f)))
    M = c.H.btn
    for name, (file, old, new) in (cuts or {}).items():
        M.addCut(lua_str(name), lua_str(file), lua_str(old), lua_str(new))
    M.cut = lua_str(cut) if cut else None
    c.start()
    c.H.pump(20)
    return c, M


def _step(name, fn):
    def step(check, c, M):
        bad = [txt(x) for x in c.lines(getattr(M, fn)())]
        check(name, not bad, "; ".join(bad[:4]))
        return not bad
    step.__name__ = fn
    return step


on_back = _step("1 helper: our copies on, the button's own back", "onBack")
kept = _step("2 a state object the addon set since is kept", "kept")
locked = _step("3 protected and forbidden buttons untouched", "locked")
states = _step("4 native state switches keep Cyrillic", "states")
save_font = _step("5 SaveFont never pins a Latin font on a label", "saveFont")
font_base = _step("6 a font saved while ours is on is the button's own", "fontBase")
box_fine = _step("7 box guard: no alarm on Cyrillic file, family, arialn", "boxFine")
box_find = _step("8 box guard finds and repairs boxes; guardLast.box", "boxFind")
box_fail = _step("9 box guard: a repair that fails gives English; guardLast.boxfail", "boxFail")
cap = _step("10 the cap of 64 copies holds, whole or nothing", "cap")
empty_then = _step("11 a state object set while the label is empty is ours before our text", "emptyThen")
label_back = _step("12 back on a label: the addon's newer object, not the saved one", "labelBack")
late_before = _step("13 before the cap: our text on a button", "lateBefore")
late = _step("13 the cap reached, a new state object: English, never boxes", "late")
read_back = _step("14 an addon's SetFont of our file: back gives its own file at its latest size", "readBack")
hold = _step("15 the hold key keeps our font; off and a give-up while held give its own back", "hold")
own_file = _step("16 our object under a label's own file: not ours, taken off, never saved", "ownFile")
box_sweep = _step("17 box guard: the slow sweep reaches every shown text, also past 64", "boxSweep")
box_retry = _step("18 box guard: a file that did not take at first is tried again after the flush", "boxRetry")
member = _step("19 a label its game family's member drew: held keeps the record, off gives the button's own back",
               "memberButton")
member_object = _step("20 the member reported with its object, a save under our copy: the object's file; off gives "
                      "the button's own back", "memberObject")


def late_game(check, c, M):
    """Step 13 needs its button before the cap and the cap itself (game B, and its mutant)."""
    late_before(check, c, M)
    cap(check, c, M)
    return late(check, c, M)


def run(check, facts):
    c, M = game()
    for step in (on_back, kept, locked, states, save_font, font_base, box_fine, box_find, box_fail, empty_then,
                 label_back, read_back):
        step(check, c, M)
    say = [x for x in c.chat() if "вартовий" in x]
    fixed, english = [x for x in say if "виправлено" in x], [x for x in say if "англійською" in x]
    check("8-9 the box guard told the player once per kind", len(say) == 2 and len(fixed) == len(english) == 1,
          say[:3])
    facts["copies"] = int(c.ev("UADD.ButtonFonts()"))
    errors(c, check, "game A")

    c, M = game()
    late_game(check, c, M)
    facts["cap"] = int(c.ev("UADD.ButtonFonts()"))
    errors(c, check, "game B (cap)")

    c, M = game()
    hold(check, c, M)
    errors(c, check, "game C (hold)")

    c, M = game()
    own_file(check, c, M)
    errors(c, check, "game D (own file)")

    c, M = game()
    box_sweep(check, c, M)
    errors(c, check, "game E (sweep)")

    c, M = game()
    box_retry(check, c, M)
    errors(c, check, "game F (retry)")

    c, M = game()
    member(check, c, M)
    member_object(check, c, M)
    errors(c, check, "game G (member)")


def run_checks():
    """Every check of this file. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check("button: " + name, bool(ok), str(detail)))
    run(check, facts)
    return checks, facts


# ── Mutants: each cuts one fix out of the core; its step must fail ───────────────────────────────

CUTS = {
    "back": ("UADD:ButtonFont.lua", "if Get(btn, s) == c and U.FontObjectOK(nil, base[c]) then Set(btn, s, base[c]) end",
             "Set(btn, s, base[c])", kept),
    "free": ("UADD:ButtonFont.lua", "local free = Free(btn)", "local free = true", locked),
    "states": ("UADD:ButtonFont.lua", "local ok, yes = pcall(Put, btn, look)", "local ok, yes = true, true", states),
    "savefont": ("UADD:Font.lua", " and not U.LabelButton(fs) then", " then", save_font),
    # The core's side of BugSack's old Fresh() (flow_bs.py, lesson 32 again): never save our copy as its own.
    "fontbase": ("UADD:Font.lua", "    o = U.FontBase(o)\n", "", font_base),
    "name": ("UADD:BoxGuard.lua", "    local gap = math.abs(box - good)\n"
             "    return gap >= 0.12 * good and math.abs(w - box) <= 0.25 * gap",
             "    return not U.IsCyrFont(path)", box_fine),
    "repair": ("UADD:BoxGuard.lua", "        Repair(fs)\n", "", box_find),
    "cap": ("UADD:ButtonFont.lua", "        if made >= CAP then if U.FontWhyIs then U.FontWhyIs(\"cap\") end return nil end",
            "        do end", cap),
    # The old order: the states only once the label shows Cyrillic.
    "empty": ("UADD:ButtonFont.lua", "    local states = U.ButtonCyr(btn)\n    local fs = btn:GetFontString()\n",
              "    local fs = btn:GetFontString()\n    local t0 = fs and U.Plain(fs:GetText())\n"
              "    if not t0 or not t0:find(\"[\\208\\209\\210]\") then return end\n"
              "    local states = U.ButtonCyr(btn)\n", empty_then),
    "labelback": ("UADD:Font.lua", "if own ~= o then U.LabelOn(fs, own) end", "", label_back),
    "giveup": ("UADD:ButtonFont.lua", "if not states then return U.BoxGiveUp and U.BoxGiveUp(fs) end", "", late_game),
    # Lesson 48: a record that goes back by path takes the addon's new size; never for UADD's own call.
    "readback": ("UADD:FontReadBack.lua", "    for _, was in ipairs(take) do was.size, was.flags = size, flags end\n",
                 "", read_back),
    "byuadd": ("UADD:FontReadBack.lua", "    if ByUADD() then uaddAt[fs] = key return end\n", "", read_back),
    # the old hook: every record of the label took the size as set by hand, so a game tooltip line got a Latin file
    "objectrec": ("UADD:FontReadBack.lua",
                  "local function ByPath(was) return (was.own or was.byhand) and not U.IsCyrFont(was.path) end",
                  "local function ByPath(was) was.own = true return not U.IsCyrFont(was.path) end", read_back),
    "stackonce": ("UADD:FontReadBack.lua", "    if uaddAt[fs] == key then return end\n", "", read_back),
    "stackfail": ("UADD:FontReadBack.lua", 'if not ok or type(st) ~= "string" then return false end',
                  'if not ok or type(st) ~= "string" then return true end', read_back),
    "faults": ("UADD:FontReadBack.lua", "        if faults >= FAULTS then return end\n", "", read_back),
    # The hold key keeps our font (owner, 2026-11-27): the switch, its records, and every forced off path.
    "holdkeep": ("UADD:Font.lua", "    if U.FontsKept(fs) then return end", "", hold),
    "holdbutton": ("UADD:ButtonFont.lua", "if not r or U.FontsKept() then return end", "if not r then return end", hold),
    "holdrecord": ("UADD:Font.lua", "if not (ok and still and (U.FontsKept(fs) or not U.IsCyrFont(was.path))) then "
                   "kept[fs] = nil end", "kept[fs] = nil", hold),
    "forced": ("UADD:FontObject.lua", "if U.originalShown ~= true or forced ~= 0 then return false end",
               "if U.originalShown ~= true then return false end", hold),
    "tipclear": ("UADD:FontObject.lua", "return not (ok and cleared)", "return true", hold),
    "slash": ("UADD:Core.lua", "U.SafeCall(U.FontsForced, spec.Command, rest or \"\")",
              "U.SafeCall(spec.Command, rest or \"\")", hold),
    "safeoff": ("UADD:Safe.lua", "pcall(U.FontsForced, spec.Command, \"off\")", "pcall(spec.Command, \"off\")", hold),
    "giveupheld": ("UADD:BoxGuard.lua", "pcall(U.FontsForced, watched[fs], fs)", "pcall(watched[fs], fs)", hold),
    # Our object under a label's own file (lesson 32 again): the old rule (any object of ours counts), no undo, saved.
    "oursfile": ("UADD:FontObject.lua", "    if p ~= nil then return U.IsCyrFont(p) end\n",
                 "    if U.IsCyrFont(p) then return true end\n", own_file),
    "undo": ("UADD:FontObject.lua", "    if U.Locked(fs) then return end\n    if before == nil",
             "    do return end\n    if before == nil", own_file),
    "saveours": ("UADD:Font.lua", "    if U.OurObject(o) then o, unsafe = nil, nil end\n", "", own_file),
    # FontBack of a record with no object: ours stayed on, under its file (step 16 "save, back").
    "oursoff": ("UADD:Font.lua", "    if not was.object then OursOff(fs) end\n", "", own_file),
    # Lesson 61: the sweep's length by # of a list eaten from the front (it stopped at 32 or 64).
    "sweeplen": ("UADD:BoxGuard.lua",
                 "    if at > total and beat >= SWEEP and next(live) then\n"
                 "        sweep, at, total, beat = {}, 1, 0, 0\n"
                 "        for fs in pairs(live) do total = total + 1 sweep[total] = fs end\n"
                 "    end\n"
                 "    while n < LOOK and m < MEASURE and at <= total do",
                 "    if at > #sweep and beat >= SWEEP and next(live) then\n"
                 "        sweep, at, beat = {}, 1, 0\n"
                 "        for fs in pairs(live) do sweep[#sweep + 1] = fs end\n"
                 "    end\n"
                 "    while n < LOOK and m < MEASURE and at <= #sweep do", box_sweep),
    # Lesson 84 again: a probe whose file did not take stayed "no verdict" for the session (never tried again).
    "retry": ("UADD:BoxGuard.lua", " for k in pairs(tried) do probes[k] = nil end", "", box_retry),
    # Lesson 45 again (2026-12-14): the member's Cyrillic file saved as a button label's own; held drops the record.
    "statefont": ("UADD:Font.lua",
                  "    if not unsafe and U.IsCyrFont(p) then o, p, s, f = U.LabelStateFont(fs, o, p, s, f) end",
                  "", member),
    # Lesson 45 again (2026-12-16): only a label with no object reported was read by its state object.
    "stateobject": ("UADD:Font.lua", "    if not unsafe and U.IsCyrFont(p) then o, p",
                    "    if o == nil and not unsafe and U.IsCyrFont(p) then o, p", member_object),
}


def prove():
    """Each cut: a fresh game without that fix; the step must fail. Returns the exit code."""
    cuts = {k: v[:3] for k, v in CUTS.items()}
    bad = []
    for name, (_, _, _, step) in CUTS.items():
        c, M = game(cut=name, cuts=cuts, quiet=True)
        ok = step(lambda *_: None, c, M)
        was = bool(M.wasCut)
        print(("ok    " if was and ok is False else "FAIL  ") + f"cut {name}: cut={was}, step {step.__name__} ok={ok}")
        if not (was and ok is False):
            bad.append(name)
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":       # alone: python3 tools/harness/flow_button.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(prove())
    cs, fs = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:400]}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
