"""UADD_GearQuestForever/Profs.lua: a profession GearQuest glues to a count or into a line (the owner's shot, 2026-12-29).
Here the stand-in runs the installed addon's own Orders.lua and the Log.lua functions named in LOG, read at run time
(no English of GearQuest here; the professions are its own list, by number; words made up).

  * tabs: its Orders page's profession buttons, page 490 wide (its English on one line, ours on two). A profession with
    a word: "<ours> (N)", Cyrillic in every button state; none: its whole English on its own font; "not now": ours on
    the retry. Widths, places and wrap as its own paint makes them for the text shown; the columns and the list move
    with the lines. Held: its English exactly, our font kept. Off: text, font, widths, places as without UADD. The
    selected one keeps its colour; a click still picks by its own `profession`.
  * hidden: the page hidden when the key goes down and at off: its English, its own font at off.
  * broken: the source throws; no Cyrillic face to be had: its whole English, no box.
  * lines: the skill a craft needs, a source mark's tip, a price tip's materials: ours with the source's word, else
    the whole line its English; held and off its English exactly; its data keeps its English.
  * Mutants (--prove): each step fails with its fix cut out.
"""
import os
import re
import sys

import flow_gq as Q
from flow_pawn_game import cyr, errors
from loader import lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
LOG = ["SourceIconKind", "EntryProfessionName", "SourceSubfilterLabel", "SourceMarkLabel", "ProfessionSkillLine"]
WORD = {1: "Зорпівництво та ковальство", 2: "Зорпівська шкіряна справа", 4: "Зорпобудування"}
COUNT = {1: 2, 2: 1, 3: 0, 4: 0}
WIDTH = 490


def real():
    """The addon's own code as Lua: { Orders.lua, the Log.lua functions of LOG }."""
    def read(name):
        with open(os.path.join(str(Q.G.addon_dir()), name), encoding="utf-8") as fh:
            return fh.read().replace("\r\n", "\n")
    log = read("Log.lua")
    parts = ["local _, GQ = ...", "local L = GQ.L"]
    for name in LOG:
        parts.append(re.search(r"^function GQ\.Log:%s\(.*?^end$" % name, log, re.M | re.S).group(0))
    return "GearQuestStandInReal = { %s, %s }" % (Q._q(read("Orders.lua")), Q._q("\n".join(parts)))


def game(cut=None, cuts=None, module=True):
    c, M = Q.game(cut=cut, cuts=cuts, module=module, real=real())
    c.lua.execute(read_text(os.path.join(HERE, "flow_gq_orders.lua")))
    c.H.gqo.setup()
    return c, M, c.H.gqo


def read(O):
    """({number: its button's row}, where the columns and the list stand)."""
    text, places = O.read()
    out = {}
    for line in txt(text).split("\n"):
        i, t, face, lw, w, x, y, colour, prof = line.split("|")
        out[int(i)] = {"t": t, "face": face, "lw": float(lw), "at": (float(w), float(x), float(y)), "colour": colour,
                       "prof": prof}
    return out, txt(places)


def laid(rows):
    """Its paint's own places for the labels shown: {number: (width, x, y)} and the places under them."""
    x, y, out = 8, -66, {}
    for i, r in sorted(rows.items()):
        w = max(90, r["lw"] + 20)
        if x > 8 and x + w > WIDTH - 8:
            x, y = 8, y - 26
        out[i] = (w, x, y)
        x += w + 6
    return out, y


_REF = []


def reference():
    """The addon alone: its buttons and its lines (once)."""
    if not _REF:
        c, _, O = game(module=False)
        O.open(WIDTH)
        _REF.extend([read(O), txt(O.lines()).split("\n"), [txt(O.name(i)) for i in (1, 2, 3, 4)]])
    return _REF


