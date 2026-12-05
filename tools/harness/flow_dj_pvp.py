"""The Dungeon Journal's PvP pages and the PvP icon's menu (docs/LESSONS2.md lessons 15 and 27), in one game.

The journal's PvPRewards.lua glues our words to text we have no Ukrainian for: "Rank N" to a cost in Honor (the
owner has not picked the words for Honor and Marks yet), a hall to the city from the map API, the quartermaster
to an NPC and zone. Whole.lua keeps each line whole English then. The icon's right-click menu is on UIParent and
sets its label when it shows: it is one of Screen.lua's ROOTS, and Redraw.lua's L.PvPMenu sets it again.
Read by flow_dj_pvp.lua:
  1 Honor & Ranks, detailed and Compact: no half line; the rank lines ours, whole English while a cost word is not ours
  2 a battleground's page: no half line; the quartermaster line whole Ukrainian with a known name, else whole English
  3 the menu shown: Ukrainian in a Cyrillic font
  4 held: English in our font
  5 released: Ukrainian again
  6 off: English in the journal's own font, no unfair record left (flow_dj_off.left_ok)
  7 on: Ukrainian again
  8 no Lua errors
  9 FDJ's own English call fails: quartermaster and card swap lines whole English (its enUS), the rank line whole
  10 game-name keys (PvP.lua): UADD.UALL's name or FDJ's English, never ui/strings; the collector asks for each
  11 the PvP page's cards: a battleground's UALL name in a Cyrillic font; held and off no Ukrainian; on again
  12 FDJ.PvPBattlegroundName: the UALL name, else English
  13 an item, or a place or marker's NPC, in a slot: ours, else the whole line English
  14-19 the review of 2026-11-28: flow_dj_pvp_review.py (with flow_dj_pvp_review.lua)
  20-25 the texts the pages take from the game, the reward rows: flow_dj_pvp_rank.py (with .lua)
mutants(check) cuts each fix out of UADD_DungeonJournal in memory and wants its step to fail, each game in its own
process under CAP seconds (one that runs over it loops, as the game would: caught).
Alone: python3 tools/harness/flow_dj_pvp.py [--prove]. flow_dj_module.py runs it without --prove.
"""
import collections
import gc
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_dj  # noqa: E402
import flow_dj_off  # noqa: E402
import flow_dj_pvp_rank  # noqa: E402
import flow_dj_pvp_review  # noqa: E402
import flow_dj_readback  # noqa: E402
import session  # noqa: E402
from loader import lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_DungeonJournal"
HELD = flow_dj_readback.HELD

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # "Ранг N" glued to the English cost
    "rank": ("Whole.lua", "{ PVP_RANK = Pvp, ", "{ ", 1),
    # "Інтендант: <English NPC>"
    "quarter": ("Whole.lua", ", PVP_QUARTERMASTER = Pvp,", ",", 2),
    # the menu not looked over: our word in the journal's font
    "roots": ("Screen.lua", '    "ForeverDungeonJournalPvPMenu",', "", 3),
    # the hold key leaves the label as it was shown
    "menulight": ("Redraw.lua", "    UADD.SafeCall(L.PvPMenu)\n    UADD.SafeCall(ns.Head.Texts)",
                  "    UADD.SafeCall(ns.Head.Texts)", 4),
    # off leaves it
    "menuoff": ("Language.lua", "    UADD.SafeCall(L.PvPMenu)           -- the PvP icon's menu", "    --", 6),
    # FDJ's own English call fails: the half line it had (our word, English glued on) goes through
    "english": ("Whole.lua", "    if en then return en end\n", "    if true then return en end\n", 9),
    # a game-name key takes a word from ui/strings, not the UALL name (PvP.lua's GAME)
    "game": ("Content.lua", "        if game ~= nil then return game or nil end\n", "", 10),
    # the collector never asks for the PvP names
    "asked": ("Content.lua", "    for _, en in ipairs(ns.PvP and ns.PvP.Names() or {}) do out[#out + 1] = en end",
              "    --", 10),
    # (Screen.lua's Try(ns.PvP.Cards) has no mutant: in this game the cards exist before the names come, so
    # L.Light hooks them first; the line is for cards first made after that.)
    # the hold key leaves the cards as they were drawn
    "pvplight": ("Redraw.lua", "    UADD.SafeCall(ns.PvP.Redraw)\n", "", 11),
    # off leaves them
    "pvpoff": ("Language.lua", "    UADD.SafeCall(ns.PvP.Redraw)       --", "    --", 11),
    # the page name stays English
    "bgname": ("PvP.lua", "        fdj.PvPBattlegroundName = BattlegroundName\n", "", 12),
    # our word glued to an English item, NPC or zone
    "slot": ("Whole.lua", "    PVP_UPGRADE_WITH = Slot, MAP_PAD_ELSEWHERE = Slot,\n", "", 13),
}
MUTANTS.update({**flow_dj_pvp_review.MUTANTS, **flow_dj_pvp_rank.MUTANTS})     # steps 14-19, 20-25


