"""The hold key and GatherMate2's drawn labels, for flow_gm.py (the owner, 2026-11-27, docs/LESSONS5.md "Lesson 32
again, the hold key keeps our font"): held, the English stays in our font with its record kept; released, ours in
ours; off, also off while held, each label its own font, no record. Labels: the game's settings list and the
stand-in's settings pages (tools/harness/gathermate2), and the pin menu's rows on the game's shared menu list
(flow_gm.lua). `--prove` (flow_gm.py): each mutant cuts one fix of UADD_GatherMate2/Fonts.lua in memory and wants its
step to fail.
"""
import os
import sys

import session
from flow_pawn_game import cyr

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from loader import lua_str, txt  # noqa: E402

MODULE = "UADD_GatherMate2"


def labels(M):
    """{label: (text, ours, record, own, shown)} of every drawn label (flow_gm.lua M.labels)."""
    out = {}
    for k, v in M.labels().items():
        t, ours, rec, own, shown = txt(v).split("\t")
        out[txt(k)] = (t, ours == "1", rec == "1", own == "1", shown == "1")
    return out


def base(M):
    """The shown labels in ours now, with their record (the ones the hold key must keep in ours)."""
    return {k for k, (t, ours, rec, _, shown) in labels(M).items() if shown and cyr(t) and ours and rec}


def faults(how, now, base):
    """What is wrong with the drawn labels after `how`. base: the labels in ours before the loop.
    Held: each one English, in our font, its record kept; released: each one ours again, in our font, its record
    kept; off (also off while held): every label English in its own font, no record. Never Cyrillic in a font
    without it, on a shown label."""
    bad = []
    for k, (t, ours, rec, own, shown) in sorted(now.items()):
        if not shown:
            continue
        if cyr(t) and not ours:
            bad.append((k, "Cyrillic in its own font"))
        elif how == "off" and (cyr(t) or ours or rec or not own):
            bad.append((k, "off: not English in its own font", ours, rec, own))
        elif k in base and how == "hold" and (cyr(t) or not ours or not rec):
            bad.append((k, "held: not English in ours with its record", ours, rec))
        elif k in base and how == "release" and not (cyr(t) and ours and rec):
            bad.append((k, "released: not ours in ours", ours, rec))
    return bad


def menu_held(check, M, node):
    """The pin menu on the game's shared list: held, its rows keep ours and the record; hidden while held, they go
    back to their own font (the next addon's menu gets the rows), while the settings labels keep ours."""
    M.pinMenu(lua_str(node))
    on = labels(M)
    M.key(True)
    held = labels(M)
    M.closeMenu()
    hid = labels(M)
    M.key(False)
    M.pinMenu(lua_str(node))
    again = labels(M)
    M.closeMenu()
    st = [x.get("menu1") for x in (on, held, hid, again)]
    kept = [k for k, (t, ours, rec, *_) in on.items() if not k.startswith("menu") and ours and rec]
    lost = [k for k in kept if not (hid[k][1] and hid[k][2])]
    ok = (all(st) and cyr(st[0][0]) and st[0][1] and st[0][2] and st[1][1] and st[1][2]
          and not st[2][1] and not st[2][2] and st[2][3] and cyr(st[3][0]) and st[3][1] and kept and not lost)
    check("9 pin menu: held, its title row keeps ours and the record; the shared list hidden while held: the row "
          "its own font, no record; the settings labels keep ours", ok, ([s[1:] if s else s for s in st], lost[:3]))


HELD, MENU = "gathermate2: 7 hold key", "gathermate2: 9 pin menu"
# Each mutant cuts one fix of UADD_GatherMate2/Fonts.lua, only in memory, and names the step that must fail.
MUTANTS = {
    # The old behaviour: the module gives each font back also while the key is held.
    "holdback": ("        UADD.AceFont.Back(fs)\n", "        pcall(U.FontsForced, UADD.AceFont.Back, fs)\n", HELD),
    # The shared menu list hidden while held keeps ours on its rows (the next addon's menu would get them).
    "menuhide": ("pcall(U.FontsForced, Back, rows)", "pcall(Back, rows)", MENU),
    # The menu's rows in the same list as the settings labels: hiding the menu while held gives those back too.
    "menuset": ('"NormalText"), rows)', '"NormalText"))', MENU),
}


def _cut(old, new):
    """loader.read_text serving UADD_GatherMate2/Fonts.lua with `old` replaced by `new`; the file is never changed.
    Returns (plain read_text, cut read_text)."""
    import loader
    with open(os.path.join(session.REPO, MODULE, "Fonts.lua"), encoding="utf-8") as f:
        text = f.read()
    assert text.count(old) == 1, (old, text.count(old))
    cut = text.replace(old, new).encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
    plain = loader.read_text

    def read(path):
        return cut if path.replace("\\", "/").endswith("/" + MODULE + "/Fonts.lua") else plain(path)
    return plain, read


def prove(run_checks):
    """Each mutant makes its step fail. Returns True when every proof holds."""
    import loader
    good = True
    for name, (old, new, step) in MUTANTS.items():
        plain, loader.read_text = _cut(old, new)
        try:
            cs, _ = run_checks()
        finally:
            loader.read_text = plain
        failed = [f"{x.name[:40]} [{x.detail[:200]}]" for x in cs if x.name.startswith(step) and not x.ok]
        good = good and bool(failed)
        print(("proof ok  " if failed else "PROOF BAD ") + f"gm {name}: " + "; ".join(failed)[:300])
    return good
