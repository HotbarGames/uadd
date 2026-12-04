"""The Dungeon Journal's PvP reward levels joined by a middle dot (docs/LESSONS6.md lesson 51), in one game.

The journal joins a reward's levels, each in its colour, with " · " (its PvPRewards.lua). Fonts.lua puts UADD's
Cyrillic file on every journal text, and that file has no middle dot: «Рівень 28▯38▯48▯58» (the owner's shot,
2026-11-29). Glue.lua swaps each glue character our file lacks while a text is drawn in it, and gives the journal's
exact text back once the file is not ours. Read by flow_dj_pvp_dots.lua on the battleground pages, in their
Detailed view (the Compact view has the line only in the game's tooltip, in the game's font):
  1 on: each level line Ukrainian, in our file, the levels joined by ", "; no shown text in our file with a glyph
    that file lacks (H.boxGlyph, boxes.lua)
  2 held: English in our file (the owner, 2026-11-27), swapped the same way, on the page shown and on each opened
  3 released: Ukrainian again, the same two ways
  4 off: no unfair record left (flow_dj_off.left_ok); a line that keeps our file (the journal's Russian on a font
    family, lesson 18 again) stays swapped; any other shows the journal's exact text; no glyph
  5 on again: Ukrainian, swapped
  6 English picked in the journal: drawn while our look kept the page's fonts, in ours and swapped; once the
    journal is shut and shown (our next look), each level line in its own font with its exact text, the dot back;
    Українська again: Ukrainian, swapped
  7 no Lua errors
  8 the box check's glyph rule on made-up texts in our file (real glyph table): a middle dot is a hit, a times
    sign and a bullet are drawn; codes
    (colour, link, texture, "||") are taken out first; the check marks such a shown line and its look reports it
  9 Glue.Drawable agrees with tools/font_chars.py (each range's edges and the glue yes, just outside no); the open
    language menu: the names our file cannot draw keep the journal's font, no glyph
 10 FDJ's saved German, then Українська; held: English (never German in our file), no glyph; released: ours
mutants(check) cuts each fix out of UADD_DungeonJournal (MUTANTS) or the box check (HARNESS_MUTANTS) in memory and
wants its step to fail, each game in its own process under CAP seconds. Alone: python3
tools/harness/flow_dj_pvp_dots.py [--prove]; flow_dj_module.py runs it.
"""
import collections
import gc
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.append(os.path.dirname(HERE))      # tools/font_chars.py

import flow_dj  # noqa: E402
import font_chars  # noqa: E402
import flow_dj_off  # noqa: E402
import flow_dj_pvp_review  # noqa: E402
import flow_dj_readback  # noqa: E402
import session  # noqa: E402
from loader import lua_str, read_text, txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_DungeonJournal"
HELD = flow_dj_readback.HELD
PAGES = (("WSG", "Alliance"), ("AB", "Alliance"), ("AB", "Horde"))   # AB Horde: the owner's shot
CAP = flow_dj_pvp_review.CAP

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # (no "glue": Fonts.lua's own Glue.Watch is backed by the core watch, UADD/Hooks.lua, lesson 77)
    # the journal's redraw not seen: its English, dot and all, in our file while held
    "gluetext": ("UADD:Glue.lua", '    hooksecurefunc(fs, "SetText", Guard)\n', "", 2),
    # the font back, our swap left on the journal's text
    "glueback": ("UADD:Glue.lua", "            glued[fs] = nil\n            Set(fs, g.en)\n",
                 "            glued[fs] = nil\n", 6),
    # the language menu's Korean and accented names put in our file
    "drawable": ("Fonts.lua", "    if ns.Glue and not ns.Glue.Drawable(fs:GetText()) then changed[fs] = nil return end\n",
                 "", 9),
    "drawlist": ("UADD:CharFix.lua", "has == false and 0", "has == false and 1", 9),   # every char "drawn"
    # held: FDJ's saved German in our file
    "heldenglish": ("Language.lua", '    if ns.held and L.Wants() then return "enUS" end\n', "", 10),
}
# The same for the box check (tools/harness/boxes.lua, through boxes.lua_source in the game's own process).
HARNESS_MUTANTS = {
    # SetText never marks a text with a glyph our file lacks
    "glyphmark": ("boxes.lua", "if not (Suspect(fs) or Glyph(fs)) then", "if not Suspect(fs) then", 8),
    # the look at each step drops it
    "glyphlook": ("boxes.lua", "local why = Suspect(fs) or Glyph(fs)", "local why = Suspect(fs)", 8),
    # the rule says nothing
    "glyphrule": ("boxes.lua", "    if not (isCyr and r and isCyr(f[1])) then return false end",
                  "    do return false end", 8),
}


