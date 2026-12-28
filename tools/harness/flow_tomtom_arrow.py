"""TomTom's arrow title keeps a font with Cyrillic letters (the owner saw boxes there in the game, 2026-11-20).

TomTom makes the arrow's title from GameFontHighlightSmall and never sets its font itself. In the client that
font object is a font FAMILY: GetFont shows only the Latin file, while a FontString that follows the object
also draws Cyrillic. fs:SetFont(<that Latin file>) pins the title to the Latin file: a Cyrillic waypoint
title (UALL Forever's quest name) then shows boxes. The old AceFont.Back put a font back that way, by path.
Here every SetFont / SetFontObject on the title is recorded; "capable" means it follows its object, or is
pinned to a file with Cyrillic letters (UADD.IsCyrFont).

  * arrow A: the title shows Cyrillic; tooltips clear; /uadd tomtom off; on; tooltips clear; the title is
    set again and the module goes off once more. After each step the title is capable and still Cyrillic.
  * arrow B: with the module off, UADD code pins the title to its object's Latin file (as the old code did).
    The guard (UADD/Guard.lua) gives it its object back within 2 s and says so once in chat.
  * arrow C (the hold key keeps our font, docs/LESSONS5.md): the settings page's rows drawn again from TomTom.L.
    Held: the English in our font, its record kept. Released: Ukrainian in ours. Off: its own font
    (GameFontNormal's file), no record. Off while held: the same; then on again: Ukrainian in ours.
  * arrow D: off while held with a row still Ukrainian (ours and its record stay: the font follows the text),
    then TomTom draws that row English while still held: after the release its own font, no record.
  * arrow E: missed texts on; a translatable line on the arrow, the hold key released: not recorded in
    UADD_DB.missed.mods.tomtom.texts (Fonts.lua's Known); a junk line is.

`python3 tools/harness/flow_tomtom_arrow.py --prove`: A fails with AceFont's restore cut, in memory, back to the
old by-path SetFont; B fails with Guard.lua emptied; C fails with UADD_TomTom/Fonts.lua's give-back forced
(`holdback`: U.FontsForced around AceFont.Back, the font back also while held; this flow's own cut reader);
D fails with `heldoff` (Decide's off branch without U.FontsForced: a redraw while off and held keeps ours).
"""
import collections
import os
import sys

import flow_safe
import session
from flow_tomtom import _game, _w
from flow_tomtom_texts import module_there, picks, rows, shipped
from loader import lua_str, txt

TITLE = "Шлях до Долини Квіксвуд"
SAID = "напис показував квадрати".encode("utf-8")

PROBE = '''
local t = TomTomCrazyArrow.title
ARROW = { pin = false }
hooksecurefunc(t, "SetFont", function(_, p) ARROW.pin = p end)
hooksecurefunc(t, "SetFontObject", function() ARROW.pin = false end)
function ARROW.capable()
    local p = ARROW.pin
    local cyr = (t:GetText() or ""):find("[\\208\\209]") ~= nil
    return cyr and (p == false or UADD.IsCyrFont(p)), tostring(p) .. " / " .. tostring(t:GetText())
end
function ARROW.clear()
    for _, name in ipairs({ "GameTooltip", "TomTomTooltip" }) do
        local tip = rawget(_G, name)
        if tip then pcall(tip.ClearLines, tip) pcall(tip.Hide, tip) end
    end
end
function ARROW.said(needle)
    local n = 0
    for _, line in ipairs(HARNESS.chat) do if tostring(line):find(needle, 1, true) then n = n + 1 end end
    return n
end
'''
SET = 'TomTomCrazyArrow.title:SetText("%s")' % TITLE
# Off keeps our font while the title still shows Cyrillic (the font follows the text, U.FontBack), so the old
# code's pin is made on the title's own object (GameFontHighlightSmall, the template's): object, then its file.
PIN = '''local t = TomTomCrazyArrow.title
local o = GameFontHighlightSmall
t:SetFontObject(o)
HARNESS.Widget.SetFont(t, o:GetFont())      -- past the core's font hook (UADD/Hooks.lua), which mends it in the call
ARROW.pin = o:GetFont()'''


