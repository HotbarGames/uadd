"""UADD_OpenMap and the hold key, on a light game (UADD + the OpenMap stand-in + the module, no Dungeon Journal):
the popup steps of flow_openmap_popup.py, and two give-backs called while the key is held outside an off
(Fonts.Restore, Tooltip.Stop: the record and the line kept while ours is on, docs/LESSONS5.md "Lesson 32 again").

  python3 tools/harness/flow_openmap_hold.py [--prove]

--prove: each mutant cuts one part of the module's hold code, in memory only, and names the step that must fail.
"""
import collections
import os
import sys

import flow_openmap_popup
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
"""


class _S:
    """What flow_openmap_popup.run needs of a session."""
    def __init__(self, c):
        self.client, self.lua, self.H = c, c.lua, c.H

    def pump(self, n=30):
        self.H.pump(n)

    def uadd(self, msg):
        self.H.om.uadd(lua_str(msg))
        self.pump(40)


def run_checks():
    checks = []

    def check(name, ok, detail=""):
        checks.append(Check("openmap hold: " + name, bool(ok), str(detail)))
    c = Client([STAND_IN, Addon("UADD", os.path.join(session.REPO, "UADD"), session.FLAVOR), module_addon()],
               None, "enUS")
    c.lua.execute(read_text(os.path.join(HERE, "flow_openmap.lua")))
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
