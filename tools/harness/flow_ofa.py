"""UADD_OneForAll on a stand-in for OneForAll (tools/harness/ofa: made-up English), steps in flow_ofa.lua
(13 in flow_ofa_tips.lua and flow_ofa_target.lua, 14 in flow_ofa_pages.lua).

Steps: 1 the walk is ours, in a Cyrillic font  2 the hold key gives the English, ours on release  3 off: English
(a redraw and a chat line too), on: ours  4 a window made later  5 a chat line with its prefix (OneForAll writes
to the chat window, not print)  6 a tooltip line from its files, the same line from other code stays English
7 a profile named like a word of ours stays as typed (lesson 13)  8 a map pin stays as it is  9 up to 5 real texts
of the installed addon (read at run time, never written down) show the module's own Ukrainian  10 OneForAll set to
another language: the module is off and says so  11 its Gear Planner and setup end page, made up (lesson 44):
labels set by hand at its own size, the search box's hint, a body signed "- Name"  12 texts it joins in code
(dots, money in a paragraph, a zone and coordinates): whole Ukrainian or whole English  13 its tooltip lines with a
head, a name or its OFA mark, a History row, the dungeon tracker: the same, English from other code and off
14 its kept hidden pages over the walker's 4000 frames, labels with a colon or in one colour, its tab bar laid
out again for our names (lesson 48)  15 its 6.3.0 pages (flow_ofa_gather.lua: Skill-Up Helper, Trainers, Favor
calculator): glued lines on a kept page shown later and its tooltip lines, whole Ukrainian or whole English; held the
English in our font, off in its own.  16 off, then on, with its window open (flow_ofa_reopen.lua): a kept page
walked from its own OnShow and a view built shown deep under the root are ours again by the module's own on, never
in combat.  18 (flow_ofa_pets2.lua) a small-caps title wider than its English, a zone too wide for its label, a Where to
tame row, a family list: ours whole or English whole.  19 (flow_ofa_rares.lua, lesson 50) Rare Tames' data in its
other forms: its tooltip's stat line, "...; teaches <ability> <rank>." sentences, a name alone and in another letter
case, the row's short words and its width.  20 (flow_ofa_labels.lua) labels built around one text of ours: a faction
standing with its numbers, the Gear Planner header (the player's name, its dot), a gear row's crafted source, its
item rows' names (lesson 56: by the row's entry, through the Item route; an unknown item and a label that is no row
English).  21 (flow_ofa_secure.lua, lesson 57) a secure button inside its window: pages opened after it ours, the
secure button's own label English, the box guard still wakes texts on such a frame.  22 (flow_ofa_recipes.lua, lessons
6, 13 again) its recipe page's glued lines (title, meta, a coloured template, a guild member) and the "Default" button beside
its own "Default" profile, its quest share popup's subtitle and row lines: whole Ukrainian or whole English, held,
off, on again.  23 (flow_ofa_chars.lua, lessons 6,
13, 31) its Characters page (the card, a row's two lines, rested XP, the bank line) and recipe page ("+ N offline", a
category and who knows it), built as the pinned code builds them: all ours whole Ukrainian, one unknown part whole
English; the card's realm kept as it is by its place, also one named like a text of ours; held, off, on again.
24 (flow_ofa_cards.lua, lessons 5, 31, 56; measured as step 21) its buff cards (a spell, a weapon's item, the weapon
line), its loot feed's skill-ups and its flight bar's place, each known by its frame: whole Ukrainian that fits, or
whole English; its zone line with no time under its clock up to its button (flow_ofa_flight.lua).
25 (flow_ofa_trainer.lua, lessons 5, 6, 9, 17, 31, 78; measured as step 21) its trainer window: the title's class
from the glossary, the rows' spell, rank, TP, talent, side and demon tails, a spell alone known by its row, the
footer's cost with its tail (" + ?" or none): whole Ukrainian that fits its room (the footer beside its legend as
drawn, also a long one swapped out of a refresh), or whole English; held, off, on again.
26 (flow_ofa_extras.lua, lessons 6, 9, 12, 20) its 6.9/6.10 lines: the flight reminder in chat, the XP rate, the
dock times (its window a root: held, off, on again), a node's skill, the plugins page and tooltip, the tooltip gate.
27 (flow_ofa_sets.lua, lessons 6, 13, 20, 56) its 6.11 gear sets: a slot tip's better item (Item route), the gear tip's
set line (the set as typed, only one the player has), the delete box and macro note, its Gear Sets page (a set's name,
a weight profile as typed by their place; its words ours): held, off, on again.
28 (flow_ofa_books.lua, lessons 6, 9, 12, 56) its 6.13.0 lines: the book tooltip's "<zone> - <subzone>" and server
flag, a book row's name (by its row's book, Item route), the quest prep window (a root) and its dungeon lines.
29 (flow_ofa_born.lua, lessons 2, 5, 45, 48; measured as step 21) its labels on game frames, outside its windows: the
world map's zone level ("Level 53 - 60", "Level 60") and the craft timer: ours whole in a Cyrillic font within its
room, held, off (its own font), on again; made-up English, a narrow room, the same shape from other code: English.
31 (flow_ofa_feed.lua, lessons 5, 56, 103; measured as step 21) its loot feed's item lines and its gold buttons' room.
32 (flow_ofa_playertip.lua, lessons 6, 18, 52, 60) its lines in a player's tooltip by the pinned code, new and written
over the same font strings; its map pins' and trainer row's lines.
33, 34 (flow_ofa_623.lua) a name whose source says "not now", asked again; its 6.23.0 gear set texts and Community page.
35 (flow_ofa_again.lua) the same question asked again; each kind of name that waits.
mutants(check) cuts one fix (MUTANTS, in flow_ofa_mut.py) out of the module in memory (CUT_LUA) and wants its step to fail;
they run with --prove (run.py runs the steps only).
"""
import gc
import os
import sys

