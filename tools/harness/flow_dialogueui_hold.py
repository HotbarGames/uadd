"""UADD_DialogueUI, game F: the hold key keeps our font, off gives DialogueUI's own back (owner, 2026-11-27;
docs/LESSONS5.md "Lesson 32 again, the hold key keeps our font").

  * Held: every shown text exactly DialogueUI's English, in our Cyrillic file, each record kept, no boxes;
    let go: our words in a Cyrillic font again.
  * The font size setting changed while held, as the client does it (the DUIFont_* objects change; a
    FontString that once got a file by hand keeps it): let go, ours at the new size; held again, ours.
  * DialogueUI sets another font object on a FontString while held: the record takes it, so held again
    keeps ours and off gives back that object, never the one before it.
  * Off after release, off while held, and an off in combat that runs when combat ends while held: every
    font exactly DialogueUI's (object, file, size, flags).
  * Game G: its font setting on a Cyrillic file of its own the core does not know (docs/LESSONS18.md lesson 114), then
    its default, live: no box in the same call, in a fight too; off: DialogueUI's own font. The same with "Morpheus",
    the client's MORPHEUS_CYR.TTF: nobody measured its letters, so our words are never left on it.
  * --prove (python3 tools/harness/flow_dialogueui.py --prove): each cut takes one fix out of the
    module in memory and wants this step to fail.
"""
import gc
import os

from loader import Client, lua_str, read_text

CUTS = {
    # The hold key gives DialogueUI's own font back (the old way): held, the English not in ours.
    "holdback": ("Fonts.lua", "if not old or UADD.FontsKept(fs) then return end", "if not old then return end"),
    # Let go after a size change while held: ours stays at the old size.
    "heldsize": ("Fonts.lua", "if not op or (osize == size and oflags == (flags or \"\")) then return end",
                 "do return end"),
    # DialogueUI sets another font object while held: the record keeps the old one, so off gives that back.
    "heldobject": ("Fonts.lua", "if o and o ~= was.object then was.object = o end", ""),
    # Its own Cyrillic file the core does not know, then its default: nobody watches the font object.
    "unknown": ("Fonts.lua", "if not UADD.OwnCyr(fs) then Follow(fs) end", "UADD.OwnCyr(fs)"),
    # The same in a fight: it waits for the fight's end.
    "fight": ("Fonts.lua", "UADD.WalkFrames.Protected(fs:GetParent()) and ns.Screen.WaitCombat()",
              "ns.Screen.WaitCombat()"),
    # Any file with "_cyr" in its name taken for one with our letters (the old rule).
    "unmeasured": ("Fonts.lua", 'p:find("frizqt___cyr", 1, true)', 'p:find("_cyr", 1, true)'),
}


def unknown(F, c, M, check, fight=False, file="own"):
    """Game G: that file on DialogueUI's font objects before our words, then its default font, live."""
    ok = [True]

    def chk(name, good, detail=""):
        ok[0] = ok[0] and bool(good)
        check(name, good, detail)

    step = f"Cyrillic font ({file}), then the default, fight {fight}"
    n = int(M.onFile(lua_str(file), 12) or 0)
    if file == "own":
        chk(f"{step}: our words were on its own", n > 10, n)
    else:
        chk(f"{step}: none of our words left on a file nobody measured", n == 0, n)
    M.combat(fight)
    M.onFile(False, 13)
    n, left = M.boxed()
    chk(f"{step}: no box in the same call", n > 10 and left == 0, f"{left} of {n}")
    M.combat(False)
    M.wait(F.WAIT)
    F._all_uk(c, M, chk, step)
    M.uadd("dialogueui off")
    M.wait(0.3)
    F._all_en(c, M, chk, f"{step}: off")
    return ok[0]


def fight(F, c, M, check):
    return unknown(F, c, M, check, True)


def unmeasured(F, c, M, check):
    return unknown(F, c, M, check, False, "morpheus")


