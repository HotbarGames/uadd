"""UADD_OpenMap and the hold key, on a light game (UADD + the OpenMap stand-in + the module, no Dungeon Journal):
the popup steps of flow_openmap_popup.py, and two give-backs called while the key is held outside an off
(Fonts.Restore, Tooltip.Stop: the record and the line kept while ours is on, docs/LESSONS5.md "Lesson 32 again").

  python3 tools/harness/flow_openmap_hold.py [--prove]

--prove: each mutant cuts one part of the module's hold code, in memory only, and names the step that must fail.
"""
import collections
import os
import re
import sys

import flow_openmap_label
import flow_openmap_popup
import openmap_combat
import session
from flow_openmap import MODULE, STAND_IN, module_addon
from loader import Addon, Client, lua_str, read_text, txt

HERE = os.path.dirname(os.path.abspath(__file__))
Check = collections.namedtuple("Check", "name ok detail")

LUA = r"""
local H, ns, U = HARNESS, HARNESS.ns.UADD_OpenMap, UADD
local M = H.om
local X = {}
H.omh = X
local function Cyr(fs) return U.IsCyrFont((fs:GetFont())) and true or false end
local function Key(down) M.key(down) M.wait(0.3) end
-- A popup shown, then Fonts.Restore while the key is held (not inside an off): ours and the records stay, so
-- the popup hidden later gets the game's fonts back.
function X.restore()
    local P = H.omp
    P.hideAll()
    P.shared("Quix", "Orgrimmar", 1)
    local i = P.of("OPENMAP_PINS_SHARED")
    Key(true)
    ns.Fonts.Restore()
    local held = P.cyr(i)
    Key(false)
    P.hide(i)
    return held, P.fonts(i)
end
-- The tooltip over OpenMap, Tooltip.Stop while the key is held and the tooltip still shown: its line keeps
-- ours and stays listed, so the tooltip hidden after the release gives the line its own font back.
function X.tip()
    M.menu()                               -- the tooltip's owner is the menu's close button
    OpenMapStandIn.Tip()
    local fs = _G.GameTooltipTextLeft1
    local on = Cyr(fs)
    Key(true)
    ns.Tooltip.Stop()
    local held = Cyr(fs)
    Key(false)
    GameTooltip:Hide()
    return on, held, Cyr(fs), U.OpenMapTooltip.Count()
end
-- A map pin's tooltip with one key line, L[key] through ns.GoldKeys (Gold.lua): the line drawn, in our font,
-- the boxes seen, L[key] now, and the pinned OpenMap's own GoldKeys output for it.
function X.gold(key)
    WorldMapFrame:Show()
    local fs = OpenMapStandIn.GoldTip(key)
    local t, cyr, boxes = fs:GetText(), Cyr(fs), table.concat(H.cyrBoxes(3), " | ")
    GameTooltip:Hide()
    local raw = OpenMap.L[key]
    return t, cyr, boxes, raw, OpenMapPinGoldKeys(raw)
end
X.Key = Key
-- OpenMap's launcher tooltip (openmap/Launcher.lua, as the pin's Map/Launcher.lua): each line shown, "text~font"
-- ("cyr": a font with Cyrillic, "game": not), joined with "\n", and the boxes seen.
local function Lines()
    local r = {}
    for i = 1, GameTooltip:NumLines() do
        local fs = _G["GameTooltipTextLeft" .. i]
        r[#r + 1] = tostring(fs:GetText()) .. "~" .. (Cyr(fs) and "cyr" or "game")
    end
    return table.concat(r, "\n"), table.concat(H.cyrBoxes(3), " | ")
end
function X.launch(how) OpenMapStandIn.LauncherTip(how) return Lines() end
X.lines = Lines
"""

# The pinned OpenMap's GoldKeys, as its Map/Panel.lua has it (lesson 60: from the pin's code, not memory).
GOLD_FN = re.compile(r"^local function GoldKeys\(line\)\n.*?^end\n", re.S | re.M)
L_KEY = re.compile(r'L\["((?:[^"\\]|\\.)*)"\]')


def pin_gold():
    """(GoldKeys's Lua source, [(file, key)]): the L keys OpenMap's map tooltips pass through ns.GoldKeys, read
    from the pin at run time (no English of theirs here). (None, []) when the pin has no OpenMap."""
    d = os.path.join(session.addons_dir(), "OpenMap", "Map")
    panel = os.path.join(d, "Panel.lua")
    if not os.path.isfile(panel):
        return None, []
    m = GOLD_FN.search(read_text(panel).replace("\r\n", "\n"))
    keys = []
    for f in sorted(os.listdir(d)):
        if not f.endswith(".lua") or f == "Panel.lua":
            continue
        for line in read_text(os.path.join(d, f)).splitlines():
            if "Gold(" in line or "GoldKeys" in line:
                keys += [(f, k) for k in L_KEY.findall(line) if (f, k) not in keys]
    return (m.group(0) if m else ""), keys


