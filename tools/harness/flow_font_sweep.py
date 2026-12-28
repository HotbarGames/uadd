"""Flow: another addon puts a Latin font on every font object, ours too (docs/LESSONS18.md lesson 114). The core alone.

An addon's font setting loops over GetFonts() and calls SetFont on each object. A text follows its object live
(wow_fontlive.lua), so all our Ukrainian turned into boxes, in every module. The sweep here is our own small code
(flow_font_sweep.lua), with a stand-in module: labels on a game's, an addon's Latin and an addon's Cyrillic object, a
short and a long text, a tooltip line, a file set by hand, CharFix's object, a button in each state.

  1. The font changed with our texts on screen: no box at once, before one frame passed; a text on the addon's own
     Cyrillic object within a frame. Our size and flags stay.
  2. Off after it: each text and button its own object, with the file that object has now.
  3. The setting on at login: the sweep before our first text, and again over it.
  4. A change no hook sees: read back when a kept copy is used again, and by the look once a second.
  5. The addon sets it again and again: one put-back per call, no nesting, few redraws, and an end.
  6. The addon guards its font the same way and wins: our texts go English, never boxes; an end too.
  7. A module's own named object. 8. In a fight.
  9. hooksecurefunc does nothing on a font object: labels, long texts, tooltip lines, a game menu's row and each state
     of a button are ours again within about a second, in a fight too.
 10. The redraw's gap is short again after a calm minute. 11. An object lost to the addon's guard: tried again later.
 12. Nobody sets a font: one read an object a second, no sets. 13. The sweep over a real module's windows (GTFO's).
 14. A text on the addon's own Cyrillic font, first swept in a fight (AceFont's, the walker's, a tooltip's, one with a
     file set by hand, one shown later; a secure button's waits), then held, off, and saved by a module.
 15. A new such text after 7 font changes. 16. A SetFont that throws; no flags read back. 17. 4000 such texts: cost, a
     little a frame, the shown ones first, the hidden ones too. 18. Such a text with a file or size set by hand over its
     object, then Latin; our loan back once its object draws again. 19. The box guard first on such a text.
 20. A closed window opened right after a sweep. 21. The object's own file by hand, then a Latin one.
 22. 3000 such texts, the font changed at several moments of the give-back, a fight too: the last readable in 2 s.
 23. A file by hand on one text, one the glyph table knows or not: ours in the same call; off: that file. 24. The game's
     Latin file on a game family's text. 25. A size slider; a font set in the frame of our take. 26. An addon's own hook
     that sets its font back; 100 texts set each frame. 27. A secure frame's text in a fight, a forbidden one, a secret
     text, a throw of ours, off and on 100 times. (Steps 18 and 21 set the font past that hook.)
 28. The game's Latin file on an addon's own object is no family with a Cyrillic member; every game font of the client's
     is. 29. One object of the addon's changed alone. The core hooks such an object (OwnFont.lua): 14 runs with that hook
     and without it; 15, 19, 20 and 22 without it, as only the client shows that it runs.
 30. Many sizes by hand use up none of our 64 font objects. 31. A module's own font hook that runs after the core's.
 32. A window shown later in the addon's same click. 33. A text Ukrainian only after its font went Latin. 34. A new size,
     outline or font of the addon's after ours was lent: ours takes it, and off gives the newest.
 35, 36. A font with our letters, seconds later one without: the walker's, AceFont's and U.CyrFix's old records are stale.
 37. The key held right after such a pick: the record of a text ours stays on is kept, for off.
  * Mutants (--prove): each step fails with its part of the fix cut out of the core.

Run alone: python3 tools/harness/flow_font_sweep.py [--prove]
"""
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import boxes  # noqa: E402
import client_facts  # noqa: E402
import flow_gtfo  # noqa: E402
import session  # noqa: E402
from flow import Check  # noqa: E402
from flow_button import _step  # noqa: E402
from flow_font_sweep_cuts import LATER  # noqa: E402
from flow_pawn_game import errors  # noqa: E402
from loader import Addon, Client, lua_str, read_text, txt  # noqa: E402
from prove_part import part  # noqa: E402

LUA = ("flow_button.lua", "menu_compositor.lua", "flow_font_sweep.lua", "flow_font_sweep_more.lua",
       "flow_font_sweep_own.lua", "flow_font_sweep_own2.lua", "flow_font_sweep_hand.lua", "flow_font_sweep_obj.lua",
       "flow_font_sweep_new.lua", "flow_font_sweep_turn.lua")
