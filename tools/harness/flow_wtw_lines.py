"""Step 9 of flow_wtw.py (UADD_WhatTheWhisper, Lines.lua), on game A after login: the zone alert in chat, the export
window's title for a group thread, the icon picker open while the words switch. Its cuts go into CUTS of
flow_wtw_steps.py. The addon's English is read from the installed addon (wtw_source), the zones are made up."""
import os

import boxes
import hashtext
import wtw_source as G
from flow_pawn_game import cyr
from loader import lua_str, txt

ZONE = "26a34d4a"
STEP_ZONE = ("9 the zone alert: ours with a known zone (also a nickname that holds the template's words); no name, "
             "not known yet, a route that throws, odd text, held and off: whole English; off: its own Print")
STEP_WIN = ("9 the export title of a group thread and the open icon picker: ours, English held and off, ours again; "
            "a player's and a channel's name and the saved name as they are")
STEP_FONT = ("9 the export title's font read back: its own file, never UADD's, on, held, released, off and on; that "
             "file draws its dot; ours joins with « — », held and off its English with its dot; no glyph hit")
EN_ZONE, UA_ZONE = "Wobbly Vale", "Хитка долина"
DOT, DASH = " · ", " — "


def key():
    return next(r[1] for r in G.source(G.addon_dir())[0] if r[0] == "L." + ZONE)


def zone(check, c, M, E, A):
    en = key()
    mid = hashtext.tokens(en)[1][1]
    M.zones[lua_str(EN_ZONE)] = lua_str(UA_ZONE)
    bad = []

    def want(tag, name, z, ours):
        t = txt(M.alert(lua_str(en), lua_str(name), lua_str(z)))
        full = txt(M.english(lua_str(en), lua_str(name), lua_str(z)))
        ok = (t != full and cyr(t) and name in t and UA_ZONE in t and z not in t) if ours else t == full
        if not ok:
            bad.append((tag, t))

    M.zoneStub(None)
    want("known", "Zorp", EN_ZONE, True)
    want("nickname with the words", "Al" + mid + "Bo", EN_ZONE, True)
    want("percent in a name", "50%d", EN_ZONE, True)
    want("unknown", "Zorp", "Grommit Flats", False)
    want("brackets", "Zorp", EN_ZONE + " (1-10)", False)
    asked = int(M.nAsked())
    other = txt(M.print(lua_str("wobbly gizmo.")))
    two = txt(M.print(lua_str("wobbly"), lua_str("gizmo")))
    free = int(M.nAsked()) == asked and (other, two) == ("wobbly gizmo.", "wobbly gizmo")
    M.zoneStub(lua_str("wait"))
    want("wait", "Zorp", EN_ZONE, False)
    M.zoneStub(lua_str("error"))
    want("error", "Zorp", EN_ZONE, False)
    M.zoneStub(None)
    M.key(True)
    want("held", "Zorp", EN_ZONE, False)
    M.key(False)
    want("released", "Zorp", EN_ZONE, True)
    M.uadd("wtw off")
    want("off", "Zorp", EN_ZONE, False)
    own = bool(M.printIsOwn())
    M.uadd("wtw on")
    want("on", "Zorp", EN_ZONE, True)
    M.zoneBack()
    ok = not bad and free and own
    check(STEP_ZONE, ok, (bad[:3], free, (other, two), own))
    return ok