def page(s, key, side, compact):
    shown = s.H.djpvp.open(key, side, compact)
    s.pump(10)
    n, halves, uk, sample, where, dots, dots_uk = (list(s.H.djpvp.page()) + [None] * 7)[:7]
    return {"key": key, "compact": compact, "shown": bool(shown), "n": int(n or 0), "halves": int(halves or 0),
            "uk": int(uk or 0), "sample": txt(sample), "where": txt(where), "dots": int(dots or 0),
            "dots_uk": int(dots_uk or 0)}


def menu(s):
    shown, cyr, ours, boxes = (list(s.H.djpvp.menuState()) + [None] * 4)[:4]
    return {"shown": bool(shown), "cyr": bool(cyr), "ours": bool(ours), "boxes": bool(boxes)}


def uk(m):
    return m["shown"] and m["cyr"] and m["ours"] and not m["boxes"]


def english(m, our_font):
    return m["shown"] and not m["cyr"] and m["ours"] == our_font


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    P = s.H.djpvp
    s.M.wait(4)
    s.pump(10)
    pages = [page(s, "HONOR", side, c) for side in ("Alliance", "Horde") for c in (False, True)]
    no_cost = txt(P.rankNoCost())
    ok = all(p["shown"] and p["n"] > 0 and p["halves"] == 0 for p in pages) and \
        any(p["dots_uk"] > 0 for p in pages) and no_cost and not P.cyr(lua_str(no_cost))
    yield 1, "Honor & Ranks: no half line; rank lines ours, English while a cost word is not", ok, (pages, no_cost)
    bgs = [page(s, key, side, False) for key, side in (("WSG", "Alliance"), ("AV", "Horde"))]
    known, unknown = (txt(x) for x in P.quartermaster(lua_str("Тест — Тест"), lua_str("Wobbly Gizmo — Ashenvale")))
    ok = all(p["shown"] and p["halves"] == 0 and p["where"] for p in bgs) and \
        bool(P.cyr(lua_str(known))) and not P.half(lua_str(known)) and not P.cyr(lua_str(unknown))
    yield 2, "a battleground: no half line; the quartermaster line whole", ok, (bgs, known, unknown)
    shown = P.menu()
    s.pump(10)
    m = menu(s)
    yield 3, "the PvP menu shown: Ukrainian in a Cyrillic font", shown and uk(m), m
    s.M.key(True)
    s.M.wait(HELD)
    s.pump(5)
    m = menu(s)
    yield 4, "held: English in our font", english(m, True), m
    s.M.key(False)
    s.M.wait(0.1)
    s.pump(5)
    m = menu(s)
    yield 5, "released: Ukrainian", uk(m), m
    s.uadd("dj off")
    s.pump(10)
    m, (left, why) = menu(s), flow_dj_off.left_ok(s)
    yield 6, "off: English in its own font", english(m, False) and left, (m, why)
    s.uadd("dj on")
    s.pump(20)
    m = menu(s)
    yield 7, "on: Ukrainian", uk(m), m
    errs = s.new_errors()
    yield 8, "no Lua errors", not errs, errs
    ran, q, r, p = (list(P.noEnglish(lua_str("Wobbly Gizmo — Ashenvale"))) + [None] * 4)[:4]
    lines = [txt(x) if x is not None else "" for x in (q, r, p)]
    ok = bool(ran) and all(x and not P.cyr(lua_str(x)) and any(c.isalpha() for c in x) for x in (lines[0], lines[2])) \
        and lines[1] and not P.half(lua_str(lines[1]))
    yield 9, "FDJ's own English call fails: the PvP and swap lines whole", ok, lines
    yield from names(s, P)


def card(P, text):
    shown, cyr = (list(P.card(lua_str(text))) + [None] * 2)[:2]
    return bool(shown), bool(cyr)