MODULES = ("UADD_OpenMap", "UADD_Auctionator", "UADD_DialogueUI", "UADD_DungeonJournal")     # step 31: their Fonts.lua


def families():
    """The game's font objects (client_facts.py) and those ClassicUA puts its own file on (its fonts.lua, when here)."""
    p = os.path.join(session.addons_dir(), "ClassicUA", "scripts", "fonts.lua")
    more = re.findall(r'\bname="(\w+)"', read_text(p)) if os.path.isfile(p) else []
    return sorted(client_facts.game_families() | set(more))


def game(step, cut=None, cuts=None):
    c = Client([Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR)], None, "enUS")
    c.H.glyphWidths = True              # before the start: the box guard measures each file once
    if cut:
        c.H.boxQuiet = True             # a mutant's boxes are its point, not a finding
    for f in LUA:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    M = c.H.btn
    M.hookDead = step is dead
    # the hook on the addon's own object: only the client proves it, so these run without
    M.ownDead = step in (own_fight, own_later, own_guard, own_opened, own_turn)
    M.families = lua_str("\n".join(families()))
    file, old, new = (cuts or {}).get(cut, ("", "", ""))
    M.modFonts = c.lua.table()
    for name in MODULES if step is mod_order else ():
        code = read_text(os.path.join(session.REPO, name, "Fonts.lua"))
        if file == name + ":Fonts.lua" and old in code:
            code, M.wasCut = code.replace(old, new, 1), True
        M.modFonts[lua_str(name)] = lua_str(code)
    for name, (file, old, new) in (cuts or {}).items():
        M.addCut(lua_str(name), lua_str(file), lua_str(old), lua_str(new))
    M.cut = lua_str(cut) if cut else None
    c.start()
    c.H.pump(20)
    return c, M


shown = _step("1 the font changed with our texts on screen: no box, at once", "sweepShown")
off = _step("2 off after it: the addon's own fonts as they are now", "sweepOff")
login = _step("3 the setting on at login: before our first text and after it", "sweepLogin")
read_back = _step("4 a kept copy is read back before it is used again", "sweepReadBack")
tick = _step("4 a change no hook sees: ours back within a second", "sweepTick")
fight = _step("5 set again and again: one put-back each, no nesting, few redraws", "sweepFight")
lost = _step("6 the addon's own guard wins: English, never boxes, and an end", "sweepLost")
adopt = _step("7 a module's own named object", "sweepAdopt")
combat = _step("8 in a fight: at once; the redraw after it", "sweepCombat")
dead = _step("9 the hook dead: every kind of text on screen ours again in a second, in a fight too", "sweepDead")
gap = _step("10 the redraw's gap is short again after a calm minute", "sweepGap")
retry = _step("11 one object lost: few tries, then ours again", "sweepRetry")
cost = _step("12 nobody sets a font: a read an object a second, no sets", "sweepCost")
landed = _step("13 a real module (GTFO's), its windows shown: no box, at once", "sweepLanded")
own_fight = _step("14 the addon's own Cyrillic font, first swept in a fight; held, off, saved by a module", "ownFight")
own_later = _step("15 a new text on it after 7 font changes: a moment, not minutes", "ownLater")
own_odd = _step("16 a SetFont that throws is lost and tried again; no flags read back", "ownOdd")
own_cost = _step("17 4000 such texts: few reads a second; after a sweep a little a frame, shown ones first", "ownCost")
own_hand = _step("18 a file by hand over the addon's Cyrillic object; the loan back when that object draws again", "ownHand")
own_guard = _step("19 the box guard first on such a text: its own font still back with the English", "ownGuard")
own_opened = _step("20 a closed window of 300 such texts, opened right after a sweep outside a fight", "ownOpened")
own_same = _step("21 the object's own file by hand, then a Latin one by hand", "ownSame")
own_turn = _step("22 3000 such texts, the font changed while theirs goes back: how long till the last", "ownTurn")
hand_file = _step("23 a file by hand on one text, known or not: ours in the same call; off: that file", "handFile")
hand_friz = _step("24 the game's Latin file by hand on a text of a game family", "handFriz")
hand_slider = _step("25 a size slider: 200 sizes, never given up", "handSlider")
hand_gap = _step("25 a font set in the frame of our take, before the hook is on", "handGap")
hand_fight = _step("26 an addon's own hook sets its font back inside our call: an end, no box", "handFight")
hand_every = _step("26 100 texts, the font set by hand each frame: a bounded cost, no box", "handEvery")
hand_odd = _step("27 a secure frame in a fight, a forbidden one, a secret text, a throw, off and on 100 times", "handOdd")
own_live = _step("14 again with the hook on that font: no box, at once", "ownFight")
obj_family = _step("28 the game's Latin file on an addon's own object: no family, ours at once", "objFamily")
obj_alone = _step("29 an addon's own object changed alone: its shown texts at once, the rest a little a frame", "objAlone")
hand_objects = _step("30 180 sizes by hand: no font object of ours for each, new texts still get ours", "handObjects")
mod_order = _step("31 a module's font hook after the core's (4 modules' Fonts.lua): off gives the addon's font", "modOrder")
new_shown = _step("32 its window shown later in the same click: no box in it", "newShown")
new_text = _step("33 empty or English when its font went Latin, Ukrainian later: ours at once", "newText")
new_font = _step("34 a new size or font after ours was lent: ours at it, off gives the newest", "newFont")
turn_picks = _step("35 a font with our letters, seconds later a Latin one; 3 rounds, a fight, the key held", "turnPicks")
turn_hand = _step("36 that font by hand over a Latin one by hand; one state of a button only", "turnHand")
turn_held = _step("37 the key held right after such a pick, later off: its own font, none of ours by hand", "turnHeld")
STEPS = (shown, off, login, read_back, tick, fight, lost, adopt, combat, dead, gap, retry, cost, own_fight, own_live,
         own_later, own_odd, own_cost, own_hand, own_guard, own_opened, own_same, own_turn, hand_file, hand_friz,
         hand_slider, hand_gap, hand_fight, hand_every, hand_odd, obj_family, obj_alone, hand_objects, mod_order,
         new_shown, new_text, new_font, turn_picks, turn_hand, turn_held)