def now(s):
    """The counts of the page shown now (flow_dj_pvp_dots.lua M.levels)."""
    n, uk, ours, swapped, own, hits, sample = (list(s.H.djdots.levels()) + [None] * 7)[:7]
    return {"n": int(n or 0), "uk": int(uk or 0), "ours": int(ours or 0), "swapped": int(swapped or 0),
            "own": int(own or 0), "hits": int(hits or 0), "sample": txt(sample)}


def levels(s, open_pages=True):
    """{page: counts} for each page in PAGES, each opened again, and their sum; or (open_pages False) the page
    shown now, as it stands (the last of PAGES), without a redraw of ours."""
    out, tot = {}, collections.Counter()
    for key, side in (PAGES if open_pages else PAGES[-1:]):
        if open_pages:
            s.H.djdots.open(key, side)
            s.pump(10)
        got = now(s)
        tot.update({k: v for k, v in got.items() if k != "sample"})
        out[f"{key} {side}"] = got
    return out, dict(tot)


def ab_has_levels(pages):
    return all(p["n"] > 0 for name, p in pages.items() if name.startswith("AB ")) and \
        any(name.startswith("AB ") for name in pages)


def ours(pages, tot, uk):
    """Every level line in our file and swapped, Ukrainian (uk) or not one, and no glyph hit."""
    return ab_has_levels(pages) and tot["ours"] == tot["n"] == tot["swapped"] and tot["hits"] == 0 \
        and tot["uk"] == (tot["n"] if uk else 0)


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    s.M.wait(4)
    s.pump(10)
    pages, tot = levels(s)
    yield 1, "on: level lines Ukrainian in our file, joined by commas; no glyph our file lacks", \
        ours(pages, tot, True), pages
    s.M.key(True)
    s.M.wait(HELD)
    s.pump(10)
    shown, tot1 = levels(s, open_pages=False)
    pages, tot = levels(s)
    yield 2, "held: English in our file, swapped the same way (the page shown, then each opened); no glyph", \
        ours(shown, tot1, False) and ours(pages, tot, False), (shown, pages)
    s.M.key(False)
    s.M.wait(0.1)
    s.pump(10)
    shown, tot1 = levels(s, open_pages=False)
    pages, tot = levels(s)
    yield 3, "released: Ukrainian again (the page shown, then each opened)", \
        ours(shown, tot1, True) and ours(pages, tot, True), (shown, pages)
    s.uadd("dj off")
    s.pump(10)
    left, why = flow_dj_off.left_ok(s)
    pages, tot = levels(s)
    ok = left and ab_has_levels(pages) and tot["uk"] == 0 and tot["hits"] == 0 \
        and tot["ours"] == tot["swapped"] and tot["ours"] + tot["own"] == tot["n"]
    yield 4, "off: no unfair record; a line in our file swapped, any other the journal's exact text", ok, (pages, why)
    s.uadd("dj on")
    s.pump(20)
    pages, tot = levels(s)
    yield 5, "on again: Ukrainian, swapped", ours(pages, tot, True), pages
    picked = s.switch_language("English")
    s.pump(20)
    drawn, tot0 = levels(s)      # its English drawn while our look kept the page's font: in ours, swapped
    shut = s.H.djdots.reshow()
    s.pump(20)
    shown, tot1 = levels(s, open_pages=False)     # no redraw of the journal's: the text Glue gave back
    pages, tot = levels(s)

    def own(p, t): return ab_has_levels(p) and t["own"] == t["n"] and t["hits"] == 0 and t["uk"] == 0
    en_ok = picked and shut and ours(drawn, tot0, False) and own(shown, tot1) and own(pages, tot)
    picked2 = s.switch_language("Українська")
    s.pump(20)
    back, tot2 = levels(s)
    ok = en_ok and picked2 and ours(back, tot2, True)
    yield 6, "English in the journal: in ours swapped, then (shut, shown) its own font and exact text; " \
        "Українська again: ours, swapped", ok, (picked, drawn, shut, shown, pages, picked2, back)
    errs = s.new_errors()
    yield 7, "no Lua errors", not errs, errs
    got = txt(s.H.djdots.probe()).split(";")
    want = ["glyph U+00B7", "false", "false", "false", "false", "glyph U+00B7"]
    marked, hit = (list(s.H.djdots.seen()) + [None] * 2)[:2]
    yield 8, "the glyph rule (real table): a middle dot in our file is a hit, a times sign and a bullet are drawn", \
        got == want and bool(marked) and bool(hit), (got, "marked", marked, "hit", hit)
    yield from journal(s)


