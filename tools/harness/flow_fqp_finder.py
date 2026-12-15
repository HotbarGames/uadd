"""Steps of flow_fqp.py for its Quest Finder window (UADD_ForeverQuestPins/Finder.lua), made by Forever Quest Pins'
own code (flow_fqp_finder.lua puts made-up rows in its shape). Its names go into flow_fqp_steps.STEPS.

  8 open: its tabs, count and texts ours, each tab too. Rows: known names ours (quest title, zone header, dungeon
    header, tags with our dash, plural forms, the row tooltip); an unknown zone, a faction tag and its PvP tag
    keep the line whole English; a zone whose route says "wait" is English, then ours once the route knows it.
  9 hold key: its English in our font (its dot swapped, lesson 51); ours on release.
 10 off: its English and its own fonts back, its refresh draws English (the hooks do nothing); on: ours again.
    A row made in combat: no scan then (English), ours once combat ends. A row's tooltip left shown over the hold
    key and off: English, ours on release, English off.
 Each part: every Cyrillic text of the window in a Cyrillic font (lessons 2, 45)."""
import flow_fqp_steps as S
from loader import lua_str, txt

S.STEPS.update({
    "finder": "8 Quest Finder open: tabs, count, rows with known names and the row tooltip ours; each tab too",
    "finder strange": "8 Quest Finder: an unknown zone, a faction tag, its PvP tag: the line whole English",
    "finder wait": "8 Quest Finder: a zone that waits is English, then ours a few seconds later",
    "finder fonts": "8-10 Quest Finder: every Cyrillic text in a Cyrillic font, its dot never in ours",
    "finder hold": "9 Quest Finder hold key: its English in our font, ours on release",
    "finder off": "10 Quest Finder off: its English and its own fonts back, its refresh stays English; on: ours",
    "finder tip": "9-10 Quest Finder: a row's tooltip shown over the hold key and off follows: English, ours, English",
    "finder combat": "10 Quest Finder: a row made in combat stays English, ours once combat ends (lesson 36)",
})
OURS = ("known", "header", "dungeon", "step", "final", "empty")
TITLES = ("action", "notice")          # a title only (its SetRowText empties their meta line)
ENGLISH = ("faction", "pvp")


def _rows(M):
    return {n: tuple(txt(x or "") for x in M.fRow(lua_str(n))) for n in M.fOrder.values()}


def _spec(M, n):
    s = M.fSpec[lua_str(n)]
    return txt(s[2]), txt(s[3])


def _fonts(M, where, seen):
    n, bad, dots, cyr, ours = M.fFonts()
    seen[where] = (n, cyr, ours, txt(bad)[:120], txt(dots)[:120])
    return n > 0 and not bad and not dots


QUERY = '"quix"'                       # the player's search in the "empty" row's title: kept as typed (lesson 13)


def _whole(s, en=False):
    if not en and QUERY in s:
        s = s.replace(QUERY, "")
    return (S.latin(s) and not S.cyr(s)) if en else (S.cyr(s) and not S.latin(s))