def _run(check, p):
    c, M = _game(p)
    L = c.lua
    L.execute(PROBE.encode("utf-8"))
    A = L.globals().ARROW
    c.H.runFile("TomTom", "ArrowTitle.lua", SET.encode("utf-8"))
    M.wait(0.2)
    bad = []

    def look(step):
        ok, got = A.capable()
        if not ok:
            bad.append(f"{step}: {txt(got)}")
    look("shown")
    A.clear(); M.wait(0.2); look("tooltips cleared")
    M.uadd("tomtom off"); look("off")
    M.wait(0.2); look("off, a moment later")
    M.uadd("tomtom on"); M.wait(0.2); look("on")
    A.clear(); M.wait(0.2); look("tooltips cleared again")
    c.H.runFile("TomTom", "ArrowTitle.lua", SET.encode("utf-8")); M.wait(0.2); look("set again")
    M.uadd("tomtom off"); M.wait(0.2); look("off again")
    check("arrow A: the arrow title keeps a font with Cyrillic letters through tooltips clearing and off/on",
          not bad, "; ".join(bad))
    before = int(A.said(SAID))
    quiet = c.H.boxQuiet
    c.H.boxQuiet = True                   # the pin's boxes until the guard repairs them are wanted (checked here)
    c.H.runFile("UADD_Probe", "Pin.lua", PIN.encode("utf-8"))
    pinned = A.pin
    M.wait(2.5)
    ok, got = A.capable()
    c.H.runFile("UADD_Probe", "Pin.lua", PIN.encode("utf-8"))
    M.wait(2.5)
    ok2, _ = A.capable()
    c.H.boxQuiet = quiet
    said = int(A.said(SAID)) - before
    check("arrow B: a title pinned to its object's Latin file gets its object back (guard), said once",
          pinned and ok and ok2 and said == 1, f"pinned {txt(pinned)}, then {txt(got)}, said {said}")
    _hold(check, M, p)
    _missed(check, c, M, p)


JUNK = "Zorp blatter quix"
RECORDED = '''
function ARROW.recorded(needle)
    local m = type(UADD_DB.missed) == "table" and UADD_DB.missed.mods and UADD_DB.missed.mods.tomtom
    local n = 0
    for _, v in pairs(m and m.texts or {}) do
        if type(v) == "table" and tostring(v.t):find(needle, 1, true) then n = n + 1 end
    end
    return n
end
function ARROW.draw(text) TomTomCrazyArrow.status:SetText(text) end
'''


def _missed(check, c, M, p):
    """Arrow E: with missed texts on, a line Words.Translate has Ukrainian for is not recorded when the hold key is
    released; a junk line is."""
    c.lua.execute(RECORDED.encode("utf-8"))
    A = c.lua.globals().ARROW
    M.uadd("tomtom on"); M.wait(0.2)
    M.uadd("missed on")
    en = p["dist"].replace("%d", "7").replace("%s", "7")      # a distance line, as the arrow shows it
    uk = M.uk(en)
    sane = int(isinstance(uk, (str, bytes)) and txt(uk) != en)
    A.draw(en)
    M.key(True)
    A.draw(en)            # drawn English while held
    M.key(False); M.wait(0.2)
    known = int(A.recorded(en))
    A.draw(JUNK); M.wait(0.2)
    junk = int(A.recorded(JUNK))
    M.uadd("missed off")
    check("arrow E: a translatable line is not recorded as missed on release; a junk line is",
          sane == 1 and known == 0 and junk >= 1,
          f"{en!r} has Ukrainian {sane}; translatable recorded {known}, junk recorded {junk}")


def _hold(check, M, p):
    """Arrow C: the settings rows (M.page) drawn again from TomTom.L while the hold key is held and after off."""
    M.uadd("tomtom on"); M.wait(0.2)
    M.page()
    bad = []

    def look(step, english, ours, record):
        for key, v in M.rowsAgain().items():
            key, text, cyr, has, own = txt(key), v[1], v[2], v[3], v[4]
            want = p[key] if english else _w(M, p[key])
            if (txt(text), cyr, has) != (want, ours, record) or (not ours and not own):
                bad.append(f"{step} {txt(key)}: {txt(text)[:30]} ours={cyr} record={has} own={own}")
    look("shown", False, True, True)
    M.key(True); look("held", True, True, True)            # the English in our font, its record kept
    M.key(False); look("released", False, True, True)      # Ukrainian in ours
    M.uadd("tomtom off"); M.wait(0.2); look("off", True, False, False)
    M.uadd("tomtom on"); M.wait(0.2); look("on", False, True, True)
    M.key(True); look("held again", True, True, True)
    M.uadd("tomtom off"); M.wait(0.2); look("off while held", True, False, False)
    M.key(False)
    M.uadd("tomtom on"); M.wait(0.2); look("on again", False, True, True)
    check("arrow C: hold key keeps our font on the settings rows (English, record kept); off gives their own",
          not bad, "; ".join(bad[:4]))
    _held_off(check, M, p)


