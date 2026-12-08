"""Part of flow_lsw.py (game A): no half-translated line, the hold key (Shift = English), combat, and
"/uadd layerswap off" / "on".

  * halves_mods.lsw: every template of the installed addon, made-up English in each slot.
  * glued(): the lines LayerSwap glues with a wide gap (mini bar on one line, minimap tooltip) are
    all Ukrainian.
  * swapped(): the chat lines after a swap (head, layer name, tail) are all Ukrainian.
  * event_tails(): the event card's body with a tail glued on (no mark between) is all Ukrainian.
  * Shift held: the panel, the button label, the lazy menu and the tooltip show the addon's own English
    and fonts; let go, Ukrainian again.
  * Combat: texts set in combat are still translated (only font object changes wait).
  * Off: exact English, our fonts gone, chat put back. On: Ukrainian again.
"""
import re

import halves
import halves_mods
import hashtext
from loader import lua_str, txt

FRIZ = "Fonts\\FRIZQT__.TTF"


def _all(M, EN, UK, which, letter):
    """[(name, got, want)] for the panel, the button and the layer menu."""
    w = EN if which == "en" else UK
    return [("heading", M.text("heading"), w["heading"]),
            ("layer", M.text("layer"), w["layer_t"] % letter),
            ("button", M.text("swap"), w["leave"]),
            ("menu age", M.text("menuAge"), w["ago_t"] % "3")]


def _same(check, name, rows):
    bad = [(n, txt(g), w) for n, g, w in rows if txt(g) != w]
    check(name, not bad, bad[:3])


# The texts LayerSwap glues with a wide gap (its one-line mini bar: name, gap, status; its minimap
# tooltip's first line: name, gap, "Host on"), by key (hashtext.key) of its English: names, then
# (status template or exact text, the values of its slots).
# 1.14.56 and up: a private layer's two names (Layer.title) take the letter's place.
GLUED_NAMES = (("8:ebb2717a", ("B",)), ("12:fc83be06", ()), ("13:04f97572", ()), ("9:c0d0deec", ()),
               ("13:6f5617e5", ()))
GLUED_TAILS = (("12:3c294e85", ("|cffffb040", " 4:59")), ("12:3c294e85", ("|cffffb040", "")),
               ("12:4f100e04", ("|cff8a8a8a",)), ("18:ef7869fc", ("|cff8a8a8a",)), ("22:80b4f84d", ()))