def finder(check, c, M):
    """Returns the dict of each sub-check."""
    res, seen, got = {}, {}, {}
    M.fStub()
    opened = M.fOpen()
    fonts = _fonts(M, "open", seen)
    tabs = []
    for i in (1, 2, 3):
        M.fTab(i)
        fonts = _fonts(M, f"tab {i}", seen) and fonts
        tabs.append((txt(M.fTabText(i)[0] or ""), bool(M.fTabText(i)[1]), txt(M.fCount() or ""),
                     bool(M.fCountShown())))
    M.slow = True
    M.fFill()
    rows = _rows(M)
    got["rows"], got["tabs"] = rows, tabs
    tip = txt(M.fTip(lua_str("known")) or "")
    got["tip"] = tip[:160]
    dtip = txt(M.fTip(lua_str("dungeon")) or "")
    pins = (txt(M.fPinTip(lua_str("known")) or ""), txt(M.fPinTip(lua_str("known"), True) or ""))
    got["dungeon tip"], got["pin tips"] = dtip, pins
    # A count the addon hides (the Available tab with a zone, since 1.5.2) is empty with UADD off too (step 10).
    res["finder"] = (opened and all(t[1] and _whole(t[0]) and (S.cyr(t[2]) if t[3] else t[2] == "") for t in tabs)
                     and all(_whole(rows[n][0]) and _whole(rows[n][1]) for n in OURS)
                     and all(_whole(rows[n][0]) and rows[n][1] == "" for n in TITLES)
                     and "—" in rows["known"][1] and _whole(txt(M.fCount() or "")) and tip.count("\n") >= 3
                     and _whole(tip) and dtip.count("\n") >= 2 and _whole(dtip)
                     and all(p.count("\n") >= 1 for p in pins) and _whole(pins[0].split("\n")[0])   # "Pin"
                     and S.cyr(pins[0].split("\n")[1]) and _whole(pins[1]))   # its line keeps the word Blizzard
    res["finder strange"] = (all(rows[n][1] == _spec(M, n)[1] for n in ENGLISH + ("stranger",))
                             and _whole(rows["stranger"][0]))
    fonts = _fonts(M, "rows", seen) and fonts
    slow = rows["slow"][1] == _spec(M, "slow")[1]
    M.slow = False
    M.wait(3.5)
    got["slow later"] = txt(M.fRow(lua_str("slow"))[1] or "")
    res["finder wait"] = slow and _whole(got["slow later"])
    M.fHover(lua_str("known"))              # its tooltip left shown over the hold key and off
    tips = [txt(M.fTipNow() or "")]
    M.hold(True)
    M.wait(0.3)
    tips.append(txt(M.fTipNow() or ""))
    held = _rows(M)
    fonts = _fonts(M, "held", seen) and fonts
    hf = M.fRowFont(lua_str("known"))
    got["held"] = held["known"]
    res_hold = all(_whole(held[n][0], True) and _whole(held[n][1], True) for n in OURS) and all(hf)
    M.hold(False)
    M.wait(0.3)
    back = _rows(M)
    res["finder hold"] = res_hold and all(_whole(back[n][1]) for n in OURS)
    tips.append(txt(M.fTipNow() or ""))
    M.uadd(lua_str("foreverquestpins off"))
    tips.append(txt(M.fTipNow() or ""))
    M.fHover(None)
    got["shown tip"] = [t[:80] for t in tips]
    res["finder tip"] = (all(t.count("\n") >= 3 for t in tips) and _whole(tips[0]) and _whole(tips[1], True)
                         and _whole(tips[2]) and _whole(tips[3], True))
    off = _rows(M)
    of = [M.fRowFont(lua_str(n)) for n in OURS]
    fonts = _fonts(M, "off", seen) and fonts
    M.fRedo(lua_str("known"))
    M.fOpen()
    off_counts = []
    for i in (1, 2, 3):
        M.fTab(i)
        off_counts.append(bool(M.fCountShown()))
    M.fTab(1)
    redo = txt(M.fRow(lua_str("known"))[1] or "")
    off_tabs = [txt(M.fTabText(i)[0] or "") for i in (1, 2, 3)]
    got["off"] = (off["known"], off_tabs, txt(M.fCount() or ""), off_counts)
    res_off = (all(off[n] == _spec(M, n) for n in OURS + TITLES) and not any(any(f) for f in of)
               and redo == _spec(M, "known")[1] and all(_whole(t, True) for t in off_tabs)
               and _whole(txt(M.fCount() or ""), True) and off_counts == [t[3] for t in tabs])
    M.uadd(lua_str("foreverquestpins on"))
    M.wait(0.3)
    M.fFill()
    on = _rows(M)
    fonts = _fonts(M, "on", seen) and fonts
    got["on"] = on["known"]
    res["finder off"] = res_off and all(_whole(on[n][1]) for n in OURS) and _whole(txt(M.fTabText(1)[0] or ""))
    M.fCombat(True)                         # lesson 36: no scan in combat, once after it
    fight = tuple(txt(x or "") for x in M.fExtra())
    M.wait(1.5)
    still = tuple(txt(x or "") for x in M.fExtraNow())
    M.fCombat(False)
    M.wait(1.3)
    after = tuple(txt(x or "") for x in M.fExtraNow())
    got["combat"] = (fight, still, after)
    res["finder combat"] = (fight == _spec(M, "known") and still == fight and _whole(after[0]) and _whole(after[1]))
    fonts = _fonts(M, "after combat", seen) and fonts
    got["saves"] = M.fSaves()                # a new row: each text's own font saved once, never fixed twice
    res["finder fonts"] = fonts and got["saves"] == 1
    got["fonts"] = seen
    for k, ok in res.items():
        check(S.STEPS[k], ok, got)
    M.known(True)
    return res
