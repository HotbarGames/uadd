"""Part of flow_fxpb.py (game A): ForeverXP Bar's sleeping bag and Well Fed texts (0.9.73+).

  * Its warnings glue a buff name, the time left (its own "%d sec" / "%d min" rows) and, for the sleeping
    bag, a red or an orange sentence behind an `and ... or`. tools/fxpb_rules.py JOINED makes each of those
    one whole template (the scanned one cannot tell the time from the sentence). The rows are read from the
    pinned addon by key, so no English of theirs is here; without the JOINED rows these checks fail.
    The buff's name is the game's: one with no word of ours keeps the whole line English (no half line).
  * The bag icon's text on a frame inside the bar: found by the bar walk, Ukrainian in a Cyrillic font;
    whole English while the hold key is held and when the module is off. Warnings shown there too.
Stand-in Ukrainian only; where data/words.lua has words for a row, those are expected instead.
"""
import os
import re
import sys

import session
from loader import lua_str, txt

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import fxpb_words  # noqa: E402
import glossary  # noqa: E402
import hashtext as H  # noqa: E402
import make_fxpb_data as MD  # noqa: E402

EAT, RED, ORANGE, DONE = "36:e83c3354", "58:790355a8", "59:15fb015d", "5:0d0c418c"
STAND = {RED:"%s закінчиться через %s. Скористайся спальником зараз.",
         ORANGE: "%s закінчиться через %s. Готуйся знову до спальника."}
HELD = 0.4                       # the hold key counts after 0.25 s
WALK = 4                         # the bar is walked every 3 s
FRIZ = "Fonts\\FRIZQT__.TTF"
ORB = """
local orb = CreateFrame("Button", "ForeverXPBarSleepingBag", ForeverXPBarMainFrame)
orb:SetSize(56, 56) orb:SetPoint("CENTER")
for _, k in ipairs({ "timer", "line" }) do
    local t = orb:CreateFontString(nil, "OVERLAY")
    t:SetFont("Fonts\\\\FRIZQT__.TTF", 14, "OUTLINE") t:SetPoint("CENTER") orb[k] = t
end
orb.timer:SetText("1.2% / 3%")
HARNESS.fxpbBag = orb
"""


def _rows():
    """{key: English} of the rows the checks need, from the pinned addon; missing keys are left out."""
    if not MD.have_addon():
        return {}
    kept, _ = MD.collect()
    want = {EAT, RED, ORANGE, DONE}
    return {H.key(t): t for _, t in MD.texts(kept) if H.key(t) in want}


def _reseed(M, extra):
    """The seed again, with `extra` ({English: stand-in Ukrainian}); {English: expected Ukrainian}."""
    for en, uk in extra.items():
        M.SEED[lua_str(en)] = lua_str(uk)
    with open(os.path.join(session.REPO, "UADD_ForeverXPBar", "data", "words.lua"), encoding="utf-8") as f:
        src, want = fxpb_words.overlay({txt(k): txt(v) for k, v in M.SEED.items()}, f.read(), glossary.Glossary())
    M.seed(lua_str(src))
    return want


def _fill(t, vals):
    for v in vals:
        t = t.replace("%s", v, 1)
    return t


def checks(check, _eq, c, M, Cyr):
    rows = _rows()
    lost = sorted({EAT, RED, ORANGE, DONE} - set(rows))
    check("bag: its rows are in the pinned addon (JOINED red and orange lines too)", not lost, lost)
    if lost:
        return
    want = _reseed(M, {rows[k]: STAND[k] for k in (RED, ORANGE)})
    errs0 = len(c.errors())

    def uk(en):
        u = M.uk(lua_str(en))
        return None if u is None else txt(u)
    # The first slot is the buff's name as the game gives it (the aura's name). The bag's is the addon's own
    # "Well Rested" too, so it has our word and the red and orange lines are whole Ukrainian. Any other name
    # (no word of ours) keeps the whole line English, never a Ukrainian line around English.
    lines = {}
    for key, name, left in ((RED, "Well Rested", "3 min"), (ORANGE, "Well Rested", "5 min")):
        tpl, line = rows[key], _fill(rows[key], (name, left))
        n_uk, t_uk = uk(name), uk(left)
        check(f"bag: warning {key}: the buff's name has our word", n_uk is not None, name)
        expect = n_uk and t_uk and _fill(want[tpl], (n_uk, t_uk))
        got = uk(line)
        check(f"bag: warning {key} whole Ukrainian", got is not None and got == expect, f"{got!r} | want {expect!r}")
        words = set(re.findall(r"[A-Za-z]{4,}", line))          # its name's words too
        check(f"bag: warning {key} keeps none of its English words", got and not any(w in got for w in words), got)
        check(f"bag: warning {key} with an unknown time stays English", uk(_fill(tpl, (name, "soon wobbly"))) is None)
        check(f"bag: warning {key} with an unknown buff name stays English",
              uk(_fill(tpl, ("Wobbly Gizmo Nap", left))) is None, uk(_fill(tpl, ("Wobbly Gizmo Nap", left))))
        lines[key] = (line, got)
    # The food line: no Ukrainian for it in data/words.lua (tools/halves_cover.py UNFIT), and the food buff's
    # name has no word of ours either: whole English, whichever name the game gives.
    for name in ("Well Fed", "Wobbly Gizmo Snack"):
        line = _fill(rows[EAT], (name, "59 sec"))
        check(f"bag: warning {EAT} ({name}) stays whole English", uk(line) is None, uk(line))
    # On screen: the bag icon's text and a warning, inside the bar.
    G = c.lua.globals()
    c.lua.execute(ORB)
    M.wait(WALK)
    set_text = c.lua.eval("function(k, t) HARNESS.fxpbBag[k]:SetText(t) end")
    get = c.lua.eval("function(k) local f = HARNESS.fxpbBag[k] return f:GetText(), (f:GetFont()) end")
    done_en, done_uk = rows[DONE], uk(rows[DONE])
    red_en, red_uk = lines[RED]
    set_text("timer", lua_str(done_en))
    set_text("line", lua_str(red_en))
    t, p = get("timer")
    check("bag: icon text Ukrainian (found by the bar walk)", done_uk and txt(t) == done_uk, txt(t))
    check("bag: icon text in a Cyrillic font", Cyr(p), p)
    _eq(check, "bag: warning on screen Ukrainian", get("line")[0], red_uk)
    check("bag: no boxes", not session.cyr_boxes(c), session.cyr_boxes(c)[:3])
    M.key(True)
    M.wait(HELD)
    _eq(check, "bag: held: icon text whole English", get("timer")[0], done_en)
    _eq(check, "bag: held: warning whole English", get("line")[0], red_en)
    M.key(False)
    M.wait(HELD)
    _eq(check, "bag: released: icon text Ukrainian", get("timer")[0], done_uk)
    M.uadd("fxpb off")
    t, p = get("timer")
    check("bag: off: icon text English in its own font", txt(t) == done_en and txt(p) == FRIZ, f"{txt(t)} {p}")
    _eq(check, "bag: off: warning whole English", get("line")[0], red_en)
    M.uadd("fxpb on")
    M.wait(WALK)
    _eq(check, "bag: on again: icon text Ukrainian", get("timer")[0], done_uk)
    check("bag: on again: no boxes", not session.cyr_boxes(c), session.cyr_boxes(c)[:3])
    G.HARNESS.fxpbBag.Hide(G.HARNESS.fxpbBag)
    errs = c.errors()[errs0:]
    check("bag: no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