def _held_off(check, M, p):
    """Arrow D: off while held with a row still Ukrainian (its font and record stay: the font follows the text),
    then TomTom draws that row English while still held: the module is off, so that redraw gives its font back."""
    M.uadd("tomtom on"); M.wait(0.2)
    M.page()
    en = p["row"]
    M.key(True)
    M.rowSet("row", lua_str(_w(M, en)))         # a row still Ukrainian while held
    M.uadd("tomtom off"); M.wait(0.2)
    mid = M.rowSet("row", None)
    M.rowSet("row", lua_str(en))                # TomTom draws it English, the key still held
    M.key(False); M.wait(0.2)
    v = M.rowSet("row", None)
    text, cyr, has, own = txt(v[1]), v[2], v[3], v[4]
    check("arrow D: off while held, a Ukrainian row drawn English later: its own font back, no record",
          mid[2] and text == en and not cyr and not has and own,
          f"before {mid[2]}/{mid[3]}; after {text[:30]} ours={cyr} record={has} own={own}")
    M.uadd("tomtom on"); M.wait(0.2)


def run(check, facts, cuts=None):
    if not module_there() or not rows():
        return check("arrow (skipped: TomTom or UADD_TomTom not there)", True, "")
    exact, temps, keep = shipped()
    p = picks(rows(), exact, temps, keep)
    if not p:
        return check("arrow (skipped: too little Ukrainian shipped yet)", True, "")
    plain = None
    if cuts:
        plain = flow_safe.loader.read_text
        core = {k: v for k, v in cuts.items() if "/" not in k}
        if core:
            _, flow_safe.loader.read_text = flow_safe._cut(core)
        mods = {k: v for k, v in cuts.items() if "/" in k}
        if mods:
            flow_safe.loader.read_text = _mod_cut(mods, flow_safe.loader.read_text)
    try:
        _run(check, p)
    finally:
        if plain:
            flow_safe.loader.read_text = plain


def _mod_cut(cuts, plain):
    """A read_text that serves `cuts` ({"UADD_TomTom/Fonts.lua": text}) for a module's files (flow_safe._cut
    serves only UADD/'s). Only this run's copy, in memory; the module's file is never changed."""
    def read(path):
        p = path.replace("\\", "/")
        for name, text in cuts.items():
            if p.endswith("/" + name):
                return text.encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
        return plain(path)
    return read


def _mod_replace(name, old, new):
    """<repo>/<name> with `old` (there exactly once) replaced by `new`, in memory."""
    with open(os.path.join(session.REPO, *name.split("/")), encoding="utf-8") as f:
        text = f.read()
    assert text.count(old) == 1, (name, old, text.count(old))
    return text.replace(old, new)


Check = collections.namedtuple("Check", "name ok detail")


def run_checks(cuts=None):
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("tt: " + name, bool(ok), str(detail)))
    run(check, {}, cuts)
    return checks, {}


def proofs():
    return [("tt: arrow A", {"AceFont.lua": flow_safe._replace(      # the old A.Back: the font back by its path
        "AceFont.lua", "pcall(UADD.FontBack, fs, old)", 'pcall(fs.SetFont, fs, old.path, old.size, old.flags or "")'),
                             # the core hook (UADD/Hooks.lua) would put our font back after it: cut that too
                             "Hooks.lua": flow_safe._replace("Hooks.lua", "        if not Lacks(fs, hand) then return end",
                                                             "        do return end")}),
            ("tt: arrow B", {"Guard.lua": ""}),
            # holdback: the module gives the font back also while the key is held (the old behaviour)
            ("tt: arrow C", {"UADD_TomTom/Fonts.lua": _mod_replace(
                "UADD_TomTom/Fonts.lua", "UADD.AceFont.Back(fs)", "UADD.FontsForced(UADD.AceFont.Back, fs)")}),
            # heldoff: a redraw with the module off gives the font back only when not held (the old behaviour)
            ("tt: arrow D", {"UADD_TomTom/Fonts.lua": _mod_replace(
                "UADD_TomTom/Fonts.lua", "U.FontsForced(UADD.AceFont.Back, fs)", "UADD.AceFont.Back(fs)")}),
            # noknown: Decide records every English line, also one we have Ukrainian for
            ("tt: arrow E", {"UADD_TomTom/Fonts.lua": _mod_replace(
                "UADD_TomTom/Fonts.lua", " and not Known(t) then", " then")})]


if __name__ == "__main__":
    if "--prove" in sys.argv:
        bad = 0
        for step, cuts in proofs():
            try:
                cs, _ = run_checks(cuts)
                failed = [f"{x.name} [{x.detail}]" for x in cs if x.name.startswith(step) and not x.ok]
            except Exception as e:                      # the cut itself broke the flow: no proof
                failed = []
                print(f"  flow stopped: {e!r}"[:300])
            print(("proof ok  " if failed else "PROOF BAD ") + step + ": " + "; ".join(failed)[:300])
            bad += not failed
        sys.exit(1 if bad else 0)
    cs, _ = run_checks()
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    sys.exit(0 if all(x.ok for x in cs) else 1)
