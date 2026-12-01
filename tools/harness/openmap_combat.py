"""OpenMap's tooltips in combat, for flow_openmap_hold.py (UADD_OpenMap/Tooltip.lua, Fight; docs/LESSONS8.md
"Lesson 45 again, a combat gate").

In combat L still holds our Ukrainian (Locale.Sync waits for its end), so the launcher's tooltip (its minimap button,
the addon compartment, a broker display), a flight master pin's tooltip and the menu's tooltip show our words. Each
line must be whole English or Cyrillic in a font that has it: never a Cyrillic line in the game's tooltip font
(boxes). Off in combat while the launcher's tooltip shows: OpenMap's English in the game's font.
"""
from loader import lua_str, txt

LUA = r"""
local H, U = HARNESS, UADD
local M, X = H.om, H.omh
local function Cyr(fs) return U.IsCyrFont((fs:GetFont())) and true or false end
-- Each line shown, "text~cyr" or "text~game" (the font has Cyrillic or not), joined with "\n", and the boxes seen.
local function Lines()
    local r = {}
    for i = 1, GameTooltip:NumLines() do
        local fs = _G["GameTooltipTextLeft" .. i]
        r[#r + 1] = tostring(fs:GetText()) .. "~" .. (Cyr(fs) and "cyr" or "game")
    end
    return table.concat(r, "\n"), table.concat(H.cyrBoxes(3), " | ")
end
function X.fight(on) M.combat(on) end
function X.nodeTip() WorldMapFrame:Show() OpenMapStandIn.NodeTip(901, 902, 300) return Lines() end
function X.menuTip() M.menu() OpenMapStandIn.Tip() return Lines() end
"""


def _cyr(s):
    return any("Ѐ" <= ch <= "ӿ" for ch in s)


def combat_steps(c, X, check):
    c.lua.execute(LUA)

    def look(get):
        lines, boxes = get()
        return [tuple(x.rsplit("~", 1)) for x in txt(lines).split("\n")], txt(boxes)

    def safe(rows):                        # each line whole English, or Cyrillic in a font that has it
        return all(f == "cyr" or not _cyr(t) for t, f in rows)
    c.lua.execute("GameTooltip:Hide()")
    X.fight(True)
    for how in ("button", "compartment", "broker"):
        rows, boxes = look(lambda: X.launch(how))
        check(f"combat launcher {how}: no Cyrillic line in the game's font, no boxes",
              len(rows) >= 3 and safe(rows) and not boxes, [rows, boxes])
    rows, boxes = look(X.nodeTip)
    check("combat node pin: no Cyrillic line in the game's font, no boxes", len(rows) >= 3 and safe(rows) and not boxes,
          [rows, boxes])
    rows, boxes = look(X.menuTip)
    check("combat menu tooltip: no Cyrillic line in the game's font, no boxes", rows and safe(rows) and not boxes,
          [rows, boxes])
    c.lua.execute("GameTooltip:Hide()")
    X.fight(False)
    c.H.pump(40)
    on, _ = look(lambda: X.launch("button"))
    X.fight(True)
    c.H.om.uadd(lua_str("openmap off"))
    c.H.pump(40)
    off, boxes = look(X.lines)
    check("combat off, launcher shown: OpenMap's English in the game's font, no boxes",
          all(_cyr(t) for t, _ in on[1:]) and all(f == "game" and not _cyr(t) for t, f in off) and not boxes,
          [on, off, boxes])
    c.lua.execute("GameTooltip:Hide()")
    X.fight(False)
    c.H.om.uadd(lua_str("openmap on"))
    c.H.pump(40)


MUTANTS = {
    # In combat the tooltip left as it is: OpenMap's launcher and pin lines, ours from L, in the game's font (boxes).
    "combat": ("Tooltip.lua", "    if Fighting() then return Fight(tip, name) end", "    if Fighting() then return end",
               "openmap hold: combat launcher button"),
    # Off in combat: L still ours (Locale.Sync waits), so the launcher's redraw puts our words back in the game's font.
    "combatoff": ("Tooltip.lua", '        if not want and type(t) == "string" and t:find(CYR) then t = r.en end\n', "",
                  "openmap hold: combat off"),
}