import session
from loader import Addon, Client, lua_str, read_text, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from flow import Check  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE, TARGET = "UADD_OneForAll", "OneForAll"
STAND_IN = Addon(TARGET, os.path.join(HERE, "ofa", TARGET), session.FLAVOR)
LAST = 8                                     # the steps in the main game; 9 real texts; 10 its own game
WIDE = (21, 24, 25, 29, 30, 31)              # the steps measured by the letters drawn (game(widths=True))
CUR = {}                                     # the game now (step 30 hands it its cases)
OTHER = 'OneForAllDB = { language = "deDE", profiles = { Zorp = {} } }'

CUT_LUA = r"""
local H, cut = HARNESS, { wasCut = false }
H.ofacut = cut
local runFile = H.runFile
function H.runFile(addon, path, code)
    if (addon == "UADD_OneForAll" or addon == "UADD") and cut.file and path:sub(-#cut.file) == cut.file then
        local a, b = code:find(cut.old, 1, true)
        if a then code, cut.wasCut = code:sub(1, a - 1) .. cut.new .. code:sub(b + 1), true end
    end
    return runFile(addon, path, code)
end
"""

from flow_ofa_mut import CORE_CUTS, MUTANTS  # noqa: E402,F401
from flow_ofa_shapes import bis_shapes, born_shapes, gold_code, set_shapes, tip_code, tip_shapes  # noqa: E402


def module_there():
    return os.path.isfile(os.path.join(session.REPO, MODULE, MODULE + ".toc"))


def _addon(name):
    return Addon(name, os.path.join(session.REPO, name), session.FLAVOR)


def game(saved=None, cut=None, widths=False):
    """The stand-in, UADD and the module, started; saved: OneForAll's saved data as Lua; widths: the box guard
    measures by the letters drawn (H.glyphWidths, from the start). Returns (c, M, cut box)."""
    c = Client([STAND_IN, _addon("UADD"), _addon(MODULE)], {TARGET: saved} if saved else None, "enUS")
    c.lua.execute(CUT_LUA)
    box = c.H.ofacut
    if cut:
        box.file, box.old, box.new = (lua_str(x) for x in cut[:3])
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_target.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_tips.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_pages.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_gather.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_reopen.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_pets.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_pets2.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_rares.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_labels.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_secure.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_recipes.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_chars.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_cards.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_cardtitle.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_flight.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_trainer.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_extras.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_sets.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_books.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_born.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_room.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_playertip.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_623.lua")))
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_again.lua")))
    c.lua.execute(gold_code())
    c.lua.execute(tip_code())
    c.lua.execute(read_text(os.path.join(HERE, "flow_ofa_feed.lua")))
    CUR["c"] = c
    if widths:
        c.H.glyphWidths = True
    c.start()
    c.H.pump(20)
    return c, c.H.ofa, box


def room(M):
    """Step 30 (ofa_room.py): every OneForAll room, the module's answers judged by the client's glyph widths."""
    import glyph_table
    import ofa_room as OR
    name = "every OneForAll room fits by Fit.lua's rule (ofa_room.py)"
    table = glyph_table.load()
    if not table:
        return [(name, None, "SKIP: no glyph table (tools/data/client_glyphs.json)")]
    miss = OR.shapes()
    if miss is None:
        return [(name, None, "SKIP: OneForAll is not installed")]
    out = [("its rooms are built as the pinned code builds them (ofa_room.SHAPES)", not miss, str(miss)[:300])]
    g = OR.Glyphs(table)
    clock_w = g.width(OR.CLOCK, 14, OR.LATIN)
    cards, flights = OR.names()
    CUR["c"].lua.execute(OR.lua_cases(cards, flights, clock_w))
    got = M.roomRun()
    caps = {int(k): {"ours": bool(v.ours), "uk": txt(v.uk) if v.uk else None} for k, v in got.caps.items()}
    names = {txt(k): bool(v) for k, v in got.names.items()}
    res, count = OR.judge(g, {"caps": caps, "names": names}, cards, flights, clock_w)
    CUR["room"] = count
    return out + res


