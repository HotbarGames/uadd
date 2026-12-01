"""LayerSwap's minimap button tooltip (LibDBIcon's own tooltip, not GameTooltip), for flow_lsw.py.

LibDBIcon fills LibDBIconTooltip through the data object's OnTooltipShow. UADD_LayerSwap/Tooltip.lua wraps
that function (never a hook on the library's frame, lesson 49). The stand-in (tools/harness/layerswap) makes
the object late, as LayerSwap does; its three lines are read here from the installed LayerSwap by hash key
(its English is never kept in this repo): the layer's title with the host mark glued on (lesson 7), and the
click hint. Steps:

  * minimap 1: hover: the glued line and the hint whole Ukrainian in a Cyrillic font, its name as it is;
    an unknown title glued to the mark: the whole line English; not hosting: the title alone; another addon's
    wrapper over ours: still ours; left: each line's own font back.
  * minimap 2: shown a while (the watch keeps its lines while the button owns the tooltip), then the hold
    key: English, let go: Ukrainian; a hover while held: English. Off with another addon's wrapper on top:
    theirs left alone, English; off with ours on top: LayerSwap's own function back (by identity); on:
    wrapped again (lesson 37).

PROOFS: mutants of Tooltip.lua (tiphand.main's `extra`), each must fail its step.
"""
import tiphand
from loader import lua_str, txt

MODULE = "UADD_LayerSwap"
FRIZ = "Fonts\\FRIZQT__.TTF"
TITLE, HOST, HINT = "13:6f5617e5", "22:80b4f84d", "46:16ebb786"   # its current-layer title, host mark, hint
ODD = "Wobbly gizmo"


def _english(t):
    return any(ch.isascii() and ch.isalpha() for ch in t.replace("LayerSwap", "").replace("cff40ff40", "")
               .replace("|r", "").replace("|c", ""))


def checks(check, eq, M, Cyr):
    import hashtext            # tools/: on the path once flow_lsw_mixed (halves) is loaded
    import make_lsw_data
    if not make_lsw_data.have_addon():
        return check("minimap 1: (LayerSwap not installed)", True, "")
    by_key = {hashtext.key(en): en for _, en in make_lsw_data.texts(make_lsw_data.collect()[0])}
    missing = [k for k in (TITLE, HOST, HINT) if k not in by_key]
    if missing:
        return check("minimap 1: its tooltip texts are in the installed LayerSwap", False, missing)
    title, host, hint = by_key[TITLE], by_key[HOST], by_key[HINT]
    uk_line = txt(M.uk(lua_str(title + host)) or "")
    uk_title, uk_hint = txt(M.uk(lua_str(title)) or ""), txt(M.uk(lua_str(hint)) or "")
    check("minimap 1: our words for the glued line, the title and the hint",
          uk_line and uk_title and uk_hint and not _english(uk_line) and uk_line.startswith(uk_title),
          (uk_line, uk_title, uk_hint))
    # Made late (after our Begin): the tick wraps it.
    M.miniSetup(lua_str(title), lua_str(host), lua_str(hint))
    M.miniHosting(True)
    M.wait(1.1)
    check("minimap 1: its data object's OnTooltipShow wrapped", M.miniWrapped(), "")

    def hover(name, l2, l3, cyr):
        M.miniHover()
        eq(check, f"{name}: its name as it is", M.miniLine(1), "LayerSwap")
        eq(check, f"{name}: layer line", M.miniLine(2), l2)
        eq(check, f"{name}: hint", M.miniLine(3), l3)
        fonts = [txt(M.miniFont(i)) for i in (2, 3)]
        check(f"{name}: fonts", all(Cyr(p) for p in fonts) if cyr else fonts == [FRIZ, FRIZ], fonts)

    hover("minimap 1: hover, hosting", uk_line, uk_hint, True)
    M.miniLeave()
    M.wait(0.3)
    check("minimap 1: left: its own font back", [txt(M.miniFont(i)) for i in (2, 3)] == [FRIZ, FRIZ],
          [txt(M.miniFont(i)) for i in (2, 3)])
    M.miniTitle(lua_str(ODD))
    M.miniHover()
    eq(check, "minimap 1: unknown title glued to the mark: whole English", M.miniLine(2), ODD + host)
    M.miniLeave()
    M.miniTitle(lua_str(title))
    M.miniHosting(False)
    M.miniHover()
    eq(check, "minimap 1: not hosting: the title alone", M.miniLine(2), uk_title)
    M.miniLeave()
    M.miniHosting(True)
    M.miniForeign(True)
    hover("minimap 1: another addon's wrapper over ours", uk_line, uk_hint, True)
    M.miniLeave()
    M.miniForeign(False)
    M.wait(0.3)

    # Shown a while: the watch keeps ours while the button owns it.
    M.miniHover()
    M.wait(0.6)
    check("minimap 2: shown a while: still our font", all(Cyr(M.miniFont(i)) for i in (2, 3)),
          [txt(M.miniFont(i)) for i in (2, 3)])
    # The hold key on the shown tooltip.
    M.key(True)
    M.wait(0.4)
    eq(check, "minimap 2: held: layer line English", M.miniLine(2), title + host)
    eq(check, "minimap 2: held: hint English", M.miniLine(3), hint)
    M.key(False)
    M.wait(0.4)
    eq(check, "minimap 2: let go: layer line ours", M.miniLine(2), uk_line)
    check("minimap 2: let go: our font", all(Cyr(M.miniFont(i)) for i in (2, 3)),
          [txt(M.miniFont(i)) for i in (2, 3)])
    M.miniLeave()
    M.key(True)
    M.wait(0.4)
    hover("minimap 2: hover while held", title + host, hint, False)
    M.miniLeave()
    M.key(False)
    M.wait(0.3)
    # Off with another addon's wrapper on top: theirs stays, ours under it passes through.
    M.miniForeign(True)
    M.uadd("layerswap off")
    M.wait(0.3)
    check("minimap 2: off: another addon's later wrapper left alone", M.miniForeignTop(), "")
    hover("minimap 2: off under another addon's wrapper", title + host, hint, False)
    M.miniLeave()
    M.miniForeign(False)
    M.uadd("layerswap on")
    M.wait(1.1)
    check("minimap 2: on: wrapped", M.miniWrapped(), "")
    M.uadd("layerswap off")
    M.wait(0.3)
    check("minimap 2: off: LayerSwap's own OnTooltipShow back", M.miniOwn(), "")
    hover("minimap 2: off", title + host, hint, False)
    M.miniLeave()
    M.uadd("layerswap on")
    M.wait(1.1)
    check("minimap 2: on again: wrapped", M.miniWrapped(), "")
    hover("minimap 2: on again", uk_line, uk_hint, True)
    M.miniLeave()
    M.wait(0.3)


def proofs():
    return [("minimap 1", "mini wrap", tiphand._cut(MODULE, "    obj.OnTooltipShow = fn\n", "\n")),
            ("minimap 2", "mini unwrap", tiphand._cut(MODULE, "        obj.OnTooltipShow = f\n", "\n")),
            ("minimap 2", "mini watch", tiphand._cut(MODULE, "if ok and still then return Watch() end", "")),
            ("minimap 1", "mini back", tiphand._cut(MODULE, "    if next(minifs) then Watch() end\n", "\n"))]