def look(O, how, english, bad, gold=1, waiting=False):
    """One look at the buttons: `how` names it in the failure list."""
    (en, en_places), _, _ = reference()
    rows, places = read(O)
    for i, e in en.items():
        r = rows[i]
        ours = not english and i in WORD and not (waiting and i == 4)
        want = "%s (%d)" % (WORD[i], COUNT[i]) if ours else e["t"]
        if r["t"] != want:
            bad.append((how, i, "text", r["t"]))
        if ours and r["face"] != "cyr" or r["face"] == "half" or not english and not ours and r["face"] != "own":
            bad.append((how, i, "face", r["face"]))
        if r["colour"] != ("gold" if i == gold else "white") or r["prof"] != "same":
            bad.append((how, i, r["colour"], r["prof"]))
    want, y = laid(rows)
    got = {i: r["at"] for i, r in rows.items()}
    if any(abs(a - b) > 0.01 for i in want for a, b in zip(want[i], got[i])):
        bad.append((how, "places", got, want))
    under = [float(p.split(",")[1]) for p in places.split()]
    if under != [y - 28, y - 28, y - 52, 8]:
        bad.append((how, "columns and list", places, y))
    if O.boxes():
        bad.append((how, "boxes", O.boxes()))
    return rows, places


def tabs(check, c, M, O):
    (en, en_places), _, _ = reference()
    bad = []
    O.open(WIDTH)
    look(O, "made", False, bad, waiting=True)
    M.wait(3.4)
    rows, _ = look(O, "retry", False, bad)
    lines = len({r["at"][2] for r in rows.values()}), len({r["at"][2] for r in en.values()})
    if lines[0] <= lines[1]:
        bad.append(("the case has no teeth: ours needs no more lines", lines))
    M.key(True)
    rows, _ = look(O, "hold", True, bad)
    if any(rows[i]["face"] != "cyr" for i in WORD):
        bad.append(("hold: our font kept", {i: r["face"] for i, r in rows.items()}))
    M.key(False)
    look(O, "release", False, bad)
    for n in (1, 2):
        M.uadd("gq off")
        rows, places = look(O, "off %d" % n, True, bad)
        if rows != en or places != en_places:
            bad.append(("off: as without UADD", rows, places))
        M.uadd("gq on")
        look(O, "on %d" % n, False, bad)
    M.key(True)
    M.uadd("gq off")                                        # off while held: its own font too
    M.key(False)
    if read(O)[0] != en:
        bad.append(("off while held", read(O)[0]))
    M.uadd("gq on")
    if txt(O.click(2)) != txt(O.name(2)):
        bad.append(("click", txt(O.click(2))))
    look(O, "clicked", False, bad, gold=2)
    check("orders 1 profession buttons: the source's word with its count, whole English with none; every state, width, "
          "wrap and what is under them; held, off, on; colour and click stay", not bad, bad[:3])
    return not bad


def hidden(check, c, M, O):
    (en, _), _, _ = reference()
    bad = []
    O.open(WIDTH)
    M.wait(3.4)
    O.hide()
    M.key(True)
    rows, _ = read(O)
    if [r["t"] for r in rows.values()] != [r["t"] for r in en.values()]:
        bad.append(("held", rows))
    M.key(False)
    O.open(WIDTH)
    look(O, "shown again", False, bad)
    O.hide()
    M.uadd("gq off")
    rows, _ = read(O)
    if any((r["t"], r["face"]) != (en[i]["t"], "own") for i, r in rows.items()):
        bad.append(("off", rows))
    check("orders 2 the page hidden at the hold key and at off: its English, its own font at off", not bad, bad[:3])
    return not bad


def broken(check, c, M, O):
    (en, en_places), _, _ = reference()
    bad = []
    O.throws = True
    O.open(WIDTH)
    if read(O) != (en, en_places):
        bad.append(("the source throws", read(O)))
    O.throws = False
    O.noface()
    O.open(WIDTH)
    if read(O) != (en, en_places) or O.boxes():
        bad.append(("no Cyrillic face", read(O)))
    check("orders 3 a source that throws, no Cyrillic face: the buttons as GearQuest made them", not bad, bad[:3])
    return not bad


