"""Questie 12.22's rebuilt Journey window and its hints (UADD_Questie/OriginalJourney.lua), the real ones.

The window is Questie's own frame (QuestieJourneyFrame, no .frame inside), its lists reuse their rows, and its
labels are in game fonts, so ours goes on them (UADD_Questie/JourneyFont.lua). The hints are the game's HelpTip frames, found again only by
parent and text. Checked: our Ukrainian there has no boxes; the show-original key turns the shown window and a row
filled while it is held English, and all of it Ukrainian again; a language change leaves one hint, never two;
another addon's hint and the font of the pool's frames are not touched; off leaves no hint of ours behind.

Alone: python3 tools/harness/flow_questie_journey.py [--prove] (each mutant cuts one fix, and its step must fail).
Called by flow.py on the first login's game, after everything else of it.
"""
import os

from loader import read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
LUA = ("flow_questie_lists.lua", "flow_questie_journey.lua")
OTHER = "Wobbly gizmo tip"


def _cyr(s):
    return any("\u0400" <= ch <= "\u04ff" for ch in s)


def _tips(c):
    text, n, box, font = c.F.J.Tips()
    return [x for x in txt(text).split("\n") if x], int(n), int(box), int(font)


def _texts(c):
    uk, n, box, uks, ens = c.F.J.Texts()
    return int(uk), int(n), int(box), txt(uks), txt(ens)


def run(f, c, step="journey"):
    for name in LUA:
        c.lua.execute(read_text(os.path.join(HERE, name)))
    F, J = c.F, c.F.J

    # The hint at the minimap button, up since the login: it follows the key with the window closed.
    J.Entry()
    J.Other(OTHER)
    first = _tips(c)
    F.key("SHIFT", True); F.wait(0.3)
    held = _tips(c)
    F.key("SHIFT", False); F.wait(0.3)
    back = _tips(c)
    f.check(f"{step}: a hint: one, Ukrainian; one, English while held; the first again after",
            [first[1], held[1], back[1]] == [1, 1, 1] and _cyr(first[0][0]) and not _cyr(held[0][0])
            and back[0] == first[0], f"{first[0]} / {held[0]} / {back[0]}")

    # The key let go in a fight (Questie closes the window then, not the hint): the hint follows once it ends.
    F.key("SHIFT", True); F.wait(0.3)
    J.Fight(True)
    F.key("SHIFT", False); F.wait(0.3)
    fight = _tips(c)
    J.Fight(False); F.wait(2.5)
    f.check(f"{step}: let go in a fight: the hint untouched in it, Ukrainian after",
            not _cyr(fight[0][0]) and _tips(c)[0] == first[0], f"{fight[0]} / {_tips(c)[0]}")

    # The window open before the key.
    f.check(f"{step}: Questie's window opens", J.Open("quests"))
    uk, n, box, uks, _ = _texts(c)
    f.check(f"{step}: its texts Ukrainian, no boxes", uk >= 20 and box == 0, f"{uk} of {n}, {box} boxes")
    F.key("SHIFT", True); F.wait(1.2)
    huk, hn, _, left, _ = _texts(c)
    f.check(f"{step}: held: the open window is English", hn == n and huk == 0, f"{huk} of {hn}: {left[:200]}")
    hplace, _, _, _ = (txt(x) for x in J.PlaceIn())
    J.Scroll(0.2); F.wait(0.6)
    one = _texts(c)
    J.Scroll(0.4); F.wait(0.6)
    two = _texts(c)
    f.check(f"{step}: held: rows the list fills again are English", one[0] == two[0] == 0 and one[4] != two[4],
            f"{one[0]}, {two[0]}: {(one[3] + two[3])[:200]}")
    J.Scroll(0); F.wait(0.6)
    F.key("SHIFT", False); F.wait(1.2)
    buk, bn, bbox, buks, _ = _texts(c)
    f.check(f"{step}: let go: the same Ukrainian as before, no boxes", buks == uks and bbox == 0,
            f"{buk} of {bn}, {bbox} boxes ({txt(J.boxed)}): {buks[:200]}")

    place, zone_en, zone_uk, _ = (txt(x) for x in J.PlaceIn())
    tail = "    6.5, 73.6"
    f.check(f"{step}: where an NPC is: the zone in the language of the words around it",
            place == zone_uk + tail and hplace == zone_en + tail, f"{place!r}, held {hplace!r}")

    # Opened while held, by the window's own call and by a click on the other side tab; let go with it shown.
    J.Close()
    F.key("SHIFT", True); F.wait(0.3)
    J.Open("quests"); F.wait(0.6)
    ouk, on, _, left, _ = _texts(c)
    f.check(f"{step}: opened while held: English", on >= 20 and ouk == 0, f"{ouk} of {on}: {left[:200]}")
    F.key("SHIFT", False); F.wait(1.2)
    f.check(f"{step}: opened while held, let go: Ukrainian", _texts(c)[3] == uks, _texts(c)[3][:200])

    # A tab first built while held, and a hint that tab does not bring up to date itself.
    J.SeenAllBut("settings")
    F.key("SHIFT", True); F.wait(0.3)
    J.Open("history"); F.wait(0.6)
    huk, hn, _, left, _ = _texts(c)
    tip = _tips(c)
    F.key("SHIFT", False); F.wait(1.2)
    after, atip = _texts(c), _tips(c)
    f.check(f"{step}: a tab built while held: English, Ukrainian after, no boxes",
            hn >= 3 and huk == 0 and after[0] >= 2 and after[2] == 0, f"{huk} of {hn}: {left[:150]} / {after[0]}: {after[3][:150]}")
    f.check(f"{step}: a hint on that tab follows the key", tip[1] == atip[1] == 1 and not _cyr(tip[0][0])
            and _cyr(atip[0][0]), f"{tip[0]} / {atip[0]}")

    # The window for a note: every text is set once, at its build.
    uk, n, box, uks, ens = c.F.J.Note()
    f.check(f"{step}: the note window: Ukrainian, no boxes", int(uk) >= 4 and int(box) == 0,
            f"{int(uk)} of {int(n)}, {int(box)} boxes ({txt(J.boxed)}): {txt(uks)[:200]} / {txt(ens)[:100]}")
    c.F.J.Note()

    # The History list: Questie makes it again only for a new entry, so one made while held must not stay English.
    J.Live(5)
    J.Refresh()
    plain = _texts(c)
    F.key("SHIFT", True); F.wait(0.3)
    J.Level(); J.Refresh(); F.wait(0.6)
    held_list = _texts(c)
    F.key("SHIFT", False); F.wait(1.2)
    after = _texts(c)
    f.check(f"{step}: a list made while held: English, all of it Ukrainian after",
            plain[0] >= 8 and held_list[0] == 0 and after[0] >= plain[0] and after[2] == 0,
            f"{plain[0]} of {plain[1]} / {held_list[0]} / {after[0]} of {after[1]}: {after[4][:300]}")
    F.key("SHIFT", True); F.wait(0.3)
    J.Level(); J.Refresh(); F.wait(0.6)
    J.Open("quests"); F.key("SHIFT", False); F.wait(1.2)
    J.Open("history"); F.wait(0.6)
    again = _texts(c)
    f.check(f"{step}: a list made while held, seen again later: Ukrainian, no entry added by us",
            again[0] >= after[0] and int(J.Entries()) == 7, f"{again[0]} of {again[1]}, {J.Entries()} entries: {again[4][:200]}")

    f.check(f"{step}: another addon's hint left alone", J.OtherUp(OTHER))
    tips = [first, held, back, tip, atip]
    f.check(f"{step}: hints: no boxes, the pool's frames keep the game's font",
            all(t[2] == t[3] == 0 for t in tips), str([t[2:] for t in tips]))
    f.no_errors(c, step)


