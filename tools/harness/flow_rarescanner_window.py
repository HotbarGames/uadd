"""More steps of flow_rarescanner_settings.py, which runs and proves them: what UADD_RareScanner/Window.lua looks at in
RareScanner's own settings window, and when. Each step's game is compared with one where the module does nothing.

  groups   the groups of its list of pages, closed when the window opens, is held, released, off and on: each one opened
           after that shows the words of now (off: in its own fonts).
  drag     the alert dragged: one look at its canvas a frame, never the window; a slider's step: the canvas and the foot.
           No text and no font changes on the way.
  filter   a filter page that opens with no row, then text typed in its search box: the new rows' dropdowns are ours in
           our font; held and off RareScanner's own.
  chosen   a zone filtered before a /reload: its row's dropdown shows that choice in ours; held and off its own.
  typed    names the player gave, equal to one of RareScanner's words or of ours: as typed in a filter list's row and in
           "My styles", on and held.
  gallery  the gallery opened from an option: ours; held and off its own; released ours."""
import os

from loader import lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
WIN, SETS, FONTS = "Window.lua", "Settings.lua", "Fonts.lua"
CANVAS = 60                                      # frames under its canvas: 45; the window: about 140
WORD = "DESIGNER_GRID"                           # a word of the window's own, as a name the player gave
# An NPC the player added, in another zone than the one the filter pages open with.
SAVED = {"RareScanner": 'RareScannerDB = { global = { custom_npcs = { [900001] = { zoneID = 1412, artID = { 0 }, x = "5000", '
                        'y = "5000", overlay = {}, group = "1" } }, custom_npc_groups = { ["1"] = "Zorps" }, '
                        'rare_names = { enUS = { [900001] = "Zorp" } } } }'}
STEPS = {
    "groups": "its groups opened later: ours on, its own held and off",
    "drag": "the alert dragged: one look at the canvas a frame, no text changes",
    "filter": "rows that first appear by typing: ours in our font, held and off its own",
    "chosen": "a zone filtered before a /reload: its choice in ours, held and off its own",
    "typed": "the player's names in a filter list and in My styles: as typed",
    "gallery": "the gallery: ours on, its own held and off",
}
CUT = {
    "closed": ("groups", WIN, "(w.menuNodes) == \"table\" and w.menuNodes or {}", "(w.menuNodes) == \"table\" and {} or {}"),
    "part": ("drag", SETS, "if parts then W.Look(parts()) else W.Look() end", "W.Look()"),
    "nested": ("drag", SETS, '{ "SelectSection", "RefreshPreview",', '{ "SelectSection", "RefreshAlert", "UpdateKindSelector", "RefreshPreview",'),
    "refill": ("filter", WIN, '        Fills(f, "Refresh")\n', ""),
    "chosen": ("chosen", WIN, "if f.SetDefaultText then row = nil end", ""),
    "rowname": ("typed", WIN, "row = row or rows[f] or kind", "row = row or kind"),
    "rowflip": ("typed", FONTS, "local t = not F.Typed[fs] and fs:GetText()", "local t = fs:GetText()"),
    "styles": ("typed", SETS, '{ ["saved.list"] = true }', "{}"),
    "gallery": ("gallery", WIN, 'then Fills(w.Gallery, "RefreshPage") end', "then local _ = Fills end"),
}


def _more(c):
    c.lua.execute(read_text(os.path.join(HERE, "flow_rarescanner_window.lua")))


def _states(S, look):
    """look() in each state a player can bring the window to: held, released, off, on."""
    got = []
    for act in (lambda: S.hold(True), lambda: S.hold(False), lambda: S.slash(False), lambda: S.slash(True)):
        act()
        got.append(look())
    return got


def _groups(S, R, check):
    first = txt(S.menuEnglish()), txt(S.menu(True)), txt(S.menuEnglish())
    S.menu(False)

    def opened():
        got = txt(S.menu(True, True)), txt(S.menuEnglish())
        S.menu(False)
        return got
    held, freed, off, on = _states(S, opened)
    want = txt(R.menu(True, True))
    plain = [sorted(t.rsplit(" <", 1)[0] for t in s.split("\2")) for s in (held[0], want)]
    good = not first[0] and not first[2] and not freed[1] and not on[1] and plain[0] == plain[1] and off[0] == want
    check("groups", good, (first[2][:80], freed[1][:80], on[1][:80], plain[0] == plain[1], off[0] == want))