def results(M, n):
    if n == 30:
        return room(M)
    f = M.R.lang if n == 10 else M.R.gear if n == 11 else M.R.joined if n == 12 else M.R.tips if n == 13 \
        else M.R.pages if n == 14 else M.R.gather if n == 15 \
        else M.R.reopen if n == 16 else M.R.pets if n == 17 \
        else M.R.pets2 if n == 18 else M.R.rares if n == 19 \
        else M.R.labels if n == 20 else M.R.secure if n == 21 else M.R.recipes if n == 22 \
        else M.R.chars if n == 23 else M.R.cards if n == 24 else M.R.trainer if n == 25 \
        else M.R.extras if n == 26 else M.R.sets if n == 27 \
        else M.R.books if n == 28 else M.R.born if n == 29 else M.R.feed if n == 31 \
        else M.R.playertip if n == 32 else M.R.later if n == 33 else M.R.sets623 if n == 34 \
            else M.R.again if n == 35 else M.R[n]
    return [(txt(r[1]), r[2], txt(r[3]) if r[3] is not None else "") for r in f().values()]


def real_keys(check, M):
    name = "9 real texts of the addon show our data"
    try:
        import ofa_source
        rows, why = ofa_source.source(ofa_source.addon_dir())
    except Exception as e:  # noqa: BLE001
        return check(name, None, f"SKIP: addon not readable ({type(e).__name__})")
    n, bad = 0, []
    for row in rows or []:
        en = row[1]
        if any(ch in en for ch in "%|\n") or not en.strip():
            continue
        shown, want = M.real(lua_str(en))
        if not want:
            continue
        n += 1
        if txt(shown) != txt(want):
            bad.append(row[0])
        if n >= 5:
            break
    M.real(None)
    if not n:
        return check(name, None, f"SKIP: no plain real text ({why})")
    check(name, not bad, f"{n} real texts; wrong: {bad}")


def steps(check):
    c, M, _ = game()
    for n in range(1, LAST + 1):
        try:
            res = results(M, n)
        except Exception as e:  # noqa: BLE001
            check(f"{n} the step ran", False, str(e)[:300])
            continue
        for name, ok, detail in res:
            check(f"{n} {name}", ok, detail)
    real_keys(check, M)
    bis_shapes(check)
    tip_shapes(check)
    set_shapes(check)
    for name, ok, detail in results(M, 11):
        check(f"11 {name}", ok, detail)
    for n in (12, 13, 14, 15, 16, 17, 18, 19, 20, 22, 23, 26, 27, 28, 32, 33, 34, 35):
        for name, ok, detail in results(M, n):
            check(f"{n} {name}", ok, detail)
    del c
    c, M, _ = game(widths=True)
    for n in WIDE:
        for name, ok, detail in results(M, n):
            check(f"{n} {name}", ok, detail)
    born_shapes(check)
    del c
    c, M, _ = game(OTHER)
    for name, ok, detail in results(M, 10):
        check(f"10 {name}", ok, detail)


def reach(step, cut=None):
    """Steps 1..step on a fresh game (10 and up: that step alone); returns (all passed, cut applied, failing names)."""
    c, M, box = game(OTHER if step == 10 else None, cut, widths=step in WIDE)
    bad = []
    try:
        for n in ((step,) if step >= 10 else range(1, step + 1)):
            bad += [f"{n} {name}" for name, ok, _ in results(M, n) if ok is False]
    except Exception as e:  # noqa: BLE001
        bad.append(str(e)[:120])
    was = bool(box.wasCut)
    del c
    gc.collect()
    return not bad, was, bad


def mutants(check):
    src, base = {}, {}
    for name, (f, old, new, step) in MUTANTS.items():
        if f not in src:
            src[f] = read_text(os.path.join(session.REPO, "UADD" if f in CORE_CUTS else MODULE, f))
        if src[f].count(old) != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {src[f].count(old)} times")
            continue
        if step not in base:
            base[step] = reach(step)
        if not base[step][0]:
            check(f"mutant {name}: the base passes to step {step}", False, base[step][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new))
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run_checks(prove=False):
    """Every check of this file. Returns (checks, facts)."""
    checks = []

    def check(name, ok, detail=""):
        skip = ok is None
        checks.append(Check("ofa: " + name, True if skip else bool(ok),
                            ("SKIP: " if skip and not str(detail).startswith("SKIP") else "") + str(detail)))
    if not module_there():
        check("module", None, f"SKIP: {MODULE} folder missing")
        return checks, {"module": False}
    steps(check)
    if prove:
        mutants(check)
    return checks, {"module": True}


if __name__ == "__main__":       # alone: python3 tools/harness/flow_ofa.py [--prove]
    cs, fs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:300]}]" if x.detail and tag != "PASS  " else ""))
    print(fs)
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