def off(f, c, step="journey, off"):
    """After "/uadd questie off": Questie's next look shows its English hint, and ours goes."""
    before = _tips(c)
    c.slash("questie off")
    c.F.J.Update()
    now = _tips(c)
    f.check(f"{step}: one hint, English, ours gone", before[1] == 1 and _cyr(before[0][0]) and now[1] == 1
            and not _cyr(now[0][0]), f"{before[0]} / {now[0]}")
    # Labels first made after the off: Questie keeps the names we gave it until /reload, so they need our font too.
    c.F.J.Open("quests"); c.F.J.Click(); c.F.J.Refresh(); c.F.wait(0.6)
    c.F.J.Scroll(0.3); c.F.wait(0.6)
    now = _texts(c)
    f.check(f"{step}: a name still Ukrainian on a label made since: no boxes", now[1] >= 20 and now[0] >= 1
            and now[2] == 0, f"{now[:3]} ({txt(c.F.J.boxed)}): {now[3][:200]}")
    f.no_errors(c, step)


MUTANTS = {
    "relist": ("if ok and stale then pcall(Relist, original) end", "", "journey: a list made while held"),
    "entry": ("    journey[n + 1] = nil\n", "", "journey: a list made while held, seen"),
    "shape": ('return type(j.GetObjectType) == "function" and j or nil', "return nil", "journey: held: the open"),
    "refresh": ("        Refresh()\n        Hint()", "        Hint()", "journey: opened while held, let go"),
    "look": ("    if f and not InCombatLockdown() then O.Shown(f) end\n", "", "journey: held: rows"),
    "again": ("was and was[2] == text", "was", "journey: held: rows", "OriginalWindows.lua"),
    "place": ("            return ok and now or text, ...", "            return text, ...", "journey: where an NPC is"),
    "birth": ("    Take(f)\nend\n\nlocal function OnNewFrame", "end\n\nlocal function OnNewFrame", "journey: its texts",
              "JourneyFont.lua"),
    "button": ("U.SafeCall(OnControl, parent)", "", "journey: the note window", "JourneyFont.lua"),
    "off": ("    if IsFs(fs) then Track(fs", "    if active and IsFs(fs) then Track(fs", "journey, off: a name", "ControlFont.lua"),
    "hint": ("        Refresh()\n        Hint()", "        Refresh()", "journey: a hint: one"),
    "hide": ("if old and old.text ~= text then", "if false then", "journey: a hint: one"),
    "foreign": (" or not U.CalledFrom(FROM)", "", "journey: another addon's hint"),
}


def run_checks():
    import flow
    f = flow.Flow()
    c = f.start()
    f.collect(c)
    c.seen_errors = len(c.errors())
    run(f, c)
    off(f, c)
    return f.checks, f.facts


def prove():
    import loader
    from flow_controls import _cut
    good = True
    for name, (old, new, step, *where) in MUTANTS.items():
        plain, loader.read_text = _cut(old, new, *(where or ("OriginalJourney.lua",)))
        try:
            cs, _ = run_checks()
        finally:
            loader.read_text = plain
        failed = [f"{x.name[:60]} [{str(x.detail)[:120]}]" for x in cs if x.name.startswith(step) and not x.ok]
        good = good and bool(failed)
        print(("proof ok  " if failed else "PROOF BAD ") + f"questie journey {name}: " + "; ".join(failed)[:300])
    return good


if __name__ == "__main__":
    import sys
    cs, _ = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    good = all(x.ok for x in cs) and ("--prove" not in sys.argv or prove())
    sys.exit(0 if good else 1)