def windows(check, c, M, E, A):
    fields = ("title", "hint", "empty", "reset")
    en = {f: txt(M.feedKey(lua_str(f))) for f in fields + ("export",)}
    eng = {f: en[f] for f in fields}
    eng["hint"] = en["hint"].replace("%s", "Zorp")

    def now():
        return {txt(k): txt(v) for k, v in M.windows().items()}

    bad = []
    M.icon(lua_str("Zorp"))
    M.export(lua_str("CH:PARTY"), lua_str("Party"))
    eng["export"] = en["export"] + " · Party"
    ours = now()
    if any(not cyr(ours[f]) or ours[f] == eng[f] for f in eng) or "Zorp" not in ours["hint"] or "Party" in ours["export"]:
        bad.append(("ours", ours))
    if DASH not in ours["export"] or "·" in ours["export"]:           # ours never joins with its dot (lesson 51)
        bad.append(("join", ours["export"]))
    for how, want in (("hold", eng), ("release", ours), ("off", eng), ("on", ours)):
        M.key(how == "hold") if how in ("hold", "release") else M.uadd("wtw " + how)
        M.wait(0.2)
        if now() != want:
            bad.append((how, {k: v for k, v in now().items() if v != want[k]}))
    for tid, name in (("Zorp-Realm", "Party"), ("CH:C:Party", "Party")):     # a player, a channel: kept
        M.export(lua_str(tid), lua_str(name))
        t = now()["export"]
        if not t.endswith(" · Party") or not cyr(t):
            bad.append((tid, t))
    M.hideWindows()
    ok = not bad
    check(STEP_WIN, ok, bad[:3])
    return ok


def draws_dot(path):
    """True when the addon's own font file (installed, read only) draws the middle dot and Cyrillic."""
    rel = path.replace("\\", "/").split("/", 2)[2:]
    try:
        from fontTools.ttLib import TTFont
        cmap = TTFont(os.path.join(boxes.ADDONS, rel[0]), lazy=True).getBestCmap()
        return 0xB7 in cmap and 0x456 in cmap
    except Exception:
        return False                    # no fontTools or no file: strict


def titlefont(check, c, M, E, A):
    """A party thread's export title, its real shape ("<word> · <name>"), read back in each state."""
    M.export(lua_str("CH:PARTY"), lua_str("Party"))
    seen, bad = [], []
    for how in ("on", "hold", "release", "off", "on again"):
        if how in ("hold", "release"):
            M.key(how == "hold")
        elif how != "on":
            M.uadd("wtw " + how.split()[0])
        M.wait(0.2)
        path, ours, glyph, text = M.titleFont()
        path, text = txt(path), txt(text)
        seen.append((how, path, ours, glyph, text))
        shape = text.endswith(DOT + "Party") if how in ("hold", "off") else (
            text.count(DASH) == 1 and "·" not in text and cyr(text) and "Party" not in text)
        own = path.lower().startswith("interface\\addons\\whatthewhisper\\") and draws_dot(path)
        if ours or glyph or not own or not shape:
            bad.append(seen[-1])
    M.hideWindows()
    ok = not bad
    check(STEP_FONT, ok, (bad or seen)[:3])
    return ok


CUTS = {
    # ours joined with its dot again (the old line)
    "lnjoin": ("Lines.lua", "    if Want() then return w .. DASH .. ours, t end\n",
               "    if Want() then return w .. DOT .. ours, t end\n", windows),
    # our font put on the title: the glyph rule must see its dot in UADD's file (held: its English)
    "lnfont": ("Lines.lua", "    if now and now ~= was then d.title:SetText(now) end\n",
               "    if now and now ~= was then d.title:SetText(now) end\n    U.CyrOnLocked(d.title)\n", titlefont),
    "lnprint": ("Lines.lua", "    a.Print = fn\n", "", zone),
    "lnlast": ("Lines.lua", "        first, last, from = s, e, e + 1\n", "        first, last = s, e break\n", zone),
    "lnwait": ("Lines.lua", "    if not ok or wait or type(ua)", "    if not ok or type(ua)", zone),
    "lnoff": ("Lines.lua", "        a.Print = prints.orig\n", "", zone),
    "lntitle": ("Lines.lua", "    if now and now ~= was then d.title:SetText(now) end\n", "", windows),
    "lnicons": ("Lines.lua", "    Hint(d.hint)\n", "", windows),
    "lnrefresh": ("Module.lua", "    U.SafeCall(ns.Lines.Refresh)\n", "", windows),
}