def lines(check, c, M, O):
    _, en, prof = reference()
    bad = []
    for how in ("made", "hold", "release", "off", "on"):
        if how in ("hold", "release"):
            M.key(how == "hold")
        elif how in ("off", "on"):
            M.uadd("gq " + how)
        got = txt(O.lines()).split("\n")
        if how in ("hold", "off"):
            if got != en:
                bad.append((how, got))
            continue
        # skill 1, 2 ours, 3 English; mark 1 ours, 2 English; a dungeon English; materials: ours, English, ours
        for i, word in {0: WORD[1], 1: WORD[2], 3: WORD[1]}.items():
            if not cyr(got[i]) or got[i].count(word) != (2 if i < 2 else 1) or any(p in got[i] for p in prof):
                bad.append((how, i, got[i]))
        want = {2: en[2], 4: en[4], 5: en[5], 6: Q.ITEMS[1] + en[6][len(Q.ITEMS[0]):], 7: en[7], 8: Q.ITEMS[1],
                9: en[9]}
        bad += [(how, i, got[i]) for i, w in want.items() if got[i] != w]
    check("orders 4 lines with a profession, a dungeon or a material in them: whole Ukrainian or whole English; held "
          "and off its English", not bad, bad[:3])
    return not bad


STEPS = [tabs, hidden, broken, lines]


def run(check):
    if not Q.module_there() or not Q.installed():
        return
    for step in STEPS:
        c, M, O = game()
        step(check, c, M, O)
        errors(c, check, "orders game " + step.__name__)


F = "Profs.lua"
CUTS = {
    "tabpaint": ("Rows.lua", "pending = ns.Profs.Paint(page)", "pending = false", "tabs"),
    "tabwait": (F, "wait or w == true", "wait", "tabs"),
    "tablayout": (F, "    if changed then Layout(page, list) end\n", "", "tabs"),
    "tabmove": (F, "    if was and y ~= was then", "    if false then", "tabs"),
    "tabface": (F, "    if not U.CyrFix(fs, kept) then return Back(fs) end", "", "tabs"),
    "tabfontback": (F, "    U.CyrUnfix(fs, kept)\n", "", "tabs"),
    "tabhidden": ("Rows.lua", "    ns.Profs.Paint(page)  ", "    local _ = page       ", "hidden"),
    "tabnoface": (F, "    if not U.CyrFix(fs, kept) then return Back(fs) end", "    U.CyrFix(fs, kept)", "broken"),
    "skill": (F, '    Wrap(log, "ProfessionSkillLine",', '    local _ = (', "lines"),
    "dungeon": (F, "return self:SourceSubfilterLabel(entry), false end", "return nil end", "lines"),
    "again": (F, "                ns.Loc.block = None ", "                local _ = None      ", "lines"),
    "price": (F, "    if type(orders) == \"table\" then PriceTip(orders) end\n", "", "lines"),
    "priceback": (F, "        for line, en in pairs(was) do line.name = en end\n", "", "lines"),
}


def prove():
    cuts = {k: v[:3] for k, v in CUTS.items()}
    bad = []
    for name, (_, _, _, step) in CUTS.items():
        c, M, O = game(cut=name, cuts=cuts)
        c.H.boxQuiet = True
        ok = globals()[step](lambda *_: None, c, M, O)
        cut = bool(M.wasCut)
        print(("ok    " if cut and ok is False else "FAIL  ") + f"cut {name}: cut={cut}, step {step} ok={ok}")
        if not (cut and ok is False):
            bad.append(name)
    print(f"{len(CUTS) - len(bad)}/{len(CUTS)} cuts break their step")
    return 1 if bad else 0


if __name__ == "__main__":       # alone: python3 tools/harness/flow_gq_orders.py [--prove]
    if "--prove" in sys.argv:
        sys.exit(prove())
    out = []
    run(lambda name, ok, detail="": out.append((name, bool(ok), str(detail))))
    for name, ok, detail in out:
        print(("ok    " if ok else "FAIL  ") + name + (f"  [{detail[:900]}]" if detail else ""))
    print(f"{sum(x[1] for x in out)}/{len(out)} passed")
    sys.exit(0 if out and all(x[1] for x in out) else 1)