def gold_want(raw):
    """OpenMap's gold keys done right: the text before the first whole ":" or "：" in gold."""
    cut = [i for i in (raw.find(":"), raw.find("：")) if i >= 0]
    i = min(cut) if cut else -1
    return raw if i <= 0 else "|cffffd100" + raw[:i] + "|r" + raw[i:]


class _S:
    """What flow_openmap_popup.run needs of a session."""
    def __init__(self, c):
        self.client, self.lua, self.H = c, c.lua, c.H

    def pump(self, n=30):
        self.H.pump(n)

    def uadd(self, msg):
        self.H.om.uadd(lua_str(msg))
        self.pump(40)


def gold_steps(c, X, src, keys, check):
    """Each key line OpenMap's map tooltips draw through ns.GoldKeys (the flight master's "pick it" hint and the
    rest): on, our Ukrainian whole, its key gold up to a whole colon, in our font, no boxes (the pin's own
    GoldKeys cut «К» and «м» in half: two boxes); held and off, exactly what the pin's GoldKeys makes of the
    English."""
    if not src:
        check("gold keys", True, "SKIP: missing OpenMap (pin), or its Map/Panel.lua has no GoldKeys")
        return
    check("gold keys: read from the pin", len(keys) >= 10 and any(f == "Flights.lua" for f, _ in keys),
          f"{len(keys)} keys: {sorted({f for f, _ in keys})}")
    names = [k for _, k in keys]

    def look(k):
        t, cyr, boxes, raw, own = X.gold(lua_str(k))
        return txt(t), cyr, txt(boxes), txt(raw), txt(own)
    bad, ours = [], 0
    for k in names:
        t, cyr, boxes, raw, _own = look(k)
        if not any("Ѐ" <= ch <= "ӿ" for ch in raw):
            continue                       # no Ukrainian for it: OpenMap's own line (held and off below)
        ours += 1
        if t != gold_want(raw) or "�" in t or not cyr or boxes:
            bad.append([k[:24], t[:60], cyr, boxes[:80]])
    check("gold keys on: each line whole, key gold to a whole colon, our font, no boxes",
          ours >= 10 and not bad, [ours] + bad[:3])
    for state, enter, leave in (("held", lambda: X.Key(True), lambda: X.Key(False)),
                                ("off", lambda: c.H.om.uadd(lua_str("openmap off")),
                                 lambda: c.H.om.uadd(lua_str("openmap on")))):
        enter()
        c.H.pump(40)
        bad = []
        for k in names:
            t, _cyr, _boxes, raw, own = look(k)
            if raw != k or t != own:
                bad.append([k[:24], t[:60], own[:60]])
        leave()
        c.H.pump(40)
        check(f"gold keys {state}: exactly OpenMap's own line of its English", not bad, bad[:3])


def _cyr(s):
    return any("Ѐ" <= ch <= "ӿ" for ch in s)


def launcher_steps(c, X, check):
    """OpenMap's launcher tooltip, each way in (its minimap button, the addon compartment, a broker display): on,
    every key line Ukrainian in a font with Cyrillic, no boxes (its owner is no map window: docs/OPEN-BOXES.md);
    held while shown, exactly what OpenMap draws held, released, the same as on; off while shown, exactly what
    OpenMap draws off, every line in the game's font."""
    def look(get):
        lines, boxes = get()
        return [tuple(x.rsplit("~", 1)) for x in txt(lines).split("\n")], txt(boxes)

    def texts(rows):
        return [t for t, _ in rows]
    for how in ("button", "compartment", "broker"):
        on, boxes = look(lambda: X.launch(how))
        keys = on[1:]
        check(f"launcher {how} on: key lines Ukrainian in a Cyrillic font, no boxes",
              len(keys) >= 2 and all(_cyr(t) and f == "cyr" for t, f in keys) and not boxes, [on, boxes])
        X.Key(True)
        held, _ = look(X.lines)
        fresh, _ = look(lambda: X.launch(how))
        check(f"launcher {how} held: exactly OpenMap's English", texts(held) == texts(fresh)
              and not any(_cyr(t) for t in texts(held)), [held, fresh])
        X.Key(False)
        rel, boxes = look(X.lines)
        check(f"launcher {how} released: Ukrainian in our font again", rel == on and not boxes, [rel, on, boxes])
        c.H.om.uadd(lua_str("openmap off"))
        c.H.pump(40)
        off, boxes = look(X.lines)
        fresh, _ = look(lambda: X.launch(how))
        check(f"launcher {how} off: exactly OpenMap's English in the game's font",
              off == fresh and all(f == "game" and not _cyr(t) for t, f in off) and not boxes, [off, fresh, boxes])
        c.H.om.uadd(lua_str("openmap on"))
        c.H.pump(40)
        c.lua.execute("GameTooltip:Hide()")