def names(s, P):
    """Steps 10-13: the game names of PvP.lua (made-up Ukrainian put in Names' maps, as the collector would)."""
    UK = "Тест"
    got = {}
    for key, known in (("MAP_RING_OF_LAW", True), ("PVP_ZONE_1459", True), ("PVP_ARENA", False)):
        en = txt(P.english(key) or "")
        was = P.know(lua_str(en), lua_str(UK) if known else None)
        out, _, asked = (list(P.gameKey(key)) + [None] * 3)[:3]
        got[key] = (txt(out), en, bool(asked), known)
        P.know(lua_str(en), was)
    ok = all(a and en and (o == UK if k else o == en) for o, en, a, k in got.values())
    yield 10, "game-name keys: the UALL name or the English, never a word of ours; each asked for", ok, got
    wsg = txt(P.bgEnglish("WSG"))
    P.know(lua_str(wsg), lua_str(UK))
    seen = {}
    shown = P.openCards()
    s.M.wait(1)
    s.pump(10)
    seen["shown"] = card(P, UK)
    s.M.key(True)
    s.M.wait(HELD)
    s.pump(10)
    # (held, the journal asks the client for the name: the stand-in C_Map gives one city for every map)
    seen["held"] = (card(P, UK)[0], txt(P.titles()))
    s.M.key(False)
    s.M.wait(1)
    s.pump(10)
    seen["released"] = card(P, UK)
    s.uadd("dj off")
    s.pump(10)
    seen["off"] = (card(P, UK)[0], txt(P.titles()))
    s.uadd("dj on")
    s.M.wait(1)
    s.pump(20)
    seen["on"] = card(P, UK)
    ok = bool(shown) and seen["shown"] == (True, True) and not seen["held"][0] and seen["held"][1] \
        and not P.cyr(lua_str(seen["held"][1])) and seen["released"] == (True, True) \
        and not seen["off"][0] and seen["off"][1] and not P.cyr(lua_str(seen["off"][1])) and seen["on"] == (True, True)
    yield 11, "PvP cards: the UALL name in a Cyrillic font; held and off English", ok, (wsg, seen)
    ab = txt(P.bgEnglish("AB"))
    was = P.know(lua_str(ab), None)
    named = (txt(P.bgName("WSG")), txt(P.bgName("AB")))
    P.know(lua_str(ab), was)
    P.know(lua_str(wsg), None)
    yield 12, "a battleground's page name: the UALL name, else English", named == (UK, ab), (named, ab)
    gizmo, uk2 = "Wobbly Gizmo", "Штуковина"
    def lines():    # the item line, the pad line with a marker's NPC label alone, "<name> - <unknown zone>"
        item, pad = (list(P.slots(lua_str(gizmo), lua_str(gizmo))) + [None] * 2)[:2]
        mixed = (list(P.slots(lua_str(gizmo), lua_str(uk2 + " - Wobbly Vale"))) + [None] * 2)[1]
        return [txt(x) for x in (item, pad, mixed)]
    before = lines()
    for know in (P.knowItem, P.knowNpc): know(lua_str(gizmo), lua_str(uk2))
    after = lines()
    for know in (P.knowItem, P.knowNpc): know(lua_str(gizmo), None)
    ok = all(x and gizmo in x and not P.cyr(lua_str(x)) for x in before[:2]) and gizmo in after[2] \
        and all(P.cyr(lua_str(x)) and not P.half(lua_str(x)) and uk2 in x for x in after[:2]) and not P.cyr(lua_str(after[2]))
    yield 13, "a game name in a slot: ours, else the whole line English", ok, (before, after)
    yield from flow_dj_pvp_review.review(s, P)
    yield from flow_dj_pvp_rank.rank(s, P)


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    for f in ("flow_dj_pvp.lua", "flow_dj_pvp_review.lua", "flow_dj_pvp_rank.lua"):
        s.lua.execute(read_text(os.path.join(HERE, f)))
    return s, box


def reach(step, cut=None):
    """(the step passed, the cut was made, the failing steps up to it)."""
    s, box = game(cut)
    bad, ok_step = [], False
    for n, name, ok, detail in steps(s):
        if not ok:
            bad.append(f"{n} {name}: {detail}")
        if n == step:
            ok_step = ok
            break
    was = bool(box.wasCut)
    del s, box
    gc.collect()
    return ok_step, was, bad


CAP = flow_dj_pvp_review.CAP


def capped(step, name=None): return flow_dj_pvp_review.capped(os.path.abspath(__file__), step, name)


def mutants(check):
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, MODULE, f))
        if src.count(old) != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {src.count(old)} times")
            continue
        if step not in base:
            base[step] = capped(step) or (False, False, [f"timed out after {CAP}s"])
        if not base[step][0]:
            check(f"mutant {name}: the base passes step {step}", False, base[step][2][:3])
            continue
        got = capped(step, name)
        if got is None:
            check(f"mutant {name}: {f} fix cut, step {step} loops (over {CAP}s): caught", True)
            continue
        ok, was, bad = got
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run(check, facts=None):
    """The steps in one game, as checks named "pvp <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"pvp {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj pvp: " + name, bool(ok), str(detail)))

    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks
    run(check)
    if prove:
        mutants(check)
    return checks


if __name__ == "__main__":
    if sys.argv[1:2] == ["--reach"]:      # one game for capped(): the base, or with one mutant's cut
        m = MUTANTS[sys.argv[3]] if len(sys.argv) > 3 else None
        print("REACH " + json.dumps(reach(int(sys.argv[2]), m and m[:3]), default=str))
        sys.exit(0)
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:600]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