def _english_left(t):
    """English words left in t (colour codes taken out); a layer's letter alone is not a word."""
    return re.findall(r"[A-Za-z]{2,}", re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", t))


def glued(check, M):
    """The real glued lines (the installed addon's English, never kept here): all Ukrainian, each half
    as it is alone, so no free slot at a text's edge swallows the other half (docs/LESSONS.md, lesson 7)."""
    import make_lsw_data
    name = "the glued mini bar and tooltip lines are whole Ukrainian"
    if not make_lsw_data.have_addon():
        return check(f"{name} (LayerSwap not installed)", True, "")
    kept, _ = make_lsw_data.collect()
    by_key = {hashtext.key(en): en for _, en in make_lsw_data.texts(kept)}
    bad, n = [], 0
    for nk, nv in GLUED_NAMES:
        for tk, tv in GLUED_TAILS:
            if nk not in by_key or tk not in by_key:
                bad.append(("gone", nk, tk))
                continue
            head = halves.fill(by_key[nk], lambda k, _: nv[k - 1])
            tail = halves.fill(by_key[tk], lambda k, _: tv[k - 1])
            gap = "" if tail.startswith("   ") else "   "     # the host mark brings its own gap
            text = head + gap + tail
            want = [txt(M.uk(lua_str(p))) if M.uk(lua_str(p)) else None for p in (head, tail)]
            got = M.uk(lua_str(text))
            got = txt(got) if got else None
            n += 1
            if None in want or got != want[0] + gap + want[1] or _english_left(got):
                bad.append((text, got, want))
    check(f"{name} ({n})", n and not bad, bad[:2])


def dashed(check, M):
    """The lines LayerSwap glues with a wide dash ("  -  "), built from the installed addon's texts:
    a layer row (its name, the dash, its id) and the menu row made of one, all Ukrainian; the panel's
    zone line (id, dash, the game's zone name) takes the name from UALL Forever, stays whole English
    when UALL has none, and is asked again after a "not now" (docs/LESSONS.md, lessons 6 and 7)."""
    import make_lsw_data
    name = "the dashed layer rows and zone line"
    if not make_lsw_data.have_addon():
        return check(f"{name} (LayerSwap not installed)", True, "")
    kept, _ = make_lsw_data.collect()
    by_key = {hashtext.key(en): en for _, en in make_lsw_data.texts(kept)}
    dash, bad = "  -  ", []
    if "8:ebb2717a" not in by_key:
        return check(name, False, "the layer label is gone from the addon")
    label = halves.fill(by_key["8:ebb2717a"], lambda k, _: "C")
    row = label + dash + "6864-5"
    want = txt(M.uk(lua_str(label)) or "") + "  —  6864-5"
    got = txt(M.uk(lua_str(row)) or "")
    if got != want or _english_left(got):
        bad.append((row, got, want))
    menus = [en for en in by_key.values() if en.startswith("%s" + dash) and re.search("[A-Za-z]", en[6:])]
    for en in menus:
        text = halves.fill(en, lambda k, _: row)
        got = M.uk(lua_str(text))
        if not got or _english_left(txt(got)) or want not in txt(got):
            bad.append((text, got and txt(got), want))
    check(f"{name}: rows all Ukrainian ({1 + len(menus)})", menus and not bad, bad[:2])

    zone, known, ua, unknown = "7102-8", "Wobbly Gizmo Vale", "Хитка долина", "Other Gizmo Glen"
    line, other = lua_str(zone + dash + known), lua_str(zone + dash + unknown)
    M.zoneStub(lua_str(known), lua_str(ua), True)        # "not now" first: nothing may be kept
    waited = M.uk(line)
    M.zoneStub(lua_str(known), lua_str(ua), False)
    got, miss = M.uk(line), M.uk(other)
    M.zoneStub(None, None, False)
    check(f"{name}: zone line from UALL, whole English without it",
          waited is None and got is not None and txt(got) == zone + "  —  " + ua and miss is None,
          (waited and txt(waited), got and txt(got), miss and txt(miss)))


# 1.14.80: LF fills one template with the layer's name, "" or "it is not the <name> you asked for", and (the
# first) a tail. Templates by key, then the "asked for" piece and the tails.
SWAPPED_HEADS, SWAPPED_MISSED = ("116:68ca1b74", "133:7a0ecce9"), "33:32cd3da1"
SWAPPED_TAILS = ("19:a377d412", "44:de0d3d28", "66:9351f041")


def swapped(check, M):
    """The chat lines after a swap: the layer's name, the "asked for" piece and a tail in one line
    (docs/LESSONS.md, lesson 6)."""
    import make_lsw_data
    name = "the chat lines after a swap: whole Ukrainian, an unknown layer name whole English"
    if not make_lsw_data.have_addon():
        return check(f"{name} (LayerSwap not installed)", True, "")
    by_key = {hashtext.key(en): en for _, en in make_lsw_data.texts(make_lsw_data.collect()[0])}
    gone = [k for k in SWAPPED_HEADS + SWAPPED_TAILS + (SWAPPED_MISSED, "8:ebb2717a") if k not in by_key]
    if gone:
        return check(name, False, f"gone from the addon: {gone}")
    label = halves.fill(by_key["8:ebb2717a"], lambda k, _: "D")
    missed = halves.fill(by_key[SWAPPED_MISSED], lambda k, _: halves.fill(by_key["8:ebb2717a"], lambda k, _: "E"))
    ua, bad, n = txt(M.uk(lua_str(label)) or "no label"), [], 0
    for head in SWAPPED_HEADS:
        slots = by_key[head].count("%s")
        for mid in ("", missed):
            for tail in ([by_key[t] for t in SWAPPED_TAILS] if slots == 3 else [None]):
                vals = [label, mid] + ([tail] if tail is not None else [])
                n += 1
                got = txt(M.uk(lua_str(halves.fill(by_key[head], lambda k, _: vals[k - 1]))) or "")
                odd = M.uk(lua_str(halves.fill(by_key[head], lambda k, _: (["Wobbly gizmo"] + vals[1:])[k - 1])))
                if ua not in got or _english_left(got.replace("LayerSwap", "")) or odd is not None:
                    bad.append((head, mid[:20], got[:60], odd and txt(odd)[:40]))
    check(f"{name} ({n})", n == 8 and not bad, bad[:2])


# The panel's event card after a player moved you (paintEvent): its body and a tail glued on with no mark
# (the owner's missed lines, 2026-11-26). Body key, then the three tails.
EVENT_BODY, EVENT_TAILS = "36:e24152aa", ("43:4d06ef5c", "36:a2b0867d", "44:b652a6a3")


def event_tails(check, M):
    """The event card's body and tail: whole Ukrainian (each half as it is alone); a body we lack: English."""
    import make_lsw_data
    name = "the event card's body with its tail glued on: whole Ukrainian, an unknown body whole English"
    if not make_lsw_data.have_addon():
        return check(f"{name} (LayerSwap not installed)", True, "")
    by_key = {hashtext.key(en): en for _, en in make_lsw_data.texts(make_lsw_data.collect()[0])}
    if EVENT_BODY not in by_key or any(k not in by_key for k in EVENT_TAILS):
        return check(name, False, "a body or tail is gone from the addon")
    body, bad = by_key[EVENT_BODY], []
    for tk in EVENT_TAILS:
        tail = by_key[tk]
        want = [M.uk(lua_str(p)) for p in (body, tail)]
        got = M.uk(lua_str(body + tail))
        odd = M.uk(lua_str("Wobbly gizmo moved you." + tail))
        if None in want or got is None or txt(got) != txt(want[0]) + txt(want[1]) \
                or _english_left(txt(got).replace("LayerSwap", "")) or odd is not None:
            bad.append((tk, got and txt(got), odd and txt(odd)))
    check(name, not bad, bad[:2])


def checks(check, eq, M, EN, UK, Cyr, c):
    halves_mods.lsw(check, M)
    glued(check, M)
    dashed(check, M)
    swapped(check, M)
    event_tails(check, M)
    M.menu(True, 3)
    M.wait(0.1)
    _same(check, "before Shift: Ukrainian", _all(M, EN, UK, "uk", "D"))
    # Hold Shift: English, still in our font (its file draws Latin too), the record of its own font kept
    # (the owner, 2026-11-27, docs/LESSONS5.md "the hold key keeps our font").
    M.key(True)
    M.wait(0.4)
    _same(check, "Shift held: English", _all(M, EN, UK, "en", "D"))
    check("Shift held: button English in our font, its own font's record kept",
          Cyr(M.font("swap")[0]) and M.kept("swap"), f"{M.font('swap')[0]} kept={M.kept('swap')}")
    M.hover()
    eq(check, "Shift held: tooltip English", M.tipLine(1), EN["shift"])
    check("Shift held: tooltip font", txt(M.tipFont(1)) == FRIZ, M.tipFont(1))
    M.leave()
    M.wait(1.1)
    _same(check, "Shift held: English after its own refresh", _all(M, EN, UK, "en", "D"))
    M.key(False)
    M.wait(0.4)
    _same(check, "Shift let go: Ukrainian again", _all(M, EN, UK, "uk", "D"))
    p, size = M.font("swap")[:2]
    check("Shift let go: button Cyrillic font at its object's size", Cyr(p) and size == M.objectSize("swap"),
          f"{p} {size} {M.objectSize('swap')}")
    # Combat: its refresh still runs.
    M.combat(True)
    M.letter(lua_str("E"))
    M.wait(1.1)
    eq(check, "combat: layer line translated", M.text("layer"), UK["layer_t"] % "E")
    M.combat(False)
    M.wait(0.2)
    # Off: exact English, fonts and chat put back.
    M.uadd("layerswap off")
    M.wait(0.2)
    _same(check, "off: exact English", _all(M, EN, UK, "en", "E"))
    check("off: our fonts gone", M.fontCount() == 0, M.fontCount())
    check("off: button keeps its own font", not Cyr(M.font("swap")[0]), M.font("swap")[0])
    check("off: chat put back", M.chatPutBack(), "")
    M.say(lua_str(EN["nobody"]))
    eq(check, "off: say() line English", M.lastChat(), txt(M.prefix()) + EN["nobody"])
    M.hover()
    eq(check, "off: tooltip English", M.tipLine(1), EN["shift"])
    M.leave()
    M.wait(1.1)
    _same(check, "off: English after its own refresh", _all(M, EN, UK, "en", "E"))
    # On again.
    M.uadd("layerswap on")
    M.wait(1.2)
    _same(check, "on again: Ukrainian", _all(M, EN, UK, "uk", "E"))
    M.say(lua_str(EN["nobody"]))
    eq(check, "on again: say() line Ukrainian", M.lastChat(), txt(M.prefix()) + UK["nobody"])
    M.hover()
    eq(check, "on again: tooltip Ukrainian", M.tipLine(1), UK["shift"])
    M.leave()
    # Off while Shift is held: its own fonts back all the same; then off while held in combat (the off waits
    # for combat's end and runs outside the slash command: U.FontsForced in Screen.lua).
    for combat in (False, True):
        what = "off while held" + (" in combat" if combat else "")
        M.key(True)
        M.wait(0.4)
        if combat:
            M.combat(True)
        M.uadd("layerswap off")
        if combat:
            M.wait(0.2)
            M.combat(False)
        M.wait(0.2)
        _same(check, what + ": exact English", _all(M, EN, UK, "en", "E"))
        check(what + ": our fonts gone", M.fontCount() == 0, M.fontCount())
        check(what + ": button its own font", not Cyr(M.font("swap")[0]), M.font("swap")[0])
        M.key(False)
        M.wait(0.4)
        check(what + ", released: button its own font", not Cyr(M.font("swap")[0]), M.font("swap")[0])
        M.uadd("layerswap on")
        M.wait(1.2)
        _same(check, what + ", on again: Ukrainian", _all(M, EN, UK, "uk", "E"))