def run_checks():
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("openmap hold: " + name, bool(ok), str(detail)))
    c = Client([STAND_IN, Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR), module_addon()],
               None, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_openmap.lua")))
    gold_src, gold_keys = pin_gold()
    if gold_src:                           # before the stand-in loads (Gold.lua reads it then)
        c.lua.execute("OpenMapPinGoldKeys = (function()\n" + gold_src + "return GoldKeys end)()")
    c.start()
    c.H.pump(60)
    s = _S(c)
    c.H.om.open(lua_str("First Quest"), lua_str("Second Quest"))
    c.H.om.wait(0.6)
    flow_openmap_popup.run(s, check)
    c.lua.execute(LUA)
    X, P = c.H.omh, c.H.omp
    P.hideAll()
    P.other()
    game = txt(P.fonts(P.of("OTHER_ADDON_QUESTION")))
    P.hideAll()
    held, fonts = X.restore()
    check("Fonts.Restore while held (not an off): ours kept, the popup hidden later has the game's fonts",
          txt(held)[:1] == "1" and txt(fonts) == game, [txt(held), txt(fonts), game])
    on, held, after, n = X.tip()
    check("Tooltip.Stop while held, tooltip shown: its line keeps ours; hidden after release: its own font, none listed",
          on and held and not after and n == 0, [on, held, after, n])
    gold_steps(c, X, gold_src, gold_keys, check)
    launcher_steps(c, X, check)
    openmap_combat.combat_steps(c, X, check)   # in combat: never a Cyrillic line in the game's font (lesson 45)
    flow_openmap_label.family_off(s, c.H.om, check)   # the map label's family back on off (lesson 18, oracle case 2)
    errs = c.errors()
    check("no Lua errors", not errs, "; ".join(f"{w}: {m[:160]}" for w, m, _ in errs[:3]))
    return checks, {}                      # (checks, facts), as every segment flow (jobs.segment_job)


MUTANTS = {
    # F.Back drops the record while ours is still on (held): the popup hidden later keeps ours.
    "backrecord": ("Fonts.lua", "    if Gone(fs) then changed[fs], shared[fs] = nil, nil end",
                   "    changed[fs], shared[fs] = nil, nil", "openmap hold: popup: hidden, its fonts back"),
    # The dialog let go while held not inside U.FontsForced: its fonts stay ours.
    "forget": ("Popup.lua", "    U.FontsForced(Show, d, rec, false, true)", "    Show(d, rec, false, true)",
               "openmap hold: popup: hidden while the key is held"),
    # F.Restore drops each record even when ours stayed (held).
    "restore": ("Fonts.lua", "            if Gone(fs) then t[fs] = nil end", "            t[fs] = nil",
                "openmap hold: Fonts.Restore while held"),
    # T.Stop forgets a line that still has ours (held).
    "tipstop": ("Tooltip.lua", "        if not (ok and UADD.IsCyrFont(p)) then lines[fs] = nil end",
                "        lines[fs] = nil", "openmap hold: Tooltip.Stop while held"),
    # No guard over OpenMap's GoldKeys: «Клік: ...» is cut inside «К» (two boxes).
    "goldkeys": ("Tooltip.lua", '    rawset(om, "GoldKeys", guardFn)\n', "", "openmap hold: gold keys on"),
    # The launcher's tooltip not known (only OpenMap's map windows as owners): its «Клік:» lines in the game's font.
    "launcher": ("Tooltip.lua", "    if not (launcher or Ours(owner)) then return end",
                 "    if not Ours(owner) then return end", "openmap hold: launcher button on"),
    # No redraw of a shown launcher tooltip on the hold key and off: its Ukrainian stays while held.
    "launchsync": ("Module.lua", "    U.SafeCall(ns.Tooltip.Sync)", "", "openmap hold: launcher button held"),
    # The label's font given back by its path (lesson 18): the Latin file pinned, ClassicUA's word after off in boxes.
    "pathback": ("Fonts.lua", "    pcall(UADD.FontBack, fs, was)",
                 '    pcall(fs.SetFont, fs, was.path, was.size, was.flags or "")',
                 "openmap hold: map label after /uadd openmap off"),
    **openmap_combat.MUTANTS,
}


def prove():
    import loader
    good = True
    for name, (f, old, new, step) in MUTANTS.items():
        with open(os.path.join(session.REPO, MODULE, f), encoding="utf-8") as fh:
            text = fh.read()
        assert text.count(old) == 1, (name, text.count(old))
        cut = text.replace(old, new).encode("utf-8").decode("latin-1")   # as read_text: bytes as they are
        plain = loader.read_text
        loader.read_text = lambda p, f=f, cut=cut: cut if p.replace("\\", "/").endswith(f"/{MODULE}/{f}") else plain(p)
        try:
            cs = run_checks()[0]
        finally:
            loader.read_text = plain
        failed = [f"{x.name[14:60]} [{x.detail[:160]}]" for x in cs if x.name.startswith(step) and not x.ok]
        good = good and bool(failed)
        print(("proof ok  " if failed else "PROOF BAD ") + f"openmap {name}: " + "; ".join(failed)[:300])
    return good


if __name__ == "__main__":
    cs = run_checks()[0]
    for x in cs:
        print(("ok    " if x.ok else "FAIL  ") + x.name + (f"  [{x.detail}]" if x.detail else ""))
    print(f"{sum(x.ok for x in cs)}/{len(cs)} passed")
    good = all(x.ok for x in cs) and ("--prove" not in sys.argv or prove())
    sys.exit(0 if good else 1)