def _drag(S, check):
    got = txt(S.drag("texts"))
    n = got.split()
    check("drag", len(n) == 4 and 0 < int(n[0]) <= CANVAS and 0 < int(n[1]) <= CANVAS + 10 and n[2:] == ["0", "true"],
          f"looked at a frame, at a slider's step, texts changed, moved: {got}")


def _filter(S, R, check):
    rows = []
    for g in (R, S):
        g.close()
        g.show()
        rows += [txt(g.listPage()), txt(g.typeList("zorp"))]
    want, on = rows[1], rows[3]
    states = [txt(s) for s in _states(S, lambda: S.typeList("zorp"))]
    ours = [on, states[1], states[3]]
    good = rows[0] == rows[2] == "hidden" and want.startswith("Zorp (") and len(set(ours)) == 1 \
        and on.startswith("Zorp (") and on.endswith("|cyr") and on.split("|")[1] != want.split("|")[1] \
        and states[0].split("|")[:2] == want.split("|")[:2] and states[2] == want
    check("filter", good, (rows, states))


def _chosen(start, ref, cut, check):
    """The game it ran in, for the box and error checks."""
    r, R = start(ref)
    _more(r)
    R.open()
    R.filterZone()
    saved = r.dump_saved()
    (r, R), (c, S) = start(ref, saved), start(cut, saved)
    for g in (r, c):
        _more(g)
    S.start()
    want = []
    for g in (R, S):
        g.open()
        want.append(txt(g.zoneRow()))
    want, on = want
    held, freed, off, back = [txt(s) for s in _states(S, S.zoneRow)]
    good = on.endswith("|cyr") and on.split("|")[1] != want.split("|")[1] and freed == back == on \
        and held.split("|")[:2] == want.split("|")[:2] and off == want
    check("chosen", good, (want, on, held, freed, off, back))
    return c


def _typed(c, S, check):
    en = txt(S.L[WORD])
    uk = txt(c.H.ns.UADD_RareScanner.AL[WORD])
    bad = []
    for name in (en, uk):
        S.listPage()
        S.named(lua_str(name))
        S.typeList("zorp")
        for state, act in (("on", lambda: None), ("held", lambda: S.hold(True)), ("released", lambda: S.hold(False))):
            act()
            got = txt(S.lookAgain()).split("|")[0]
            bad += [f"row {state}: {name} -> {got}"] * (got != name)
        S.named(None)
        S.typeList("")
    for name, held in ((en, False), (uk, True)):         # held, the window draws that English word of its own too
        saved = S.saveStyle(lua_str(name))
        S.hold(held)
        bad += [f"style {name}: saved {saved}, drawn {S.count(lua_str(name))}"] * (not saved or S.count(lua_str(name)) < 1)
        S.hold(False)
    check("typed", not bad, bad[:4])


def _gallery(S, R, check):
    shown = bool(R.gallery()) and bool(S.gallery())
    want, font = txt(R.gallerySig()), txt(R.gallerySig(True))
    first = txt(S.galleryEnglish())
    on = txt(S.gallerySig())
    held, freed, off, back = _states(S, lambda: (txt(S.gallerySig()), txt(S.gallerySig(True))))
    good = shown and not first and on != want and held[0] == want and freed[0] == on and off == (want, font) and back[0] == on
    check("gallery", good, (shown, first[:80], held[0] == want, freed[0] == on, off[0] == want, off[1] == font, back[0] == on))


def steps(check, start, ref, cut=None, only=None):
    """start(cut): a fresh game and its S; ref: the cut of a game where the module does nothing. only: one step's name."""
    c, S = start(cut, SAVED)
    r, R = start(ref, SAVED)
    for g in (c, r):
        _more(g)
    S.start()
    S.open()
    R.open()
    R.menu(False)
    for name, fn in (("groups", lambda: _groups(S, R, check)), ("drag", lambda: _drag(S, check)),
                     ("filter", lambda: _filter(S, R, check)), ("typed", lambda: _typed(c, S, check)),
                     ("gallery", lambda: _gallery(S, R, check))):
        if only in (None, name):
            fn()
    return [c] + ([_chosen(start, ref, cut, check)] if only in (None, "chosen") else [])
