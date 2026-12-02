"""Show-original key over what opens while it is held, and names two ids share (flow_original_held.lua).

Review of 2026-12-02: each check here has a mutant run in the same step (cut=...), and the mutant check
passes only when the real check fails with that part of Original.lua, OriginalWindows.lua or OriginalBuilt.lua
cut out.
flow.py calls options_shown, tab_built_held, journey and fight after flow_original.py's options_hold.
"""
from loader import txt


def _lines(x):
    return txt(x).split("\n")


class Held:
    def __init__(self, f):
        self.f = f

    def options_shown(self, c, step):
        """Questie's options page first shown while the key is held: its OnShow (HeaderFont.lua) turns its
        words English, and they are Ukrainian again on release. Mutant: O.Shown cut."""
        f = self.f
        for cut in (False, True):
            keyed, english, half, font, back, n = c.F.optionsShown(cut)
            ok = keyed >= 5 and english == keyed and half == 0 and font == 0 and back == n
            detail = (f"{english}/{keyed} keyed labels English, {half} half, {font} not in a Cyrillic font, "
                      f"{back}/{n} Ukrainian again")
            if cut:
                f.check(f"{step}: page shown while held check fails with Shown cut (mutant)", not ok, detail)
            else:
                f.check(f"{step}: options page shown while held is English, Ukrainian after", ok, detail)
        # The window itself opened while held: its search hint, only the ShowFrame hook reaches it.
        for cut in (False, True):
            n, english, back = c.F.windowHeld(cut)
            ok = n >= 1 and english == n and back == n
            detail = f"{english}/{n} hints English while held, {back}/{n} Ukrainian after"
            if cut:
                f.check(f"{step}: window opened while held check fails with the ShowFrame hook cut (mutant)",
                        not ok, detail)
            else:
                f.check(f"{step}: window opened while held: its hint English, Ukrainian after", ok, detail)

    def tab_built_held(self, c, step):
        """A page of Questie's own window first built while the key is held (the owner, 2026-12-03): Questie
        builds it once, in English then. On release its words are Ukrainian again, in a Cyrillic font, left
        shown and hidden, and so are its hover tooltips, which Questie reads from the control's item (lesson
        71). Mutants: O.Restore cut (the old release), O.UkrainianItem cut (tooltips stay English)."""
        f = self.f
        for hidden, cut, what in ((False, None, "left shown"), (True, None, "hidden before release"),
                                  (False, "restore", "Restore cut (mutant)"),
                                  (False, "items", "item write-back cut (mutant)")):
            got = c.F.tabBuiltHeld(hidden, cut)
            if not got or got[0] is None:
                f.check(f"{step}: a page built while held, {what}: an unbuilt popup tab to test with", False, str(got))
                return
            key, held, english, boxes, uk, held_tips, tip_en, tip_uk = got
            ok = (held >= 5 and english == 0 and boxes == 0 and uk >= 5
                  and held_tips >= 1 and tip_en == 0 and tip_uk >= 1)
            detail = (f"tab {txt(key)}: {held} English while held; after release {english} English with ours, "
                      f"{boxes} Cyrillic in a font without it, {uk} Ukrainian; tooltip lines {held_tips} English "
                      f"while held, after {tip_en} English, {tip_uk} Ukrainian")
            if cut:
                f.check(f"{step}: page built while held check fails, {what}", not ok, detail)
            else:
                f.check(f"{step}: page built while held, {what}: Ukrainian after release", ok, detail)

    def journey(self, c, step):
        """A Journey stand-in (QuestieJourneyFrame.frame) with our NPC and item names between Questie's marks
        ("[12] ", " [ 3/7 ]"): English while held, whole; a name two NPCs share with different English and
        a Ukrainian of two Questie keys stay Ukrainian (lesson 23); a name two ids share with one English
        turns English. Open before the key and shown while held (the Journey's toggle).
        Mutants: the name table cut, a shared name taking its first id's English, Shown cut."""
        f = self.f
        runs = [("open", None, "open before the key"), ("open", "names", "names cut (mutant)"),
                ("open", "first", "first id's English (mutant)"), ("toggle", None, "shown while held"),
                ("toggle", "shown", "shown while held, Shown cut (mutant)")]
        for mode, cut, what in runs:
            got = c.F.journeyHold(mode, cut)
            if not got or got[0] is None:
                f.check(f"{step}: Journey {what}, a published NPC and item to test with", False, str(got))
                return
            held, _, up, want, uk = (_lines(x) for x in got)
            ok = held == want and up == uk
            detail = f"held {held!r} want {want!r} / let go {up!r}"
            if cut:
                f.check(f"{step}: Journey check fails, {what}", not ok, detail)
            else:
                f.check(f"{step}: Journey {what}: names English with marks, shared ones kept, Ukrainian after",
                        ok, detail)

    def fight(self, c, step):
        """The Journey shown while held in a fight: no walk in it (lesson 36), the words turn English once
        the fight ends with the key still held; let go before the end, they stay Ukrainian."""
        f = self.f
        got = c.F.journeyHold("fight", None)
        if not got or got[0] is None:
            f.check(f"{step}: fight, a published NPC and item to test with", False, str(got))
            return
        during, after, up, want, uk = (_lines(x) for x in got)
        f.check(f"{step}: shown while held in a fight: Ukrainian in it, English after, Ukrainian on release",
                during == uk and after == want and up == uk, f"in {during!r} after {after!r} up {up!r}")
        during, after, up, _, uk = (_lines(x) for x in c.F.journeyHold("fight-let-go", None))
        f.check(f"{step}: shown in a fight, key let go before it ends: stays Ukrainian",
                during == uk and after == uk and up == uk, f"in {during!r} after {after!r}")