def journal(s):
    """Steps 9 and 10: what our file cannot draw stays out of it (Glue.Drawable, Language.lua)."""
    inside = [c for a, b in font_chars.RANGES if b >= 0x80 for c in {a, (a + b) // 2, b}]
    outside = [0x0531, 0x0561, 0x05D0, 0x10D0, 0x0E01, 0x4E2D, 0xD55C]   # no file of ours (UADD Sans has Ѡ Ғ now)
    chars = [chr(c) for c in inside + outside] + ["·", "×", "•"]     # glue: swapped, so drawn
    want = "1" * len(inside) + "0" * len(outside) + "111"
    got = txt(s.H.djdots.drawable(lua_str("\n".join(chars))))
    s.click(s.frame.languageSelectorButton)
    s.H.ns[MODULE].Screen.Schedule()      # a look of ours while it is open (names that arrive, the hold key)
    s.pump(10)
    n, other, in_ours, hits, sample = (list(s.H.djdots.menu()) + [None] * 5)[:5]
    yield 9, "Glue.Drawable agrees with tools/font_chars.py; the language menu's names our file lacks keep the " \
        "journal's font", got == want and int(n or 0) > int(other or 0) >= 2 and in_ours == 0 and hits == 0, \
        (got, want, n, other, in_ours, hits, txt(sample))
    s.lua.execute('ForeverDungeonJournal_NS.SetLanguage("deDE")')     # FDJ's saved language: German, then ours
    s.pump(10)
    picked = s.switch_language("Українська")
    s.pump(20)
    s.M.key(True)
    s.M.wait(HELD)
    s.pump(10)
    held, (shown, tot) = list(s.H.djdots.journal()), levels(s, open_pages=False)
    s.M.key(False)
    s.M.wait(0.1)
    s.pump(10)
    back = list(s.H.djdots.journal())
    saved, errs = s.saved_language(), s.new_errors()
    ok = picked and held[0] == 0 and held[2] == "enUS" and ours(shown, tot, False) and back[0] == 0 \
        and back[2] == "ukUA" and str(saved).lower().startswith("de") and not errs
    yield 10, "FDJ's saved German, Українська picked, held: English in our file, no glyph; released: ours; " \
        "FDJ's saved language kept; no errors", ok, (picked, held, shown, back, saved, errs)


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    for f in ("flow_dj_pvp.lua", "flow_dj_pvp_dots.lua"):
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


def capped(step, name=None): return flow_dj_pvp_review.capped(os.path.abspath(__file__), step, name)


def cut_harness(name):
    """Puts a HARNESS_MUTANTS cut into boxes.lua for this process's games; True when it was there once."""
    import boxes
    f, old, new, _ = HARNESS_MUTANTS[name]
    src = boxes.lua_source()
    if src.count(old) != 1:
        return False
    boxes.lua_source = lambda: src.replace(old, new)
    return True


def mutants(check):
    base = {}
    for name, (f, old, new, step) in {**MUTANTS, **HARNESS_MUTANTS}.items():
        where = f.split(":", 1) if ":" in f else (MODULE, f)       # "UADD:Glue.lua": a core file
        src = read_text(os.path.join(HERE, f) if name in HARNESS_MUTANTS else os.path.join(session.REPO, *where))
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
    """The steps in one game, as checks named "pvp dots <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"pvp dots {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj: " + name, bool(ok), str(detail)))
    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks
    run(check)
    if prove:
        mutants(check)
    return checks


if __name__ == "__main__":
    if sys.argv[1:2] == ["--reach"]:      # one game for capped(): the base, or with one mutant's cut
        name = sys.argv[3] if len(sys.argv) > 3 else None
        if name in HARNESS_MUTANTS:
            was = cut_harness(name)
            ok, _, bad = reach(int(sys.argv[2]))
            print("REACH " + json.dumps((ok, was, bad), default=str))
            sys.exit(0)
        m = MUTANTS[name] if name else None
        print("REACH " + json.dumps(reach(int(sys.argv[2]), m and m[:3]), default=str))
        sys.exit(0)
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:900]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} ok")
    sys.exit(0 if all(x.ok for x in cs) else 1)
