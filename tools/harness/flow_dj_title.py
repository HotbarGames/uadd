"""The Dungeon Journal's dungeon page title under the hold key (owner's report, 2026-12-16), in its own game.

The journal sets the page's title (the dungeon's name: ClassicUA's or UALL Forever's word, through our content table)
only in its full page draw. The hold key's light redraw (Redraw.lua L.Light) redraws the lists, not the header, so
Head.lua H.Texts puts the title in the language of the moment. Read on a dungeon's page:
  1 shown: the title is the dungeon's Ukrainian name, in a font with Ukrainian letters
  2 held: the title is the journal's English for that page (its own name for it, no Cyrillic)
  3 released: the Ukrainian name again
  4 another dungeon opened while held: its English; released: its Ukrainian name
  5 off: English; on: Ukrainian again
  6 no Ukrainian in a font without it, no Lua errors
mutants(check) cuts the fix out of UADD_DungeonJournal in memory and wants its step to fail.
Alone: python3 tools/harness/flow_dj_title.py [--prove]. flow_dj_module.py runs it without --prove.
"""
import collections
import gc
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import flow_dj  # noqa: E402
import flow_dj_readback  # noqa: E402
import session  # noqa: E402
from loader import txt  # noqa: E402

Check = collections.namedtuple("Check", "name ok detail")
MODULE = "UADD_DungeonJournal"
HELD = flow_dj_readback.HELD
CYR = re.compile("[А-Яа-яІіЇїЄєҐґ]")

# name: (file, old text, new text, the step that must fail)
MUTANTS = {
    # the light redraw leaves the title as the journal drew it (held: still Ukrainian)
    "title": ("Head.lua", "    UADD.SafeCall(Title, f)", "", 2),
    # the title follows the hold key down but not up: a page opened while held stays English
    "release": ("Head.lua", "local want = ns.Lang.Active() and uk or en", "local want = en", 4),
}

# The title now: its text, its page's key in the journal, our name for that key, a Cyrillic font.
READ = """
return function()
    local f, fdj = ForeverDungeonJournalFrame, ForeverDungeonJournal_NS
    local t = f.dungeonTitle
    local page = fdj.GetSelectedDungeon()
    local uk = HARNESS.djm.name("dungeon", page)
    return t:GetText(), page, uk, UADD.IsCyrFont((t:GetFont())) and true or false
end
"""


def title(s):
    text, page, uk, cyr = (list(s.read_title()) + [None] * 4)[:4]
    return {"text": txt(text), "page": txt(page), "uk": txt(uk) if uk is not None else None, "cyr": bool(cyr)}


def ukr(c):
    return bool(c["uk"]) and c["text"] == c["uk"] and c["cyr"]


def eng(c):
    return bool(c["text"]) and not CYR.search(c["text"]) and c["text"] != c["uk"]


def key(s, down):
    s.M.key(down)
    s.M.wait(HELD)
    s.pump(5)


def steps(s):
    """Yields (step, name, ok, detail) in order."""
    s.M.wait(4)
    s.pump(10)
    s.open_dungeon("rfk")
    s.set_tab("bosses")
    first = title(s)
    yield 1, "a dungeon page: its title is our name", ukr(first), first
    key(s, True)
    held = title(s)
    yield 2, "held: the journal's English", eng(held) and held["page"] == first["page"], held
    key(s, False)
    back = title(s)
    yield 3, "released: our name again", back == first, back
    key(s, True)
    s.open_dungeon("sfk")
    other = title(s)
    key(s, False)
    after = title(s)
    yield 4, "a page opened while held: English, then ours on release", \
        eng(other) and ukr(after) and after["page"] == other["page"] != first["page"], f"held {other}; released {after}"
    s.uadd("dj off")
    s.pump(20)
    off = title(s)
    s.uadd("dj on")
    s.pump(20)
    s.M.wait(0.3)
    on = title(s)
    yield 5, "off: English, on: ours", eng(off) and ukr(on), f"off {off}; on {on}"
    boxes, errs = session.cyr_boxes(s.client)[:3], s.new_errors()
    yield 6, "no boxes, no Lua errors", not boxes and not errs, f"boxes {boxes}; errors {errs[:3]}"


def game(cut=None):
    s, _, box = flow_dj_readback.game(cut)
    s.read_title = s.lua.execute(READ)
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


def mutants(check):
    from loader import read_text
    base = {}
    for name, (f, old, new, step) in MUTANTS.items():
        src = read_text(os.path.join(session.REPO, MODULE, f))
        if src.count(old) != 1:
            check(f"mutant {name}: its fix is in {f} once", False, f"found {src.count(old)} times")
            continue
        if step not in base:
            base[step] = reach(step)
        if not base[step][0]:
            check(f"mutant {name}: the base passes step {step}", False, base[step][2][:3])
            continue
        ok, was, bad = reach(step, (f, old, new))
        check(f"mutant {name}: {f} fix cut, step {step} fails", was and not ok, f"cut={was}; failing: {bad[:3]}")


def run(check, facts=None):
    """The steps in one game, as checks named "title <step> ..."."""
    s, _ = game()
    for n, name, ok, detail in steps(s):
        check(f"title {n} {name}", ok, "" if ok else detail)
    del s
    gc.collect()


def run_checks(prove=False):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("dj title: " + name, bool(ok), str(detail)))

    if flow_dj.missing_addons():
        check("addons", True, "SKIP: missing " + ", ".join(flow_dj.missing_addons()))
        return checks
    run(check)
    if prove:
        mutants(check)
    return checks


if __name__ == "__main__":
    cs = run_checks("--prove" in sys.argv)
    for x in cs:
        tag = "SKIP  " if x.detail.startswith("SKIP") else ("PASS  " if x.ok else "FAIL  ")
        print(tag + x.name + (f"  [{x.detail[:600]}]" if x.detail and tag != "PASS  " else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