def run_checks():
    """Every check of this file, each step in its own game. Returns (checks, facts)."""
    checks, facts = [], {}

    def check(name, ok, detail=""):
        checks.append(Check("fontsweep: " + name, bool(ok), str(detail)))
    for step in STEPS:
        c, M = game(step)
        step(check, c, M)
        errors(c, check, "step " + step.__name__)
        if step is fight:
            facts["minute of sweeps"] = {k: int(M.fight[k]) for k in ("sets", "draws", "deep")}
        if step is dead:
            facts["the hook dead, boxes at most"] = [txt(x) for x in c.lines(M.dead)]
        if step is cost:
            facts["reads a second"] = f"{M.cost:.1f} for {int(M.objects)} objects"
        if step is own_cost:
            facts["4000 own-font texts"] = {k: round(float(M.own[k]), 2) for k in
                                            ("quiet", "reads", "sweep", "frame", "sets", "shown", "hidden", "after")}
        if step is own_opened:
            facts["300 hidden texts, frames of boxes"] = [int(M.opened[i]) for i in (1, 2)]
        if step is hand_every:
            facts["100 texts set by hand, 60 frames"] = {k: round(float(M.every[k]), 1) for k in ("ms", "plain", "saves")}
        if step is own_turn:
            facts["3000 texts, the last readable after"] = f"{float(M.turn):.2f} s ({txt(M.turns)})"
    c = flow_gtfo.shown()
    for f in LUA:
        c.lua.execute(read_text(os.path.join(HERE, f)))
    landed(check, c, c.H.btn)
    errors(c, check, "step " + landed.__name__)
    facts["texts of a real module"] = int(c.H.btn.landed)
    return checks, facts


# ── Mutants: each cuts one part of the fix out of the core; its step must fail ───────────────────────────────────