def hold(F, c, M, check):
    """The step. Returns True when every check of it passed."""
    ok = [True]

    def chk(name, good, detail=""):
        ok[0] = ok[0] and bool(good)
        check(name, good, detail)

    def held(step):
        F._all_en(c, M, chk, step, fonts="held")
        _, n = M.fontsHeld()
        chk(f"{step}: as many records as before the hold", int(n) == n0, f"{n} of {n0}")

    F._all_uk(c, M, chk, "hold font: on")
    _, n0 = M.fontsHeld()
    n0 = int(n0)
    M.hold(True, F.HELD)
    held("hold font: Shift held, the English in ours")
    M.objectsSize(16)
    M.hold(False, F.HELD)
    F._all_uk(c, M, chk, "hold font: size 16 set while held, then let go")
    chk("hold font: let go, ours at the new size", int(M.size("questType") or 0) == 16, M.size("questType"))
    M.hold(True, F.HELD)
    held("hold font: held again after the size change")
    M.hold(False, F.HELD)
    F._all_uk(c, M, chk, "hold font: let go again")
    # DialogueUI gives a FontString another font object while held (a pooled one reused; same font):
    # ours stays on the line, the record takes that object, so off gives it back, never the old one.
    M.hold(True, F.HELD)
    M.reobject("questType", "DUIFont_Quest_Paragraph")
    held("hold font: another font object set while held")
    M.hold(False, F.HELD)
    F._all_uk(c, M, chk, "hold font: another font object set while held, then let go")
    M.hold(True, F.HELD)
    held("hold font: held again after a new font object")
    chk("hold font: held again, the font object set while held", M.objectIs("questType", "DUIFont_Quest_Paragraph"))
    M.hold(False, F.HELD)
    M.uadd("dialogueui off")
    M.wait(0.3)
    F._all_en(c, M, chk, "hold font: off after a size change and a new object while held")
    # Off while held: its own font at once, and still after the release.
    M.uadd("dialogueui on")
    M.wait(F.WAIT)
    F._all_uk(c, M, chk, "hold font: on again")
    M.hold(True, F.HELD)
    M.uadd("dialogueui off")
    M.wait(0.3)
    F._all_en(c, M, chk, "hold font: off while held")
    M.hold(False, F.HELD)
    F._all_en(c, M, chk, "hold font: off while held, let go")
    # Off in combat waits for its end (Screen.lua); combat ends while held: its own font all the same.
    M.uadd("dialogueui on")
    M.wait(F.WAIT)
    F._all_uk(c, M, chk, "hold font: on once more")
    M.combat(True)
    M.uadd("dialogueui off")
    M.hold(True, F.HELD)
    M.combat(False)
    M.wait(0.3)
    F._all_en(c, M, chk, "hold font: off in combat, combat ends while held")
    M.hold(False, F.HELD)
    return ok[0]


def _client(F, cut=None, own=None):
    c = Client([F.STAND_IN, F._uadd(), F._module()], None, "enUS")
    c.lua.execute(read_text(os.path.join(F.HERE, "flow_dialogueui.lua")))
    M = c.H.dui
    if cut:
        file, old, new = CUTS[cut]
        M.addCut(lua_str(cut), lua_str(file), lua_str(old), lua_str(new))
        M.cut = lua_str(cut)
        c.H.boxQuiet = True
    c.start()
    c.H.pump(60)
    if own:
        M.onFile(lua_str(own), 12)
    M.showAll()
    M.wait(F.WAIT)
    return c, M


def game_f(F, check):
    for step, own, name in ((hold, None, "game F (hold font)"), (unknown, "own", "game G (its own Cyrillic font)"),
                            (fight, "own", "game G in a fight"), (unmeasured, "morpheus", "game G (Morpheus)")):
        c, M = _client(F, own=own)
        step(F, c, M, check)
        F._errors(c, check, name)
        del c, M
        gc.collect()


def prove(F):
    """Each cut: a fresh game without that fix; the step must fail. Returns the exit code."""
    bad = []
    for name in CUTS:
        step = {"unknown": unknown, "fight": fight, "unmeasured": unmeasured}.get(name, hold)
        c, M = _client(F, name, own={hold: None, unmeasured: "morpheus"}.get(step, "own"))
        said = []
        ok = step(F, c, M, lambda n, good, detail="": None if good else said.append(f"{n} [{detail}]"))
        cut = bool(M.wasCut)
        print(("ok    " if cut and ok is False else "FAIL  ")
              + f"cut {name}: cut={cut}, step {step.__name__} ok={ok}  {str(said[:1])[:160]}")
        if not (cut and ok is False):
            bad.append(name)
        del c, M
        gc.collect()
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0