CUTS = {
    "hook": ("UADD:FontObject.lua", "pcall(hooksecurefunc, o, m, OnSet)", "do end", shown),
    "loginhook": ("UADD:FontObject.lua", "pcall(hooksecurefunc, o, m, OnSet)", "do end", login),
    "button": ("UADD:ButtonFont.lua", "U.KeepFont(mine, path, size, flags)",
               "(mine:SetFont(path, size, flags) or U.IsCyrFont((mine:GetFont())))", shown),
    "alt": ("UADD:CharFix.lua", "U.KeepFont(o, path, size, flags)", "o:SetFont(path, size, flags)", shown),
    "redraw": ("UADD:FontObject.lua", "    U.TellAgain()  ", "    do end  ", combat),
    "readback": ("UADD:Font.lua", "U.KeptFont(o)", "true", read_back),
    "tick": ("UADD:Guard.lua", "pcall(U.FontTick)", "do end", tick),
    "gap": ("UADD:FontObject.lua", "math.min(gap * 2, GAP_MAX)", "0", fight),
    "busy": ("UADD:FontObject.lua", "    p.busy = true\n", "", lost),
    "lost": ("UADD:FontObject.lua", "elseif p.lost then return else p.lost = true end", "else return end", lost),
    "adopt": ("UADD:FontObject.lua", "        U.SafeCall(Adopt)\n", "", adopt),
    "combat": ("UADD:FontObject.lua", "    if U.AfterCombat(Redraw) then return end\n", "", combat),
    "deadtick": ("UADD:Guard.lua", "pcall(U.FontTick)", "do end", dead),
    "deadfirst": ("UADD:FontObject.lua", "for o, p in pairs(pins) do", "for o, p in next, { [next(pins)] = pins[next(pins)] } do",
                  dead),                                                                # the look at one object only
    "calm": ("UADD:FontObject.lua", "    if calm then gap, nextAt = GAP, 0 end\n", "", gap),
    "calmlast": ("UADD:FontObject.lua", "gap, nextAt = GAP, 0", "gap = GAP", gap),
    "own": ("UADD:OwnFont.lua", "    Note(fs, o or EACH)\n    return true", "    return true", own_fight),
    "ownframe": ("UADD:FontObject.lua", "U.SafeCall(U.OwnFonts, true)", "do end", own_fight),
    "owntick": ("UADD:FontObject.lua", "    U.SafeCall(U.OwnFonts, queued", "    U.SafeCall(tostring, queued", own_fight),
    "owneach": ("UADD:OwnFont.lua", "or o == EACH and all then", "then", own_fight),
    "ownsecure": ("UADD:OwnFont.lua", "return not Waits(fs)", "return true", own_fight),
    "ownsave": ("UADD:OwnFont.lua", "    local was = lent[fs]\n", "    local was = nil\n", own_fight),
    "ownback": ("UADD:OwnFont.lua", "    U.CyrUnfix(fs, lent)\n", "", own_fight),
    "ownhidden": ("UADD:OwnFont.lua", "Put(hidden, fs) return false end", "return false end", own_fight),
    "ownhiddenall": ("UADD:OwnFont.lua", "Put(hidden, fs) return false end", "return false end", own_cost),
    "ownfixes": ("UADD:OwnFont.lua", "= 100, 400, 60, 500, {}", "= 100, 99999, 99999, 500, {}", own_cost),
    "ownfirst": ("UADD:OwnFont.lua", "if not late and not U.Secret(v) and not v then", "if false then", own_cost),
    "ownsize": ("UADD:OwnFont.lua", " or math.abs((tonumber(at) or 0) - (tonumber(size) or 0)) >= 0.5 then", " then",
                own_same),
    "ownfile": ("UADD:OwnFont.lua", "if Low(p) ~= Low(file) or", "if not U.IsCyrFont(p) or", own_same),
    "ownanew": ("UADD:OwnFont.lua", "            U.OwnCyr(fs)                              -- noted anew", "            -- noted anew",
                own_same),
    "ownreturn": ("UADD:OwnFont.lua", "not (was.own or was.byhand) and Draws(o) then", "false then", own_hand),
    "ownace": ("UADD:AceFont.lua", "if not rec[fs] then UADD.OwnCyr(fs) end", "do end", own_fight),
    "ownwalk": ("UADD:Walk.lua", "else pcall(U.OwnCyr, fs) end", "end", own_fight),
    "owntip": ("UADD:Lines.lua", "not U.OwnCyr(fs)", "not U.IsCyrFont((fs:GetFont()))", own_fight),
    "ownlater": ("UADD:FontObject.lua", "        U.SafeCall(U.OwnFonts, true)",
                 "        if InCombatLockdown() then U.SafeCall(U.OwnFonts, true) end", own_later),
    "ownopened": ("UADD:FontObject.lua", "        U.SafeCall(U.OwnFonts, true)",
                  "        if wait > 0 or InCombatLockdown() then U.SafeCall(U.OwnFonts, true) end", own_opened),
    "ownguard": ("UADD:BoxGuard.lua", "local ok, own = pcall(U.OwnRepair, fs)", "local ok, own = false", own_guard),
    "ownsame": ("UADD:OwnFont.lua", "Turn(false, SLICE / 2)", "SLICE / 2", own_same),
    "owndraws": ("UADD:OwnFont.lua", "    draws = {}                                        -- the font", "    -- the font",
                 own_turn),
    "ownslow": ("UADD:OwnFont.lua", "= 100, 400, 60, 500, {}", "= 100, 400, 20, 500, {}", own_turn),
    "ownslice": ("UADD:OwnFont.lua", "= 100, 400, 60, 500, {}", "= 9999, 400, 60, 500, {}", own_cost),
    "ownvisible": ("UADD:OwnFont.lua", "    if not now then Opened() end\n", "", own_opened),
    "objburst": ("UADD:OwnFont.lua", "= 100, 400, 60, 500, {}", "= 100, 400, 60, 60, {}", obj_alone),
    "throws": ("UADD:FontObject.lua", "local ok, yes = pcall(PutFile, o, p)", "local ok, yes = true, PutFile(o, p)", own_odd),
    "flags": ("UADD:FontObject.lua", '(flags or "") == p.how', "flags == p.how", own_odd),
    "retry": ("UADD:FontObject.lua", " or ticks % RETRY == 0", "", retry),
    "tries": ("UADD:FontObject.lua", "if not p.lost or ticks % RETRY == 0 then", "if true then", retry),
    "hair": ("UADD:FontObject.lua", "< 0.05", "== 0", cost),
    "handunknown": ("UADD:Hooks.lua", "U.CharFix.Decode(c)) ~= true", "U.CharFix.Decode(c)) == false", hand_file),
    "handnote": ("UADD:OwnFont.lua", "    if U.Hooks then U.Hooks.Font(fs) end\n", "", hand_file),
    "handown": ("UADD:Hooks.lua", "if U.OwnHand then", "if false then", hand_file),
    "handback": ("UADD:Hooks.lua", "if was then was.byhand = true H.ByHand(fs) end", "if was then H.ByHand(fs) end", hand_file),
    "handfamily": ("UADD:Hooks.lua", "if not hand and U.Glue", "if U.Glue", hand_friz),
    "handframe": ("UADD:Hooks.lua", "if frame[fs] ~= now then", "if false then", hand_slider),
    "handlook": ("UADD:Hooks.lua", '        if what == "look" then OnFont(fs, true) end\n', "", hand_gap),
    "handshared": ("UADD:Hooks.lua", '        if type(set) == "function" then', "        if false then", hand_fight),
    "handcap": ("UADD:Hooks.lua", "if n > MAX then", "if false then", hand_fight),
    "handhalf": ("UADD:Hooks.lua", "        tries[fs] = (tries[fs] or 0) + 2 ", "        do end ", hand_fight),
    "handsame": ("UADD:Hooks.lua", "if not (hand and was and H.Same(fs, was)) then", "if true then", hand_every),
    "handsameown": ("UADD:OwnFont.lua", "if hand and was and U.Hooks.Same(fs, was) and", "if false and", hand_every),
}
CUTS.update({k: (*v[:3], globals()[v[3]]) for k, v in LATER.items()})


def prove_one(name):
    """One cut: a fresh game without that part; its step must fail. Returns (good, the line to print)."""
    step = CUTS[name][3]
    c, M = game(step, cut=name, cuts={k: v[:3] for k, v in CUTS.items()})
    said = []
    ok = step(lambda n, good, detail="": said.append(detail), c, M)
    was = bool(M.wasCut)
    good = was and ok is False
    return good, (("ok    " if good else "FAIL  ") + f"cut {name}: cut={was}, step {step.__name__} ok={ok}  "
                  + " ".join(str(x) for x in said)[:160])


def prove(args=()):
    """Every cut or one part of them ("1/2"), 4 at a time (one by one they were too slow for tools/test_prove.py in the
    push). Returns the exit code."""
    run = part(CUTS, args)
    with ProcessPoolExecutor(max_workers=4) as ex:
        res = list(ex.map(prove_one, run))
    for _, line in res:
        print(line)
    good = sum(1 for g, _ in res if g)
    print(f"{good}/{len(run)} cuts break their step")
    return 0 if good == len(run) else 1


if __name__ == "__main__":       # alone: python3 tools/harness/flow_font_sweep.py [--prove [1/2]]
    if "--prove" in sys.argv:
        sys.exit(prove(sys.argv[1:]))
    cs, fs = run_checks()
    cs += boxes.segment("fontsweep", lambda n, ok, detail="": Check("fontsweep: " + n, bool(ok), str(detail)))  # lesson 96
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail[:600]}]" if x.detail else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
